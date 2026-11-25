output "irsa_role_arns" {
  description = "Map of IRSA IAM role ARNs keyed by component (lbc, keda, karpenter, eso, monitoring)"
  value       = { for k, r in aws_iam_role.irsa : k => r.arn }
}

output "eks_oidc_provider_arn" {
  description = "EKS OIDC provider ARN looked up from manually created cluster"
  value       = data.aws_iam_openid_connect_provider.eks.arn
}

output "karpenter_access_entry_arn" {
  description = "EKS Access Entry ARN for Karpenter EC2 nodes"
  value       = aws_eks_access_entry.karpenter_node.access_entry_arn
}
