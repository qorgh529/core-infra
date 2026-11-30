# ---------- us-east-1 ACM Certificate for CloudFront ----------
resource "aws_acm_certificate" "cloudfront" {
  provider = aws.us_east_1

  domain_name               = var.domain_name
  subject_alternative_names = ["www.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(module.naming.tier_tags["web"], {
    Name = module.naming.names.acm_cf
  })
}

resource "aws_route53_record" "cf_acm_validation" {
  for_each = {
    for dvo in aws_acm_certificate.cloudfront.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  zone_id         = var.route53_zone_id
  name            = each.value.name
  type            = each.value.type
  ttl             = 60
  records         = [each.value.record]
}

resource "aws_acm_certificate_validation" "cloudfront" {
  provider = aws.us_east_1

  certificate_arn         = aws_acm_certificate.cloudfront.arn
  validation_record_fqdns = [for record in aws_route53_record.cf_acm_validation : record.fqdn]
}

# ---------- CloudFront VPC Origin + Distribution ----------
resource "aws_cloudfront_vpc_origin" "alb" {
  count = var.enable_cloudfront && var.internal_alb_arn != "" ? 1 : 0

  vpc_origin_endpoint_config {
    name                   = module.naming.names.cf_vpc_origin
    arn                    = var.internal_alb_arn
    http_port              = 80
    https_port             = 443
    origin_protocol_policy = "https-only"

    origin_ssl_protocols {
      items    = ["TLSv1.2"]
      quantity = 1
    }
  }

  tags = merge(module.naming.tier_tags["web"], {
    Name = module.naming.names.cf_vpc_origin
  })
}

resource "aws_cloudfront_distribution" "this" {
  count = var.enable_cloudfront && var.internal_alb_arn != "" ? 1 : 0

  enabled             = true
  is_ipv6_enabled     = true
  comment             = module.naming.names.cloudfront
  aliases             = [var.domain_name]
  price_class         = "PriceClass_200"
  default_root_object = ""

  origin {
    domain_name = "origin.${var.domain_name}"
    origin_id   = "vetcore-alb-vpc-origin"

    vpc_origin_config {
      vpc_origin_id = aws_cloudfront_vpc_origin.alb[0].id
    }

    # Origin domain is origin.<domain> (ALB TLS SNI), so the WAS never sees the
    # viewer host. Inject forwarded headers so redirects target the public domain.
    custom_header {
      name  = "X-Forwarded-Host"
      value = var.domain_name
    }

    custom_header {
      name  = "X-Forwarded-Proto"
      value = "https"
    }

    custom_header {
      name  = "X-Forwarded-Port"
      value = "443"
    }
  }

  default_cache_behavior {
    target_origin_id       = "vetcore-alb-vpc-origin"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    # Managed CachingDisabled + AllViewerExceptHostHeader for dynamic Spring Boot WAS
    cache_policy_id          = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad"
    origin_request_policy_id = "b689b0a8-53d0-40ab-baf2-68738e2966ac"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.cloudfront.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = merge(module.naming.tier_tags["web"], {
    Name = module.naming.names.cloudfront
  })
}

# ---------- Optional GCP Certificate Manager DNS Authorization CNAME ----------
resource "aws_route53_record" "gcp_cert_dns_auth" {
  count = var.gcp_cert_dns_auth_record_name != "" && var.gcp_cert_dns_auth_record_value != "" ? 1 : 0

  allow_overwrite = true
  zone_id         = var.route53_zone_id
  name            = var.gcp_cert_dns_auth_record_name
  type            = "CNAME"
  ttl             = 60
  records         = [var.gcp_cert_dns_auth_record_value]
}

# ---------- Route 53 Health Check & Failover Records ----------
resource "aws_route53_health_check" "primary" {
  count = var.enable_failover_dns ? 1 : 0

  fqdn              = var.enable_cloudfront && var.internal_alb_arn != "" ? aws_cloudfront_distribution.this[0].domain_name : var.primary_lb_dns_name
  port              = 443
  type              = "HTTPS"
  resource_path     = var.health_check_path
  failure_threshold = 3
  request_interval  = 30

  tags = merge(module.naming.tier_tags["web"], {
    Name = module.naming.names.r53_hc_primary
  })
}

resource "aws_route53_record" "primary" {
  count = var.enable_failover_dns ? 1 : 0

  zone_id        = var.route53_zone_id
  name           = var.domain_name
  type           = "A"
  set_identifier = "primary-aws"

  failover_routing_policy {
    type = "PRIMARY"
  }

  health_check_id = aws_route53_health_check.primary[0].id

  alias {
    name                   = var.enable_cloudfront && var.internal_alb_arn != "" ? aws_cloudfront_distribution.this[0].domain_name : var.primary_lb_dns_name
    zone_id                = var.enable_cloudfront && var.internal_alb_arn != "" ? aws_cloudfront_distribution.this[0].hosted_zone_id : var.primary_lb_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "secondary" {
  count = var.enable_failover_dns && var.secondary_lb_ip != "" ? 1 : 0

  zone_id        = var.route53_zone_id
  name           = var.domain_name
  type           = "A"
  ttl            = 60
  set_identifier = "secondary-gcp"

  failover_routing_policy {
    type = "SECONDARY"
  }

  records = [var.secondary_lb_ip]
}

resource "aws_route53_record" "dr_direct" {
  count = var.secondary_lb_ip != "" ? 1 : 0

  zone_id = var.route53_zone_id
  name    = "dr.${var.domain_name}"
  type    = "A"
  ttl     = 60
  records = [var.secondary_lb_ip]
}

# ---------- SNS Alert Topics & CloudWatch Alarms ----------
resource "aws_sns_topic" "alert" {
  name = module.naming.names.sns_alert

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.sns_alert
  })
}

resource "aws_sns_topic_subscription" "alert_email" {
  for_each = toset(var.alert_email_endpoints)

  topic_arn = aws_sns_topic.alert.arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_sns_topic" "alert_us_east_1" {
  provider = aws.us_east_1
  count    = var.enable_failover_dns ? 1 : 0

  name = module.naming.names.sns_alert

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.sns_alert
  })
}

resource "aws_sns_topic_subscription" "alert_email_us_east_1" {
  provider = aws.us_east_1
  for_each = var.enable_failover_dns ? toset(var.alert_email_endpoints) : toset([])

  topic_arn = aws_sns_topic.alert_us_east_1[0].arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_cloudwatch_metric_alarm" "r53_health_check" {
  provider = aws.us_east_1
  count    = var.enable_failover_dns ? 1 : 0

  alarm_name          = module.naming.names.cw_r53hc
  alarm_description   = "Route 53 primary health check failed (us-east-1)"
  namespace           = "AWS/Route53"
  metric_name         = "HealthCheckStatus"
  statistic           = "Minimum"
  period              = 60
  evaluation_periods  = 2
  threshold           = 1
  comparison_operator = "LessThanThreshold"
  treat_missing_data  = "breaching"

  dimensions = {
    HealthCheckId = aws_route53_health_check.primary[0].id
  }

  alarm_actions = [aws_sns_topic.alert_us_east_1[0].arn]
  ok_actions    = [aws_sns_topic.alert_us_east_1[0].arn]

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.cw_r53hc
  })
}

resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  count = var.enable_alb_5xx_alarm && var.alb_arn_suffix != "" ? 1 : 0

  alarm_name          = module.naming.names.cw_alb_5xx
  alarm_description   = "ALB ELB 5xx error count exceeded threshold"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_ELB_5XX_Count"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 3
  threshold           = var.alb_5xx_threshold
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
  }

  alarm_actions = [aws_sns_topic.alert.arn]
  ok_actions    = [aws_sns_topic.alert.arn]

  tags = merge(module.naming.tier_tags["web"], {
    Name = module.naming.names.cw_alb_5xx
  })
}
