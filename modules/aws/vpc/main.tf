# [main.tf] 이 디렉터리의 핵심 리소스 정의

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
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

# AZ 이름 끝 글자(a, c) 추출 — 서브넷 이름 접미사용
locals {
  az_suffixes = [for az in var.availability_zones : substr(az, length(az) - 1, 1)]
}

# VetCore Primary VPC (DNS 호스트명/지원 활성 — EKS·VPC 엔드포인트 요건)
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.vpc
  })
}

# 퍼블릭 서브넷 인터넷 출입용 IGW
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.igw
  })
}

# AZ별 퍼블릭 서브넷 (NAT·퍼블릭 LB 배치)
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

# AZ별 프라이빗 앱 서브넷 (EKS 노드/파드, internal-elb·karpenter discovery 태그)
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

# AZ별 프라이빗 DB 서브넷 (RDS 전용)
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

# NAT 게이트웨이용 고정 EIP
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.nat_eip_a
  })

  depends_on = [aws_internet_gateway.this]
}

# 프라이빗 서브넷 아웃바운드용 NAT 게이트웨이
resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.natgw_a
  })

  depends_on = [aws_internet_gateway.this]
}

# 퍼블릭 라우트 테이블 (0.0.0.0/0 → IGW)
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

# 퍼블릭 서브넷 ↔ 퍼블릭 라우트 테이블 연결
resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# 프라이빗 라우트 테이블 (0.0.0.0/0 → NAT, VPN 경로는 VGW 전파로 추가)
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

# 프라이빗 앱 서브넷 ↔ 프라이빗 라우트 테이블 연결
resource "aws_route_table_association" "private_app" {
  count = length(aws_subnet.private_app)

  subnet_id      = aws_subnet.private_app[count.index].id
  route_table_id = aws_route_table.private.id
}

# 프라이빗 DB 서브넷 ↔ 프라이빗 라우트 테이블 연결
resource "aws_route_table_association" "private_db" {
  count = length(aws_subnet.private_db)

  subnet_id      = aws_subnet.private_db[count.index].id
  route_table_id = aws_route_table.private.id
}

# Virtual Private Gateway owned by vpc root (governance 3.1); VPN connections live in modules/aws/vpn
# 가상 프라이빗 게이트웨이(VGW) — VPN 연결 자체는 modules/aws/vpn이 생성
resource "aws_vpn_gateway" "this" {
  vpc_id          = aws_vpc.this.id
  amazon_side_asn = var.amazon_side_asn

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.vgw
  })
}

# ---------- Management EC2 (SSM Session Manager Only, No SSH Port 22) ----------
# 최신 Amazon Linux 2023 AMI ID를 SSM 공개 파라미터로 조회 (AMI 하드코딩 방지)
data "aws_ssm_parameter" "al2023_ami" {
  count = var.enable_mgmt_ec2 ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# 관리 EC2가 역할을 맡도록 하는 신뢰 정책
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

# 관리 EC2 IAM 역할 (SSM 접속 전용)
resource "aws_iam_role" "mgmt_ec2" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  name               = module.naming.names.ec2_mgmt_role
  assume_role_policy = data.aws_iam_policy_document.mgmt_ec2_assume[0].json

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ec2_mgmt_role
  })
}

# AmazonSSMManagedInstanceCore 연결 — SSH 없이 Session Manager로 접속
resource "aws_iam_role_policy_attachment" "mgmt_ec2_ssm" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  role       = aws_iam_role.mgmt_ec2[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# 관리 EC2 인스턴스 프로파일
resource "aws_iam_instance_profile" "mgmt_ec2" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  name = module.naming.names.ec2_mgmt_role
  role = aws_iam_role.mgmt_ec2[0].name

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ec2_mgmt_role
  })
}

# 관리 EC2 보안그룹: 인바운드 없음(22번 포트 미개방)
resource "aws_security_group" "mgmt_ec2" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  name        = module.naming.names.ec2_mgmt_sg
  description = "SSM-only private management EC2 (no inbound SSH)"
  vpc_id      = aws_vpc.this.id

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ec2_mgmt_sg
  })
}

# 관리 EC2 아웃바운드 허용 (SSM·패키지·DB 점검)
resource "aws_vpc_security_group_egress_rule" "mgmt_ec2_all" {
  count = var.enable_mgmt_ec2 ? 1 : 0

  security_group_id = aws_security_group.mgmt_ec2[0].id
  description       = "Allow outbound HTTPS/SSM/DB troubleshooting via NAT and VPN"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# 프라이빗 관리 EC2 (enable_mgmt_ec2로 생성 여부 제어, 미사용 시 중지)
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
# DR 장애 주입 리허설용 차단 도메인 목록
resource "aws_route53_resolver_firewall_domain_list" "rds_block" {
  name    = "${module.naming.names.dnsfw_rds}-domains"
  domains = var.dns_firewall_blocked_domains

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = "${module.naming.names.dnsfw_rds}-domains"
  })
}

# DNS Firewall 규칙 그룹 — 기본은 VPC에 미연결, 리허설 때만 수동 연결
resource "aws_route53_resolver_firewall_rule_group" "rds_block" {
  name = module.naming.names.dnsfw_rds

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.dnsfw_rds
  })
}

# 차단 목록에 대해 BLOCK 동작을 지정하는 규칙
resource "aws_route53_resolver_firewall_rule" "rds_block" {
  name                    = "block-rds-for-dr-rehearsal"
  action                  = "BLOCK"
  block_response          = "NXDOMAIN"
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.rds_block.id
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.rds_block.id
  priority                = 100
}
