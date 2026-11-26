variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

variable "gcp_zone" {
  description = "GCP zone where GKE NEG resides"
  type        = string
  default     = "asia-northeast3-a"
}

variable "notice_bucket_suffix" {
  description = "Optional suffix if the default notice GCS bucket name collides globally"
  type        = string
  default     = ""
}

variable "enable_https_cert" {
  description = "Whether to provision Certificate Manager DNS authorization, certificate, map, and HTTPS forwarding rule"
  type        = bool
  default     = false
}

variable "domain_name" {
  description = "Public root domain name for Certificate Manager (e.g., vetcore.example.com)"
  type        = string
  default     = ""
}

variable "gke_neg_name" {
  description = "Existing GKE-managed Network Endpoint Group name (looked up via data source only; never created by Terraform)"
  type        = string
  default     = ""
}

variable "alert_email_addresses" {
  description = "Email addresses for Cloud Monitoring notification channels (provided via tfvars, never hardcoded)"
  type        = list(string)
  default     = []
}

variable "enable_uptime_check" {
  description = "Whether to create the DR notice page Uptime Check and alert policy"
  type        = bool
  default     = false
}

variable "uptime_check_host" {
  description = "Hostname for DR notice page Uptime Check (e.g., dr.vetcore.example.com)"
  type        = string
  default     = ""
}

variable "uptime_check_path" {
  description = "HTTP path probed by the DR Uptime Check"
  type        = string
  default     = "/"
}

variable "enable_cluster_resources" {
  description = "2-Phase toggle: false (Phase 1, GKE not yet created) skips GKE NEG lookup/backend service; true (Phase 2) attaches the GKE NEG"
  type        = bool
  default     = false
}
