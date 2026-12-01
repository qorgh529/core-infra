# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# AWS 리전
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

# 사용할 가용 영역 목록 — 서브넷 CIDR 목록과 순서 일치 필요
variable "availability_zones" {
  description = "List of Availability Zones (e.g., ap-northeast-2a, ap-northeast-2c)"
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c"]
}

# VPC CIDR (tfvars로 주입, 하드코딩 금지)
variable "vpc_cidr" {
  description = "CIDR block for the VPC (provided via terraform.tfvars, never hardcoded)"
  type        = string
}

# 퍼블릭 서브넷 CIDR 목록 (AZ 순서)
variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets matching availability_zones order"
  type        = list(string)
}

# 프라이빗 앱(EKS) 서브넷 CIDR 목록 (AZ 순서)
variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private EKS/app subnets matching availability_zones order"
  type        = list(string)
}

# 프라이빗 DB 서브넷 CIDR 목록 (AZ 순서)
variable "private_db_subnet_cidrs" {
  description = "CIDR blocks for private RDS/DB subnets matching availability_zones order"
  type        = list(string)
}

# AWS VGW BGP ASN — GCP Cloud Router ASN과 달라야 함
variable "amazon_side_asn" {
  description = "BGP ASN for AWS Virtual Private Gateway (must differ from GCP Cloud Router ASN)"
  type        = number
}

# SSM 전용 프라이빗 관리 EC2 생성 여부
variable "enable_mgmt_ec2" {
  description = "Whether to provision the private SSM-only management EC2 instance (stop after maintenance)"
  type        = bool
  default     = true
}

# 관리 EC2 인스턴스 타입
variable "mgmt_instance_type" {
  description = "EC2 instance type for private management host"
  type        = string
  default     = "t3.micro"
}

# DR 장애 주입 리허설 시 DNS Firewall로 차단할 도메인 목록
variable "dns_firewall_blocked_domains" {
  description = "Domains blocked by DNS Firewall rule group during DR fault injection rehearsal (not attached to VPC by default)"
  type        = list(string)
  default     = ["rds.ap-northeast-2.amazonaws.com."]
}
