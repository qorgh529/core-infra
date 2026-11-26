module "naming" {
  source = "../../naming"

  project       = var.project
  cloud         = "aws"
  env           = var.env
  dr_role       = "primary"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

locals {
  az_suffixes = [for az in var.availability_zones : substr(az, length(az) - 1, 1)]
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.vpc
  })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.igw
  })
}

resource "aws_subnet" "public" {
  count = length(var.availability_zones)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = merge(module.naming.tier_tags["cmn"], {
    Name                                                       = "${module.naming.names.public_subnet_base}-${local.az_suffixes[count.index]}"
    "kubernetes.io/role/elb"                                   = "1"
    "kubernetes.io/cluster/${module.naming.names.eks_cluster}" = "shared"
  })
}

resource "aws_subnet" "private_app" {
  count = length(var.availability_zones)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.private_app_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = merge(module.naming.tier_tags["app"], {
    Name                                                       = "${module.naming.names.app_subnet_base}-${local.az_suffixes[count.index]}"
    "kubernetes.io/role/internal-elb"                          = "1"
    "kubernetes.io/cluster/${module.naming.names.eks_cluster}" = "shared"
    "karpenter.sh/discovery"                                   = module.naming.names.eks_cluster
  })
}

resource "aws_subnet" "private_db" {
  count = length(var.availability_zones)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.private_db_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = merge(module.naming.tier_tags["db"], {
    Name = "${module.naming.names.db_subnet_base}-${local.az_suffixes[count.index]}"
  })
}

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.nat_eip_a
  })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.natgw_a
  })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.public_rt
  })
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.private_rt
  })
}

resource "aws_route_table_association" "private_app" {
  count = length(aws_subnet.private_app)

  subnet_id      = aws_subnet.private_app[count.index].id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_db" {
  count = length(aws_subnet.private_db)

  subnet_id      = aws_subnet.private_db[count.index].id
  route_table_id = aws_route_table.private.id
}

# Virtual Private Gateway owned by vpc root (governance 3.1); VPN connections live in modules/aws/vpn
resource "aws_vpn_gateway" "this" {
  vpc_id          = aws_vpc.this.id
  amazon_side_asn = var.amazon_side_asn

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.vgw
  })
}

# ---------- Management EC2 (SSM Session Manager Only, No SSH Port 22) ----------
data "aws_ssm_parameter" "al2023_ami" {
  count = var.enable_mgmt_ec2 ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_iam_policy_document" "mgmt_ec2_assume" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "mgmt_ec2" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  name               = module.naming.names.ec2_mgmt_role
  assume_role_policy = data.aws_iam_policy_document.mgmt_ec2_assume[0].json

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ec2_mgmt_role
  })
}

resource "aws_iam_role_policy_attachment" "mgmt_ec2_ssm" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  role       = aws_iam_role.mgmt_ec2[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "mgmt_ec2" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  name = module.naming.names.ec2_mgmt_role
  role = aws_iam_role.mgmt_ec2[0].name

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ec2_mgmt_role
  })
}

resource "aws_security_group" "mgmt_ec2" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  name        = module.naming.names.ec2_mgmt_sg
  description = "SSM-only private management EC2 (no inbound SSH)"
  vpc_id      = aws_vpc.this.id

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ec2_mgmt_sg
  })
}

resource "aws_vpc_security_group_egress_rule" "mgmt_ec2_all" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  security_group_id = aws_security_group.mgmt_ec2[0].id
  description       = "Allow outbound HTTPS/SSM/DB troubleshooting via NAT and VPN"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_instance" "mgmt" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  ami                         = data.aws_ssm_parameter.al2023_ami[0].value
  instance_type               = var.mgmt_instance_type
  subnet_id                   = aws_subnet.private_app[0].id
  vpc_security_group_ids      = [aws_security_group.mgmt_ec2[0].id]
  iam_instance_profile        = aws_iam_instance_profile.mgmt_ec2[0].name
  associate_public_ip_address = false

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 20
  }

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ec2_mgmt
  })
}

# ---------- Route 53 Resolver DNS Firewall (DR Fault Injection — NOT attached to VPC by default) ----------
resource "aws_route53_resolver_firewall_domain_list" "rds_block" {
  name    = "${module.naming.names.dnsfw_rds}-domains"
  domains = var.dns_firewall_blocked_domains

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = "${module.naming.names.dnsfw_rds}-domains"
  })
}

resource "aws_route53_resolver_firewall_rule_group" "rds_block" {
  name = module.naming.names.dnsfw_rds

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.dnsfw_rds
  })
}

resource "aws_route53_resolver_firewall_rule" "rds_block" {
  name                    = "block-rds-for-dr-rehearsal"
  action                  = "BLOCK"
  block_response          = "NXDOMAIN"
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.rds_block.id
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.rds_block.id
  priority                = 100
}
