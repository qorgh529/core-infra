# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# Artifact Registry 저장소 기본 URL
output "repository_url" {
  description = "Artifact Registry Docker repository base URL"
  value       = "${var.gcp_region}-docker.pkg.dev/${var.gcp_project_id}/${google_artifact_registry_repository.this.repository_id}"
}

# CI 이미지 푸시 SA 이메일 (GitHub Actions WIF 대상)
output "ci_push_sa_email" {
  description = "CI push Service Account email"
  value       = google_service_account.ci_push.email
}
