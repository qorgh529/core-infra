output "repository_url" {
  description = "Artifact Registry Docker repository base URL"
  value       = "${var.gcp_region}-docker.pkg.dev/${var.gcp_project_id}/${google_artifact_registry_repository.this.repository_id}"
}

output "ci_push_sa_email" {
  description = "CI push Service Account email"
  value       = google_service_account.ci_push.email
}
