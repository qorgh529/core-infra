module "naming" {
  source = "../../naming"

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

locals {
  pod_identity_role_names = {
    lbc        = module.naming.names.pod_identity_lbc
    karpenter  = module.naming.names.pod_identity_karpenter
    eso        = module.naming.names.pod_identity_eso
    db_backup  = module.naming.names.pod_identity_db_backup
    monitoring = module.naming.names.pod_identity_monitoring
    fluent_bit = module.naming.names.pod_identity_fluent_bit
  }
}
