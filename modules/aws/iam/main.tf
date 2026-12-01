# [main.tf] 이 디렉터리의 핵심 리소스 정의
# ---------- EKS Cluster IAM Role ----------
data "aws_iam_policy_document" "eks_cluster_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

# EKS 클러스터 IAM 역할 (클러스터 생성 시 지정)
resource "aws_iam_role" "eks_cluster" {
  name               = module.naming.names.eks_cluster_role
  assume_role_policy = data.aws_iam_policy_document.eks_cluster_assume.json

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.eks_cluster_role
  })
}

# AmazonEKSClusterPolicy 연결
resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# ---------- EKS Managed Node Group IAM Role ----------
# EC2(노드)가 역할을 맡도록 하는 신뢰 정책 (MNG·Karpenter 노드 공용)
data "aws_iam_policy_document" "ec2_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# EKS 관리형 노드그룹(system) IAM 역할
resource "aws_iam_role" "eks_node" {
  name               = module.naming.names.eks_node_role
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.eks_node_role
  })
}

# 노드 필수 관리형 정책(Worker/CNI/ECR RO/SSM) 일괄 연결
resource "aws_iam_role_policy_attachment" "eks_node_policies" {
  for_each = local.node_managed_policies

  role       = aws_iam_role.eks_node.name
  policy_arn = each.value
}

# ---------- Karpenter Node IAM Role & Instance Profile ----------
# Karpenter가 띄우는 EC2 노드용 IAM 역할
resource "aws_iam_role" "karpenter_node" {
  name               = module.naming.names.karpenter_node_role
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.karpenter_node_role
  })
}

# Karpenter 노드에 동일한 노드 필수 정책 연결
resource "aws_iam_role_policy_attachment" "karpenter_node_policies" {
  for_each = local.node_managed_policies

  role       = aws_iam_role.karpenter_node.name
  policy_arn = each.value
}

# EC2NodeClass에서 참조할 인스턴스 프로파일
resource "aws_iam_instance_profile" "karpenter_node" {
  name = module.naming.names.karpenter_node_role
  role = aws_iam_role.karpenter_node.name

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.karpenter_node_role
  })
}

# ---------- Karpenter Interruption SQS Queue & EventBridge Rules ----------
# Spot 중단·리밸런스 이벤트를 Karpenter가 받는 SQS 큐
resource "aws_sqs_queue" "karpenter_interruption" {
  name                      = module.naming.names.karpenter_sqs
  message_retention_seconds = 300
  sqs_managed_sse_enabled   = true

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.karpenter_sqs
  })
}

# EventBridge/SQS 서비스만 큐에 메시지를 넣도록 허용하는 큐 정책
data "aws_iam_policy_document" "karpenter_sqs" {
  statement {
    sid     = "AllowEventBridgeSendMessage"
    effect  = "Allow"
    actions = ["sqs:SendMessage"]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com", "sqs.amazonaws.com"]
    }

    resources = [aws_sqs_queue.karpenter_interruption.arn]
  }
}

# 위 큐 정책을 SQS 큐에 연결
resource "aws_sqs_queue_policy" "karpenter_interruption" {
  queue_url = aws_sqs_queue.karpenter_interruption.id
  policy    = data.aws_iam_policy_document.karpenter_sqs.json
}

# Karpenter 중단 처리 대상 이벤트별 EventBridge 규칙 (locals.karpenter_events 반복)
resource "aws_cloudwatch_event_rule" "karpenter" {
  for_each = local.karpenter_events

  name          = "${module.naming.prefix}-sec-app-eb-karpenter-${replace(each.key, "_", "-")}"
  description   = each.value.description
  event_pattern = each.value.event_pattern

  tags = merge(module.naming.tier_tags["app"], {
    Name = "${module.naming.prefix}-sec-app-eb-karpenter-${replace(each.key, "_", "-")}"
  })
}

# 각 이벤트 규칙의 대상을 중단 처리 SQS 큐로 지정
resource "aws_cloudwatch_event_target" "karpenter" {
  for_each = aws_cloudwatch_event_rule.karpenter

  rule      = each.value.name
  target_id = "karpenter-interruption-queue"
  arn       = aws_sqs_queue.karpenter_interruption.arn
}
