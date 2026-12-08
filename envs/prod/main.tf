locals {
  name = "${var.project}-${var.environment}"
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  container_image = "${module.app.ecr_repository_url}:${var.image_tag}"
  database_url = format(
    "postgresql://%s@%s:%d/%s?sslmode=require",
    module.database.username, module.database.address, module.database.port, module.database.db_name,
  )

  # Optional model API key kept in Secrets Manager by you (not by Terraform).
  model_secret = var.model_api_key_secret_arn == null ? {} : { RAG_API_KEY = var.model_api_key_secret_arn }
}

module "network" {
  source = "../../modules/network"

  name               = local.name
  cidr               = var.vpc_cidr
  az_count           = var.az_count
  single_nat_gateway = var.single_nat_gateway
  enable_flow_logs   = var.enable_flow_logs
  tags               = local.tags
}

module "database" {
  source = "../../modules/database"

  name                  = local.name
  vpc_id                = module.network.vpc_id
  subnet_ids            = module.network.private_subnet_ids
  instance_class        = var.db_instance_class
  multi_az              = var.db_multi_az
  deletion_protection   = var.db_deletion_protection
  skip_final_snapshot   = var.db_skip_final_snapshot
  backup_retention_days = var.db_backup_retention_days
  db_name               = "rag"
  username              = "rag"
  tags                  = local.tags
}

# Only the app's tasks may reach the database.
resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = module.database.security_group_id
  description                  = "PostgreSQL from the app tasks"
  ip_protocol                  = "tcp"
  from_port                    = module.database.port
  to_port                      = module.database.port
  referenced_security_group_id = module.app.service_security_group_id
}

resource "random_password" "origin_verify" {
  length  = 40
  special = false
}

data "aws_ec2_managed_prefix_list" "cloudfront" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

module "app" {
  source = "../../modules/ecs-service"

  name               = local.name
  vpc_id             = module.network.vpc_id
  vpc_cidr           = module.network.vpc_cidr
  public_subnet_ids  = module.network.public_subnet_ids
  private_subnet_ids = module.network.private_subnet_ids

  container_image   = local.container_image
  container_port    = 8000
  health_check_path = "/health"
  cpu               = var.task_cpu
  memory            = var.task_memory
  min_capacity      = var.min_tasks
  max_capacity      = var.max_tasks

  # Settings for rag-starter-kit. The DB password arrives as PGPASSWORD (read by libpq).
  environment = merge({
    RAG_STORE        = "pgvector"
    RAG_DATABASE_URL = local.database_url
    RAG_PROVIDER     = var.model_provider
    RAG_BASE_URL     = var.model_base_url
    RAG_CHAT_MODEL   = var.chat_model
    RAG_EMBED_MODEL  = var.embed_model
    RAG_EMBED_DIM    = tostring(var.embed_dim)
  }, var.extra_environment)

  secrets = merge(
    { PGPASSWORD = "${module.database.master_user_secret_arn}:password::" },
    local.model_secret,
  )
  secret_arns = compact([module.database.master_user_secret_arn, var.model_api_key_secret_arn])

  # Only CloudFront may call the load balancer, and only with the secret header.
  alb_ingress_prefix_list_ids = [data.aws_ec2_managed_prefix_list.cloudfront.id]
  origin_verify_header_value  = random_password.origin_verify.result

  ecr_force_delete = var.environment != "prod"
  tags             = local.tags
}

module "cdn" {
  source = "../../modules/cdn"

  name                       = local.name
  origin_domain_name         = module.app.alb_dns_name
  origin_verify_header_value = random_password.origin_verify.result
  aliases                    = var.domain_aliases
  acm_certificate_arn        = var.cloudfront_certificate_arn
  tags                       = local.tags
}

module "deploy_role" {
  source = "../../modules/github-oidc"

  name                 = "${local.name}-github-deploy"
  github_repository    = var.github_repository
  allowed_subjects     = var.github_allowed_subjects
  create_oidc_provider = var.create_github_oidc_provider
  ecr_repository_arn   = module.app.ecr_repository_arn
  ecs_service_arn      = module.app.service_arn
  pass_role_arns       = [module.app.execution_role_arn, module.app.task_role_arn]
  tags                 = local.tags
}
