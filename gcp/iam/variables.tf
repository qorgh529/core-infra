variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

variable "enable_workload_identity_bindings" {
  description = "Enable GKE Workload Identity IAM bindings (requires GKE workload pool active in project)"
  type        = bool
  default     = true
}

variable "eso_k8s_subject" {
  description = "Kubernetes namespace/serviceaccount for ESO Workload Identity"
  type        = string
  default     = "external-secrets/external-secrets"
}

variable "grafana_k8s_subject" {
  description = "Kubernetes namespace/serviceaccount for central Grafana Workload Identity"
  type        = string
  default     = "monitoring/grafana"
}
