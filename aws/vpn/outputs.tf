output "vpn_connection_ids" {
  description = "AWS Site-to-Site VPN connection IDs"
  value       = aws_vpn_connection.gcp[*].id
}

output "tunnel_addresses" {
  description = "Ordered list of AWS VPN tunnel outside IP addresses for GCP stage 2"
  value = flatten([
    for conn in aws_vpn_connection.gcp : [conn.tunnel1_address, conn.tunnel2_address]
  ])
}

output "tunnel_psks" {
  description = "Ordered list of VPN tunnel pre-shared keys for GCP stage 2 (pass via TF_VAR, never commit)"
  value       = random_password.psk[*].result
  sensitive   = true
}
