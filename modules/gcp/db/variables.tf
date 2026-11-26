variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

variable "vpc_name" {
  description = "Existing GCP VPC name (wired from module.vpc in envs/gcp-prod)"
  type        = string
}

variable "psa_range_name" {
  description = "PSA global address range name (wired from module.vpc in envs/gcp-prod)"
  type        = string
}

variable "cloudsql_tier" {
  description = "Cloud SQL machine tier for Pilot Light standby"
  type        = string
  default     = "db-custom-1-3840"
}

variable "cloudsql_disk_size_gb" {
  description = "Cloud SQL disk size in GB"
  type        = number
  default     = 20
}

variable "deletion_protection" {
  description = "Enable Cloud SQL deletion protection"
  type        = bool
  default     = true
}

variable "dump_bucket_suffix" {
  description = "Optional suffix if dump GCS bucket name collides globally"
  type        = string
  default     = ""
}

variable "enable_dms" {
  description = "Enable DMS connection profiles and migration job (set true only after modules/aws/db runbook completes; do not re-apply while replicating)"
  type        = bool
  default     = false
}

variable "rds_source_host" {
  description = "AWS RDS private hostname/IP reachable over VPN (passed via tfvars when enable_dms = true)"
  type        = string
  default     = ""
}

variable "rds_source_port" {
  description = "AWS RDS MySQL port"
  type        = number
  default     = 3306
}

variable "dms_source_username" {
  description = "Least-privilege DMS replication username on AWS RDS"
  type        = string
  default     = "dms_repl"
}

variable "dms_source_password" {
  description = "DMS replication password (pass via TF_VAR_dms_source_password, never commit)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "notification_channels" {
  description = "Cloud Monitoring notification channel IDs (wired from module.traffic in envs/gcp-prod)"
  type        = list(string)
  default     = []
}

variable "dms_lag_threshold_seconds" {
  description = "Cloud SQL DMS replication lag threshold in seconds (seconds_behind_master)"
  type        = number
  default     = 300
}

variable "dump_retention_days" {
  description = "Days to keep live DR dump objects in the GCS dump bucket"
  type        = number
  default     = 14
}

variable "dump_noncurrent_retention_days" {
  description = "Days to keep noncurrent (overwritten/deleted) dump object versions"
  type        = number
  default     = 7
}

variable "aws_account_id" {
  description = "AWS account ID trusted by the backup WIF provider (empty disables WIF pool/provider)"
  type        = string
  default     = ""

  validation {
    condition     = var.aws_account_id == "" || can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be empty or a 12-digit AWS account ID."
  }
}

variable "eks_backup_role_name" {
  description = "AWS IAM role name used by the EKS mysqldump/restore pods (modules/aws/pod-identity output db_backup)"
  type        = string
  default     = "vetcore-aws-prod-sec-app-iam-dbbackup"
}
