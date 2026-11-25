output "repository_urls" {
  description = "ECR repository URLs keyed by component (was, web)"
  value       = { for k, r in aws_ecr_repository.this : k => r.repository_url }
}

output "ci_push_role_arn" {
  description = "IAM role ARN for CI image push"
  value       = aws_iam_role.ci_push.arn
}
