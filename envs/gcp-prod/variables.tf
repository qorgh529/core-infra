# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)
# envs/gcp-prod root inputs: union of all modules/gcp/* inputs that are NOT wired between modules.
# Values come from the state bucket tfvars (see README); never commit real *.tfvars.

# 2-Phase 토글: false=클러스터 생성 전 기반 리소스만, true=클러스터 연동 리소스까지
variable "enable_cluster_resources" {
  description = "2-Phase toggle. false (Phase 1): provision base infra before the manually created GKE cluster exists. true (Phase 2): provision cluster-dependent resources (GKE NEG lookup + LB backend service) after manual cluster creation."
  type        = bool
  default     = false
}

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

# bootstrap이 만든 WIF 풀 전체 리소스 이름
variable "wif_pool_name" {
  description = "Workload Identity Pool full resource name (wired from module.bootstrap in envs/gcp-prod)"
  type        = string
}

# OIDC/WIF 신뢰 대상 GitHub 조직명
variable "github_org" {
  description = "GitHub organization name"
  type        = string
  default     = "bespin-CORE"
}

# 이미지 푸시가 허용된 GitHub 앱 저장소 이름
variable "app_repo_name" {
  description = "GitHub app repository name allowed to push container images"
  type        = string
  default     = "app"
}

# 보존할 최근 이미지 버전 수
variable "keep_image_count" {
  description = "Number of recent image versions to retain"
  type        = number
  default     = 20
}

# GKE/앱 서브넷 기본 CIDR (tfvars로 주입)
variable "app_subnet_cidr" {
  description = "Primary CIDR block for GKE/app subnet (provided via tfvars, never hardcoded)"
  type        = string
}

# GKE 파드용 보조 CIDR
variable "gke_pods_cidr" {
  description = "Secondary CIDR range for GKE pods"
  type        = string
}

# GKE 서비스용 보조 CIDR
variable "gke_services_cidr" {
  description = "Secondary CIDR range for GKE services"
  type        = string
}

# Private Services Access(Cloud SQL) 예약 CIDR
variable "psa_cidr" {
  description = "Reserved CIDR range for Private Services Access (Cloud SQL)"
  type        = string
}

# GCP 존 (관리 VM·NEG 위치)
variable "gcp_zone" {
  description = "GCP zone for the private management VM"
  type        = string
  default     = "asia-northeast3-a"
}

# IAP 전용 프라이빗 관리 VM 생성 여부
variable "enable_mgmt_vm" {
  description = "Whether to provision the private IAP-only management VM"
  type        = bool
  default     = true
}

# 관리 VM 머신 타입
variable "mgmt_vm_machine_type" {
  description = "Machine type for the private management VM"
  type        = string
  default     = "e2-micro"
}

# 관리 VM 전원 상태 (평시 TERMINATED로 비용 절감)
variable "mgmt_vm_desired_status" {
  description = "Desired power state for management VM (TERMINATED during normal operation to save cost)"
  type        = string
  default     = "TERMINATED"

  validation {
    condition     = contains(["RUNNING", "TERMINATED"], var.mgmt_vm_desired_status)
    error_message = "mgmt_vm_desired_status must be RUNNING or TERMINATED."
  }
}

# GCP Cloud Router BGP ASN — AWS ASN과 달라야 함
variable "gcp_asn" {
  description = "GCP Cloud Router BGP ASN (must differ from AWS ASN)"
  type        = number
}

# AWS VGW BGP ASN (GCP Cloud Router 피어 설정용)
variable "aws_asn" {
  description = "AWS Virtual Private Gateway BGP ASN"
  type        = number
}

# VPN 터널 수: 2(기본) 또는 4(99.99% SLA)
variable "vpn_tunnel_count" {
  description = "Total VPN tunnels: 2 (default) or 4 (99.99% SLA)"
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 4], var.vpn_tunnel_count)
    error_message = "vpn_tunnel_count must be 2 or 4."
  }
}

# VPN 2단계 토글: false=HA VPN GW·라우터만, true=AWS 터널 정보 받은 뒤 터널·BGP 생성
variable "enable_tunnels" {
  description = "Stage 1: false (create HA VPN GW & Router). Stage 2: true (after modules/aws/vpn creates tunnel IPs & PSKs)."
  type        = bool
  default     = false
}

# 터널별 BGP inside /30 CIDR (AWS .1 / GCP .2)
variable "tunnel_inside_cidrs" {
  description = "BGP inside /30 CIDRs matching modules/aws/vpn (AWS uses .1, GCP uses .2)"
  type        = list(string)
  default     = []
}

# AWS VPN 터널 외부 IP 목록 (2단계에서 tfvars로 전달)
variable "aws_tunnel_addresses" {
  description = "AWS VPN tunnel outside IP addresses (passed via tfvars in stage 2)"
  type        = list(string)
  default     = []
}

# AWS VPN 터널 PSK 목록 (민감값: TF_VAR로만 주입, 커밋 금지)
variable "aws_tunnel_psks" {
  description = "AWS VPN tunnel PSKs (pass via TF_VAR_aws_tunnel_psks, never commit)"
  type        = list(string)
  default     = []
  sensitive   = true
}

# GKE Workload Identity 바인딩 생성 여부 (GKE 워크로드 풀 활성 후 true)
variable "enable_workload_identity_bindings" {
  description = "Enable GKE Workload Identity IAM bindings (requires GKE workload pool active in project)"
  type        = bool
  default     = true
}

# ESO Workload Identity 대상 KSA (namespace/serviceaccount)
variable "eso_k8s_subject" {
  description = "Kubernetes namespace/serviceaccount for ESO Workload Identity"
  type        = string
  default     = "external-secrets/external-secrets"
}

# 중앙 Grafana Workload Identity 대상 KSA
variable "grafana_k8s_subject" {
  description = "Kubernetes namespace/serviceaccount for central Grafana Workload Identity"
  type        = string
  default     = "monitoring/grafana"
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

# 공지 버킷명이 전역 충돌할 때 붙일 접미사 (선택)
variable "notice_bucket_suffix" {
  description = "Optional suffix if the default notice GCS bucket name collides globally"
  type        = string
  default     = ""
}

# Certificate Manager 인증서 + HTTPS 포워딩 규칙 생성 여부
variable "enable_https_cert" {
  description = "Whether to provision Certificate Manager DNS authorization, certificate, map, and HTTPS forwarding rule"
  type        = bool
  default     = false
}

# 퍼블릭 루트 도메인 (tfvars로 주입, 하드코딩 금지)
variable "domain_name" {
  description = "Public root domain name for Certificate Manager (e.g., vetcore.example.com)"
  type        = string
  default     = ""
}

# GKE가 만든 기존 NEG 이름 (조회만, Terraform이 생성하지 않음)
variable "gke_neg_name" {
  description = "Existing GKE-managed Network Endpoint Group name (looked up via data source only; never created by Terraform)"
  type        = string
  default     = ""
}

# Cloud Monitoring 알림 수신 이메일 (tfvars로 주입, 하드코딩 금지)
variable "alert_email_addresses" {
  description = "Email addresses for Cloud Monitoring notification channels (provided via tfvars, never hardcoded)"
  type        = list(string)
  default     = []
}

# DR 공지 페이지 업타임 체크·알림 생성 여부
variable "enable_uptime_check" {
  description = "Whether to create the DR notice page Uptime Check and alert policy"
  type        = bool
  default     = false
}

# DR 업타임 체크 대상 호스트명
variable "uptime_check_host" {
  description = "Hostname for DR notice page Uptime Check (e.g., dr.vetcore.example.com)"
  type        = string
  default     = ""
}

# DR 업타임 체크 HTTP 경로
variable "uptime_check_path" {
  description = "HTTP path probed by the DR Uptime Check"
  type        = string
  default     = "/"
}
