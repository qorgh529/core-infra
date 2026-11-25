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

locals {
  oidc_issuer_host = replace(data.aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://", "")

  irsa_role_names = {
    lbc        = module.naming.names.irsa_lbc
    keda       = module.naming.names.irsa_keda
    karpenter  = module.naming.names.irsa_karpenter
    eso        = module.naming.names.irsa_eso
    monitoring = module.naming.names.irsa_monitoring
  }
}
