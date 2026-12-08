output "url" {
  description = "Public HTTPS URL of the app."
  value       = "https://${module.cdn.domain_name}"
}

output "ecr_repository_url" {
  description = "Push images here."
  value       = module.app.ecr_repository_url
}

output "deploy_role_arn" {
  description = "Set as the AWS_DEPLOY_ROLE_ARN secret/variable in the app repository."
  value       = module.deploy_role.role_arn
}

output "ecs_cluster" {
  description = "ECS cluster name."
  value       = module.app.cluster_name
}

output "ecs_service" {
  description = "ECS service name."
  value       = module.app.service_name
}

output "task_definition_family" {
  description = "Task definition family for deploys."
  value       = module.app.task_definition_family
}

output "log_group" {
  description = "Container logs."
  value       = module.app.log_group_name
}

output "database_address" {
  description = "RDS endpoint (private)."
  value       = module.database.address
}
