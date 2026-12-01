# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# GKE 노드 SA 이메일 (노드 풀 생성 시 지정)
output "gke_node_sa_email" {
  description = "GKE node Service Account email"
  value       = google_service_account.gke_node.email
}

# ESO Workload Identity SA 이메일
output "eso_sa_email" {
  description = "ESO Workload Identity Service Account email"
  value       = google_service_account.eso.email
}

# 중앙 Grafana SA 이메일
output "grafana_sa_email" {
  description = "Central Grafana Workload Identity Service Account email (roles/monitoring.viewer)"
  value       = google_service_account.grafana.email
}
