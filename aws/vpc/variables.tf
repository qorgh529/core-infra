variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "availability_zones" {
  description = "List of Availability Zones (e.g., ap-northeast-2a, ap-northeast-2c)"
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c"]
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC (provided via terraform.tfvars, never hardcoded)"
  type        = string
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets matching availability_zones order"
  type        = list(string)
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private EKS/app subnets matching availability_zones order"
  type        = list(string)
}

variable "private_db_subnet_cidrs" {
  description = "CIDR blocks for private RDS/DB subnets matching availability_zones order"
  type        = list(string)
}

variable "amazon_side_asn" {
  description = "BGP ASN for AWS Virtual Private Gateway (must differ from GCP Cloud Router ASN)"
  type        = number
}

variable "enable_mgmt_ec2" {
  description = "Whether to provision the private SSM-only management EC2 instance (stop after maintenance)"
  type        = bool
  default     = true
}

variable "mgmt_instance_type" {
  description = "EC2 instance type for private management host"
  type        = string
  default     = "t3.micro"
}

variable "dns_firewall_blocked_domains" {
  description = "Domains blocked by DNS Firewall rule group during DR fault injection rehearsal (not attached to VPC by default)"
  type        = list(string)
  default     = ["rds.ap-northeast-2.amazonaws.com."]
}
