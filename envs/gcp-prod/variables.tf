# envs/gcp-prod root inputs: union of all modules/gcp/* inputs that are NOT wired between modules.
# Values come from the state bucket tfvars (see README); never commit real *.tfvars.

variable "enable_cluster_resources" {
  description = "2-Phase toggle. false (Phase 1): provision base infra before the manually created GKE cluster exists. true (Phase 2): provision cluster-dependent resources (GKE NEG lookup + LB backend service) after manual cluster creation."
  type        = bool
  default     = false
}

variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

variable "wif_pool_name" {
  description = "Workload Identity Pool full resource name (wired from module.bootstrap in envs/gcp-prod)"
  type        = string
}

variable "github_org" {
  description = "GitHub organization name"
  type        = string
  default     = "bespin-CORE"
}

variable "app_repo_name" {
  description = "GitHub app repository name allowed to push container images"
  type        = string
  default     = "app"
}

variable "keep_image_count" {
  description = "Number of recent image versions to retain"
  type        = number
  default     = 20
}

variable "app_subnet_cidr" {
  description = "Primary CIDR block for GKE/app subnet (provided via tfvars, never hardcoded)"
  type        = string
}

variable "gke_pods_cidr" {
  description = "Secondary CIDR range for GKE pods"
  type        = string
}

variable "gke_services_cidr" {
  description = "Secondary CIDR range for GKE services"
  type        = string
}

variable "psa_cidr" {
  description = "Reserved CIDR range for Private Services Access (Cloud SQL)"
  type        = string
}

variable "gcp_zone" {
  description = "GCP zone for the private management VM"
  type        = string
  default     = "asia-northeast3-a"
}

variable "enable_mgmt_vm" {
  description = "Whether to provision the private IAP-only management VM"
  type        = bool
  default     = true
}

variable "mgmt_vm_machine_type" {
  description = "Machine type for the private management VM"
  type        = string
  default     = "e2-micro"
}

variable "mgmt_vm_desired_status" {
  description = "Desired power state for management VM (TERMINATED during normal operation to save cost)"
  type        = string
  default     = "TERMINATED"

  validation {
    condition     = contains(["RUNNING", "TERMINATED"], var.mgmt_vm_desired_status)
    error_message = "mgmt_vm_desired_status must be RUNNING or TERMINATED."
  }
}

variable "gcp_asn" {
  description = "GCP Cloud Router BGP ASN (must differ from AWS ASN)"
  type        = number
}

variable "aws_asn" {
  description = "AWS Virtual Private Gateway BGP ASN"
  type        = number
}

variable "vpn_tunnel_count" {
  description = "Total VPN tunnels: 2 (default) or 4 (99.99% SLA)"
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 4], var.vpn_tunnel_count)
    error_message = "vpn_tunnel_count must be 2 or 4."
  }
}

variable "enable_tunnels" {
  description = "Stage 1: false (create HA VPN GW & Router). Stage 2: true (after modules/aws/vpn creates tunnel IPs & PSKs)."
  type        = bool
  default     = false
}

variable "tunnel_inside_cidrs" {
  description = "BGP inside /30 CIDRs matching modules/aws/vpn (AWS uses .1, GCP uses .2)"
  type        = list(string)
  default     = []
}

variable "aws_tunnel_addresses" {
  description = "AWS VPN tunnel outside IP addresses (passed via tfvars in stage 2)"
  type        = list(string)
  default     = []
}

variable "aws_tunnel_psks" {
  description = "AWS VPN tunnel PSKs (pass via TF_VAR_aws_tunnel_psks, never commit)"
  type        = list(string)
  default     = []
  sensitive   = true
}

variable "enable_workload_identity_bindings" {
  description = "Enable GKE Workload Identity IAM bindings (requires GKE workload pool active in project)"
  type        = bool
  default     = true
}

variable "eso_k8s_subject" {
  description = "Kubernetes namespace/serviceaccount for ESO Workload Identity"
  type        = string
  default     = "external-secrets/external-secrets"
}

variable "grafana_k8s_subject" {
  description = "Kubernetes namespace/serviceaccount for central Grafana Workload Identity"
  type        = string
  default     = "monitoring/grafana"
}

variable "cloudsql_tier" {
  description = "Cloud SQL machine tier for Pilot Light standby"
  type        = string
  default     = "db-custom-1-3840"
}

variable "cloudsql_disk_size_gb" {
  description = "Cloud SQL disk size in GB"
  type        = number
  default     = 20
}

variable "deletion_protection" {
  description = "Enable Cloud SQL deletion protection"
  type        = bool
  default     = true
}

variable "dump_bucket_suffix" {
  description = "Optional suffix if dump GCS bucket name collides globally"
  type        = string
  default     = ""
}

variable "enable_dms" {
  description = "Enable DMS connection profiles and migration job (set true only after modules/aws/db runbook completes; do not re-apply while replicating)"
  type        = bool
  default     = false
}

variable "rds_source_host" {
  description = "AWS RDS private hostname/IP reachable over VPN (passed via tfvars when enable_dms = true)"
  type        = string
  default     = ""
}

variable "rds_source_port" {
  description = "AWS RDS MySQL port"
  type        = number
  default     = 3306
}

variable "dms_source_username" {
  description = "Least-privilege DMS replication username on AWS RDS"
  type        = string
  default     = "dms_repl"
}

variable "dms_source_password" {
  description = "DMS replication password (pass via TF_VAR_dms_source_password, never commit)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "dms_lag_threshold_seconds" {
  description = "Cloud SQL DMS replication lag threshold in seconds (seconds_behind_master)"
  type        = number
  default     = 300
}

variable "dump_retention_days" {
  description = "Days to keep live DR dump objects in the GCS dump bucket"
  type        = number
  default     = 14
}

variable "dump_noncurrent_retention_days" {
  description = "Days to keep noncurrent (overwritten/deleted) dump object versions"
  type        = number
  default     = 7
}

variable "aws_account_id" {
  description = "AWS account ID trusted by the backup WIF provider (empty disables WIF pool/provider)"
  type        = string
  default     = ""

  validation {
    condition     = var.aws_account_id == "" || can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be empty or a 12-digit AWS account ID."
  }
}

variable "eks_backup_role_name" {
  description = "AWS IAM role name used by the EKS mysqldump/restore pods (modules/aws/pod-identity output db_backup)"
  type        = string
  default     = "vetcore-aws-prod-sec-app-iam-dbbackup"
}

variable "notice_bucket_suffix" {
  description = "Optional suffix if the default notice GCS bucket name collides globally"
  type        = string
  default     = ""
}

variable "enable_https_cert" {
  description = "Whether to provision Certificate Manager DNS authorization, certificate, map, and HTTPS forwarding rule"
  type        = bool
  default     = false
}

variable "domain_name" {
  description = "Public root domain name for Certificate Manager (e.g., vetcore.example.com)"
  type        = string
  default     = ""
}

variable "gke_neg_name" {
  description = "Existing GKE-managed Network Endpoint Group name (looked up via data source only; never created by Terraform)"
  type        = string
  default     = ""
}

variable "alert_email_addresses" {
  description = "Email addresses for Cloud Monitoring notification channels (provided via tfvars, never hardcoded)"
  type        = list(string)
  default     = []
}

variable "enable_uptime_check" {
  description = "Whether to create the DR notice page Uptime Check and alert policy"
  type        = bool
  default     = false
}

variable "uptime_check_host" {
  description = "Hostname for DR notice page Uptime Check (e.g., dr.vetcore.example.com)"
  type        = string
  default     = ""
}

variable "uptime_check_path" {
  description = "HTTP path probed by the DR Uptime Check"
  type        = string
  default     = "/"
}
