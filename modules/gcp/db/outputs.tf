# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# Cloud SQL 인스턴스 이름
output "cloudsql_instance_name" {
  description = "Cloud SQL instance name"
  value       = google_sql_database_instance.this.name
}

# Cloud SQL 사설 IP
output "cloudsql_private_ip" {
  description = "Cloud SQL private IP address"
  value       = google_sql_database_instance.this.private_ip_address
}

# DB 덤프 버킷 이름
output "dump_bucket_name" {
  description = "GCS bucket name for DB dumps"
  value       = google_storage_bucket.dump.name
}

# 앱 DB 시크릿 ID (ESO 참조)
output "db_app_secret_id" {
  description = "Secret Manager ID for application DB credentials"
  value       = google_secret_manager_secret.db_app.secret_id
}

# 메일 시크릿 ID
output "mail_secret_id" {
  description = "Secret Manager ID for mail credentials"
  value       = google_secret_manager_secret.mail.secret_id
}

# 중앙 Grafana 시크릿 ID
output "monitoring_grafana_secret_id" {
  description = "Secret Manager ID for central Grafana admin/datasource credentials"
  value       = google_secret_manager_secret.monitoring_grafana.secret_id
}

# AWS 백업 Job이 가장하는 GCP SA 이메일
output "dr_backup_service_account_email" {
  description = "GCP service account impersonated by AWS EKS mysqldump/restore jobs via WIF"
  value       = google_service_account.dr_backup.email
}

# EKS 백업 자격증명 구성용 WIF 공급자 이름 (WIF 비활성 시 null)
output "aws_backup_wif_provider_name" {
  description = "Full WIF provider resource name for the AWS EKS backup credential config (null when WIF disabled)"
  value       = local.enable_aws_backup_wif ? google_iam_workload_identity_pool_provider.aws_backup[0].name : null
}
