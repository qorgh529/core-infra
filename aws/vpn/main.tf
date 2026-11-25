module "naming" {
  source = "../../modules/naming"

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

locals {
  connection_count = var.vpn_tunnel_count / 2
}

# Look up same-cloud resources by unique ID (no terraform_remote_state, no ambiguous tag queries)
data "aws_vpc" "this" {
  id = var.vpc_id
}

data "aws_vpn_gateway" "this" {
  id = var.vpn_gateway_id
}

data "aws_route_table" "private" {
  route_table_id = var.private_route_table_id
}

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

resource "aws_vpn_gateway_route_propagation" "private" {
  vpn_gateway_id = data.aws_vpn_gateway.this.id
  route_table_id = data.aws_route_table.private.id
}

# ---------- CloudWatch Alarm (Site-to-Site VPN TunnelState) ----------
locals {
  vpn_alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
}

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
