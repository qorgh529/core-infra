output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "private_app_subnet_ids" {
  description = "Private EKS/app subnet IDs"
  value       = aws_subnet.private_app[*].id
}

output "private_db_subnet_ids" {
  description = "Private DB subnet IDs"
  value       = aws_subnet.private_db[*].id
}

output "private_route_table_id" {
  description = "Private route table ID"
  value       = aws_route_table.private.id
}

output "vpn_gateway_id" {
  description = "Virtual Private Gateway ID"
  value       = aws_vpn_gateway.this.id
}

output "mgmt_ec2_instance_id" {
  description = "Private management EC2 instance ID (SSM Session Manager)"
  value       = var.enable_mgmt_ec2 ? aws_instance.mgmt[0].id : null
}

output "dns_firewall_rule_group_id" {
  description = "Route 53 Resolver DNS Firewall rule group ID (associated manually during DR rehearsal)"
  value       = aws_route53_resolver_firewall_rule_group.rds_block.id
}
