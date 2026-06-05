output "state_bucket_name" {
  description = "Name of the S3 bucket holding Terraform state."
  value       = module.terraform_backend.bucket_name
}

output "state_lock_table_name" {
  description = "Name of the DynamoDB table used for state locking."
  value       = module.terraform_backend.lock_table_name
}

output "github_actions_role_arn" {
  description = "IAM role ARN that GitHub Actions assumes via OIDC, if enabled."
  value       = try(module.iam_oidc_github[0].role_arn, null)
}

output "serverless_api_endpoint" {
  description = "Invoke URL of the optional serverless API, if enabled."
  value       = try(module.serverless_api[0].api_endpoint, null)
}
