# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# 컴포넌트별 ECR 저장소 URL 맵
output "repository_urls" {
  description = "ECR repository URLs keyed by component (was, web)"
  value       = { for k, r in aws_ecr_repository.this : k => r.repository_url }
}

# CI 이미지 푸시 역할 ARN (GitHub Actions에서 assume)
output "ci_push_role_arn" {
  description = "IAM role ARN for CI image push"
  value       = aws_iam_role.ci_push.arn
}
