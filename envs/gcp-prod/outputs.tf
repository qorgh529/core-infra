output "registry_repository_url" {
  description = "Artifact Registry Docker repository base URL"
  value       = module.registry.repository_url
}

output "registry_ci_push_sa_email" {
  description = "CI push Service Account email"
  value       = module.registry.ci_push_sa_email
}

output "vpc_vpc_name" {
  description = "GCP VPC network name"
  value       = module.vpc.vpc_name
}

output "vpc_vpc_id" {
  description = "GCP VPC network ID"
  value       = module.vpc.vpc_id
}

output "vpc_app_subnet_name" {
  description = "GKE/app subnetwork name"
  value       = module.vpc.app_subnet_name
}

output "vpc_psa_range_name" {
  description = "PSA global address range name"
  value       = module.vpc.psa_range_name
}

output "vpc_mgmt_vm_name" {
  description = "Private management VM name (IAP access only)"
  value       = module.vpc.mgmt_vm_name
}

output "vpn_havpn_if0_ip" {
  description = "GCP HA VPN Gateway interface 0 public IP (pass to modules/aws/vpn)"
  value       = module.vpn.havpn_if0_ip
}

output "vpn_havpn_if1_ip" {
  description = "GCP HA VPN Gateway interface 1 public IP (pass to modules/aws/vpn when vpn_tunnel_count = 4)"
  value       = module.vpn.havpn_if1_ip
}

output "vpn_vpn_router_name" {
  description = "Cloud Router name for VPN BGP sessions"
  value       = module.vpn.vpn_router_name
}

output "iam_gke_node_sa_email" {
  description = "GKE node Service Account email"
  value       = module.iam.gke_node_sa_email
}

output "iam_eso_sa_email" {
  description = "ESO Workload Identity Service Account email"
  value       = module.iam.eso_sa_email
}

output "iam_grafana_sa_email" {
  description = "Central Grafana Workload Identity Service Account email (roles/monitoring.viewer)"
  value       = module.iam.grafana_sa_email
}

output "db_cloudsql_instance_name" {
  description = "Cloud SQL instance name"
  value       = module.db.cloudsql_instance_name
}

output "db_cloudsql_private_ip" {
  description = "Cloud SQL private IP address"
  value       = module.db.cloudsql_private_ip
}

output "db_dump_bucket_name" {
  description = "GCS bucket name for DB dumps"
  value       = module.db.dump_bucket_name
}

output "db_db_app_secret_id" {
  description = "Secret Manager ID for application DB credentials"
  value       = module.db.db_app_secret_id
}

output "db_mail_secret_id" {
  description = "Secret Manager ID for mail credentials"
  value       = module.db.mail_secret_id
}

output "db_monitoring_grafana_secret_id" {
  description = "Secret Manager ID for central Grafana admin/datasource credentials"
  value       = module.db.monitoring_grafana_secret_id
}

output "db_dr_backup_service_account_email" {
  description = "GCP service account impersonated by AWS EKS mysqldump/restore jobs via WIF"
  value       = module.db.dr_backup_service_account_email
}

output "db_aws_backup_wif_provider_name" {
  description = "Full WIF provider resource name for the AWS EKS backup credential config (null when WIF disabled)"
  value       = module.db.aws_backup_wif_provider_name
}

output "traffic_external_lb_ip" {
  description = "Static external IP for GCP DR Load Balancer (pass to modules/aws/traffic secondary_lb_ip)"
  value       = module.traffic.external_lb_ip
}

output "traffic_notice_bucket_name" {
  description = "GCS bucket name serving DR notice page"
  value       = module.traffic.notice_bucket_name
}

output "traffic_url_map_name" {
  description = "External LB URL map name"
  value       = module.traffic.url_map_name
}

output "traffic_cert_dns_auth_record" {
  description = "DNS CNAME record to create in modules/aws/traffic for Certificate Manager validation"
  value       = module.traffic.cert_dns_auth_record
}

output "traffic_notification_channel_ids" {
  description = "Cloud Monitoring notification channel IDs (pass to modules/gcp/db and modules/gcp/vpn)"
  value       = module.traffic.notification_channel_ids
}

output "traffic_dr_uptime_check_id" {
  description = "DR notice page Uptime Check ID (null when enable_uptime_check = false)"
  value       = module.traffic.dr_uptime_check_id
}
