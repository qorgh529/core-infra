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

locals {
  repositories = {
    was = module.naming.names.ecr_was
    web = module.naming.names.ecr_web
  }
}

# Immutable image tags enforced per governance 1.2 (SHA tags only, no latest)
resource "aws_ecr_repository" "this" {
  for_each = local.repositories

  name                 = each.value
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = each.value
  })
}

resource "aws_ecr_lifecycle_policy" "this" {
  for_each = aws_ecr_repository.this

  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last ${var.image_retention_count} images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.image_retention_count
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

data "aws_iam_policy_document" "ci_push_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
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
        "repo:${var.github_org}/${var.app_repo_name}:ref:refs/heads/main",
        "repo:${var.github_org}/${var.app_repo_name}:environment:prod",
        # Repos with GitHub immutable OIDC subjects: repo:<org>@<id>/<repo>@<id>:...
        "repo:${var.github_org}@*/${var.app_repo_name}@*:ref:refs/heads/main",
        "repo:${var.github_org}@*/${var.app_repo_name}@*:environment:prod",
      ]
    }
  }
}

resource "aws_iam_role" "ci_push" {
  name               = module.naming.names.ci_push_role
  assume_role_policy = data.aws_iam_policy_document.ci_push_assume.json

  tags = merge(module.naming.tier_tags["cmn"], {
    Name = module.naming.names.ci_push_role
  })
}

data "aws_iam_policy_document" "ci_push_ecr" {
  statement {
    sid       = "EcrAuthToken"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "EcrPushPull"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:CompleteLayerUpload",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
    ]
    resources = [for r in aws_ecr_repository.this : r.arn]
  }
}

resource "aws_iam_role_policy" "ci_push_ecr" {
  name   = "${module.naming.prefix}-sec-cmn-pol-ci-push-ecr"
  role   = aws_iam_role.ci_push.id
  policy = data.aws_iam_policy_document.ci_push_ecr.json
}
