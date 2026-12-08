output "role_arn" {
  description = "Use as role-to-assume in aws-actions/configure-aws-credentials."
  value       = aws_iam_role.deploy.arn
}

output "oidc_provider_arn" {
  description = "GitHub OIDC provider ARN."
  value       = local.provider_arn
}
