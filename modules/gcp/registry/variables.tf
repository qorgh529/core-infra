variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

variable "wif_pool_name" {
  description = "Workload Identity Pool full resource name (wired from module.bootstrap in envs/gcp-prod)"
  type        = string
}

variable "github_org" {
  description = "GitHub organization name"
  type        = string
  default     = "bespin-CORE"
}

variable "app_repo_name" {
  description = "GitHub app repository name allowed to push container images"
  type        = string
  default     = "app"
}

variable "keep_image_count" {
  description = "Number of recent image versions to retain"
  type        = number
  default     = 20
}
