variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "domain_name" {
  description = "Public Route 53 domain name (hosted zone owned by modules/aws/edge)"
  type        = string
}

variable "enable_cloudfront" {
  description = "Whether to provision CloudFront distribution + VPC Origin pointing to the internal LBC ALB"
  type        = bool
  default     = false
}

variable "internal_alb_arn" {
  description = "Internal ALB ARN managed by AWS Load Balancer Controller (looked up or passed via tfvars)"
  type        = string
  default     = ""
}

variable "health_check_path" {
  description = "Path for Route 53 primary health check"
  type        = string
  default     = "/dr-health"
}

variable "enable_failover_dns" {
  description = "Whether to create Route 53 failover records once Primary/Secondary edges are ready"
  type        = bool
  default     = false
}

variable "primary_lb_dns_name" {
  description = "Fallback primary LB DNS name when enable_cloudfront = false"
  type        = string
  default     = ""
}

variable "primary_lb_zone_id" {
  description = "Fallback primary LB hosted zone ID when enable_cloudfront = false"
  type        = string
  default     = ""
}

variable "secondary_lb_ip" {
  description = "GCP External LB static IP for DR notice/failover secondary record (passed via tfvars)"
  type        = string
  default     = ""
}

variable "gcp_cert_dns_auth_record_name" {
  description = "Optional GCP Certificate Manager DNS authorization CNAME record name (wired from module.traffic in envs/gcp-prod)"
  type        = string
  default     = ""
}

variable "gcp_cert_dns_auth_record_value" {
  description = "Optional GCP Certificate Manager DNS authorization CNAME record value (wired from module.traffic in envs/gcp-prod)"
  type        = string
  default     = ""
}

variable "alert_email_endpoints" {
  description = "Email addresses subscribed to SNS alert topics (provided via terraform.tfvars, never hardcoded)"
  type        = list(string)
  default     = []
}

variable "enable_alb_5xx_alarm" {
  description = "Whether to create a CloudWatch alarm for ALB 5xx errors"
  type        = bool
  default     = false
}

variable "alb_arn_suffix" {
  description = "ALB ARN suffix dimension for CloudWatch (e.g., app/vetcore-aws-prod-pub-web-alb/0000000000000000)"
  type        = string
  default     = ""
}

variable "alb_5xx_threshold" {
  description = "Sum of ALB 5xx responses per minute that triggers the alarm"
  type        = number
  default     = 5
}

variable "route53_zone_id" {
  description = "Route 53 public hosted zone ID (wired from module.edge.route53_zone_id in envs/aws-prod)"
  type        = string
}
