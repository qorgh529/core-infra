# [outputs.tf] 다른 모듈·운영자가 참조하는 출력값 (envs 루트에서 다른 모듈 입력으로 배선됨)

# EKS 클러스터 역할 ARN (클러스터 수동 생성 시 입력)
output "eks_cluster_role_arn" {
  description = "IAM role ARN for manual EKS cluster creation"
  value       = aws_iam_role.eks_cluster.arn
}

# system MNG 노드 역할 ARN
output "eks_node_role_arn" {
  description = "IAM role ARN for EKS managed node group (system)"
  value       = aws_iam_role.eks_node.arn
}

# Karpenter 노드 역할 ARN (pod-identity 입력)
output "karpenter_node_role_arn" {
  description = "IAM role ARN for Karpenter-provisioned EC2 nodes"
  value       = aws_iam_role.karpenter_node.arn
}

# Karpenter EC2NodeClass 인스턴스 프로파일 이름
output "karpenter_node_instance_profile_name" {
  description = "IAM instance profile name for Karpenter EC2NodeClass"
  value       = aws_iam_instance_profile.karpenter_node.name
}

# Karpenter 중단 SQS 이름 (Helm 값 settings.interruptionQueue)
output "karpenter_interruption_queue_name" {
  description = "SQS queue name for Karpenter interruption handling"
  value       = aws_sqs_queue.karpenter_interruption.name
}

# Karpenter 중단 SQS ARN (pod-identity 입력)
output "karpenter_interruption_queue_arn" {
  description = "SQS queue ARN for Karpenter interruption handling"
  value       = aws_sqs_queue.karpenter_interruption.arn
}
