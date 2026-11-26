variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "image_retention_count" {
  description = "Number of recent images to retain per ECR repository"
  type        = number
  default     = 20
}

variable "github_org" {
  description = "GitHub organization name for OIDC trust"
  type        = string
  default     = "bespin-CORE"
}

variable "app_repo_name" {
  description = "GitHub app repository name allowed to push images"
  type        = string
  default     = "app"
}
