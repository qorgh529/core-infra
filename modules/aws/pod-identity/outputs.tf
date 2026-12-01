# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# 컴포넌트별 Pod Identity 역할 ARN 맵
output "pod_identity_role_arns" {
  description = "Map of EKS Pod Identity IAM role ARNs keyed by component (lbc, karpenter, eso, db_backup, monitoring, fluent_bit)"
  value       = { for k, r in aws_iam_role.pod_identity : k => r.arn }
}

# 컴포넌트별 Pod Identity 연결 ID 맵
output "pod_identity_association_ids" {
  description = "Map of EKS Pod Identity association IDs keyed by component"
  value       = { for k, a in aws_eks_pod_identity_association.this : k => a.association_id }
}

# Karpenter 노드 액세스 엔트리 ARN
output "karpenter_access_entry_arn" {
  description = "EKS Access Entry ARN for Karpenter EC2 nodes"
  value       = aws_eks_access_entry.karpenter_node.access_entry_arn
}

# Grafana CloudWatch 읽기 Pod Identity 역할 ARN
output "monitoring_role_arn" {
  description = "EKS Pod Identity IAM role ARN for Grafana CloudWatch ReadOnly"
  value       = aws_iam_role.pod_identity["monitoring"].arn
}

# Fluent Bit Pod Identity 역할 ARN
output "fluent_bit_role_arn" {
  description = "EKS Pod Identity IAM role ARN for Fluent Bit CloudWatch Logs write"
  value       = aws_iam_role.pod_identity["fluent_bit"].arn
}
