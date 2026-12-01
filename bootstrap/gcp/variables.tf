# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# GCP 프로젝트 ID (tfvars/TF_VAR로 주입, 커밋 금지)
variable "gcp_project_id" {
  description = "GCP Project ID (provided via TF_VAR_gcp_project_id or terraform.tfvars, never committed)"
  type        = string
}

# GCP 리전
variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

# state 버킷명이 전역 충돌할 때 붙일 접미사 (선택)
variable "state_bucket_suffix" {
  description = "Optional suffix if the default GCS state bucket name collides globally"
  type        = string
  default     = ""
}

# OIDC/WIF 신뢰 대상 GitHub 조직명
variable "github_org" {
  description = "GitHub organization name for WIF attribute_condition"
  type        = string
  default     = "bespin-CORE"
}

# 읽기 전용 plan이 허용된 GitHub 인프라 저장소 이름
variable "infra_repo_name" {
  description = "GitHub infra repository name allowed to run read-only plan"
  type        = string
  default     = "infra"
}
