output "state_bucket_name" {
  description = "GCS bucket name for Terraform remote state"
  value       = google_storage_bucket.tfstate.name
}

output "wif_pool_name" {
  description = "Workload Identity Pool resource name"
  value       = google_iam_workload_identity_pool.github.name
}

output "wif_provider_name" {
  description = "Workload Identity Pool Provider resource name"
  value       = google_iam_workload_identity_pool_provider.github.name
}

output "ci_plan_sa_email" {
  description = "Read-only CI plan Service Account email"
  value       = google_service_account.ci_plan.email
}
