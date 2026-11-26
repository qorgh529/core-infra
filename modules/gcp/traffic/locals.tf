module "naming" {
  source = "../../naming"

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

locals {
  root_name          = "gcp/traffic"
  notice_bucket_name = var.notice_bucket_suffix != "" ? "${module.naming.names.gcp_notice_bucket}-${var.notice_bucket_suffix}" : module.naming.names.gcp_notice_bucket
}

locals {
  # Phase 2 only: GKE NEG is controller-owned and exists only after manual GKE creation + Ingress deploy
  attach_gke_neg = var.enable_cluster_resources && var.gke_neg_name != ""
}
