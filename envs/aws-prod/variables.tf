# envs/aws-prod root inputs: union of all modules/aws/* inputs that are NOT wired between modules.
# Values come from the state bucket tfvars (see README); never commit real *.tfvars.

variable "enable_cluster_resources" {
  description = "2-Phase toggle. false (Phase 1): provision base infra before the manually created EKS cluster exists. true (Phase 2): provision cluster-dependent resources (EKS Pod Identity associations/roles + Karpenter access entry) after manual cluster creation."
  type        = bool
  default     = false
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "image_retention_count" {
  description = "Number of recent images to retain per ECR repository"
  type        = number
  default     = 20
}

variable "github_org" {
  description = "GitHub organization name for OIDC trust"
  type        = string
  default     = "bespin-CORE"
}

variable "app_repo_name" {
  description = "GitHub app repository name allowed to push images"
  type        = string
  default     = "app"
}

variable "availability_zones" {
  description = "List of Availability Zones (e.g., ap-northeast-2a, ap-northeast-2c)"
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c"]
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC (provided via terraform.tfvars, never hardcoded)"
  type        = string
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets matching availability_zones order"
  type        = list(string)
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private EKS/app subnets matching availability_zones order"
  type        = list(string)
}

variable "private_db_subnet_cidrs" {
  description = "CIDR blocks for private RDS/DB subnets matching availability_zones order"
  type        = list(string)
}

variable "amazon_side_asn" {
  description = "BGP ASN for AWS Virtual Private Gateway (must differ from GCP Cloud Router ASN)"
  type        = number
}

variable "enable_mgmt_ec2" {
  description = "Whether to provision the private SSM-only management EC2 instance (stop after maintenance)"
  type        = bool
  default     = true
}

variable "mgmt_instance_type" {
  description = "EC2 instance type for private management host"
  type        = string
  default     = "t3.micro"
}

variable "dns_firewall_blocked_domains" {
  description = "Domains blocked by DNS Firewall rule group during DR fault injection rehearsal (not attached to VPC by default)"
  type        = list(string)
  default     = ["rds.ap-northeast-2.amazonaws.com."]
}

variable "vpn_tunnel_count" {
  description = "Total VPN tunnels: 2 (default, 1 CGW + 1 VPN) or 4 (99.99% SLA, 2 CGW + 2 VPN)"
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 4], var.vpn_tunnel_count)
    error_message = "vpn_tunnel_count must be 2 or 4."
  }
}

variable "gcp_asn" {
  description = "GCP Cloud Router BGP ASN (must differ from AWS VGW ASN)"
  type        = number
}

variable "gcp_havpn_interface_ips" {
  description = "GCP HA VPN Gateway public interface IPs (1 IP for 2 tunnels, 2 IPs for 4 tunnels; passed via tfvars)"
  type        = list(string)

  validation {
    condition     = length(var.gcp_havpn_interface_ips) >= 1 && length(var.gcp_havpn_interface_ips) <= 2
    error_message = "gcp_havpn_interface_ips must contain 1 IP (2 tunnels) or 2 IPs (4 tunnels)."
  }
}

variable "tunnel_inside_cidrs" {
  description = "BGP inside /30 CIDRs for each tunnel (2 entries for 2 tunnels, 4 entries for 4 tunnels)"
  type        = list(string)

  validation {
    condition     = length(var.tunnel_inside_cidrs) == 2 || length(var.tunnel_inside_cidrs) == 4
    error_message = "tunnel_inside_cidrs must contain 2 or 4 /30 CIDR blocks."
  }
}

variable "domain_name" {
  description = "Public root domain name (provided via terraform.tfvars, never hardcoded)"
  type        = string
}

variable "use_vpc_origin_sg" {
  description = "Stage 4-1: false (CloudFront prefix list). Stage 19 re-apply: true (strictly CloudFront VPC Origin SG)."
  type        = bool
  default     = false
}

variable "vpc_origin_security_group_id" {
  description = "CloudFront VPC Origin security group ID (required when use_vpc_origin_sg = true in stage 19)"
  type        = string
  default     = ""
}

variable "eks_cluster_name" {
  description = "Manually created EKS cluster name (looked up via data source)"
  type        = string
  default     = "vetcore-aws-prod-pri-app-eks"
}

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

variable "gcp_psa_cidr" {
  description = "GCP Private Services Access CIDR for DMS replication to RDS 3306 (passed via tfvars)"
  type        = string
  default     = ""
}

variable "eks_cluster_security_group_id" {
  description = "Optional EKS cluster security group ID allowed to access RDS 3306 (can also be attached from modules/aws/was)"
  type        = string
  default     = ""
}

variable "rds_engine_version" {
  description = "Explicit MySQL 8.4 minor version (auto_minor_version_upgrade is disabled per governance 3.1)"
  type        = string
  default     = "8.4.11"
}

variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.small"
}

variable "rds_allocated_storage" {
  description = "Initial allocated storage in GiB"
  type        = number
  default     = 20
}

variable "rds_max_allocated_storage" {
  description = "Maximum autoscaling storage in GiB"
  type        = number
  default     = 50
}

variable "rds_multi_az" {
  description = "Whether to deploy RDS in Multi-AZ mode"
  type        = bool
  default     = false
}

variable "rds_db_name" {
  description = "Initial database schema name"
  type        = string
  default     = "vetcore"
}

variable "rds_username" {
  description = "RDS master username"
  type        = string
  default     = "vetcore_admin"
}

variable "backup_retention_period" {
  description = "Automated backup retention in days (>= 1 required for DMS binlog replication)"
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 1
    error_message = "backup_retention_period must be at least 1 day for DMS continuous replication."
  }
}

variable "deletion_protection" {
  description = "Enable RDS deletion protection"
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot on destroy (should be false in production)"
  type        = bool
  default     = false
}

variable "rds_cpu_alarm_threshold" {
  description = "RDS CPUUtilization alarm threshold (%)"
  type        = number
  default     = 80
}

variable "rds_free_storage_alarm_threshold_bytes" {
  description = "RDS FreeStorageSpace alarm threshold in bytes (default 2 GiB)"
  type        = number
  default     = 2147483648
}

variable "rds_connections_alarm_threshold" {
  description = "RDS DatabaseConnections alarm threshold"
  type        = number
  default     = 100
}

variable "redis_node_type" {
  description = "ElastiCache Valkey(Redis 호환) node type"
  type        = string
  default     = "cache.t3.micro"
}

variable "redis_num_cache_clusters" {
  description = "Number of cache nodes in the replication group"
  type        = number
  default     = 1
}

variable "redis_engine_version" {
  description = "ElastiCache Valkey(Redis 호환) engine version"
  type        = string
  default     = "8.0"
}

variable "enable_cloudfront" {
  description = "Whether to provision CloudFront distribution + VPC Origin pointing to the internal LBC ALB"
  type        = bool
  default     = false
}

variable "internal_alb_arn" {
  description = "Internal ALB ARN managed by AWS Load Balancer Controller (looked up or passed via tfvars)"
  type        = string
  default     = ""
}

variable "health_check_path" {
  description = "Path for Route 53 primary health check"
  type        = string
  default     = "/dr-health"
}

variable "enable_failover_dns" {
  description = "Whether to create Route 53 failover records once Primary/Secondary edges are ready"
  type        = bool
  default     = false
}

variable "primary_lb_dns_name" {
  description = "Fallback primary LB DNS name when enable_cloudfront = false"
  type        = string
  default     = ""
}

variable "primary_lb_zone_id" {
  description = "Fallback primary LB hosted zone ID when enable_cloudfront = false"
  type        = string
  default     = ""
}

variable "secondary_lb_ip" {
  description = "GCP External LB static IP for DR notice/failover secondary record (passed via tfvars)"
  type        = string
  default     = ""
}

variable "gcp_cert_dns_auth_record_name" {
  description = "Optional GCP Certificate Manager DNS authorization CNAME record name (wired from module.traffic in envs/gcp-prod)"
  type        = string
  default     = ""
}

variable "gcp_cert_dns_auth_record_value" {
  description = "Optional GCP Certificate Manager DNS authorization CNAME record value (wired from module.traffic in envs/gcp-prod)"
  type        = string
  default     = ""
}

variable "alert_email_endpoints" {
  description = "Email addresses subscribed to SNS alert topics (provided via terraform.tfvars, never hardcoded)"
  type        = list(string)
  default     = []
}

variable "enable_alb_5xx_alarm" {
  description = "Whether to create a CloudWatch alarm for ALB 5xx errors"
  type        = bool
  default     = false
}

variable "alb_arn_suffix" {
  description = "ALB ARN suffix dimension for CloudWatch (e.g., app/vetcore-aws-prod-pub-web-alb/0000000000000000)"
  type        = string
  default     = ""
}

variable "alb_5xx_threshold" {
  description = "Sum of ALB 5xx responses per minute that triggers the alarm"
  type        = number
  default     = 5
}

variable "enable_vpn" {
  type        = bool
  default     = true
  description = "Whether to provision Site-to-Site VPN resources (set false for AWS-only testing)."
}
