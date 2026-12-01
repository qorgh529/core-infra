# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)
# envs/aws-prod root inputs: union of all modules/aws/* inputs that are NOT wired between modules.
# Values come from the state bucket tfvars (see README); never commit real *.tfvars.

# 2-Phase 토글: false=클러스터 생성 전 기반 리소스만, true=클러스터 연동 리소스까지
variable "enable_cluster_resources" {
  description = "2-Phase toggle. false (Phase 1): provision base infra before the manually created EKS cluster exists. true (Phase 2): provision cluster-dependent resources (EKS Pod Identity associations/roles + Karpenter access entry) after manual cluster creation."
  type        = bool
  default     = false
}

# AWS 리전
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

# ECR 저장소별 보존할 최근 이미지 수
variable "image_retention_count" {
  description = "Number of recent images to retain per ECR repository"
  type        = number
  default     = 20
}

# OIDC/WIF 신뢰 대상 GitHub 조직명
variable "github_org" {
  description = "GitHub organization name for OIDC trust"
  type        = string
  default     = "bespin-CORE"
}

# 이미지 푸시가 허용된 GitHub 앱 저장소 이름
variable "app_repo_name" {
  description = "GitHub app repository name allowed to push images"
  type        = string
  default     = "app"
}

# 사용할 가용 영역 목록 — 서브넷 CIDR 목록과 순서 일치 필요
variable "availability_zones" {
  description = "List of Availability Zones (e.g., ap-northeast-2a, ap-northeast-2c)"
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c"]
}

# VPC CIDR (tfvars로 주입, 하드코딩 금지)
variable "vpc_cidr" {
  description = "CIDR block for the VPC (provided via terraform.tfvars, never hardcoded)"
  type        = string
}

# 퍼블릭 서브넷 CIDR 목록 (AZ 순서)
variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets matching availability_zones order"
  type        = list(string)
}

# 프라이빗 앱(EKS) 서브넷 CIDR 목록 (AZ 순서)
variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private EKS/app subnets matching availability_zones order"
  type        = list(string)
}

# 프라이빗 DB 서브넷 CIDR 목록 (AZ 순서)
variable "private_db_subnet_cidrs" {
  description = "CIDR blocks for private RDS/DB subnets matching availability_zones order"
  type        = list(string)
}

# AWS VGW BGP ASN — GCP Cloud Router ASN과 달라야 함
variable "amazon_side_asn" {
  description = "BGP ASN for AWS Virtual Private Gateway (must differ from GCP Cloud Router ASN)"
  type        = number
}

# SSM 전용 프라이빗 관리 EC2 생성 여부
variable "enable_mgmt_ec2" {
  description = "Whether to provision the private SSM-only management EC2 instance (stop after maintenance)"
  type        = bool
  default     = true
}

# 관리 EC2 인스턴스 타입
variable "mgmt_instance_type" {
  description = "EC2 instance type for private management host"
  type        = string
  default     = "t3.micro"
}

# DR 장애 주입 리허설 시 DNS Firewall로 차단할 도메인 목록
variable "dns_firewall_blocked_domains" {
  description = "Domains blocked by DNS Firewall rule group during DR fault injection rehearsal (not attached to VPC by default)"
  type        = list(string)
  default     = ["rds.ap-northeast-2.amazonaws.com."]
}

# VPN 터널 수: 2(기본) 또는 4(99.99% SLA)
variable "vpn_tunnel_count" {
  description = "Total VPN tunnels: 2 (default, 1 CGW + 1 VPN) or 4 (99.99% SLA, 2 CGW + 2 VPN)"
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 4], var.vpn_tunnel_count)
    error_message = "vpn_tunnel_count must be 2 or 4."
  }
}

# GCP Cloud Router BGP ASN — AWS ASN과 달라야 함
variable "gcp_asn" {
  description = "GCP Cloud Router BGP ASN (must differ from AWS VGW ASN)"
  type        = number
}

# GCP HA VPN 인터페이스 공인 IP (2터널=1개, 4터널=2개)
variable "gcp_havpn_interface_ips" {
  description = "GCP HA VPN Gateway public interface IPs (1 IP for 2 tunnels, 2 IPs for 4 tunnels; passed via tfvars)"
  type        = list(string)

  validation {
    condition     = length(var.gcp_havpn_interface_ips) >= 1 && length(var.gcp_havpn_interface_ips) <= 2
    error_message = "gcp_havpn_interface_ips must contain 1 IP (2 tunnels) or 2 IPs (4 tunnels)."
  }
}

# 터널별 BGP inside /30 CIDR (AWS .1 / GCP .2)
variable "tunnel_inside_cidrs" {
  description = "BGP inside /30 CIDRs for each tunnel (2 entries for 2 tunnels, 4 entries for 4 tunnels)"
  type        = list(string)

  validation {
    condition     = length(var.tunnel_inside_cidrs) == 2 || length(var.tunnel_inside_cidrs) == 4
    error_message = "tunnel_inside_cidrs must contain 2 or 4 /30 CIDR blocks."
  }
}

# 퍼블릭 루트 도메인 (tfvars로 주입, 하드코딩 금지)
variable "domain_name" {
  description = "Public root domain name (provided via terraform.tfvars, never hardcoded)"
  type        = string
}

# ALB 인바운드 소스 전환: false=CloudFront Prefix List(4-1단계), true=VPC Origin SG(19단계)
variable "use_vpc_origin_sg" {
  description = "Stage 4-1: false (CloudFront prefix list). Stage 19 re-apply: true (strictly CloudFront VPC Origin SG)."
  type        = bool
  default     = false
}

# CloudFront VPC Origin SG ID (use_vpc_origin_sg=true 시 필수)
variable "vpc_origin_security_group_id" {
  description = "CloudFront VPC Origin security group ID (required when use_vpc_origin_sg = true in stage 19)"
  type        = string
  default     = ""
}

# 수동 생성한 EKS 클러스터 이름 (data source로 조회)
variable "eks_cluster_name" {
  description = "Manually created EKS cluster name (looked up via data source)"
  type        = string
  default     = "vetcore-aws-prod-pri-app-eks"
}

# Pod Identity 역할 키 → namespace:serviceaccount 매핑
variable "pod_identity_service_accounts" {
  description = "Map of Pod Identity role key to Kubernetes namespace:serviceaccount"
  type        = map(string)
  default = {
    lbc        = "kube-system:aws-load-balancer-controller"
    karpenter  = "kube-system:karpenter"
    eso        = "external-secrets:external-secrets"
    db_backup  = "vetcore:db-backup"
    monitoring = "monitoring:grafana"
    fluent_bit = "monitoring:fluent-bit"
  }

  validation {
    condition     = alltrue([for k in ["lbc", "karpenter", "eso", "db_backup", "monitoring", "fluent_bit"] : contains(keys(var.pod_identity_service_accounts), k) && length(split(":", lookup(var.pod_identity_service_accounts, k, ""))) == 2])
    error_message = "pod_identity_service_accounts must define lbc, karpenter, eso, db_backup, monitoring, fluent_bit as namespace:serviceaccount."
  }
}

# GCP PSA 대역 — RDS 3306 인바운드 허용(DMS 복제)
variable "gcp_psa_cidr" {
  description = "GCP Private Services Access CIDR for DMS replication to RDS 3306 (passed via tfvars)"
  type        = string
  default     = ""
}

# RDS/Redis 접근을 허용할 EKS 클러스터 보안그룹 ID (선택)
variable "eks_cluster_security_group_id" {
  description = "Optional EKS cluster security group ID allowed to access RDS 3306 (can also be attached from modules/aws/was)"
  type        = string
  default     = ""
}

# MySQL 8.4 마이너 버전 명시 (자동 마이너 업그레이드 비활성)
variable "rds_engine_version" {
  description = "Explicit MySQL 8.4 minor version (auto_minor_version_upgrade is disabled per governance 3.1)"
  type        = string
  default     = "8.4.11"
}

# RDS 인스턴스 클래스
variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.small"
}

# RDS 초기 스토리지(GiB)
variable "rds_allocated_storage" {
  description = "Initial allocated storage in GiB"
  type        = number
  default     = 20
}

# RDS 스토리지 자동 확장 상한(GiB)
variable "rds_max_allocated_storage" {
  description = "Maximum autoscaling storage in GiB"
  type        = number
  default     = 50
}

# RDS Multi-AZ 배포 여부
variable "rds_multi_az" {
  description = "Whether to deploy RDS in Multi-AZ mode"
  type        = bool
  default     = false
}

# 초기 생성 DB 스키마 이름
variable "rds_db_name" {
  description = "Initial database schema name"
  type        = string
  default     = "vetcore"
}

# RDS 마스터 사용자명
variable "rds_username" {
  description = "RDS master username"
  type        = string
  default     = "vetcore_admin"
}

# RDS 자동 백업 보존 일수 (DMS binlog 복제에 1 이상 필요)
variable "backup_retention_period" {
  description = "Automated backup retention in days (>= 1 required for DMS binlog replication)"
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 1
    error_message = "backup_retention_period must be at least 1 day for DMS continuous replication."
  }
}

# DB 삭제 보호 여부 (운영은 true 유지)
variable "deletion_protection" {
  description = "Enable RDS deletion protection"
  type        = bool
  default     = true
}

# 삭제 시 최종 스냅샷 생략 여부 (운영은 false)
variable "skip_final_snapshot" {
  description = "Skip final snapshot on destroy (should be false in production)"
  type        = bool
  default     = false
}

# RDS CPU 알람 임계치(%)
variable "rds_cpu_alarm_threshold" {
  description = "RDS CPUUtilization alarm threshold (%)"
  type        = number
  default     = 80
}

# RDS 여유 스토리지 알람 임계치(바이트)
variable "rds_free_storage_alarm_threshold_bytes" {
  description = "RDS FreeStorageSpace alarm threshold in bytes (default 2 GiB)"
  type        = number
  default     = 2147483648
}

# RDS 연결 수 알람 임계치
variable "rds_connections_alarm_threshold" {
  description = "RDS DatabaseConnections alarm threshold"
  type        = number
  default     = 100
}

# Valkey 노드 타입
variable "redis_node_type" {
  description = "ElastiCache Valkey(Redis 호환) node type"
  type        = string
  default     = "cache.t3.micro"
}

# 복제 그룹 내 캐시 노드 수
variable "redis_num_cache_clusters" {
  description = "Number of cache nodes in the replication group"
  type        = number
  default     = 1
}

# Valkey 엔진 버전
variable "redis_engine_version" {
  description = "ElastiCache Valkey(Redis 호환) engine version"
  type        = string
  default     = "8.0"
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

# Site-to-Site VPN 생성 여부 (AWS 단독 테스트 시 false)
variable "enable_vpn" {
  type        = bool
  default     = true
  description = "Whether to provision Site-to-Site VPN resources (set false for AWS-only testing)."
}
