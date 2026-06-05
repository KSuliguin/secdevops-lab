variable "aws_region" {
  description = "AWS region for the dev environment."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Short project identifier used for resource naming and tags."
  type        = string
  default     = "secdevops-lab"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,30}$", var.project))
    error_message = "project must be 3-31 chars, lowercase letters, digits, and hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Environment name (dev, staging, prod)."
  type        = string
  default     = "dev"
}

variable "owner" {
  description = "Owner tag (email or team) applied to all resources. Treated as sensitive because it is commonly an email address."
  type        = string
  sensitive   = true
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name for Terraform remote state."
  type        = string
}

variable "state_lock_table_name" {
  description = "DynamoDB table name for Terraform state locking."
  type        = string
  default     = "terraform-state-lock"
}

variable "github_repository" {
  description = "GitHub repo allowed to assume the CI role, in the form 'owner/repo'."
  type        = string
  default     = ""
}

variable "enable_serverless_api" {
  description = "Whether to deploy the optional Phase 3 serverless API lab."
  type        = bool
  default     = false
}

variable "budget_alert_email" {
  description = "Email address to receive the $1 AWS Budgets alert. Empty disables the budget."
  type        = string
  default     = ""
  sensitive   = true
}
