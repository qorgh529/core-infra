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

locals {
  state_bucket_name = var.state_bucket_suffix != "" ? "${module.naming.names.tfstate_gcs}-${var.state_bucket_suffix}" : module.naming.names.tfstate_gcs
}

resource "google_project_service" "apis" {
  for_each = toset([
    "artifactregistry.googleapis.com",
    "certificatemanager.googleapis.com",
    "compute.googleapis.com",
    "container.googleapis.com",
    "datamigration.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "iap.googleapis.com",
    "monitoring.googleapis.com",
    "secretmanager.googleapis.com",
    "servicenetworking.googleapis.com",
    "sqladmin.googleapis.com",
    "sts.googleapis.com",
  ])

  service            = each.value
  disable_on_destroy = false
}

resource "google_storage_bucket" "tfstate" {
  name                        = local.state_bucket_name
  location                    = var.gcp_region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false

  versioning {
    enabled = true
  }

  lifecycle {
    prevent_destroy = true
  }

  labels = module.naming.tier_tags["cmn"]

  depends_on = [google_project_service.apis]
}

# Workload Identity Federation Pool & GitHub OIDC Provider (no long-lived SA keys)
resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = module.naming.names.gcp_wif_pool
  display_name              = "VetCore GitHub Actions Pool"
  description               = "OIDC federation pool for bespin-CORE GitHub repositories"

  depends_on = [google_project_service.apis]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = module.naming.names.gcp_wif_github
  display_name                       = "GitHub OIDC Provider"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
    "attribute.actor"      = "assertion.actor"
  }

  attribute_condition = "assertion.repository_owner == '${var.github_org}'"
}

# Read-only CI plan Service Account (governance 1.2 & 3.5)
resource "google_service_account" "ci_plan" {
  account_id   = module.naming.names.gcp_sa_ci_plan
  display_name = "VetCore Infra CI Plan (Read-Only)"
  description  = "Owner: ${var.owner}. Read-only Terraform plan SA for bespin-CORE/infra PRs."

  depends_on = [google_project_service.apis]
}

resource "google_project_iam_member" "ci_plan_viewer" {
  project = var.gcp_project_id
  role    = "roles/viewer"
  member  = "serviceAccount:${google_service_account.ci_plan.email}"
}

resource "google_service_account_iam_member" "ci_plan_wif" {
  service_account_id = google_service_account.ci_plan.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_org}/${var.infra_repo_name}"
}
