# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# CloudFront용 us-east-1 인증서 ARN
output "cloudfront_acm_certificate_arn" {
  description = "Validated us-east-1 ACM certificate ARN for CloudFront"
  value       = aws_acm_certificate_validation.cloudfront.certificate_arn
}

# CloudFront 도메인 (미생성 시 null)
output "cloudfront_distribution_domain_name" {
  description = "CloudFront distribution domain name (null when enable_cloudfront = false)"
  value       = var.enable_cloudfront && var.internal_alb_arn != "" ? aws_cloudfront_distribution.this[0].domain_name : null
}

# CloudFront VPC Origin ID 출력
output "cloudfront_vpc_origin_id" {
  description = "CloudFront VPC Origin ID"
  value       = var.enable_cloudfront && var.internal_alb_arn != "" ? aws_cloudfront_vpc_origin.alb[0].id : null
}

# Primary 헬스체크 ID
output "primary_health_check_id" {
  description = "Route 53 primary health check ID"
  value       = var.enable_failover_dns ? aws_route53_health_check.primary[0].id : null
}

# 리전 SNS 알림 토픽 ARN (aws/db·vpn 입력)
output "sns_alert_topic_arn" {
  description = "Regional SNS alert topic ARN (pass to modules/aws/db and modules/aws/vpn sns_topic_arn)"
  value       = aws_sns_topic.alert.arn
}

# us-east-1 SNS 알림 토픽 ARN
output "sns_alert_topic_us_east_1_arn" {
  description = "us-east-1 SNS alert topic ARN for Route 53 health check alarms"
  value       = var.enable_failover_dns ? aws_sns_topic.alert_us_east_1[0].arn : null
}
