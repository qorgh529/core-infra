variable "gcp_project_id" {
  description = "GCP Project ID (provided via TF_VAR_gcp_project_id or terraform.tfvars, never committed)"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

variable "state_bucket_suffix" {
  description = "Optional suffix if the default GCS state bucket name collides globally"
  type        = string
  default     = ""
}

variable "github_org" {
  description = "GitHub organization name for WIF attribute_condition"
  type        = string
  default     = "bespin-CORE"
}

variable "infra_repo_name" {
  description = "GitHub infra repository name allowed to run read-only plan"
  type        = string
  default     = "infra"
}
