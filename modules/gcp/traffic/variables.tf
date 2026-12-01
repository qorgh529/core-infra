# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# GCP 프로젝트 ID (tfvars/TF_VAR로 주입, 커밋 금지)
variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

# GCP 리전
variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

# GCP 존 (관리 VM·NEG 위치)
variable "gcp_zone" {
  description = "GCP zone where GKE NEG resides"
  type        = string
  default     = "asia-northeast3-a"
}

# 공지 버킷명이 전역 충돌할 때 붙일 접미사 (선택)
variable "notice_bucket_suffix" {
  description = "Optional suffix if the default notice GCS bucket name collides globally"
  type        = string
  default     = ""
}

# Certificate Manager 인증서 + HTTPS 포워딩 규칙 생성 여부
variable "enable_https_cert" {
  description = "Whether to provision Certificate Manager DNS authorization, certificate, map, and HTTPS forwarding rule"
  type        = bool
  default     = false
}

# 퍼블릭 루트 도메인 (tfvars로 주입, 하드코딩 금지)
variable "domain_name" {
  description = "Public root domain name for Certificate Manager (e.g., vetcore.example.com)"
  type        = string
  default     = ""
}

# GKE가 만든 기존 NEG 이름 (조회만, Terraform이 생성하지 않음)
variable "gke_neg_name" {
  description = "Existing GKE-managed Network Endpoint Group name (looked up via data source only; never created by Terraform)"
  type        = string
  default     = ""
}

# Cloud Monitoring 알림 수신 이메일 (tfvars로 주입, 하드코딩 금지)
variable "alert_email_addresses" {
  description = "Email addresses for Cloud Monitoring notification channels (provided via tfvars, never hardcoded)"
  type        = list(string)
  default     = []
}

# DR 공지 페이지 업타임 체크·알림 생성 여부
variable "enable_uptime_check" {
  description = "Whether to create the DR notice page Uptime Check and alert policy"
  type        = bool
  default     = false
}

# DR 업타임 체크 대상 호스트명
variable "uptime_check_host" {
  description = "Hostname for DR notice page Uptime Check (e.g., dr.vetcore.example.com)"
  type        = string
  default     = ""
}

# DR 업타임 체크 HTTP 경로
variable "uptime_check_path" {
  description = "HTTP path probed by the DR Uptime Check"
  type        = string
  default     = "/"
}

# 2-Phase 토글: false=클러스터 생성 전 기반 리소스만, true=클러스터 연동 리소스까지
variable "enable_cluster_resources" {
  description = "2-Phase toggle: false (Phase 1, GKE not yet created) skips GKE NEG lookup/backend service; true (Phase 2) attaches the GKE NEG"
  type        = bool
  default     = false
}
