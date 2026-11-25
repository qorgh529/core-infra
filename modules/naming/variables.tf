variable "project" {
  description = "Project identifier (lowercase, RFC 1123)"
  type        = string
  default     = "vetcore"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*[a-z0-9]$", var.project))
    error_message = "project must use lowercase letters, numbers, and hyphens only."
  }
}

variable "cloud" {
  description = "Cloud provider identifier (aws or gcp)"
  type        = string

  validation {
    condition     = contains(["aws", "gcp"], var.cloud)
    error_message = "cloud must be either 'aws' or 'gcp'."
  }
}

variable "env" {
  description = "Environment identifier (prod or dev)"
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["prod", "dev"], var.env)
    error_message = "env must be either 'prod' or 'dev'."
  }
}

variable "dr_role" {
  description = "DR role for tagging/labeling (primary or standby)"
  type        = string

  validation {
    condition     = contains(["primary", "standby"], var.dr_role)
    error_message = "dr_role must be either 'primary' or 'standby'."
  }
}

variable "team" {
  description = "Owning team identifier"
  type        = string
  default     = "aws2-core"
}

variable "owner" {
  description = "Default owner identifier (lowercase alphanumeric/hyphen)"
  type        = string
}

variable "cost_center" {
  description = "Cost center identifier"
  type        = string
  default     = "aws-team2-core"
}

variable "managed_by" {
  description = "Provisioning tool identifier"
  type        = string
  default     = "terraform"

  validation {
    condition     = contains(["terraform", "argocd", "manual"], var.managed_by)
    error_message = "managed_by must be one of terraform, argocd, manual."
  }
}

variable "lifecycle_tag" {
  description = "Lifecycle tag value (persistent or test). Named lifecycle_tag to avoid reserved keyword conflict."
  type        = string
  default     = "persistent"

  validation {
    condition     = contains(["persistent", "test"], var.lifecycle_tag)
    error_message = "lifecycle_tag must be either 'persistent' or 'test'."
  }
}
