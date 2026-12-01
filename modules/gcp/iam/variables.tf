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
