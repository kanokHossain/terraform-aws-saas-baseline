variable "name" {
  description = "IAM role name."
  type        = string
}

variable "github_repository" {
  description = "Repository allowed to deploy, as owner/name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must look like owner/name."
  }
}

variable "allowed_subjects" {
  description = "Allowed token subjects after repo:owner/name:, e.g. ref:refs/heads/main or environment:production."
  type        = list(string)
  default     = ["ref:refs/heads/main"]
}

variable "create_oidc_provider" {
  description = "Create the account's GitHub OIDC provider. False if it already exists."
  type        = bool
  default     = true
}

variable "ecr_repository_arn" {
  description = "ECR repository the workflow pushes to."
  type        = string
}

variable "ecs_service_arn" {
  description = "ECS service the workflow updates."
  type        = string
}

variable "pass_role_arns" {
  description = "Task execution and task role ARNs the new task definitions use."
  type        = list(string)
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}
