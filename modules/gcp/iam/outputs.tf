output "gke_node_sa_email" {
  description = "GKE node Service Account email"
  value       = google_service_account.gke_node.email
}

output "eso_sa_email" {
  description = "ESO Workload Identity Service Account email"
  value       = google_service_account.eso.email
}

output "grafana_sa_email" {
  description = "Central Grafana Workload Identity Service Account email (roles/monitoring.viewer)"
  value       = google_service_account.grafana.email
}
