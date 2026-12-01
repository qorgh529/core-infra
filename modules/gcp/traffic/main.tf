# [main.tf] 이 디렉터리의 핵심 리소스 정의

# DR 외부 LB 고정 IP (AWS Route 53 SECONDARY 레코드가 가리킴)
resource "google_compute_global_address" "lb" {
  name        = module.naming.names.gcp_lb_ip
  description = "Owner: ${var.owner}. External LB static IP for DR notice/failover."
}

# Exposed only through External LB Backend Bucket with Cloud CDN (governance 2.2)
# DR 점검/공지 정적 페이지 버킷 (외부 LB 백엔드 버킷으로만 노출)
resource "google_storage_bucket" "notice" {
  name                        = local.notice_bucket_name
  location                    = var.gcp_region
  uniform_bucket_level_access = true
  labels                      = module.naming.tier_tags["web"]

  website {
    main_page_suffix = "index.html"
    not_found_page   = "index.html"
  }
}

# 공지 버킷 백엔드 (Cloud CDN 활성)
resource "google_compute_backend_bucket" "notice" {
  name        = module.naming.names.gcp_notice_backend
  description = "Owner: ${var.owner}. DR maintenance/notice static page backend (Cloud CDN enabled)."
  bucket_name = google_storage_bucket.notice.name
  enable_cdn  = true
}

# ---------- GKE NEG Data Lookup & App Backend Service (controller-owned NEG is read-only) ----------
# (Phase 2) GKE 컨트롤러가 만든 NEG 조회 — Terraform이 생성하지 않음
data "google_compute_network_endpoint_group" "web" {
  count = local.attach_gke_neg ? 1 : 0

  name = var.gke_neg_name
  zone = var.gcp_zone
}

# GKE WEB NEG용 HTTP 헬스체크
resource "google_compute_health_check" "app" {
  count = local.attach_gke_neg ? 1 : 0

  name        = module.naming.names.gcp_lb_hc_app
  description = "Owner: ${var.owner}. HTTP health check for GKE WEB NEG."

  http_health_check {
    port         = 80
    request_path = "/healthz"
  }
}

# GKE 앱 백엔드 서비스 (DR 승격 시 URL Map을 수동 전환)
resource "google_compute_backend_service" "app" {
  count = local.attach_gke_neg ? 1 : 0

  name                  = module.naming.names.gcp_lb_bs_app
  description           = "Owner: ${var.owner}. GKE DR application backend service (switched manually on DR promotion)."
  protocol              = "HTTP"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  health_checks         = [google_compute_health_check.app[0].id]

  backend {
    group                 = data.google_compute_network_endpoint_group.web[0].id
    balancing_mode        = "RATE"
    max_rate_per_endpoint = 100
  }
}

# URL Map defaults to notice bucket; ignore_changes on default_service allows manual DR cutover without drift conflict
# URL Map: 기본은 공지 버킷, default_service 변경은 ignore_changes로 수동 전환 허용
resource "google_compute_url_map" "this" {
  name            = module.naming.names.gcp_lb_url_map
  description     = "Owner: ${var.owner}. Defaults to notice bucket; switched to GKE backend only after DR promotion approval."
  default_service = google_compute_backend_bucket.notice.id

  lifecycle {
    ignore_changes = [default_service]
  }
}

# ---------- Certificate Manager (Optional HTTPS) ----------
# (enable_https_cert) Certificate Manager DNS 인증 — CNAME은 AWS Route 53에 생성
resource "google_certificate_manager_dns_authorization" "this" {
  count = var.enable_https_cert && var.domain_name != "" ? 1 : 0

  name        = module.naming.names.gcp_cert_dnsauth
  description = "Owner: ${var.owner}. DNS authorization for GCP DR external LB."
  domain      = var.domain_name
  labels      = module.naming.tier_tags["web"]
}

# (enable_https_cert) DR 도메인용 관리형 TLS 인증서
resource "google_certificate_manager_certificate" "this" {
  count = var.enable_https_cert && var.domain_name != "" ? 1 : 0

  name        = module.naming.names.gcp_cert
  description = "Owner: ${var.owner}. Managed TLS certificate for DR domain."
  labels      = module.naming.tier_tags["web"]

  managed {
    domains            = [var.domain_name, "dr.${var.domain_name}"]
    dns_authorizations = [google_certificate_manager_dns_authorization.this[0].id]
  }
}

# HTTPS 프록시가 참조할 인증서 맵
resource "google_certificate_manager_certificate_map" "this" {
  count = var.enable_https_cert && var.domain_name != "" ? 1 : 0

  name        = module.naming.names.gcp_cert_map
  description = "Owner: ${var.owner}. Certificate map for External LB HTTPS proxy."
  labels      = module.naming.tier_tags["web"]
}

# 루트 도메인용 인증서 맵 엔트리
resource "google_certificate_manager_certificate_map_entry" "primary" {
  count = var.enable_https_cert && var.domain_name != "" ? 1 : 0

  name         = "${module.naming.names.gcp_cert_map}-primary"
  map          = google_certificate_manager_certificate_map.this[0].name
  certificates = [google_certificate_manager_certificate.this[0].id]
  hostname     = var.domain_name
  labels       = module.naming.tier_tags["web"]
}

# DR 서브도메인용 인증서 맵 엔트리
resource "google_certificate_manager_certificate_map_entry" "dr" {
  count = var.enable_https_cert && var.domain_name != "" ? 1 : 0

  name         = "${module.naming.names.gcp_cert_map}-dr"
  map          = google_certificate_manager_certificate_map.this[0].name
  certificates = [google_certificate_manager_certificate.this[0].id]
  hostname     = "dr.${var.domain_name}"
  labels       = module.naming.tier_tags["web"]
}

# ---------- External LB Proxies & Global Forwarding Rules ----------
# 외부 LB HTTP 프록시
resource "google_compute_target_http_proxy" "this" {
  name        = module.naming.names.gcp_lb_http_proxy
  description = "Owner: ${var.owner}. External LB HTTP proxy."
  url_map     = google_compute_url_map.this.id
}

# 80 포트 글로벌 포워딩 규칙 (고정 IP 사용)
resource "google_compute_global_forwarding_rule" "http" {
  name                  = module.naming.names.gcp_lb_fr80
  description           = "Owner: ${var.owner}. Global HTTP forwarding rule (port 80)."
  ip_address            = google_compute_global_address.lb.address
  ip_protocol           = "TCP"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  port_range            = "80"
  target                = google_compute_target_http_proxy.this.id
  labels                = module.naming.tier_tags["web"]
}

# (enable_https_cert) 외부 LB HTTPS 프록시
resource "google_compute_target_https_proxy" "this" {
  count = var.enable_https_cert && var.domain_name != "" ? 1 : 0

  name            = module.naming.names.gcp_lb_https_proxy
  description     = "Owner: ${var.owner}. External LB HTTPS proxy using Certificate Manager."
  url_map         = google_compute_url_map.this.id
  certificate_map = "//certificatemanager.googleapis.com/${google_certificate_manager_certificate_map.this[0].id}"
}

# (enable_https_cert) 443 포트 글로벌 포워딩 규칙
resource "google_compute_global_forwarding_rule" "https" {
  count = var.enable_https_cert && var.domain_name != "" ? 1 : 0

  name                  = module.naming.names.gcp_lb_fr443
  description           = "Owner: ${var.owner}. Global HTTPS forwarding rule (port 443)."
  ip_address            = google_compute_global_address.lb.address
  ip_protocol           = "TCP"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  port_range            = "443"
  target                = google_compute_target_https_proxy.this[0].id
  labels                = module.naming.tier_tags["web"]
}

# ---------- Cloud Monitoring: Notification Channels & DR Notice Uptime Check ----------
# 알림 이메일 채널 (db·vpn 모듈 알림에도 재사용)
resource "google_monitoring_notification_channel" "email" {
  for_each = toset(var.alert_email_addresses)

  display_name = "${module.naming.prefix}-sec-cmn-notify-${replace(each.value, "/[^a-zA-Z0-9-]/", "-")}"
  type         = "email"

  labels = {
    email_address = each.value
  }
}

# (선택) DR 공지 페이지 업타임 체크
resource "google_monitoring_uptime_check_config" "dr_notice" {
  count = var.enable_uptime_check && var.uptime_check_host != "" ? 1 : 0

  display_name = module.naming.names.gcp_uptime_dr
  timeout      = "10s"
  period       = "60s"

  http_check {
    path         = var.uptime_check_path
    port         = 443
    use_ssl      = true
    validate_ssl = true
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.gcp_project_id
      host       = var.uptime_check_host
    }
  }
}

# (선택) 업타임 체크 실패 알림 정책
resource "google_monitoring_alert_policy" "dr_notice_uptime" {
  count = var.enable_uptime_check && var.uptime_check_host != "" ? 1 : 0

  display_name          = module.naming.names.gcp_alert_uptime_dr
  combiner              = "OR"
  notification_channels = [for ch in google_monitoring_notification_channel.email : ch.id]
  user_labels           = module.naming.tier_tags["web"]

  conditions {
    display_name = "DR notice page uptime check failed"

    condition_threshold {
      filter          = "metric.type=\"monitoring.googleapis.com/uptime_check/check_passed\" AND resource.type=\"uptime_url\" AND metric.labels.check_id=\"${google_monitoring_uptime_check_config.dr_notice[0].uptime_check_id}\""
      comparison      = "COMPARISON_GT"
      threshold_value = 1
      duration        = "120s"

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_NEXT_OLDER"
        cross_series_reducer = "REDUCE_COUNT_FALSE"
        group_by_fields      = ["resource.label.host"]
      }
    }
  }
}
