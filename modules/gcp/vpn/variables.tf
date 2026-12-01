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

# 기존 GCP VPC 이름 (module.vpc에서 배선)
variable "vpc_name" {
  description = "Existing GCP VPC name (wired from module.vpc in envs/gcp-prod)"
  type        = string
}

# Private Services Access(Cloud SQL) 예약 CIDR
variable "psa_cidr" {
  description = "GCP PSA CIDR advertised over BGP to AWS"
  type        = string
}

# GCP Cloud Router BGP ASN — AWS ASN과 달라야 함
variable "gcp_asn" {
  description = "GCP Cloud Router BGP ASN (must differ from AWS ASN)"
  type        = number
}

# AWS VGW BGP ASN (GCP Cloud Router 피어 설정용)
variable "aws_asn" {
  description = "AWS Virtual Private Gateway BGP ASN"
  type        = number
}

# VPN 터널 수: 2(기본) 또는 4(99.99% SLA)
variable "vpn_tunnel_count" {
  description = "Total VPN tunnels: 2 (default) or 4 (99.99% SLA)"
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 4], var.vpn_tunnel_count)
    error_message = "vpn_tunnel_count must be 2 or 4."
  }
}

# VPN 2단계 토글: false=HA VPN GW·라우터만, true=AWS 터널 정보 받은 뒤 터널·BGP 생성
variable "enable_tunnels" {
  description = "Stage 1: false (create HA VPN GW & Router). Stage 2: true (after modules/aws/vpn creates tunnel IPs & PSKs)."
  type        = bool
  default     = false
}

# 터널별 BGP inside /30 CIDR (AWS .1 / GCP .2)
variable "tunnel_inside_cidrs" {
  description = "BGP inside /30 CIDRs matching modules/aws/vpn (AWS uses .1, GCP uses .2)"
  type        = list(string)
  default     = []
}

# AWS VPN 터널 외부 IP 목록 (2단계에서 tfvars로 전달)
variable "aws_tunnel_addresses" {
  description = "AWS VPN tunnel outside IP addresses (passed via tfvars in stage 2)"
  type        = list(string)
  default     = []
}

# AWS VPN 터널 PSK 목록 (민감값: TF_VAR로만 주입, 커밋 금지)
variable "aws_tunnel_psks" {
  description = "AWS VPN tunnel PSKs (pass via TF_VAR_aws_tunnel_psks, never commit)"
  type        = list(string)
  default     = []
  sensitive   = true
}

# 알림 채널 ID 목록 (module.traffic에서 배선)
variable "notification_channels" {
  description = "Cloud Monitoring notification channel IDs (wired from module.traffic in envs/gcp-prod)"
  type        = list(string)
  default     = []
}
