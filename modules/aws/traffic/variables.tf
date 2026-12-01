# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# AWS 리전
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

# 퍼블릭 루트 도메인 (tfvars로 주입, 하드코딩 금지)
variable "domain_name" {
  description = "Public Route 53 domain name (hosted zone owned by modules/aws/edge)"
  type        = string
}

# CloudFront 배포 + VPC Origin 생성 여부 (internal ALB 준비 후 true)
variable "enable_cloudfront" {
  description = "Whether to provision CloudFront distribution + VPC Origin pointing to the internal LBC ALB"
  type        = bool
  default     = false
}

# LBC가 만든 internal ALB ARN (CloudFront VPC Origin 대상)
variable "internal_alb_arn" {
  description = "Internal ALB ARN managed by AWS Load Balancer Controller (looked up or passed via tfvars)"
  type        = string
  default     = ""
}

# Route 53 Primary 헬스체크 경로
variable "health_check_path" {
  description = "Path for Route 53 primary health check"
  type        = string
  default     = "/dr-health"
}

# Route 53 페일오버 레코드 생성 여부 (Primary/Secondary 엣지 준비 후)
variable "enable_failover_dns" {
  description = "Whether to create Route 53 failover records once Primary/Secondary edges are ready"
  type        = bool
  default     = false
}

# CloudFront 미사용 시 PRIMARY 레코드 대체 LB DNS
variable "primary_lb_dns_name" {
  description = "Fallback primary LB DNS name when enable_cloudfront = false"
  type        = string
  default     = ""
}

# CloudFront 미사용 시 대체 LB Hosted Zone ID
variable "primary_lb_zone_id" {
  description = "Fallback primary LB hosted zone ID when enable_cloudfront = false"
  type        = string
  default     = ""
}

# GCP DR 외부 LB 고정 IP (SECONDARY 레코드 대상)
variable "secondary_lb_ip" {
  description = "GCP External LB static IP for DR notice/failover secondary record (passed via tfvars)"
  type        = string
  default     = ""
}

# GCP 인증서 DNS 인증 CNAME 이름 (gcp-prod traffic 출력, 선택)
variable "gcp_cert_dns_auth_record_name" {
  description = "Optional GCP Certificate Manager DNS authorization CNAME record name (wired from module.traffic in envs/gcp-prod)"
  type        = string
  default     = ""
}

# GCP 인증서 DNS 인증 CNAME 값 (gcp-prod traffic 출력, 선택)
variable "gcp_cert_dns_auth_record_value" {
  description = "Optional GCP Certificate Manager DNS authorization CNAME record value (wired from module.traffic in envs/gcp-prod)"
  type        = string
  default     = ""
}

# SNS 알림 구독 이메일 (tfvars로 주입, 하드코딩 금지)
variable "alert_email_endpoints" {
  description = "Email addresses subscribed to SNS alert topics (provided via terraform.tfvars, never hardcoded)"
  type        = list(string)
  default     = []
}

# ALB 5xx 알람 생성 여부
variable "enable_alb_5xx_alarm" {
  description = "Whether to create a CloudWatch alarm for ALB 5xx errors"
  type        = bool
  default     = false
}

# CloudWatch ALB 지표 차원용 ARN 접미사
variable "alb_arn_suffix" {
  description = "ALB ARN suffix dimension for CloudWatch (e.g., app/vetcore-aws-prod-pub-web-alb/0000000000000000)"
  type        = string
  default     = ""
}

# ALB 5xx 알람 임계치 (분당 합계)
variable "alb_5xx_threshold" {
  description = "Sum of ALB 5xx responses per minute that triggers the alarm"
  type        = number
  default     = 5
}

# 퍼블릭 Hosted Zone ID (module.edge에서 배선)
variable "route53_zone_id" {
  description = "Route 53 public hosted zone ID (wired from module.edge.route53_zone_id in envs/aws-prod)"
  type        = string
}
