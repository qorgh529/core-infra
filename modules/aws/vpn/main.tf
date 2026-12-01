# [main.tf] 이 디렉터리의 핵심 리소스 정의

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
module "naming" {
  source = "../../naming"

  project       = var.project
  cloud         = "aws"
  env           = var.env
  dr_role       = "primary"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

# 터널 수에 따른 CGW/VPN 개수 계산 등 VPN 로컬 값
locals {
  connection_count = var.vpn_tunnel_count / 2
}

# Look up same-cloud resources by unique ID (no terraform_remote_state, no ambiguous tag queries)
# 모듈 입력 vpc_id로 기존 VPC를 조회 (CIDR 등 속성 참조용, 생성하지 않음)
data "aws_vpc" "this" {
  id = var.vpc_id
}

# module.vpc가 만든 VGW를 ID로 조회
data "aws_vpn_gateway" "this" {
  id = var.vpn_gateway_id
}

# VGW 경로 전파 대상 프라이빗 라우트 테이블 조회
data "aws_route_table" "private" {
  route_table_id = var.private_route_table_id
}

# GCP HA VPN 인터페이스 IP를 고객 게이트웨이(CGW)로 등록
resource "aws_customer_gateway" "gcp" {
  count = local.connection_count

  bgp_asn    = var.gcp_asn
  ip_address = var.gcp_havpn_interface_ips[count.index]
  type       = "ipsec.1"

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = "${module.naming.names.cgw_gcp_base}-if${count.index}"
  })
}

# AWS PSK constraint: 8~64 chars, alphanumeric/dot/underscore, cannot start with 0.
# [미검증] Secrets Manager storage mode for AWS S2S VPN PSK in pinned provider version (governance 3.6).
resource "random_password" "psk" {
  count = var.vpn_tunnel_count

  length  = 32
  special = false
  numeric = false
}

# GCP와의 Site-to-Site VPN 연결 (BGP 동적 라우팅, 터널 inside CIDR 지정)
resource "aws_vpn_connection" "gcp" {
  count = local.connection_count

  vpn_gateway_id      = data.aws_vpn_gateway.this.id
  customer_gateway_id = aws_customer_gateway.gcp[count.index].id
  type                = "ipsec.1"
  static_routes_only  = false

  tunnel1_inside_cidr   = var.tunnel_inside_cidrs[count.index * 2]
  tunnel2_inside_cidr   = var.tunnel_inside_cidrs[count.index * 2 + 1]
  tunnel1_preshared_key = random_password.psk[count.index * 2].result
  tunnel2_preshared_key = random_password.psk[count.index * 2 + 1].result
  tunnel1_ike_versions  = ["ikev2"]
  tunnel2_ike_versions  = ["ikev2"]

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = local.connection_count == 1 ? module.naming.names.vpn_gcp : "${module.naming.names.vpn_gcp}-${count.index}"
  })
}

# BGP로 학습한 GCP 경로를 프라이빗 라우트 테이블에 자동 전파
resource "aws_vpn_gateway_route_propagation" "private" {
  vpn_gateway_id = data.aws_vpn_gateway.this.id
  route_table_id = data.aws_route_table.private.id
}

# ---------- CloudWatch Alarm (Site-to-Site VPN TunnelState) ----------
# 터널 수에 따른 CGW/VPN 개수 계산 등 VPN 로컬 값
locals {
  vpn_alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
}

# 연결별 UP 터널이 0개면 알람 (TunnelState < 1)
resource "aws_cloudwatch_metric_alarm" "vpn_tunnel_state" {
  count = local.connection_count

  alarm_name          = local.connection_count == 1 ? module.naming.names.cw_vpn_tunnel_base : "${module.naming.names.cw_vpn_tunnel_base}-${count.index}"
  alarm_description   = "AWS Site-to-Site VPN connection has no active UP tunnels (TunnelState < 1)"
  namespace           = "AWS/VPN"
  metric_name         = "TunnelState"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 3
  threshold           = 1
  comparison_operator = "LessThanThreshold"
  treat_missing_data  = "breaching"

  dimensions = {
    VpnId = aws_vpn_connection.gcp[count.index].id
  }

  alarm_actions = local.vpn_alarm_actions
  ok_actions    = local.vpn_alarm_actions

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = local.connection_count == 1 ? module.naming.names.cw_vpn_tunnel_base : "${module.naming.names.cw_vpn_tunnel_base}-${count.index}"
  })
}
