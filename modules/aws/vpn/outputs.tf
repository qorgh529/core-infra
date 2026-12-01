# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# VPN 연결 ID 목록
output "vpn_connection_ids" {
  description = "AWS Site-to-Site VPN connection IDs"
  value       = aws_vpn_connection.gcp[*].id
}

# AWS 터널 외부 IP 목록 (gcp/vpn 2단계 입력)
output "tunnel_addresses" {
  description = "Ordered list of AWS VPN tunnel outside IP addresses for GCP stage 2"
  value = flatten([
    for conn in aws_vpn_connection.gcp : [conn.tunnel1_address, conn.tunnel2_address]
  ])
}

# 터널 PSK 목록 (민감값, gcp/vpn 2단계 TF_VAR 입력)
output "tunnel_psks" {
  description = "Ordered list of VPN tunnel pre-shared keys for GCP stage 2 (pass via TF_VAR, never commit)"
  value       = random_password.psk[*].result
  sensitive   = true
}
