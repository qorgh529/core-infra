output "vpc_name" {
  description = "GCP VPC network name"
  value       = google_compute_network.this.name
}

output "vpc_id" {
  description = "GCP VPC network ID"
  value       = google_compute_network.this.id
}

output "app_subnet_name" {
  description = "GKE/app subnetwork name"
  value       = google_compute_subnetwork.app.name
}

output "psa_range_name" {
  description = "PSA global address range name"
  value       = google_compute_global_address.psa.name
}

output "mgmt_vm_name" {
  description = "Private management VM name (IAP access only)"
  value       = var.enable_mgmt_vm ? google_compute_instance.mgmt[0].name : null
}
