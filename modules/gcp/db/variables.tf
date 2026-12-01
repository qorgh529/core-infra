# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# GCP 프로젝트 ID (tfvars/TF_VAR로 주입, 커밋 금지)
variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

# GCP 리전
variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

# 기존 GCP VPC 이름 (module.vpc에서 배선)
variable "vpc_name" {
  description = "Existing GCP VPC name (wired from module.vpc in envs/gcp-prod)"
  type        = string
}

# PSA 글로벌 주소 범위 이름 (module.vpc에서 배선)
variable "psa_range_name" {
  description = "PSA global address range name (wired from module.vpc in envs/gcp-prod)"
  type        = string
}

# Cloud SQL 머신 등급 (Pilot Light 대기용 소형)
variable "cloudsql_tier" {
  description = "Cloud SQL machine tier for Pilot Light standby"
  type        = string
  default     = "db-custom-1-3840"
}

# Cloud SQL 디스크 크기(GB)
variable "cloudsql_disk_size_gb" {
  description = "Cloud SQL disk size in GB"
  type        = number
  default     = 20
}

# DB 삭제 보호 여부 (운영은 true 유지)
variable "deletion_protection" {
  description = "Enable Cloud SQL deletion protection"
  type        = bool
  default     = true
}

# 덤프 버킷명이 전역 충돌할 때 붙일 접미사 (선택)
variable "dump_bucket_suffix" {
  description = "Optional suffix if dump GCS bucket name collides globally"
  type        = string
  default     = ""
}

# DMS 프로파일·마이그레이션 작업 생성 여부 (aws/db 런북 완료 후에만 true, 복제 중 재apply 금지)
variable "enable_dms" {
  description = "Enable DMS connection profiles and migration job (set true only after modules/aws/db runbook completes; do not re-apply while replicating)"
  type        = bool
  default     = false
}

# VPN 경유 접근할 AWS RDS 호스트 (enable_dms=true 시)
variable "rds_source_host" {
  description = "AWS RDS private hostname/IP reachable over VPN (passed via tfvars when enable_dms = true)"
  type        = string
  default     = ""
}

# AWS RDS MySQL 포트
variable "rds_source_port" {
  description = "AWS RDS MySQL port"
  type        = number
  default     = 3306
}

# AWS RDS의 최소 권한 DMS 복제 계정명
variable "dms_source_username" {
  description = "Least-privilege DMS replication username on AWS RDS"
  type        = string
  default     = "dms_repl"
}

# DMS 복제 계정 비밀번호 (민감값: TF_VAR로만 주입)
variable "dms_source_password" {
  description = "DMS replication password (pass via TF_VAR_dms_source_password, never commit)"
  type        = string
  default     = ""
  sensitive   = true
}

# 알림 채널 ID 목록 (module.traffic에서 배선)
variable "notification_channels" {
  description = "Cloud Monitoring notification channel IDs (wired from module.traffic in envs/gcp-prod)"
  type        = list(string)
  default     = []
}

# DMS 복제 지연 알림 임계치(초)
variable "dms_lag_threshold_seconds" {
  description = "Cloud SQL DMS replication lag threshold in seconds (seconds_behind_master)"
  type        = number
  default     = 300
}

# DR 덤프 객체 보존 일수
variable "dump_retention_days" {
  description = "Days to keep live DR dump objects in the GCS dump bucket"
  type        = number
  default     = 14
}

# 덤프 객체의 이전(noncurrent) 버전 보존 일수
variable "dump_noncurrent_retention_days" {
  description = "Days to keep noncurrent (overwritten/deleted) dump object versions"
  type        = number
  default     = 7
}

# 백업 WIF가 신뢰할 AWS 계정 ID (빈 값이면 WIF 풀/공급자 미생성, 코드에 커밋 금지)
variable "aws_account_id" {
  description = "AWS account ID trusted by the backup WIF provider (empty disables WIF pool/provider)"
  type        = string
  default     = ""

  validation {
    condition     = var.aws_account_id == "" || can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be empty or a 12-digit AWS account ID."
  }
}

# EKS 덤프/복원 파드가 쓰는 AWS IAM 역할 이름 (pod-identity db_backup 출력)
variable "eks_backup_role_name" {
  description = "AWS IAM role name used by the EKS mysqldump/restore pods (modules/aws/pod-identity output db_backup)"
  type        = string
  default     = "vetcore-aws-prod-sec-app-iam-dbbackup"
}
