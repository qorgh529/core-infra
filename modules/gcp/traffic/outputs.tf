output "external_lb_ip" {
  description = "Static external IP for GCP DR Load Balancer (pass to modules/aws/traffic secondary_lb_ip)"
  value       = google_compute_global_address.lb.address
}

output "notice_bucket_name" {
  description = "GCS bucket name serving DR notice page"
  value       = google_storage_bucket.notice.name
}

output "url_map_name" {
  description = "External LB URL map name"
  value       = google_compute_url_map.this.name
}

output "cert_dns_auth_record" {
  description = "DNS CNAME record to create in modules/aws/traffic for Certificate Manager validation"
  value       = var.enable_https_cert && var.domain_name != "" ? google_certificate_manager_dns_authorization.this[0].dns_resource_record[0] : null
}

output "notification_channel_ids" {
  description = "Cloud Monitoring notification channel IDs (pass to modules/gcp/db and modules/gcp/vpn)"
  value       = [for ch in google_monitoring_notification_channel.email : ch.id]
}

output "dr_uptime_check_id" {
  description = "DR notice page Uptime Check ID (null when enable_uptime_check = false)"
  value       = var.enable_uptime_check && var.uptime_check_host != "" ? google_monitoring_uptime_check_config.dr_notice[0].uptime_check_id : null
}
