variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "vpc_id" {
  description = "Existing AWS VPC ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

variable "vpn_gateway_id" {
  description = "Existing AWS Virtual Private Gateway ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

variable "private_route_table_id" {
  description = "Existing AWS private route table ID for VGW route propagation (wired from module.vpc in envs/aws-prod)"
  type        = string
}

variable "vpn_tunnel_count" {
  description = "Total VPN tunnels: 2 (default, 1 CGW + 1 VPN) or 4 (99.99% SLA, 2 CGW + 2 VPN)"
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 4], var.vpn_tunnel_count)
    error_message = "vpn_tunnel_count must be 2 or 4."
  }
}

variable "gcp_asn" {
  description = "GCP Cloud Router BGP ASN (must differ from AWS VGW ASN)"
  type        = number
}

variable "gcp_havpn_interface_ips" {
  description = "GCP HA VPN Gateway public interface IPs (1 IP for 2 tunnels, 2 IPs for 4 tunnels; passed via tfvars)"
  type        = list(string)

  validation {
    condition     = length(var.gcp_havpn_interface_ips) >= 1 && length(var.gcp_havpn_interface_ips) <= 2
    error_message = "gcp_havpn_interface_ips must contain 1 IP (2 tunnels) or 2 IPs (4 tunnels)."
  }
}

variable "tunnel_inside_cidrs" {
  description = "BGP inside /30 CIDRs for each tunnel (2 entries for 2 tunnels, 4 entries for 4 tunnels)"
  type        = list(string)

  validation {
    condition     = length(var.tunnel_inside_cidrs) == 2 || length(var.tunnel_inside_cidrs) == 4
    error_message = "tunnel_inside_cidrs must contain 2 or 4 /30 CIDR blocks."
  }
}

variable "sns_topic_arn" {
  description = "Optional SNS topic ARN for VPN TunnelState CloudWatch alarms (wired from module.traffic in envs/aws-prod)"
  type        = string
  default     = ""
}
