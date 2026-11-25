output "route53_zone_id" {
  description = "Route 53 public hosted zone ID"
  value       = aws_route53_zone.this.zone_id
}

output "route53_name_servers" {
  description = "Route 53 name servers for registrar NS delegation"
  value       = aws_route53_zone.this.name_servers
}

output "origin_acm_certificate_arn" {
  description = "Validated regional ACM certificate ARN for origin.<domain>"
  value       = aws_acm_certificate_validation.origin.certificate_arn
}

output "alb_cf_security_group_id" {
  description = "ALB CloudFront/VPC-Origin security group ID"
  value       = aws_security_group.alb_cf.id
}

output "alb_r53hc_security_group_id" {
  description = "ALB Route 53 health check security group ID"
  value       = aws_security_group.alb_r53hc.id
}
