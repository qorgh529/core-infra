# [locals.tf] naming 모듈 호출 및 파일 전반에서 쓰는 로컬 값 (이름·태그 규칙 단일화 목적)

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

# GKE 노드 SA에 부여할 최소 역할 목록
locals {
  gke_node_roles = toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/artifactregistry.reader",
  ])
}
