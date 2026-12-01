# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# VPC 이름
output "vpc_name" {
  description = "GCP VPC network name"
  value       = google_compute_network.this.name
}

# VPC ID
output "vpc_id" {
  description = "GCP VPC network ID"
  value       = google_compute_network.this.id
}

# GKE/앱 서브넷 이름 (GKE 생성 시 지정)
output "app_subnet_name" {
  description = "GKE/app subnetwork name"
  value       = google_compute_subnetwork.app.name
}

# PSA 범위 이름 (gcp/db 입력)
output "psa_range_name" {
  description = "PSA global address range name"
  value       = google_compute_global_address.psa.name
}

# 관리 VM 이름 (IAP 접속 대상)
output "mgmt_vm_name" {
  description = "Private management VM name (IAP access only)"
  value       = var.enable_mgmt_vm ? google_compute_instance.mgmt[0].name : null
}
