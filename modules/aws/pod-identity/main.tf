# [main.tf] 이 디렉터리의 핵심 리소스 정의

# 현재 AWS 계정 ID 조회 (ARN 조립용, 계정 ID 하드코딩 방지)
data "aws_caller_identity" "current" {}

# 수동 생성된 EKS 클러스터 조회 — 클러스터가 없으면 실패하므로 Phase 2에서만 호출
data "aws_eks_cluster" "this" {
  name = var.eks_cluster_name
}

# ---------- Karpenter Node Role Access Entry (EC2_LINUX) ----------
# Karpenter 노드 역할을 EC2_LINUX 액세스 엔트리로 등록 (노드 조인 허용)
resource "aws_eks_access_entry" "karpenter_node" {
  cluster_name  = data.aws_eks_cluster.this.name
  principal_arn = var.karpenter_node_role_arn
  type          = "EC2_LINUX"

  tags = merge(module.naming.tier_tags["app"], {
    Name = "${module.naming.prefix}-sec-app-ae-karpenter"
  })
}

# ---------- EKS Pod Identity Trust Policy (lbc, karpenter, eso, db_backup, monitoring, fluent_bit) ----------
# v0.5 monitoring: monitoring = Grafana CloudWatch datasource (read-only), fluent_bit = app pod stdout -> CloudWatch Logs.
# No keda role: KEDA uses web request / WAS CPU scalers only (no CloudWatch/SQS).
# pods.eks.amazonaws.com 이 역할을 맡도록 하는 Pod Identity 신뢰 정책
data "aws_iam_policy_document" "pod_identity_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

# 컴포넌트별 Pod Identity IAM 역할 (for_each)
resource "aws_iam_role" "pod_identity" {
  for_each = local.pod_identity_role_names

  name               = each.value
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json

  tags = merge(module.naming.tier_tags["app"], {
    Name = each.value
  })
}

# 역할 ↔ 네임스페이스:서비스어카운트 연결
resource "aws_eks_pod_identity_association" "this" {
  for_each = local.pod_identity_role_names

  cluster_name    = data.aws_eks_cluster.this.name
  namespace       = split(":", var.pod_identity_service_accounts[each.key])[0]
  service_account = split(":", var.pod_identity_service_accounts[each.key])[1]
  role_arn        = aws_iam_role.pod_identity[each.key].arn

  tags = merge(module.naming.tier_tags["app"], {
    Name = "${each.value}-pia"
  })
}

# 1. ESO: read-only access to VetCore Secrets Manager entries
# ESO: VetCore 시크릿 읽기 전용 정책
data "aws_iam_policy_document" "eso" {
  statement {
    sid       = "ReadVetCoreSecrets"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = ["arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:${var.project}/*"]
  }
}

# ESO 역할에 인라인 정책 연결
resource "aws_iam_role_policy" "eso" {
  name   = "${module.naming.prefix}-sec-app-pol-eso"
  role   = aws_iam_role.pod_identity["eso"].id
  policy = data.aws_iam_policy_document.eso.json
}

# 2. DB backup: no AWS permissions; its credentials federate into GCP WIF (modules/gcp/db) for the DR dump bucket.

# 3. Karpenter Controller: EC2 provisioning + interruption queue + PassRole to Karpenter node role
# Karpenter 컨트롤러: EC2 프로비저닝·중단 큐·노드 역할 PassRole 정책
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
    resources = [var.karpenter_node_role_arn]
  }

  statement {
    sid       = "KarpenterInterruptionQueue"
    effect    = "Allow"
    actions   = ["sqs:DeleteMessage", "sqs:GetQueueAttributes", "sqs:GetQueueUrl", "sqs:ReceiveMessage"]
    resources = [var.karpenter_interruption_queue_arn]
  }
}

# Karpenter 역할에 인라인 정책 연결
resource "aws_iam_role_policy" "karpenter" {
  name   = "${module.naming.prefix}-sec-app-pol-karpenter"
  role   = aws_iam_role.pod_identity["karpenter"].id
  policy = data.aws_iam_policy_document.karpenter.json
}

# 4. AWS Load Balancer Controller (LBC): manages Ingress ALBs and target groups
# AWS Load Balancer Controller: ALB·타깃그룹 관리 정책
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

# LBC 역할에 인라인 정책 연결
resource "aws_iam_role_policy" "lbc" {
  name   = "${module.naming.prefix}-sec-app-pol-lbc"
  role   = aws_iam_role.pod_identity["lbc"].id
  policy = data.aws_iam_policy_document.lbc.json
}

# 5. Monitoring (Grafana CloudWatch datasource): read-only metrics/alarms/tags (v0.5 Section 6 #1)
# Grafana CloudWatch 데이터소스: 메트릭·알람·태그 읽기 전용 정책
data "aws_iam_policy_document" "monitoring" {
  statement {
    sid    = "GrafanaCloudWatchReadOnly"
    effect = "Allow"
    actions = [
      "cloudwatch:DescribeAlarms",
      "cloudwatch:GetMetricData",
      "cloudwatch:ListMetrics",
      "ec2:DescribeRegions",
      "tag:GetResources",
    ]
    resources = ["*"]
  }
}

# monitoring 역할에 인라인 정책 연결
resource "aws_iam_role_policy" "monitoring" {
  name   = "${module.naming.prefix}-sec-app-pol-monitoring"
  role   = aws_iam_role.pod_identity["monitoring"].id
  policy = data.aws_iam_policy_document.monitoring.json
}

# 6. Fluent Bit: app pod stdout -> CloudWatch Logs /aws/eks/<cluster>/application* only (v0.5 Section 6 #3)
# Fluent Bit: 앱 로그 그룹(/aws/eks/<cluster>/application*)에만 쓰기 허용
data "aws_iam_policy_document" "fluent_bit" {
  statement {
    sid    = "FluentBitAppLogsWrite"
    effect = "Allow"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:DescribeLogStreams",
      "logs:PutLogEvents",
      "logs:PutRetentionPolicy",
    ]
    resources = [
      "arn:aws:logs:*:*:log-group:/aws/eks/*/application*",
    ]
  }
}

# fluent_bit 역할에 인라인 정책 연결
resource "aws_iam_role_policy" "fluent_bit" {
  name   = "${module.naming.prefix}-sec-app-pol-fluentbit"
  role   = aws_iam_role.pod_identity["fluent_bit"].id
  policy = data.aws_iam_policy_document.fluent_bit.json
}
