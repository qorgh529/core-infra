module "naming" {
  source = "../../modules/naming"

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

locals {
  state_bucket_name = var.state_bucket_suffix != "" ? "${module.naming.names.tfstate_s3}-${var.state_bucket_suffix}" : module.naming.names.tfstate_s3
}

resource "aws_kms_key" "tfstate" {
  description             = "KMS key for Terraform remote state bucket encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  lifecycle {
    prevent_destroy = true
  }

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = "${module.naming.prefix}-sec-cmn-kms-tfstate"
  })
}

resource "aws_kms_alias" "tfstate" {
  name          = module.naming.names.tfstate_kms_alias
  target_key_id = aws_kms_key.tfstate.key_id
}

resource "aws_s3_bucket" "tfstate" {
  bucket        = local.state_bucket_name
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = local.state_bucket_name
  })
}

resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.tfstate.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

data "aws_iam_policy_document" "tfstate_tls_only" {
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.tfstate.arn,
      "${aws_s3_bucket.tfstate.arn}/*",
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  policy = data.aws_iam_policy_document.tfstate_tls_only.json
}

# GitHub Actions OIDC Provider (no long-lived IAM keys)
resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = var.github_oidc_thumbprints

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = "${module.naming.prefix}-sec-cmn-oidc-github"
  })
}

data "aws_iam_policy_document" "ci_plan_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_org}/${var.infra_repo_name}:pull_request",
        # drift.yml (workflow_dispatch) runs from the default branch
        "repo:${var.github_org}/${var.infra_repo_name}:ref:refs/heads/main",
        # Repos with GitHub immutable OIDC subjects: repo:<org>@<id>/<repo>@<id>:...
        "repo:${var.github_org}@*/${var.infra_repo_name}@*:pull_request",
        "repo:${var.github_org}@*/${var.infra_repo_name}@*:ref:refs/heads/main",
      ]
    }
  }
}

# Read-only CI plan role: state/tfvars read + S3 .tflock lock file only (governance 1.2 & 3.5)
resource "aws_iam_role" "ci_plan" {
  name               = module.naming.names.ci_plan_role
  assume_role_policy = data.aws_iam_policy_document.ci_plan_assume.json

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ci_plan_role
  })
}

resource "aws_iam_role_policy_attachment" "ci_plan_readonly" {
  role       = aws_iam_role.ci_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

data "aws_iam_policy_document" "ci_plan_state_lock" {
  statement {
    sid       = "ReadStateAndTfvars"
    effect    = "Allow"
    actions   = ["s3:ListBucket", "s3:GetObject"]
    resources = [aws_s3_bucket.tfstate.arn, "${aws_s3_bucket.tfstate.arn}/*"]
  }

  statement {
    sid       = "ManageLockFilesOnly"
    effect    = "Allow"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.tfstate.arn}/*.tflock"]
  }

  statement {
    sid       = "KmsForStateAndLock"
    effect    = "Allow"
    actions   = ["kms:Decrypt", "kms:GenerateDataKey"]
    resources = [aws_kms_key.tfstate.arn]
  }
}

resource "aws_iam_role_policy" "ci_plan_state_lock" {
  name   = "${module.naming.prefix}-sec-cmn-pol-ci-plan-lock"
  role   = aws_iam_role.ci_plan.id
  policy = data.aws_iam_policy_document.ci_plan_state_lock.json
}
