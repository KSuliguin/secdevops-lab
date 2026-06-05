terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }

  # Backend is intentionally partial: account-specific values come from
  # backend.hcl at `terraform init -backend-config=backend.hcl`.
  # On first run (before the backend bucket exists) leave this block
  # commented out, run `terraform apply` against the terraform-backend
  # module locally, then uncomment and `terraform init -migrate-state`.
  # backend "s3" {}
}
