# [main.tf] 이 디렉터리의 핵심 리소스 정의

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
module "naming" {
  source = "../../naming"

  project       = var.project
  cloud         = "gcp"
  env           = var.env
  dr_role       = "standby"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

# module.vpc가 만든 VPC를 이름으로 조회
data "google_compute_network" "this" {
  name = var.vpc_name
}

# ---------- Stage 1: HA VPN Gateway & Cloud Router ----------
# 1단계: HA VPN 게이트웨이 (인터페이스 IP를 AWS CGW로 전달)
resource "google_compute_ha_vpn_gateway" "this" {
  name        = module.naming.names.gcp_havpn
  description = "Owner: ${var.owner}. HA VPN gateway to AWS Primary."
  network     = data.google_compute_network.this.id
  region      = var.gcp_region
  labels      = module.naming.tier_tags["cmn"]
}

# 1단계: BGP 라우터 — GKE 서브넷과 PSA 대역을 AWS에 광고
resource "google_compute_router" "vpn" {
  name        = module.naming.names.gcp_vpn_router
  description = "Owner: ${var.owner}. BGP router advertising GKE subnet and Cloud SQL PSA range."
  network     = data.google_compute_network.this.id
  region      = var.gcp_region

  bgp {
    asn               = var.gcp_asn
    advertise_mode    = "CUSTOM"
    advertised_groups = ["ALL_SUBNETS"]

    advertised_ip_ranges {
      range       = var.psa_cidr
      description = "Cloud SQL PSA range"
    }
  }
}

# ---------- Stage 2: External Peer Gateway, Tunnels & BGP Peers ----------
# 2단계(enable_tunnels): AWS 터널 외부 IP를 피어 게이트웨이로 등록
resource "google_compute_external_vpn_gateway" "aws" {
  count = var.enable_tunnels ? 1 : 0

  name            = module.naming.names.gcp_peer_aws
  description     = "Owner: ${var.owner}. AWS Site-to-Site VPN peer gateway."
  redundancy_type = var.vpn_tunnel_count == 4 ? "FOUR_IPS_REDUNDANCY" : "TWO_IPS_REDUNDANCY"
  labels          = module.naming.tier_tags["cmn"]

  dynamic "interface" {
    for_each = range(var.vpn_tunnel_count)

    content {
      id         = interface.value
      ip_address = var.aws_tunnel_addresses[interface.value]
    }
  }
}

# [미검증] shared_secret_wo support in pinned google provider version (governance 3.6).
resource "google_compute_vpn_tunnel" "aws" {
  count = var.enable_tunnels ? var.vpn_tunnel_count : 0

  name                            = "${module.naming.names.gcp_vpn_tunnel_base}-t${count.index}"
  description                     = "Owner: ${var.owner}. IPsec IKEv2 tunnel ${count.index} to AWS."
  region                          = var.gcp_region
  vpn_gateway                     = google_compute_ha_vpn_gateway.this.id
  vpn_gateway_interface           = var.vpn_tunnel_count == 4 ? floor(count.index / 2) : 0
  peer_external_gateway           = google_compute_external_vpn_gateway.aws[0].id
  peer_external_gateway_interface = count.index
  shared_secret                   = var.aws_tunnel_psks[count.index]
  router                          = google_compute_router.vpn.id
  ike_version                     = 2
  labels                          = module.naming.tier_tags["cmn"]
}

# 2단계: 터널별 라우터 인터페이스 (inside /30의 .2 사용)
resource "google_compute_router_interface" "aws" {
  count = var.enable_tunnels ? var.vpn_tunnel_count : 0

  name       = "${module.naming.prefix}-if-aws-t${count.index}"
  router     = google_compute_router.vpn.name
  region     = var.gcp_region
  ip_range   = "${cidrhost(var.tunnel_inside_cidrs[count.index], 2)}/30"
  vpn_tunnel = google_compute_vpn_tunnel.aws[count.index].name
}

# 2단계: 터널별 BGP 피어 (AWS 측 .1)
resource "google_compute_router_peer" "aws" {
  count = var.enable_tunnels ? var.vpn_tunnel_count : 0

  name            = "${module.naming.prefix}-peer-aws-t${count.index}"
  router          = google_compute_router.vpn.name
  region          = var.gcp_region
  interface       = google_compute_router_interface.aws[count.index].name
  peer_ip_address = cidrhost(var.tunnel_inside_cidrs[count.index], 1)
  peer_asn        = var.aws_asn
}

# ---------- Cloud Monitoring: HA VPN Tunnel State Alert ----------
# HA VPN 터널 다운 알림
resource "google_monitoring_alert_policy" "vpn_tunnel_down" {
  count = var.enable_tunnels ? 1 : 0

  display_name          = module.naming.names.gcp_alert_vpn
  combiner              = "OR"
  notification_channels = var.notification_channels
  user_labels           = module.naming.tier_tags["cmn"]

  conditions {
    display_name = "GCP HA VPN tunnel dropped (tunnel_established < 1)"

    condition_threshold {
      filter          = "metric.type=\"vpn.googleapis.com/network/tunnel_established\" AND resource.type=\"vpn_gateway\""
      comparison      = "COMPARISON_LT"
      threshold_value = 1
      duration        = "180s"

      aggregations {
        alignment_period   = "60s"
        per_series_aligner = "ALIGN_MIN"
      }
    }
  }
}
