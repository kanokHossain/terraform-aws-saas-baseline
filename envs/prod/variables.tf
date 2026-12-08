variable "aws_region" {
  description = "AWS region."
  type        = string
  default     = "eu-central-1"
}

variable "project" {
  description = "Project name used in resource names."
  type        = string
  default     = "rag"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)."
  type        = string
  default     = "prod"
}

# ------------------------------------------------------------------ network

variable "vpc_cidr" {
  description = "VPC CIDR. Differs from dev so the two can be peered later."
  type        = string
  default     = "10.30.0.0/16"
}

variable "az_count" {
  description = "Availability zones."
  type        = number
  default     = 3
}

variable "single_nat_gateway" {
  description = "Share one NAT gateway. Off in prod: one NAT per AZ, so losing an AZ does not cut egress."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "VPC flow logs."
  type        = bool
  default     = true
}

# ------------------------------------------------------------------ database

variable "db_instance_class" {
  description = "RDS instance size."
  type        = string
  default     = "db.t4g.micro"
}

variable "db_multi_az" {
  description = "Multi-AZ standby."
  type        = bool
  default     = true
}

variable "db_deletion_protection" {
  description = "Protect the database from deletion. Turn off only to tear down."
  type        = bool
  default     = true
}

variable "db_skip_final_snapshot" {
  description = "Skip the final snapshot when destroying. Keep false in prod."
  type        = bool
  default     = false
}

variable "db_backup_retention_days" {
  description = "Backup retention in days."
  type        = number
  default     = 14
}

# ------------------------------------------------------------------ app

variable "image_tag" {
  description = "Image tag in the ECR repository to start with. CI deploys later tags."
  type        = string
  default     = "bootstrap"
}

variable "task_cpu" {
  description = "Task CPU units."
  type        = number
  default     = 512
}

variable "task_memory" {
  description = "Task memory in MiB."
  type        = number
  default     = 1024
}

variable "min_tasks" {
  description = "Minimum running tasks. Two or more keep the service up across AZs."
  type        = number
  default     = 2
}

variable "max_tasks" {
  description = "Maximum running tasks."
  type        = number
  default     = 6
}

variable "model_provider" {
  description = "rag-starter-kit provider: fake (offline demo) or openai (any OpenAI-compatible API)."
  type        = string
  default     = "fake"
}

variable "model_base_url" {
  description = "OpenAI-compatible API base URL."
  type        = string
  default     = "https://api.openai.com/v1"
}

variable "chat_model" {
  description = "Chat model name."
  type        = string
  default     = "gpt-4o-mini"
}

variable "embed_model" {
  description = "Embedding model name."
  type        = string
  default     = "text-embedding-3-small"
}

variable "embed_dim" {
  description = "Embedding dimensions (256 for the fake provider)."
  type        = number
  default     = 1536
}

variable "model_api_key_secret_arn" {
  description = "Secrets Manager ARN of the model API key (plain string secret). Null when not needed."
  type        = string
  default     = null
}

variable "extra_environment" {
  description = "Additional environment variables for the container."
  type        = map(string)
  default     = {}
}

# ------------------------------------------------------------------ edge

variable "domain_aliases" {
  description = "Custom domain names for CloudFront."
  type        = list(string)
  default     = []
}

variable "cloudfront_certificate_arn" {
  description = "ACM certificate in us-east-1 covering domain_aliases."
  type        = string
  default     = null
}

# ------------------------------------------------------------------ CI/CD

variable "github_repository" {
  description = "Repository whose workflows may deploy (owner/name)."
  type        = string
  default     = "kanokHossain/rag-starter-kit"
}

variable "github_allowed_subjects" {
  description = "Allowed OIDC subjects, e.g. ref:refs/heads/main or environment:dev."
  type        = list(string)
  default     = ["ref:refs/heads/main"]
}

# The GitHub OIDC provider is account-wide and envs/dev creates it. If prod is the
# first environment in this account (or has an account of its own), set this to true.
variable "create_github_oidc_provider" {
  description = "Create the account-wide GitHub OIDC provider (false if it already exists)."
  type        = bool
  default     = false
}
