# [locals.tf] naming 모듈 호출 및 파일 전반에서 쓰는 로컬 값 (이름·태그 규칙 단일화 목적)

# naming 모듈: 공통 변수로 리소스 이름·태그(라벨)를 표준 규칙대로 생성 — 직접 문자열로 이름 짓지 말 것
module "naming" {
  source = "../../naming"

  project       = var.project
  cloud         = "aws"
  env           = var.env
  dr_role       = "primary"
  team          = var.team
  owner         = var.owner
  cost_center   = var.cost_center
  managed_by    = var.managed_by
  lifecycle_tag = var.lifecycle_tag
}

# 노드 필수 관리형 정책 목록과 Karpenter 중단 이벤트 패턴 정의
locals {
  node_managed_policies = toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
  ])

  karpenter_events = {
    scheduled_change = {
      description = "Karpenter AWS Health scheduled change"
      event_pattern = jsonencode({
        source      = ["aws.health"]
        detail-type = ["AWS Health Event"]
      })
    }
    spot_interruption = {
      description = "Karpenter EC2 Spot Instance Interruption Warning"
      event_pattern = jsonencode({
        source      = ["aws.ec2"]
        detail-type = ["EC2 Spot Instance Interruption Warning"]
      })
    }
    rebalance = {
      description = "Karpenter EC2 Instance Rebalance Recommendation"
      event_pattern = jsonencode({
        source      = ["aws.ec2"]
        detail-type = ["EC2 Instance Rebalance Recommendation"]
      })
    }
    instance_state_change = {
      description = "Karpenter EC2 Instance State-change Notification"
      event_pattern = jsonencode({
        source      = ["aws.ec2"]
        detail-type = ["EC2 Instance State-change Notification"]
      })
    }
  }
}
