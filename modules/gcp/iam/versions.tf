# [versions.tf] Terraform·프로바이더 버전 고정 — 팀원 간 동일 스키마로 plan/validate 하기 위함

# Terraform 최소 버전과 프로바이더 소스·버전 제약 (major 업그레이드는 plan 검증 후에만 상향)
terraform {
  required_version = ">= 1.11"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }
}
