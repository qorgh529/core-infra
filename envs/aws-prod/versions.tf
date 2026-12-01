# [versions.tf] Terraform·프로바이더 버전 고정 — 팀원 간 동일 스키마로 plan/validate 하기 위함

# Terraform 최소 버전과 프로바이더 소스·버전 제약 (major 업그레이드는 plan 검증 후에만 상향)
terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # AWS provider v6 메이저 업그레이드(5.80 → 6.x): v6 스키마 기준 validate·plan(0 destroy/0 replace) 검증 후 상향
      # [인수인계] ~> 6.9 로 상향: VPC 모듈의 6.x 속성(route.odb_network_arn 등) 지원 최소 버전, lock 은 6.74.0 유지
      version = "~> 6.9"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
