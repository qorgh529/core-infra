output "registry_repository_urls" {
  description = "ECR repository URLs keyed by component (was, web)"
  value       = module.registry.repository_urls
}

output "registry_ci_push_role_arn" {
  description = "IAM role ARN for CI image push"
  value       = module.registry.ci_push_role_arn
}

output "vpc_vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "vpc_private_app_subnet_ids" {
  description = "Private EKS/app subnet IDs"
  value       = module.vpc.private_app_subnet_ids
}

output "vpc_private_db_subnet_ids" {
  description = "Private DB subnet IDs"
  value       = module.vpc.private_db_subnet_ids
}

output "vpc_private_route_table_id" {
  description = "Private route table ID"
  value       = module.vpc.private_route_table_id
}

output "vpc_vpn_gateway_id" {
  description = "Virtual Private Gateway ID"
  value       = module.vpc.vpn_gateway_id
}

output "vpc_mgmt_ec2_instance_id" {
  description = "Private management EC2 instance ID (SSM Session Manager)"
  value       = module.vpc.mgmt_ec2_instance_id
}

output "vpc_dns_firewall_rule_group_id" {
  description = "Route 53 Resolver DNS Firewall rule group ID (associated manually during DR rehearsal)"
  value       = module.vpc.dns_firewall_rule_group_id
}

output "vpn_vpn_connection_ids" {
  description = "AWS Site-to-Site VPN connection IDs"
  value       = var.enable_vpn ? module.vpn[0].vpn_connection_ids : []
}

output "vpn_tunnel_addresses" {
  description = "Ordered list of AWS VPN tunnel outside IP addresses for GCP stage 2"
  value       = var.enable_vpn ? module.vpn[0].tunnel_addresses : []
}

output "vpn_tunnel_psks" {
  description = "Ordered list of VPN tunnel pre-shared keys for GCP stage 2 (pass via TF_VAR, never commit)"
  value       = var.enable_vpn ? module.vpn[0].tunnel_psks : []
  sensitive   = true
}

output "edge_route53_zone_id" {
  description = "Route 53 public hosted zone ID"
  value       = module.edge.route53_zone_id
}

output "edge_route53_name_servers" {
  description = "Route 53 name servers for registrar NS delegation"
  value       = module.edge.route53_name_servers
}

output "edge_origin_acm_certificate_arn" {
  description = "Validated regional ACM certificate ARN for origin.<domain>"
  value       = module.edge.origin_acm_certificate_arn
}

output "edge_alb_cf_security_group_id" {
  description = "ALB CloudFront/VPC-Origin security group ID"
  value       = module.edge.alb_cf_security_group_id
}

output "edge_alb_r53hc_security_group_id" {
  description = "ALB Route 53 health check security group ID"
  value       = module.edge.alb_r53hc_security_group_id
}

output "iam_eks_cluster_role_arn" {
  description = "IAM role ARN for manual EKS cluster creation"
  value       = module.iam.eks_cluster_role_arn
}

output "iam_eks_node_role_arn" {
  description = "IAM role ARN for EKS managed node group (system)"
  value       = module.iam.eks_node_role_arn
}

output "iam_karpenter_node_role_arn" {
  description = "IAM role ARN for Karpenter-provisioned EC2 nodes"
  value       = module.iam.karpenter_node_role_arn
}

output "iam_karpenter_node_instance_profile_name" {
  description = "IAM instance profile name for Karpenter EC2NodeClass"
  value       = module.iam.karpenter_node_instance_profile_name
}

output "iam_karpenter_interruption_queue_name" {
  description = "SQS queue name for Karpenter interruption handling"
  value       = module.iam.karpenter_interruption_queue_name
}

output "iam_karpenter_interruption_queue_arn" {
  description = "SQS queue ARN for Karpenter interruption handling"
  value       = module.iam.karpenter_interruption_queue_arn
}

output "pod_identity_pod_identity_role_arns" {
  description = "Map of EKS Pod Identity IAM role ARNs keyed by component (lbc, karpenter, eso, db_backup, monitoring, fluent_bit)"
  value       = try(module.pod_identity[0].pod_identity_role_arns, null)
}

output "pod_identity_pod_identity_association_ids" {
  description = "Map of EKS Pod Identity association IDs keyed by component"
  value       = try(module.pod_identity[0].pod_identity_association_ids, null)
}

output "pod_identity_karpenter_access_entry_arn" {
  description = "EKS Access Entry ARN for Karpenter EC2 nodes"
  value       = try(module.pod_identity[0].karpenter_access_entry_arn, null)
}

output "db_rds_identifier" {
  description = "RDS instance identifier"
  value       = module.db.rds_identifier
}

output "db_rds_endpoint" {
  description = "RDS endpoint (host:port)"
  value       = module.db.rds_endpoint
}

output "db_rds_address" {
  description = "RDS hostname"
  value       = module.db.rds_address
}

output "db_rds_port" {
  description = "RDS port"
  value       = module.db.rds_port
}

output "db_rds_security_group_id" {
  description = "RDS security group ID"
  value       = module.db.rds_security_group_id
}

output "db_rds_kms_key_arn" {
  description = "RDS KMS key ARN"
  value       = module.db.rds_kms_key_arn
}

output "db_db_app_secret_arn" {
  description = "Secrets Manager ARN for application DB credentials"
  value       = module.db.db_app_secret_arn
}

output "db_mail_secret_arn" {
  description = "Secrets Manager ARN for mail credentials"
  value       = module.db.mail_secret_arn
}

output "db_db_repl_secret_arn" {
  description = "Secrets Manager ARN for DMS replication credentials"
  value       = module.db.db_repl_secret_arn
}

output "db_monitoring_remote_write_secret_arn" {
  description = "Secrets Manager ARN for Prometheus Agent remote_write credentials"
  value       = module.db.monitoring_remote_write_secret_arn
}

output "cache_redis_primary_endpoint" {
  description = "ElastiCache Valkey(Redis 호환) primary endpoint address"
  value       = module.cache.redis_primary_endpoint
}

output "cache_redis_port" {
  description = "ElastiCache Valkey(Redis 호환) port"
  value       = module.cache.redis_port
}

output "cache_redis_security_group_id" {
  description = "ElastiCache Valkey(Redis 호환) security group ID"
  value       = module.cache.redis_security_group_id
}

output "cache_redis_secret_arn" {
  description = "Secrets Manager ARN for Redis entry"
  value       = module.cache.redis_secret_arn
}

output "traffic_cloudfront_acm_certificate_arn" {
  description = "Validated us-east-1 ACM certificate ARN for CloudFront"
  value       = module.traffic.cloudfront_acm_certificate_arn
}

output "traffic_cloudfront_distribution_domain_name" {
  description = "CloudFront distribution domain name (null when enable_cloudfront = false)"
  value       = module.traffic.cloudfront_distribution_domain_name
}

output "traffic_cloudfront_vpc_origin_id" {
  description = "CloudFront VPC Origin ID"
  value       = module.traffic.cloudfront_vpc_origin_id
}

output "traffic_primary_health_check_id" {
  description = "Route 53 primary health check ID"
  value       = module.traffic.primary_health_check_id
}

output "traffic_sns_alert_topic_arn" {
  description = "Regional SNS alert topic ARN (pass to modules/aws/db and modules/aws/vpn sns_topic_arn)"
  value       = module.traffic.sns_alert_topic_arn
}

output "traffic_sns_alert_topic_us_east_1_arn" {
  description = "us-east-1 SNS alert topic ARN for Route 53 health check alarms"
  value       = module.traffic.sns_alert_topic_us_east_1_arn
}

output "pod_identity_monitoring_role_arn" {
  description = "EKS Pod Identity IAM role ARN for Grafana CloudWatch ReadOnly"
  value       = try(module.pod_identity[0].monitoring_role_arn, null)
}

output "pod_identity_fluent_bit_role_arn" {
  description = "EKS Pod Identity IAM role ARN for Fluent Bit CloudWatch Logs write"
  value       = try(module.pod_identity[0].fluent_bit_role_arn, null)
}
