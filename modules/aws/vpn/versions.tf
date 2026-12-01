terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # AWS provider v6 메이저 업그레이드(5.80 → 6.x): v6 스키마 기준 validate·plan(0 destroy/0 replace) 검증 후 상향
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
