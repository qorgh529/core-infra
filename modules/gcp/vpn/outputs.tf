# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# HA VPN 인터페이스0 공인 IP (aws/vpn 입력)
output "havpn_if0_ip" {
  description = "GCP HA VPN Gateway interface 0 public IP (pass to modules/aws/vpn)"
  value       = google_compute_ha_vpn_gateway.this.vpn_interfaces[0].ip_address
}

# HA VPN 인터페이스1 공인 IP (4터널 시 aws/vpn 입력)
output "havpn_if1_ip" {
  description = "GCP HA VPN Gateway interface 1 public IP (pass to modules/aws/vpn when vpn_tunnel_count = 4)"
  value       = google_compute_ha_vpn_gateway.this.vpn_interfaces[1].ip_address
}

# VPN BGP Cloud Router 이름
output "vpn_router_name" {
  description = "Cloud Router name for VPN BGP sessions"
  value       = google_compute_router.vpn.name
}
