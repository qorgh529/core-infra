# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# GCP 프로젝트 ID (tfvars/TF_VAR로 주입, 커밋 금지)
variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

# GCP 리전
variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

# bootstrap이 만든 WIF 풀 전체 리소스 이름
variable "wif_pool_name" {
  description = "Workload Identity Pool full resource name (wired from module.bootstrap in envs/gcp-prod)"
  type        = string
}

# OIDC/WIF 신뢰 대상 GitHub 조직명
variable "github_org" {
  description = "GitHub organization name"
  type        = string
  default     = "bespin-CORE"
}

# 이미지 푸시가 허용된 GitHub 앱 저장소 이름
variable "app_repo_name" {
  description = "GitHub app repository name allowed to push container images"
  type        = string
  default     = "app"
}

# 보존할 최근 이미지 버전 수
variable "keep_image_count" {
  description = "Number of recent image versions to retain"
  type        = number
  default     = 20
}
