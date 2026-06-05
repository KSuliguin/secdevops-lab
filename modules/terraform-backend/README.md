# Module: terraform-backend

Creates the foundation for Terraform remote state:

- S3 bucket with versioning, SSE-S3 encryption, full Block Public Access, and
  a bucket policy denying any non-TLS access.
- DynamoDB table (`PAY_PER_REQUEST`) for state locking, with SSE and PITR
  enabled.

All resources stay inside the AWS Free Tier for normal lab usage (state files
are tiny; lock writes are single-digit per `apply`).

## Bootstrap order

The first apply has to happen against **local state**, because the S3 backend
does not yet exist:

1. Leave the `backend "s3" {}` block in `environments/dev/versions.tf`
   commented out.
2. From `environments/dev/`, run:
   ```
   terraform init
   terraform apply
   ```
3. Note the `state_bucket_name` and `state_lock_table_name` outputs.
4. Copy `backend.hcl.example` to `backend.hcl` and fill in those values.
5. Uncomment the `backend "s3" {}` block.
6. Migrate state:
   ```
   terraform init -backend-config=backend.hcl -migrate-state
   ```
7. Delete `terraform.tfstate*` files from the working directory once
   migration succeeds.

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `bucket_name` | string | — | Globally unique state bucket name. |
| `table_name` | string | `terraform-state-lock` | DynamoDB lock table name. |
| `tags` | map(string) | `{}` | Tags applied to both resources. |

## Outputs

| Name | Description |
|------|-------------|
| `bucket_name` / `bucket_arn` | State bucket identifiers. |
| `lock_table_name` / `lock_table_arn` | Lock table identifiers. |
