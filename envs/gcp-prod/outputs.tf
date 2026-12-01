# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# Artifact Registry 저장소 기본 URL
output "registry_repository_url" {
  description = "Artifact Registry Docker repository base URL"
  value       = module.registry.repository_url
}

# CI 이미지 푸시 SA 이메일 (GitHub Actions WIF 대상)
output "registry_ci_push_sa_email" {
  description = "CI push Service Account email"
  value       = module.registry.ci_push_sa_email
}

# VPC 이름
output "vpc_vpc_name" {
  description = "GCP VPC network name"
  value       = module.vpc.vpc_name
}

# VPC ID
output "vpc_vpc_id" {
  description = "GCP VPC network ID"
  value       = module.vpc.vpc_id
}

# GKE/앱 서브넷 이름 (GKE 생성 시 지정)
output "vpc_app_subnet_name" {
  description = "GKE/app subnetwork name"
  value       = module.vpc.app_subnet_name
}

# PSA 범위 이름 (gcp/db 입력)
output "vpc_psa_range_name" {
  description = "PSA global address range name"
  value       = module.vpc.psa_range_name
}

# 관리 VM 이름 (IAP 접속 대상)
output "vpc_mgmt_vm_name" {
  description = "Private management VM name (IAP access only)"
  value       = module.vpc.mgmt_vm_name
}

# HA VPN 인터페이스0 공인 IP (aws/vpn 입력)
output "vpn_havpn_if0_ip" {
  description = "GCP HA VPN Gateway interface 0 public IP (pass to modules/aws/vpn)"
  value       = module.vpn.havpn_if0_ip
}

# HA VPN 인터페이스1 공인 IP (4터널 시 aws/vpn 입력)
output "vpn_havpn_if1_ip" {
  description = "GCP HA VPN Gateway interface 1 public IP (pass to modules/aws/vpn when vpn_tunnel_count = 4)"
  value       = module.vpn.havpn_if1_ip
}

# VPN BGP Cloud Router 이름
output "vpn_vpn_router_name" {
  description = "Cloud Router name for VPN BGP sessions"
  value       = module.vpn.vpn_router_name
}

# GKE 노드 SA 이메일 (노드 풀 생성 시 지정)
output "iam_gke_node_sa_email" {
  description = "GKE node Service Account email"
  value       = module.iam.gke_node_sa_email
}

# ESO Workload Identity SA 이메일
output "iam_eso_sa_email" {
  description = "ESO Workload Identity Service Account email"
  value       = module.iam.eso_sa_email
}

# 중앙 Grafana SA 이메일
output "iam_grafana_sa_email" {
  description = "Central Grafana Workload Identity Service Account email (roles/monitoring.viewer)"
  value       = module.iam.grafana_sa_email
}

# Cloud SQL 인스턴스 이름
output "db_cloudsql_instance_name" {
  description = "Cloud SQL instance name"
  value       = module.db.cloudsql_instance_name
}

# Cloud SQL 사설 IP
output "db_cloudsql_private_ip" {
  description = "Cloud SQL private IP address"
  value       = module.db.cloudsql_private_ip
}

# DB 덤프 버킷 이름
output "db_dump_bucket_name" {
  description = "GCS bucket name for DB dumps"
  value       = module.db.dump_bucket_name
}

# 앱 DB 시크릿 ID (ESO 참조)
output "db_db_app_secret_id" {
  description = "Secret Manager ID for application DB credentials"
  value       = module.db.db_app_secret_id
}

# 메일 시크릿 ID
output "db_mail_secret_id" {
  description = "Secret Manager ID for mail credentials"
  value       = module.db.mail_secret_id
}

# 중앙 Grafana 시크릿 ID
output "db_monitoring_grafana_secret_id" {
  description = "Secret Manager ID for central Grafana admin/datasource credentials"
  value       = module.db.monitoring_grafana_secret_id
}

# AWS 백업 Job이 가장하는 GCP SA 이메일
output "db_dr_backup_service_account_email" {
  description = "GCP service account impersonated by AWS EKS mysqldump/restore jobs via WIF"
  value       = module.db.dr_backup_service_account_email
}

# EKS 백업 자격증명 구성용 WIF 공급자 이름 (WIF 비활성 시 null)
output "db_aws_backup_wif_provider_name" {
  description = "Full WIF provider resource name for the AWS EKS backup credential config (null when WIF disabled)"
  value       = module.db.aws_backup_wif_provider_name
}

# DR 외부 LB 고정 IP (aws/traffic secondary_lb_ip로 전달)
output "traffic_external_lb_ip" {
  description = "Static external IP for GCP DR Load Balancer (pass to modules/aws/traffic secondary_lb_ip)"
  value       = module.traffic.external_lb_ip
}

# DR 공지 페이지 버킷 이름 (notice/ 파일 업로드 대상)
output "traffic_notice_bucket_name" {
  description = "GCS bucket name serving DR notice page"
  value       = module.traffic.notice_bucket_name
}

# 외부 LB URL Map 이름 (DR 전환 시 수동 변경 대상)
output "traffic_url_map_name" {
  description = "External LB URL map name"
  value       = module.traffic.url_map_name
}

# aws/traffic에 만들 Certificate Manager 검증 CNAME
output "traffic_cert_dns_auth_record" {
  description = "DNS CNAME record to create in modules/aws/traffic for Certificate Manager validation"
  value       = module.traffic.cert_dns_auth_record
}

# 알림 채널 ID 목록 (gcp db·vpn 모듈 입력)
output "traffic_notification_channel_ids" {
  description = "Cloud Monitoring notification channel IDs (pass to modules/gcp/db and modules/gcp/vpn)"
  value       = module.traffic.notification_channel_ids
}

# DR 업타임 체크 ID (미생성 시 null)
output "traffic_dr_uptime_check_id" {
  description = "DR notice page Uptime Check ID (null when enable_uptime_check = false)"
  value       = module.traffic.dr_uptime_check_id
}
