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

module "registry" {
  source = "../../modules/gcp/registry"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  gcp_project_id   = var.gcp_project_id
  gcp_region       = var.gcp_region
  wif_pool_name    = var.wif_pool_name
  github_org       = var.github_org
  app_repo_name    = var.app_repo_name
  keep_image_count = var.keep_image_count
}

module "vpc" {
  source = "../../modules/gcp/vpc"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  gcp_project_id         = var.gcp_project_id
  gcp_region             = var.gcp_region
  app_subnet_cidr        = var.app_subnet_cidr
  gke_pods_cidr          = var.gke_pods_cidr
  gke_services_cidr      = var.gke_services_cidr
  psa_cidr               = var.psa_cidr
  gcp_zone               = var.gcp_zone
  enable_mgmt_vm         = var.enable_mgmt_vm
  mgmt_vm_machine_type   = var.mgmt_vm_machine_type
  mgmt_vm_desired_status = var.mgmt_vm_desired_status
}

module "vpn" {
  source = "../../modules/gcp/vpn"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  gcp_project_id        = var.gcp_project_id
  gcp_region            = var.gcp_region
  vpc_name              = module.vpc.vpc_name
  psa_cidr              = var.psa_cidr
  gcp_asn               = var.gcp_asn
  aws_asn               = var.aws_asn
  vpn_tunnel_count      = var.vpn_tunnel_count
  enable_tunnels        = var.enable_tunnels
  tunnel_inside_cidrs   = var.tunnel_inside_cidrs
  aws_tunnel_addresses  = var.aws_tunnel_addresses
  aws_tunnel_psks       = var.aws_tunnel_psks
  notification_channels = module.traffic.notification_channel_ids
}

module "iam" {
  source = "../../modules/gcp/iam"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  gcp_project_id                    = var.gcp_project_id
  gcp_region                        = var.gcp_region
  enable_workload_identity_bindings = var.enable_workload_identity_bindings
  eso_k8s_subject                   = var.eso_k8s_subject
  grafana_k8s_subject               = var.grafana_k8s_subject
}

module "db" {
  source = "../../modules/gcp/db"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  gcp_project_id                 = var.gcp_project_id
  gcp_region                     = var.gcp_region
  vpc_name                       = module.vpc.vpc_name
  psa_range_name                 = module.vpc.psa_range_name
  cloudsql_tier                  = var.cloudsql_tier
  cloudsql_disk_size_gb          = var.cloudsql_disk_size_gb
  deletion_protection            = var.deletion_protection
  dump_bucket_suffix             = var.dump_bucket_suffix
  enable_dms                     = var.enable_dms
  rds_source_host                = var.rds_source_host
  rds_source_port                = var.rds_source_port
  dms_source_username            = var.dms_source_username
  dms_source_password            = var.dms_source_password
  notification_channels          = module.traffic.notification_channel_ids
  dms_lag_threshold_seconds      = var.dms_lag_threshold_seconds
  dump_retention_days            = var.dump_retention_days
  dump_noncurrent_retention_days = var.dump_noncurrent_retention_days
  aws_account_id                 = var.aws_account_id
  eks_backup_role_name           = var.eks_backup_role_name
}

module "traffic" {
  source = "../../modules/gcp/traffic"

  project       = var.project
  env           = var.env
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag

  gcp_project_id           = var.gcp_project_id
  gcp_region               = var.gcp_region
  gcp_zone                 = var.gcp_zone
  notice_bucket_suffix     = var.notice_bucket_suffix
  enable_https_cert        = var.enable_https_cert
  domain_name              = var.domain_name
  gke_neg_name             = var.gke_neg_name
  alert_email_addresses    = var.alert_email_addresses
  enable_uptime_check      = var.enable_uptime_check
  uptime_check_host        = var.uptime_check_host
  uptime_check_path        = var.uptime_check_path
  enable_cluster_resources = var.enable_cluster_resources
}
