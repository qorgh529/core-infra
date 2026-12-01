# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# VPC ID
output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.this.id
}

# 퍼블릭 서브넷 ID 목록
output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

# 프라이빗 앱 서브넷 ID 목록
output "private_app_subnet_ids" {
  description = "Private EKS/app subnet IDs"
  value       = aws_subnet.private_app[*].id
}

# 프라이빗 DB 서브넷 ID 목록
output "private_db_subnet_ids" {
  description = "Private DB subnet IDs"
  value       = aws_subnet.private_db[*].id
}

# 프라이빗 라우트 테이블 ID (aws/vpn 입력)
output "private_route_table_id" {
  description = "Private route table ID"
  value       = aws_route_table.private.id
}

# VGW ID (aws/vpn 입력)
output "vpn_gateway_id" {
  description = "Virtual Private Gateway ID"
  value       = aws_vpn_gateway.this.id
}

# 관리 EC2 ID (SSM 접속 대상)
output "mgmt_ec2_instance_id" {
  description = "Private management EC2 instance ID (SSM Session Manager)"
  value       = var.enable_mgmt_ec2 ? aws_instance.mgmt[0].id : null
}

# DNS Firewall 규칙 그룹 ID (리허설 시 수동 연결)
output "dns_firewall_rule_group_id" {
  description = "Route 53 Resolver DNS Firewall rule group ID (associated manually during DR rehearsal)"
  value       = aws_route53_resolver_firewall_rule_group.rds_block.id
}
