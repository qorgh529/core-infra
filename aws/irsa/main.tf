data "aws_caller_identity" "current" {}

data "aws_eks_cluster" "this" {
  name = var.eks_cluster_name
}

data "aws_iam_openid_connect_provider" "eks" {
  url = data.aws_eks_cluster.this.identity[0].oidc[0].issuer
}

data "aws_iam_role" "karpenter_node" {
  name = module.naming.names.karpenter_node_role
}

data "aws_sqs_queue" "karpenter_interruption" {
  name = module.naming.names.karpenter_sqs
}

# ---------- Karpenter Node Role Access Entry (EC2_LINUX) ----------
resource "aws_eks_access_entry" "karpenter_node" {
  cluster_name  = data.aws_eks_cluster.this.name
  principal_arn = data.aws_iam_role.karpenter_node.arn
  type          = "EC2_LINUX"

  tags = merge(module.naming.tier_tags["app"], {
    Name = "${module.naming.prefix}-sec-app-ae-karpenter"
  })
}

# ---------- IRSA Trust Policies (lbc, keda, karpenter, eso, monitoring) ----------
data "aws_iam_policy_document" "irsa_assume" {
  for_each = local.irsa_role_names

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.eks.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_issuer_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_issuer_host}:sub"
      values   = ["system:serviceaccount:${var.irsa_service_accounts[each.key]}"]
    }
  }
}

resource "aws_iam_role" "irsa" {
  for_each = local.irsa_role_names

  name               = each.value
  assume_role_policy = data.aws_iam_policy_document.irsa_assume[each.key].json

  tags = merge(module.naming.tier_tags["app"], {
    Name = each.value
  })
}

# 1. ESO: read-only access to VetCore Secrets Manager entries
data "aws_iam_policy_document" "eso" {
  statement {
    sid       = "ReadVetCoreSecrets"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = ["arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:${var.project}/*"]
  }
}

resource "aws_iam_role_policy" "eso" {
  name   = "${module.naming.prefix}-sec-app-pol-eso"
  role   = aws_iam_role.irsa["eso"].id
  policy = data.aws_iam_policy_document.eso.json
}

# 2. Monitoring (Grafana / CloudWatch read-only — replaces legacy commercial APM agent)
data "aws_iam_policy_document" "monitoring" {
  statement {
    sid    = "CloudWatchMetricsReadOnly"
    effect = "Allow"
    actions = [
      "cloudwatch:DescribeAlarms",
      "cloudwatch:GetMetricData",
      "cloudwatch:GetMetricStatistics",
      "cloudwatch:ListMetrics",
      "ec2:DescribeInstances",
      "ec2:DescribeRegions",
      "ec2:DescribeTags",
      "tag:GetResources",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "monitoring" {
  name   = "${module.naming.prefix}-sec-app-pol-monitoring"
  role   = aws_iam_role.irsa["monitoring"].id
  policy = data.aws_iam_policy_document.monitoring.json
}

# 3. KEDA: read-only CloudWatch / SQS metrics for autoscaling
data "aws_iam_policy_document" "keda" {
  statement {
    sid    = "KedaMetricsReadOnly"
    effect = "Allow"
    actions = [
      "cloudwatch:GetMetricData",
      "cloudwatch:GetMetricStatistics",
      "cloudwatch:ListMetrics",
      "sqs:GetQueueAttributes",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "keda" {
  name   = "${module.naming.prefix}-sec-app-pol-keda"
  role   = aws_iam_role.irsa["keda"].id
  policy = data.aws_iam_policy_document.keda.json
}

# 4. Karpenter Controller: EC2 provisioning + interruption queue + PassRole to Karpenter node role
data "aws_iam_policy_document" "karpenter" {
  statement {
    sid    = "KarpenterEC2AndPricing"
    effect = "Allow"
    actions = [
      "ec2:CreateFleet",
      "ec2:CreateLaunchTemplate",
      "ec2:CreateTags",
      "ec2:DeleteLaunchTemplate",
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeImages",
      "ec2:DescribeInstanceTypeOfferings",
      "ec2:DescribeInstanceTypes",
      "ec2:DescribeInstances",
      "ec2:DescribeLaunchTemplates",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSpotPriceHistory",
      "ec2:DescribeSubnets",
      "ec2:RunInstances",
      "ec2:TerminateInstances",
      "eks:DescribeCluster",
      "pricing:GetProducts",
      "ssm:GetParameter",
    ]
    resources = ["*"]
  }

  statement {
    sid       = "KarpenterPassNodeRole"
    effect    = "Allow"
    actions   = ["iam:PassRole"]
    resources = [data.aws_iam_role.karpenter_node.arn]
  }

  statement {
    sid       = "KarpenterInterruptionQueue"
    effect    = "Allow"
    actions   = ["sqs:DeleteMessage", "sqs:GetQueueAttributes", "sqs:GetQueueUrl", "sqs:ReceiveMessage"]
    resources = [data.aws_sqs_queue.karpenter_interruption.arn]
  }
}

resource "aws_iam_role_policy" "karpenter" {
  name   = "${module.naming.prefix}-sec-app-pol-karpenter"
  role   = aws_iam_role.irsa["karpenter"].id
  policy = data.aws_iam_policy_document.karpenter.json
}

# 5. AWS Load Balancer Controller (LBC): manages Ingress ALBs and target groups
data "aws_iam_policy_document" "lbc" {
  statement {
    sid    = "LbcCore"
    effect = "Allow"
    actions = [
      "acm:DescribeCertificate",
      "acm:ListCertificates",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:CreateSecurityGroup",
      "ec2:CreateTags",
      "ec2:DeleteSecurityGroup",
      "ec2:DeleteTags",
      "ec2:DescribeAccountAttributes",
      "ec2:DescribeAddresses",
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeInstances",
      "ec2:DescribeInternetGateways",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSubnets",
      "ec2:DescribeTags",
      "ec2:DescribeVpcs",
      "ec2:RevokeSecurityGroupIngress",
      "elasticloadbalancing:*",
      "wafv2:AssociateWebACL",
      "wafv2:DisassociateWebACL",
      "wafv2:GetWebACL",
      "wafv2:GetWebACLForResource",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "lbc" {
  name   = "${module.naming.prefix}-sec-app-pol-lbc"
  role   = aws_iam_role.irsa["lbc"].id
  policy = data.aws_iam_policy_document.lbc.json
}
