variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "vpc_id" {
  description = "Existing AWS VPC ID (wired from module.vpc in envs/aws-prod)"
  type        = string
}

variable "private_db_subnet_ids" {
  description = "Private DB subnet IDs for RDS subnet group (wired from module.vpc in envs/aws-prod)"
  type        = list(string)
}

variable "gcp_psa_cidr" {
  description = "GCP Private Services Access CIDR for DMS replication to RDS 3306 (passed via tfvars)"
  type        = string
  default     = ""
}

variable "eks_cluster_security_group_id" {
  description = "Optional EKS cluster security group ID allowed to access RDS 3306 (can also be attached from modules/aws/was)"
  type        = string
  default     = ""
}

variable "rds_engine_version" {
  description = "Explicit MySQL 8.4 minor version (auto_minor_version_upgrade is disabled per governance 3.1)"
  type        = string
  default     = "8.4.11"
}

variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.small"
}

variable "rds_allocated_storage" {
  description = "Initial allocated storage in GiB"
  type        = number
  default     = 20
}

variable "rds_max_allocated_storage" {
  description = "Maximum autoscaling storage in GiB"
  type        = number
  default     = 50
}

variable "rds_multi_az" {
  description = "Whether to deploy RDS in Multi-AZ mode"
  type        = bool
  default     = false
}

variable "rds_db_name" {
  description = "Initial database schema name"
  type        = string
  default     = "vetcore"
}

variable "rds_username" {
  description = "RDS master username"
  type        = string
  default     = "vetcore_admin"
}

variable "backup_retention_period" {
  description = "Automated backup retention in days (>= 1 required for DMS binlog replication)"
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 1
    error_message = "backup_retention_period must be at least 1 day for DMS continuous replication."
  }
}

variable "deletion_protection" {
  description = "Enable RDS deletion protection"
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot on destroy (should be false in production)"
  type        = bool
  default     = false
}

variable "sns_topic_arn" {
  description = "Optional SNS topic ARN for RDS CloudWatch alarms (wired from module.traffic in envs/aws-prod)"
  type        = string
  default     = ""
}

variable "rds_cpu_alarm_threshold" {
  description = "RDS CPUUtilization alarm threshold (%)"
  type        = number
  default     = 80
}

variable "rds_free_storage_alarm_threshold_bytes" {
  description = "RDS FreeStorageSpace alarm threshold in bytes (default 2 GiB)"
  type        = number
  default     = 2147483648
}

variable "rds_connections_alarm_threshold" {
  description = "RDS DatabaseConnections alarm threshold"
  type        = number
  default     = 100
}
