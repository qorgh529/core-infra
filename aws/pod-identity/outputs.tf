output "pod_identity_role_arns" {
  description = "Map of EKS Pod Identity IAM role ARNs keyed by component (lbc, karpenter, eso, db_backup)"
  value       = { for k, r in aws_iam_role.pod_identity : k => r.arn }
}

output "pod_identity_association_ids" {
  description = "Map of EKS Pod Identity association IDs keyed by component"
  value       = { for k, a in aws_eks_pod_identity_association.this : k => a.association_id }
}

output "karpenter_access_entry_arn" {
  description = "EKS Access Entry ARN for Karpenter EC2 nodes"
  value       = aws_eks_access_entry.karpenter_node.access_entry_arn
}
