# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# AWS 리전
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

# 기존 VPC ID (module.vpc에서 배선)
variable "vpc_id" {
  description = "Existing AWS VPC ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

# 기존 VGW ID (module.vpc에서 배선)
variable "vpn_gateway_id" {
  description = "Existing AWS Virtual Private Gateway ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

# VGW 경로 전파 대상 프라이빗 라우트 테이블 ID (module.vpc에서 배선)
variable "private_route_table_id" {
  description = "Existing AWS private route table ID for VGW route propagation (wired from module.vpc in envs/aws-prod)"
  type        = string
}

# VPN 터널 수: 2(기본) 또는 4(99.99% SLA)
variable "vpn_tunnel_count" {
  description = "Total VPN tunnels: 2 (default, 1 CGW + 1 VPN) or 4 (99.99% SLA, 2 CGW + 2 VPN)"
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 4], var.vpn_tunnel_count)
    error_message = "vpn_tunnel_count must be 2 or 4."
  }
}

# GCP Cloud Router BGP ASN — AWS ASN과 달라야 함
variable "gcp_asn" {
  description = "GCP Cloud Router BGP ASN (must differ from AWS VGW ASN)"
  type        = number
}

# GCP HA VPN 인터페이스 공인 IP (2터널=1개, 4터널=2개)
variable "gcp_havpn_interface_ips" {
  description = "GCP HA VPN Gateway public interface IPs (1 IP for 2 tunnels, 2 IPs for 4 tunnels; passed via tfvars)"
  type        = list(string)

  validation {
    condition     = length(var.gcp_havpn_interface_ips) >= 1 && length(var.gcp_havpn_interface_ips) <= 2
    error_message = "gcp_havpn_interface_ips must contain 1 IP (2 tunnels) or 2 IPs (4 tunnels)."
  }
}

# 터널별 BGP inside /30 CIDR (AWS .1 / GCP .2)
variable "tunnel_inside_cidrs" {
  description = "BGP inside /30 CIDRs for each tunnel (2 entries for 2 tunnels, 4 entries for 4 tunnels)"
  type        = list(string)

  validation {
    condition     = length(var.tunnel_inside_cidrs) == 2 || length(var.tunnel_inside_cidrs) == 4
    error_message = "tunnel_inside_cidrs must contain 2 or 4 /30 CIDR blocks."
  }
}

# 알람 대상 SNS 토픽 ARN (module.traffic에서 배선, 선택)
variable "sns_topic_arn" {
  description = "Optional SNS topic ARN for VPN TunnelState CloudWatch alarms (wired from module.traffic in envs/aws-prod)"
  type        = string
  default     = ""
}
