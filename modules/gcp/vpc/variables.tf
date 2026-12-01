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
