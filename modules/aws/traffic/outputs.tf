output "cloudfront_acm_certificate_arn" {
  description = "Validated us-east-1 ACM certificate ARN for CloudFront"
  value       = aws_acm_certificate_validation.cloudfront.certificate_arn
}

output "cloudfront_distribution_domain_name" {
  description = "CloudFront distribution domain name (null when enable_cloudfront = false)"
  value       = var.enable_cloudfront && var.internal_alb_arn != "" ? aws_cloudfront_distribution.this[0].domain_name : null
}

output "cloudfront_vpc_origin_id" {
  description = "CloudFront VPC Origin ID"
  value       = var.enable_cloudfront && var.internal_alb_arn != "" ? aws_cloudfront_vpc_origin.alb[0].id : null
}

output "primary_health_check_id" {
  description = "Route 53 primary health check ID"
  value       = var.enable_failover_dns ? aws_route53_health_check.primary[0].id : null
}

output "sns_alert_topic_arn" {
  description = "Regional SNS alert topic ARN (pass to modules/aws/db and modules/aws/vpn sns_topic_arn)"
  value       = aws_sns_topic.alert.arn
}

output "sns_alert_topic_us_east_1_arn" {
  description = "us-east-1 SNS alert topic ARN for Route 53 health check alarms"
  value       = var.enable_failover_dns ? aws_sns_topic.alert_us_east_1[0].arn : null
}
