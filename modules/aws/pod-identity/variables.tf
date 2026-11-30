variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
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

variable "karpenter_node_role_arn" {
  description = "Karpenter node IAM role ARN (wired from module.iam.karpenter_node_role_arn)"
  type        = string
}

variable "karpenter_interruption_queue_arn" {
  description = "Karpenter interruption SQS queue ARN (wired from module.iam.karpenter_interruption_queue_arn)"
  type        = string
}
