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

# 프라이빗 DB 서브넷 ID 목록 (module.vpc에서 배선)
variable "private_db_subnet_ids" {
  description = "Private DB subnet IDs for RDS subnet group (wired from module.vpc in envs/aws-prod)"
  type        = list(string)
}

# GCP PSA 대역 — RDS 3306 인바운드 허용(DMS 복제)
variable "gcp_psa_cidr" {
  description = "GCP Private Services Access CIDR for DMS replication to RDS 3306 (passed via tfvars)"
  type        = string
  default     = ""
}

# RDS/Redis 접근을 허용할 EKS 클러스터 보안그룹 ID (선택)
variable "eks_cluster_security_group_id" {
  description = "Optional EKS cluster security group ID allowed to access RDS 3306 (can also be attached from modules/aws/was)"
  type        = string
  default     = ""
}

# MySQL 8.4 마이너 버전 명시 (자동 마이너 업그레이드 비활성)
variable "rds_engine_version" {
  description = "Explicit MySQL 8.4 minor version (auto_minor_version_upgrade is disabled per governance 3.1)"
  type        = string
  default     = "8.4.11"
}

# RDS 인스턴스 클래스
variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.small"
}

# RDS 초기 스토리지(GiB)
variable "rds_allocated_storage" {
  description = "Initial allocated storage in GiB"
  type        = number
  default     = 20
}

# RDS 스토리지 자동 확장 상한(GiB)
variable "rds_max_allocated_storage" {
  description = "Maximum autoscaling storage in GiB"
  type        = number
  default     = 50
}

# RDS Multi-AZ 배포 여부
variable "rds_multi_az" {
  description = "Whether to deploy RDS in Multi-AZ mode"
  type        = bool
  default     = false
}

# 초기 생성 DB 스키마 이름
variable "rds_db_name" {
  description = "Initial database schema name"
  type        = string
  default     = "vetcore"
}

# RDS 마스터 사용자명
variable "rds_username" {
  description = "RDS master username"
  type        = string
  default     = "vetcore_admin"
}

# RDS 자동 백업 보존 일수 (DMS binlog 복제에 1 이상 필요)
variable "backup_retention_period" {
  description = "Automated backup retention in days (>= 1 required for DMS binlog replication)"
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 1
    error_message = "backup_retention_period must be at least 1 day for DMS continuous replication."
  }
}

# DB 삭제 보호 여부 (운영은 true 유지)
variable "deletion_protection" {
  description = "Enable RDS deletion protection"
  type        = bool
  default     = true
}

# 삭제 시 최종 스냅샷 생략 여부 (운영은 false)
variable "skip_final_snapshot" {
  description = "Skip final snapshot on destroy (should be false in production)"
  type        = bool
  default     = false
}

# 알람 대상 SNS 토픽 ARN (module.traffic에서 배선, 선택)
variable "sns_topic_arn" {
  description = "Optional SNS topic ARN for RDS CloudWatch alarms (wired from module.traffic in envs/aws-prod)"
  type        = string
  default     = ""
}

# RDS CPU 알람 임계치(%)
variable "rds_cpu_alarm_threshold" {
  description = "RDS CPUUtilization alarm threshold (%)"
  type        = number
  default     = 80
}

# RDS 여유 스토리지 알람 임계치(바이트)
variable "rds_free_storage_alarm_threshold_bytes" {
  description = "RDS FreeStorageSpace alarm threshold in bytes (default 2 GiB)"
  type        = number
  default     = 2147483648
}

# RDS 연결 수 알람 임계치
variable "rds_connections_alarm_threshold" {
  description = "RDS DatabaseConnections alarm threshold"
  type        = number
  default     = 100
}
