output "cloudsql_instance_name" {
  description = "Cloud SQL instance name"
  value       = google_sql_database_instance.this.name
}

output "cloudsql_private_ip" {
  description = "Cloud SQL private IP address"
  value       = google_sql_database_instance.this.private_ip_address
}

output "dump_bucket_name" {
  description = "GCS bucket name for DB dumps"
  value       = google_storage_bucket.dump.name
}

output "db_app_secret_id" {
  description = "Secret Manager ID for application DB credentials"
  value       = google_secret_manager_secret.db_app.secret_id
}

output "mail_secret_id" {
  description = "Secret Manager ID for mail credentials"
  value       = google_secret_manager_secret.mail.secret_id
}

output "monitoring_grafana_secret_id" {
  description = "Secret Manager ID for central Grafana admin/datasource credentials"
  value       = google_secret_manager_secret.monitoring_grafana.secret_id
}

output "dr_backup_service_account_email" {
  description = "GCP service account impersonated by AWS EKS mysqldump/restore jobs via WIF"
  value       = google_service_account.dr_backup.email
}

output "aws_backup_wif_provider_name" {
  description = "Full WIF provider resource name for the AWS EKS backup credential config (null when WIF disabled)"
  value       = local.enable_aws_backup_wif ? google_iam_workload_identity_pool_provider.aws_backup[0].name : null
}
