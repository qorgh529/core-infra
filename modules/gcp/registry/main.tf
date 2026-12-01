# [main.tf] 이 디렉터리의 핵심 리소스 정의

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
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

# DR용 Docker 저장소 (태그 불변 + 정리 정책으로 최근 N개 보존)
resource "google_artifact_registry_repository" "this" {
  location      = var.gcp_region
  repository_id = module.naming.names.gcp_ar_repo
  description   = "VetCore container image registry for GCP DR (was, web)"
  format        = "DOCKER"

  docker_config {
    immutable_tags = true
  }

  cleanup_policies {
    id     = "keep-recent-versions"
    action = "KEEP"

    most_recent_versions {
      keep_count = var.keep_image_count
    }
  }

  labels = module.naming.tier_tags["cmn"]
}

# CI 이미지 푸시용 SA
resource "google_service_account" "ci_push" {
  account_id   = module.naming.names.gcp_sa_ci_push
  display_name = "VetCore App CI Image Push"
  description  = "Owner: ${var.owner}. Pushes immutable SHA-tagged images from bespin-CORE/app."
}

# CI 푸시 SA에 이 저장소 writer 권한만 부여
resource "google_artifact_registry_repository_iam_member" "ci_push_writer" {
  location   = google_artifact_registry_repository.this.location
  repository = google_artifact_registry_repository.this.name
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.ci_push.email}"
}

# bootstrap WIF 풀의 지정 app repo 주체만 CI 푸시 SA 가장 허용
resource "google_service_account_iam_member" "ci_push_wif" {
  service_account_id = google_service_account.ci_push.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${var.wif_pool_name}/attribute.repository/${var.github_org}/${var.app_repo_name}"
}
