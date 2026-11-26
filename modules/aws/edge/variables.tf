variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "vpc_id" {
  description = "Existing AWS VPC ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

variable "domain_name" {
  description = "Public root domain name (provided via terraform.tfvars, never hardcoded)"
  type        = string
}

variable "use_vpc_origin_sg" {
  description = "Stage 4-1: false (CloudFront prefix list). Stage 19 re-apply: true (strictly CloudFront VPC Origin SG)."
  type        = bool
  default     = false
}

variable "vpc_origin_security_group_id" {
  description = "CloudFront VPC Origin security group ID (required when use_vpc_origin_sg = true in stage 19)"
  type        = string
  default     = ""
}
