# [main.tf] 이 디렉터리의 핵심 리소스 정의

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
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

# 컨테이너 이미지 레지스트리 + CI 푸시 권한(OIDC/WIF) 모듈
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

# 네트워크 기반(VPC·서브넷·NAT·관리 호스트) 모듈 — 다른 모듈 대부분이 이 출력에 의존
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

# AWS↔GCP Site-to-Site VPN 모듈 (DMS 복제·DR 통신 경로)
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

# 퍼블릭 Hosted Zone·origin ACM·ALB 보안그룹(엣지 진입점) 모듈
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

# 클러스터·노드용 IAM(서비스 계정) 및 Karpenter 중단 처리 리소스 모듈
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

# EKS Pod Identity 역할·연결 모듈 (Phase 2 전용: 클러스터가 있어야 함)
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

# 운영 DB(RDS / Cloud SQL 대기) + 시크릿 껍데기 + DB 알람 모듈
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

# ElastiCache Valkey(Redis 호환) 세션·캐시 모듈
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

# 트래픽 진입(CloudFront/외부 LB)·DNS 페일오버·알림 모듈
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
