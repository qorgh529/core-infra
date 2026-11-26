output "havpn_if0_ip" {
  description = "GCP HA VPN Gateway interface 0 public IP (pass to modules/aws/vpn)"
  value       = google_compute_ha_vpn_gateway.this.vpn_interfaces[0].ip_address
}

output "havpn_if1_ip" {
  description = "GCP HA VPN Gateway interface 1 public IP (pass to modules/aws/vpn when vpn_tunnel_count = 4)"
  value       = google_compute_ha_vpn_gateway.this.vpn_interfaces[1].ip_address
}

output "vpn_router_name" {
  description = "Cloud Router name for VPN BGP sessions"
  value       = google_compute_router.vpn.name
}
