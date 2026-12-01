# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# Terraform state 버킷 이름 (-backend-config로 사용)
output "state_bucket_name" {
  description = "GCS bucket name for Terraform remote state"
  value       = google_storage_bucket.tfstate.name
}

# WIF 풀 이름 (envs/gcp-prod 입력)
output "wif_pool_name" {
  description = "Workload Identity Pool resource name"
  value       = google_iam_workload_identity_pool.github.name
}

# WIF 공급자 이름 (GitHub Actions auth 설정용)
output "wif_provider_name" {
  description = "Workload Identity Pool Provider resource name"
  value       = google_iam_workload_identity_pool_provider.github.name
}

# CI 읽기 전용 plan SA 이메일
output "ci_plan_sa_email" {
  description = "Read-only CI plan Service Account email"
  value       = google_service_account.ci_plan.email
}
