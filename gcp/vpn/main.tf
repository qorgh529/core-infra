module "naming" {
  source = "../../modules/naming"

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

data "google_compute_network" "this" {
  name = var.vpc_name
}

# ---------- Stage 1: HA VPN Gateway & Cloud Router ----------
resource "google_compute_ha_vpn_gateway" "this" {
  name        = module.naming.names.gcp_havpn
  description = "Owner: ${var.owner}. HA VPN gateway to AWS Primary."
  network     = data.google_compute_network.this.id
  region      = var.gcp_region
  labels      = module.naming.tier_tags["cmn"]
}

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

resource "google_compute_router_interface" "aws" {
  count = var.enable_tunnels ? var.vpn_tunnel_count : 0

  name       = "${module.naming.prefix}-if-aws-t${count.index}"
  router     = google_compute_router.vpn.name
  region     = var.gcp_region
  ip_range   = "${cidrhost(var.tunnel_inside_cidrs[count.index], 2)}/30"
  vpn_tunnel = google_compute_vpn_tunnel.aws[count.index].name
}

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
