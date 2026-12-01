# [providers.tf] 프로바이더 설정 — 리전/프로젝트와 기본 태그(라벨)를 모든 리소스에 자동 적용

# Google 프로바이더: 프로젝트·리전 지정 + default_labels로 공통 라벨 자동 부착
provider "google" {
  project        = var.gcp_project_id
  region         = var.gcp_region
  default_labels = module.naming.default_labels
}
