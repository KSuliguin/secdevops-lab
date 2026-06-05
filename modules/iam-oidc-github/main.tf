locals {
  oidc_url    = "token.actions.githubusercontent.com"
  oidc_issuer = "https://${local.oidc_url}"

  subject_claims = [
    for ref in var.allowed_refs : "repo:${var.github_repository}:${ref}"
  ]
}

# GitHub-published OIDC thumbprints. AWS now validates GitHub's certificate
# chain server-side, so the thumbprint is effectively a formality, but the
# argument is still required by the provider.
resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url             = local.oidc_issuer
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]

  tags = var.tags
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 0 : 1
  url   = local.oidc_issuer
}

locals {
  provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

data "aws_iam_policy_document" "assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_url}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "${local.oidc_url}:sub"
      values   = local.subject_claims
    }
  }
}

resource "aws_iam_role" "github_actions" {
  name               = "${var.name_prefix}-gha-terraform"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

# Plan-time permissions: read enough state and AWS APIs to run
# `terraform plan` for the modules in this repo without granting broad write
# access. Tighten or split into a separate apply role later.
data "aws_iam_policy_document" "ci" {
  statement {
    sid    = "TerraformStateReadWrite"
    effect = "Allow"
    actions = [
      "s3:ListBucket",
      "s3:GetBucketVersioning",
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = [
      var.state_bucket_arn,
      "${var.state_bucket_arn}/*",
    ]
  }

  statement {
    sid    = "TerraformStateLock"
    effect = "Allow"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:DeleteItem",
      "dynamodb:DescribeTable",
    ]
    resources = [var.state_lock_arn]
  }

  statement {
    sid    = "ReadOnlyForPlan"
    effect = "Allow"
    actions = [
      "iam:Get*",
      "iam:List*",
      "s3:Get*",
      "s3:List*",
      "dynamodb:Describe*",
      "dynamodb:List*",
      "lambda:Get*",
      "lambda:List*",
      "apigateway:GET",
      "logs:Describe*",
      "logs:List*",
      "budgets:View*",
      "budgets:Describe*",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "ci" {
  name   = "${var.name_prefix}-gha-terraform"
  role   = aws_iam_role.github_actions.id
  policy = data.aws_iam_policy_document.ci.json
}
