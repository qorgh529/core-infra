# [main.tf] 이 디렉터리의 핵심 리소스 정의

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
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

# state 버킷명: 전역 이름 충돌 시 state_bucket_suffix를 붙임
locals {
  state_bucket_name = var.state_bucket_suffix != "" ? "${module.naming.names.tfstate_gcs}-${var.state_bucket_suffix}" : module.naming.names.tfstate_gcs
}

# 프로젝트에 필요한 GCP API 활성화 (리소스 생성 전 선행 조건)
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

# Terraform 원격 state용 GCS 버킷 (버전관리로 state 복구 가능)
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
# GitHub Actions OIDC 연동용 WIF 풀 — 장기 SA 키 없이 인증하기 위함
resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = module.naming.names.gcp_wif_pool
  display_name              = "VetCore GitHub Actions Pool"
  description               = "OIDC federation pool for bespin-CORE GitHub repositories"

  depends_on = [google_project_service.apis]
}

# GitHub OIDC 공급자: attribute_condition으로 허용 org/repo만 토큰 교환 가능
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
# PR plan 전용 읽기 전용 SA (apply 권한 없음)
resource "google_service_account" "ci_plan" {
  account_id   = module.naming.names.gcp_sa_ci_plan
  display_name = "VetCore Infra CI Plan (Read-Only)"
  description  = "Owner: ${var.owner}. Read-only Terraform plan SA for bespin-CORE/infra PRs."

  depends_on = [google_project_service.apis]
}

# CI plan SA에 프로젝트 Viewer 권한 부여 (읽기 전용 plan 수행용)
resource "google_project_iam_member" "ci_plan_viewer" {
  project = var.gcp_project_id
  role    = "roles/viewer"
  member  = "serviceAccount:${google_service_account.ci_plan.email}"
}

# 지정 GitHub repo의 WIF 주체만 CI plan SA를 가장(impersonate)하도록 허용
resource "google_service_account_iam_member" "ci_plan_wif" {
  service_account_id = google_service_account.ci_plan.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_org}/${var.infra_repo_name}"
}
