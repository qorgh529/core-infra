# Common variables shared identically across all AWS and GCP Terraform roots.
# Any change here must be replicated across every root (verified by `make check-common-vars`).

variable "project" {
  description = "Project identifier"
  type        = string
  default     = "vetcore"
}

variable "env" {
  description = "Cloud resource environment identifier (prod by default per naming-convention.md)"
  type        = string
  default     = "prod"
}

variable "team" {
  description = "Owning team identifier"
  type        = string
  default     = "aws2-core"
}

variable "owner" {
  description = "Default owner identifier for this root (lowercase)"
  type        = string
  default     = "platform"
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
}

variable "lifecycle_tag" {
  description = "Default lifecycle tag value (persistent or test)"
  type        = string
  default     = "persistent"
}
