data "aws_vpc" "this" {
  id = var.vpc_id
}

data "aws_ec2_managed_prefix_list" "cloudfront" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

# Public Hosted Zone protected against accidental deletion (2nd mentoring feedback)
resource "aws_route53_zone" "this" {
  name    = var.domain_name
  comment = "VetCore public hosted zone (NS delegation required at registrar)"

  lifecycle {
    prevent_destroy = true
  }

  tags = merge(module.naming.tier_tags["web"], {
    Name = "${module.naming.prefix}-pub-web-r53-zone"
  })
}

# Regional ACM certificate for origin.<domain> (ALB TLS termination)
resource "aws_acm_certificate" "origin" {
  domain_name               = local.origin_domain
  subject_alternative_names = ["dev.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(module.naming.tier_tags["web"], {
    Name = module.naming.names.acm_alb
  })
}

resource "aws_route53_record" "origin_acm_validation" {
  for_each = {
    for dvo in aws_acm_certificate.origin.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  zone_id         = aws_route53_zone.this.zone_id
  name            = each.value.name
  type            = each.value.type
  ttl             = 60
  records         = [each.value.record]
}

resource "aws_acm_certificate_validation" "origin" {
  certificate_arn         = aws_acm_certificate.origin.arn
  validation_record_fqdns = [for record in aws_route53_record.origin_acm_validation : record.fqdn]
}

# ALB Security Group: Stage 4-1 uses CloudFront Prefix List; Stage 19 switches strictly to VPC Origin SG
resource "aws_security_group" "alb_cf" {
  name        = module.naming.names.alb_sg_cf
  description = "ALB ingress from CloudFront (prefix list in stage 1, VPC origin SG in stage 19)"
  vpc_id      = data.aws_vpc.this.id

  tags = merge(module.naming.tier_tags["web"], {
    Name = module.naming.names.alb_sg_cf
  })
}

resource "aws_vpc_security_group_ingress_rule" "alb_from_cf_prefix_list" {
  count = var.use_vpc_origin_sg ? 0 : 1

  security_group_id = aws_security_group.alb_cf.id
  description       = "HTTPS 443 from CloudFront origin-facing managed prefix list (stage 1)"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  prefix_list_id    = data.aws_ec2_managed_prefix_list.cloudfront.id
}

resource "aws_vpc_security_group_ingress_rule" "alb_from_vpc_origin_sg" {
  count = var.use_vpc_origin_sg && var.vpc_origin_security_group_id != "" ? 1 : 0

  security_group_id            = aws_security_group.alb_cf.id
  description                  = "HTTPS 443 strictly from CloudFront VPC Origin SG (stage 19)"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = var.vpc_origin_security_group_id
}

resource "aws_vpc_security_group_egress_rule" "alb_to_vpc" {
  security_group_id = aws_security_group.alb_cf.id
  description       = "Allow ALB outbound traffic to VPC targets"
  ip_protocol       = "-1"
  cidr_ipv4         = data.aws_vpc.this.cidr_block
}

# Dedicated SG for Route 53 Health Check origin probing (separated from CloudFront SG)
resource "aws_security_group" "alb_r53hc" {
  name        = module.naming.names.alb_sg_r53hc
  description = "Dedicated security group for Route 53 health check origin access"
  vpc_id      = data.aws_vpc.this.id

  tags = merge(module.naming.tier_tags["web"], {
    Name = module.naming.names.alb_sg_r53hc
  })
}
