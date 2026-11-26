variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "state_bucket_suffix" {
  description = "Optional suffix if the default state bucket name collides globally"
  type        = string
  default     = ""
}

variable "github_org" {
  description = "GitHub organization name for OIDC trust"
  type        = string
  default     = "bespin-CORE"
}

variable "infra_repo_name" {
  description = "GitHub infra repository name allowed to run read-only plan"
  type        = string
  default     = "infra"
}

variable "github_oidc_thumbprints" {
  description = "TLS thumbprints for GitHub Actions OIDC provider"
  type        = list(string)
  default     = ["6938fd4d98bab03faadb97b34396831e3780aea1", "1c58a3a8518e8759bf075b76b750d4f2df264fcd"]
}
