# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# AWS 리전
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

# ECR 저장소별 보존할 최근 이미지 수
variable "image_retention_count" {
  description = "Number of recent images to retain per ECR repository"
  type        = number
  default     = 20
}

# OIDC/WIF 신뢰 대상 GitHub 조직명
variable "github_org" {
  description = "GitHub organization name for OIDC trust"
  type        = string
  default     = "bespin-CORE"
}

# 이미지 푸시가 허용된 GitHub 앱 저장소 이름
variable "app_repo_name" {
  description = "GitHub app repository name allowed to push images"
  type        = string
  default     = "app"
}
