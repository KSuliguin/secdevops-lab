# Module: iam-oidc-github

Wires GitHub Actions to AWS using OIDC federation so the CI workflow never
needs long-lived `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` secrets.

The module:

- (Optionally) creates the GitHub OIDC provider in the account.
- Creates an IAM role whose trust policy is scoped to a specific
  `owner/repo` and a list of allowed refs (defaults to `main` and pull
  requests).
- Attaches a least-privilege inline policy that grants:
  - Read/write on the Terraform state bucket and lock table.
  - Read-only access to the AWS APIs used by `terraform plan`.

Use this role for **plan only**. Create a separate, narrower role for
`apply` once you trust the pipeline.

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `name_prefix` | string | — | Prefix for IAM resource names. |
| `github_repository` | string | — | `owner/repo` allowed to assume the role. |
| `allowed_refs` | list(string) | `["ref:refs/heads/main", "pull_request"]` | Allowed `sub` claim suffixes. |
| `state_bucket_arn` | string | — | State bucket ARN. |
| `state_lock_arn` | string | — | Lock table ARN. |
| `create_oidc_provider` | bool | `true` | Set false if the OIDC provider already exists. |
| `tags` | map(string) | `{}` | Tags applied to created IAM resources. |

## Outputs

| Name | Description |
|------|-------------|
| `role_arn` | Use as the `role-to-assume` input in `aws-actions/configure-aws-credentials`. |
| `role_name` | IAM role name. |
| `oidc_provider_arn` | Provider ARN (useful when reusing across modules). |
