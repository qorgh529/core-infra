# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# AWS 리전
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

# 기존 VPC ID (module.vpc에서 배선)
variable "vpc_id" {
  description = "Existing AWS VPC ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

# 퍼블릭 루트 도메인 (tfvars로 주입, 하드코딩 금지)
variable "domain_name" {
  description = "Public root domain name (provided via terraform.tfvars, never hardcoded)"
  type        = string
}

# ALB 인바운드 소스 전환: false=CloudFront Prefix List(4-1단계), true=VPC Origin SG(19단계)
variable "use_vpc_origin_sg" {
  description = "Stage 4-1: false (CloudFront prefix list). Stage 19 re-apply: true (strictly CloudFront VPC Origin SG)."
  type        = bool
  default     = false
}

# CloudFront VPC Origin SG ID (use_vpc_origin_sg=true 시 필수)
variable "vpc_origin_security_group_id" {
  description = "CloudFront VPC Origin security group ID (required when use_vpc_origin_sg = true in stage 19)"
  type        = string
  default     = ""
}
