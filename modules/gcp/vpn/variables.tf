variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

variable "vpc_name" {
  description = "Existing GCP VPC name (wired from module.vpc in envs/gcp-prod)"
  type        = string
}

variable "psa_cidr" {
  description = "GCP PSA CIDR advertised over BGP to AWS"
  type        = string
}

variable "gcp_asn" {
  description = "GCP Cloud Router BGP ASN (must differ from AWS ASN)"
  type        = number
}

variable "aws_asn" {
  description = "AWS Virtual Private Gateway BGP ASN"
  type        = number
}

variable "vpn_tunnel_count" {
  description = "Total VPN tunnels: 2 (default) or 4 (99.99% SLA)"
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 4], var.vpn_tunnel_count)
    error_message = "vpn_tunnel_count must be 2 or 4."
  }
}

variable "enable_tunnels" {
  description = "Stage 1: false (create HA VPN GW & Router). Stage 2: true (after modules/aws/vpn creates tunnel IPs & PSKs)."
  type        = bool
  default     = false
}

variable "tunnel_inside_cidrs" {
  description = "BGP inside /30 CIDRs matching modules/aws/vpn (AWS uses .1, GCP uses .2)"
  type        = list(string)
  default     = []
}

variable "aws_tunnel_addresses" {
  description = "AWS VPN tunnel outside IP addresses (passed via tfvars in stage 2)"
  type        = list(string)
  default     = []
}

variable "aws_tunnel_psks" {
  description = "AWS VPN tunnel PSKs (pass via TF_VAR_aws_tunnel_psks, never commit)"
  type        = list(string)
  default     = []
  sensitive   = true
}

variable "notification_channels" {
  description = "Cloud Monitoring notification channel IDs (wired from module.traffic in envs/gcp-prod)"
  type        = list(string)
  default     = []
}
