output "eks_cluster_role_arn" {
  description = "IAM role ARN for manual EKS cluster creation"
  value       = aws_iam_role.eks_cluster.arn
}

output "eks_node_role_arn" {
  description = "IAM role ARN for EKS managed node group (system)"
  value       = aws_iam_role.eks_node.arn
}

output "karpenter_node_role_arn" {
  description = "IAM role ARN for Karpenter-provisioned EC2 nodes"
  value       = aws_iam_role.karpenter_node.arn
}

output "karpenter_node_instance_profile_name" {
  description = "IAM instance profile name for Karpenter EC2NodeClass"
  value       = aws_iam_instance_profile.karpenter_node.name
}

output "karpenter_interruption_queue_name" {
  description = "SQS queue name for Karpenter interruption handling"
  value       = aws_sqs_queue.karpenter_interruption.name
}

output "karpenter_interruption_queue_arn" {
  description = "SQS queue ARN for Karpenter interruption handling"
  value       = aws_sqs_queue.karpenter_interruption.arn
}
