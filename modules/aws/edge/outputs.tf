# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# 퍼블릭 Hosted Zone ID (aws/traffic 입력)
output "route53_zone_id" {
  description = "Route 53 public hosted zone ID"
  value       = aws_route53_zone.this.zone_id
}

# 레지스트라 NS 위임에 등록할 네임서버
output "route53_name_servers" {
  description = "Route 53 name servers for registrar NS delegation"
  value       = aws_route53_zone.this.name_servers
}

# origin.<domain> 인증서 ARN (ALB Ingress에 사용)
output "origin_acm_certificate_arn" {
  description = "Validated regional ACM certificate ARN for origin.<domain>"
  value       = aws_acm_certificate_validation.origin.certificate_arn
}

# CloudFront용 ALB SG ID (LBC Ingress 어노테이션에 사용)
output "alb_cf_security_group_id" {
  description = "ALB CloudFront/VPC-Origin security group ID"
  value       = aws_security_group.alb_cf.id
}

# Route 53 헬스체크용 ALB SG ID
output "alb_r53hc_security_group_id" {
  description = "ALB Route 53 health check security group ID"
  value       = aws_security_group.alb_r53hc.id
}
