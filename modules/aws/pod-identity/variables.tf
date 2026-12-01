# [variables.tf] 이 디렉터리 전용 입력 변수 (공통 태그·이름 변수는 common_variables.tf에 분리)

# AWS 리전
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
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

# Karpenter 노드 역할 ARN (module.iam에서 배선)
variable "karpenter_node_role_arn" {
  description = "Karpenter node IAM role ARN (wired from module.iam.karpenter_node_role_arn)"
  type        = string
}

# Karpenter 중단 SQS ARN (module.iam에서 배선)
variable "karpenter_interruption_queue_arn" {
  description = "Karpenter interruption SQS queue ARN (wired from module.iam.karpenter_interruption_queue_arn)"
  type        = string
}
