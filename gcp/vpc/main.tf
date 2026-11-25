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

resource "google_compute_network" "this" {
  name                    = module.naming.names.vpc
  description             = "Owner: ${var.owner}. VetCore GCP DR custom VPC."
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
}

resource "google_compute_subnetwork" "app" {
  name                     = module.naming.names.gcp_app_subnet
  description              = "Owner: ${var.owner}. GKE/app subnet with secondary pod/service ranges."
  network                  = google_compute_network.this.id
  region                   = var.gcp_region
  ip_cidr_range            = var.app_subnet_cidr
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = var.gke_pods_cidr
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = var.gke_services_cidr
  }
}

# Cloud SQL Private Services Access (PSA)
resource "google_compute_global_address" "psa" {
  name          = module.naming.names.gcp_psa
  description   = "Owner: ${var.owner}. PSA reserved range for Cloud SQL."
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  address       = split("/", var.psa_cidr)[0]
  prefix_length = tonumber(split("/", var.psa_cidr)[1])
  network       = google_compute_network.this.id
}

# Default deletion policy kept per governance 3.1 (avoid ABANDON leaving orphaned peerings)
resource "google_service_networking_connection" "psa" {
  network                 = google_compute_network.this.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.psa.name]
}

# Export/import custom routes so Google-managed Cloud SQL VPC learns AWS VPN routes for DMS
resource "google_compute_network_peering_routes_config" "psa" {
  network              = google_compute_network.this.name
  peering              = google_service_networking_connection.psa.peering
  import_custom_routes = true
  export_custom_routes = true
}

# Cloud NAT (dedicated router separate from VPN BGP router, validated in dr-vpn-poc)
resource "google_compute_router" "nat" {
  name        = module.naming.names.gcp_nat_router
  description = "Owner: ${var.owner}. Cloud NAT router."
  network     = google_compute_network.this.id
  region      = var.gcp_region
}

resource "google_compute_router_nat" "this" {
  name                               = module.naming.names.gcp_nat
  router                             = google_compute_router.nat.name
  region                             = var.gcp_region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
}

# Sole SSH exception: IAP TCP forwarding range only (governance 2.2)
resource "google_compute_firewall" "iap_ssh" {
  name          = module.naming.names.gcp_fw_iap_ssh
  description   = "Owner: ${var.owner}. Allow SSH strictly from Google IAP TCP forwarding range."
  network       = google_compute_network.this.id
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["iap-ssh"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# Google Cloud Load Balancer Health Check prober ranges (35.191.0.0/16, 130.211.0.0/22)
resource "google_compute_firewall" "allow_hc" {
  name          = module.naming.names.gcp_fw_allow_hc
  description   = "Owner: ${var.owner}. Allow GCP External LB health checks to GKE NEG endpoints."
  network       = google_compute_network.this.id
  direction     = "INGRESS"
  source_ranges = ["35.191.0.0/16", "130.211.0.0/22"]

  allow {
    protocol = "tcp"
    ports    = ["80", "8080"]
  }
}

# Private Management VM (IAP-only, kept TERMINATED when not in use)
resource "google_compute_instance" "mgmt" {
  count = var.enable_mgmt_vm ? 1 : 0

  name           = module.naming.names.gcp_vm_mgmt
  zone           = var.gcp_zone
  machine_type   = var.mgmt_vm_machine_type
  desired_status = var.mgmt_vm_desired_status
  tags           = ["iap-ssh"]
  labels         = module.naming.tier_tags["cmn"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.app.id
  }

  depends_on = [google_compute_router_nat.this]
}
