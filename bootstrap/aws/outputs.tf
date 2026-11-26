output "state_bucket_name" {
  description = "S3 bucket name for Terraform remote state"
  value       = aws_s3_bucket.tfstate.bucket
}

output "state_kms_key_arn" {
  description = "KMS key ARN encrypting Terraform remote state"
  value       = aws_kms_key.tfstate.arn
}

output "github_oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN"
  value       = aws_iam_openid_connect_provider.github.arn
}

output "ci_plan_role_arn" {
  description = "Read-only CI plan IAM role ARN"
  value       = aws_iam_role.ci_plan.arn
}
