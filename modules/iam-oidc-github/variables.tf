variable "name_prefix" {
  description = "Prefix used for IAM resource names."
  type        = string
}

variable "github_repository" {
  description = "GitHub repo allowed to assume this role, in 'owner/repo' format."
  type        = string

  validation {
    condition     = can(regex("^[^/]+/[^/]+$", var.github_repository))
    error_message = "github_repository must be in 'owner/repo' format."
  }
}

variable "allowed_refs" {
  description = "GitHub refs (branches, tags, environments) that may assume the role. Wildcards supported by GitHub OIDC subject claims."
  type        = list(string)
  default     = ["ref:refs/heads/main", "pull_request"]
}

variable "state_bucket_arn" {
  description = "ARN of the Terraform state S3 bucket the CI role may access."
  type        = string
}

variable "state_lock_arn" {
  description = "ARN of the DynamoDB state lock table the CI role may access."
  type        = string
}

variable "tags" {
  description = "Tags applied to created IAM resources."
  type        = map(string)
  default     = {}
}

variable "create_oidc_provider" {
  description = "Whether to create the GitHub OIDC provider. Set to false if it already exists in the account."
  type        = bool
  default     = true
}
