module "terraform_backend" {
  source = "../../modules/terraform-backend"

  bucket_name = var.state_bucket_name
  table_name  = var.state_lock_table_name
  tags        = local.common_tags
}

module "iam_oidc_github" {
  count  = var.github_repository == "" ? 0 : 1
  source = "../../modules/iam-oidc-github"

  name_prefix       = local.name_prefix
  github_repository = var.github_repository
  state_bucket_arn  = module.terraform_backend.bucket_arn
  state_lock_arn    = module.terraform_backend.lock_table_arn
  tags              = local.common_tags
}

module "serverless_api" {
  count  = var.enable_serverless_api ? 1 : 0
  source = "../../modules/serverless-api"

  name_prefix = local.name_prefix
  tags        = local.common_tags
}

resource "aws_budgets_budget" "monthly" {
  count = var.budget_alert_email == "" ? 0 : 1

  name         = "${local.name_prefix}-monthly-budget"
  budget_type  = "COST"
  limit_amount = "1"
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 50
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_alert_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.budget_alert_email]
  }
}
