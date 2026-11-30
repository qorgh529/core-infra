module "naming" {
  source = "../../modules/naming"

  project       = var.project
  cloud         = "aws"
  env           = var.env
  dr_role       = "primary"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

module "registry" {
  source = "../../modules/aws/registry"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region            = var.aws_region
  image_retention_count = var.image_retention_count
  github_org            = var.github_org
  app_repo_name         = var.app_repo_name
}

module "vpc" {
  source = "../../modules/aws/vpc"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region                   = var.aws_region
  availability_zones           = var.availability_zones
  vpc_cidr                     = var.vpc_cidr
  public_subnet_cidrs          = var.public_subnet_cidrs
  private_app_subnet_cidrs     = var.private_app_subnet_cidrs
  private_db_subnet_cidrs      = var.private_db_subnet_cidrs
  amazon_side_asn              = var.amazon_side_asn
  enable_mgmt_ec2              = var.enable_mgmt_ec2
  mgmt_instance_type           = var.mgmt_instance_type
  dns_firewall_blocked_domains = var.dns_firewall_blocked_domains
}

module "vpn" {
  source = "../../modules/aws/vpn"
  count  = var.enable_vpn ? 1 : 0

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region              = var.aws_region
  vpc_id                  = module.vpc.vpc_id
  vpn_gateway_id          = module.vpc.vpn_gateway_id
  private_route_table_id  = module.vpc.private_route_table_id
  vpn_tunnel_count        = var.vpn_tunnel_count
  gcp_asn                 = var.gcp_asn
  gcp_havpn_interface_ips = var.gcp_havpn_interface_ips
  tunnel_inside_cidrs     = var.tunnel_inside_cidrs
  sns_topic_arn           = module.traffic.sns_alert_topic_arn
}

module "edge" {
  source = "../../modules/aws/edge"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region                   = var.aws_region
  vpc_id                       = module.vpc.vpc_id
  domain_name                  = var.domain_name
  use_vpc_origin_sg            = var.use_vpc_origin_sg
  vpc_origin_security_group_id = var.vpc_origin_security_group_id
}

module "iam" {
  source = "../../modules/aws/iam"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region = var.aws_region
}

module "pod_identity" {
  # Phase 2 only: requires the manually created EKS cluster (data.aws_eks_cluster lookup)
  source = "../../modules/aws/pod-identity"
  count  = var.enable_cluster_resources ? 1 : 0

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region                       = var.aws_region
  eks_cluster_name                 = var.eks_cluster_name
  pod_identity_service_accounts    = var.pod_identity_service_accounts
  karpenter_node_role_arn          = module.iam.karpenter_node_role_arn
  karpenter_interruption_queue_arn = module.iam.karpenter_interruption_queue_arn
}

module "db" {
  source = "../../modules/aws/db"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region                             = var.aws_region
  vpc_id                                 = module.vpc.vpc_id
  private_db_subnet_ids                  = module.vpc.private_db_subnet_ids
  gcp_psa_cidr                           = var.gcp_psa_cidr
  eks_cluster_security_group_id          = var.eks_cluster_security_group_id
  rds_engine_version                     = var.rds_engine_version
  rds_instance_class                     = var.rds_instance_class
  rds_allocated_storage                  = var.rds_allocated_storage
  rds_max_allocated_storage              = var.rds_max_allocated_storage
  rds_multi_az                           = var.rds_multi_az
  rds_db_name                            = var.rds_db_name
  rds_username                           = var.rds_username
  backup_retention_period                = var.backup_retention_period
  deletion_protection                    = var.deletion_protection
  skip_final_snapshot                    = var.skip_final_snapshot
  sns_topic_arn                          = module.traffic.sns_alert_topic_arn
  rds_cpu_alarm_threshold                = var.rds_cpu_alarm_threshold
  rds_free_storage_alarm_threshold_bytes = var.rds_free_storage_alarm_threshold_bytes
  rds_connections_alarm_threshold        = var.rds_connections_alarm_threshold
}

module "cache" {
  source = "../../modules/aws/cache"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region                    = var.aws_region
  vpc_id                        = module.vpc.vpc_id
  private_app_subnet_ids        = module.vpc.private_app_subnet_ids
  eks_cluster_security_group_id = var.eks_cluster_security_group_id
  redis_node_type               = var.redis_node_type
  redis_num_cache_clusters      = var.redis_num_cache_clusters
  redis_engine_version          = var.redis_engine_version
}

module "traffic" {
  source = "../../modules/aws/traffic"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  aws_region                     = var.aws_region
  domain_name                    = var.domain_name
  enable_cloudfront              = var.enable_cloudfront
  internal_alb_arn               = var.internal_alb_arn
  health_check_path              = var.health_check_path
  enable_failover_dns            = var.enable_failover_dns
  primary_lb_dns_name            = var.primary_lb_dns_name
  primary_lb_zone_id             = var.primary_lb_zone_id
  secondary_lb_ip                = var.secondary_lb_ip
  gcp_cert_dns_auth_record_name  = var.gcp_cert_dns_auth_record_name
  gcp_cert_dns_auth_record_value = var.gcp_cert_dns_auth_record_value
  alert_email_endpoints          = var.alert_email_endpoints
  enable_alb_5xx_alarm           = var.enable_alb_5xx_alarm
  alb_arn_suffix                 = var.alb_arn_suffix
  alb_5xx_threshold              = var.alb_5xx_threshold
  route53_zone_id                = module.edge.route53_zone_id
}
