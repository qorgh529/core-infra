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

variable "irsa_service_accounts" {
  description = "Map of IRSA role key to Kubernetes namespace:serviceaccount subject"
  type        = map(string)
  default = {
    lbc        = "kube-system:aws-load-balancer-controller"
    keda       = "keda:keda-operator"
    karpenter  = "kube-system:karpenter"
    eso        = "external-secrets:external-secrets"
    monitoring = "monitoring:vetcore-monitoring"
  }
}
