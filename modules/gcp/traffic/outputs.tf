# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# DR 외부 LB 고정 IP (aws/traffic secondary_lb_ip로 전달)
output "external_lb_ip" {
  description = "Static external IP for GCP DR Load Balancer (pass to modules/aws/traffic secondary_lb_ip)"
  value       = google_compute_global_address.lb.address
}

# DR 공지 페이지 버킷 이름 (notice/ 파일 업로드 대상)
output "notice_bucket_name" {
  description = "GCS bucket name serving DR notice page"
  value       = google_storage_bucket.notice.name
}

# 외부 LB URL Map 이름 (DR 전환 시 수동 변경 대상)
output "url_map_name" {
  description = "External LB URL map name"
  value       = google_compute_url_map.this.name
}

# aws/traffic에 만들 Certificate Manager 검증 CNAME
output "cert_dns_auth_record" {
  description = "DNS CNAME record to create in modules/aws/traffic for Certificate Manager validation"
  value       = var.enable_https_cert && var.domain_name != "" ? google_certificate_manager_dns_authorization.this[0].dns_resource_record[0] : null
}

# 알림 채널 ID 목록 (gcp db·vpn 모듈 입력)
output "notification_channel_ids" {
  description = "Cloud Monitoring notification channel IDs (pass to modules/gcp/db and modules/gcp/vpn)"
  value       = [for ch in google_monitoring_notification_channel.email : ch.id]
}

# DR 업타임 체크 ID (미생성 시 null)
output "dr_uptime_check_id" {
  description = "DR notice page Uptime Check ID (null when enable_uptime_check = false)"
  value       = var.enable_uptime_check && var.uptime_check_host != "" ? google_monitoring_uptime_check_config.dr_notice[0].uptime_check_id : null
}
