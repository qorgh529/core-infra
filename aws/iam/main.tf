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

resource "aws_iam_role" "eks_cluster" {
  name               = module.naming.names.eks_cluster_role
  assume_role_policy = data.aws_iam_policy_document.eks_cluster_assume.json

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.eks_cluster_role
  })
}

resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# ---------- EKS Managed Node Group IAM Role ----------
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

resource "aws_iam_role" "eks_node" {
  name               = module.naming.names.eks_node_role
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.eks_node_role
  })
}

resource "aws_iam_role_policy_attachment" "eks_node_policies" {
  for_each = local.node_managed_policies

  role       = aws_iam_role.eks_node.name
  policy_arn = each.value
}

# ---------- Karpenter Node IAM Role & Instance Profile ----------
resource "aws_iam_role" "karpenter_node" {
  name               = module.naming.names.karpenter_node_role
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.karpenter_node_role
  })
}

resource "aws_iam_role_policy_attachment" "karpenter_node_policies" {
  for_each = local.node_managed_policies

  role       = aws_iam_role.karpenter_node.name
  policy_arn = each.value
}

resource "aws_iam_instance_profile" "karpenter_node" {
  name = module.naming.names.karpenter_node_role
  role = aws_iam_role.karpenter_node.name

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.karpenter_node_role
  })
}

# ---------- Karpenter Interruption SQS Queue & EventBridge Rules ----------
resource "aws_sqs_queue" "karpenter_interruption" {
  name                      = module.naming.names.karpenter_sqs
  message_retention_seconds = 300
  sqs_managed_sse_enabled   = true

  tags = merge(module.naming.tier_tags["app"], {
    Name = module.naming.names.karpenter_sqs
  })
}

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

resource "aws_sqs_queue_policy" "karpenter_interruption" {
  queue_url = aws_sqs_queue.karpenter_interruption.id
  policy    = data.aws_iam_policy_document.karpenter_sqs.json
}

resource "aws_cloudwatch_event_rule" "karpenter" {
  for_each = local.karpenter_events

  name          = "${module.naming.prefix}-sec-app-eb-karpenter-${replace(each.key, "_", "-")}"
  description   = each.value.description
  event_pattern = each.value.event_pattern

  tags = merge(module.naming.tier_tags["app"], {
    Name = "${module.naming.prefix}-sec-app-eb-karpenter-${replace(each.key, "_", "-")}"
  })
}

resource "aws_cloudwatch_event_target" "karpenter" {
  for_each = aws_cloudwatch_event_rule.karpenter

  rule      = each.value.name
  target_id = "karpenter-interruption-queue"
  arn       = aws_sqs_queue.karpenter_interruption.arn
}
