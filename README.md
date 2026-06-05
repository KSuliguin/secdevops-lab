# Free AWS Terraform + SecDevOps Lab

A greenfield Terraform project for learning AWS infrastructure-as-code and
SecDevOps practices at **$0 ongoing cost**. Every deployable resource sits
in the AWS Free Tier or Always Free quotas. Security comes from policy-as-
code, least-privilege IAM, encrypted state, and a CI gate — not paid
services like GuardDuty or Security Hub.

## What gets built

```
.
├── .github/workflows/terraform.yml   # fmt + lint + scan + plan via OIDC
├── .pre-commit-config.yaml           # local shift-left hooks
├── .checkov.yml                      # IaC scan config + custom rules wiring
├── .tflint.hcl                       # Terraform linter config
├── policy/checkov/                   # custom policies (tags, SGs, IAM)
├── modules/
│   ├── terraform-backend/            # S3 state + DynamoDB lock (Phase 1)
│   ├── iam-oidc-github/              # GitHub OIDC + CI role (Phase 2)
│   └── serverless-api/               # Optional Lambda + HTTP API (Phase 3)
└── environments/
    └── dev/                          # Root module composing the above
```

## Prerequisites

- AWS account (Free Tier eligible if new). Enable MFA on the root user and
  create a non-root IAM user / Identity Center user for daily use.
- Terraform >= 1.5 (the workflow pins 1.9.5).
- AWS CLI v2, configured with a profile that can create IAM, S3, DynamoDB,
  Lambda, API Gateway, and Budgets resources.
- Optional: [pre-commit](https://pre-commit.com/), Checkov, TFLint installed
  locally for fast feedback.

## Bootstrap (one-time)

Remote state cannot live in S3 before S3 exists. The first apply runs
against local state, then we migrate.

1. Copy the example variable files:
   ```bash
   cd environments/dev
   cp terraform.tfvars.example terraform.tfvars
   cp backend.hcl.example backend.hcl
   ```
   Edit `terraform.tfvars` and set at minimum `owner`, `state_bucket_name`
   (must be globally unique), and `budget_alert_email`. Make sure
   `backend.hcl` uses the same bucket and lock table names.

2. With the `backend "s3" {}` block in `versions.tf` still commented out:
   ```bash
   terraform init
   terraform apply
   ```
   This creates the state bucket, lock table, optional GitHub OIDC role,
   and the AWS Budget alert.

3. Uncomment the `backend "s3" {}` block in
   [environments/dev/versions.tf](environments/dev/versions.tf), then
   migrate the local state into S3:
   ```bash
   terraform init -backend-config=backend.hcl -migrate-state
   ```

4. Confirm migration worked, then delete the leftover local state files:
   ```bash
   rm terraform.tfstate terraform.tfstate.backup
   ```

From this point on, every `init` uses `-backend-config=backend.hcl` and the
state is centralized.

## Day-to-day workflow

```bash
cd environments/dev
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

To exercise the optional serverless lab, set `enable_serverless_api = true`
in `terraform.tfvars`, then `terraform apply`.

## CI / SecDevOps pipeline

The GitHub Actions workflow at
[.github/workflows/terraform.yml](.github/workflows/terraform.yml) runs on
every PR and push to `main`:

1. `terraform fmt -check -recursive`
2. `terraform init -backend=false` + `terraform validate`
3. `tflint --recursive` with the config in [.tflint.hcl](.tflint.hcl)
4. Checkov IaC scan, including custom rules in
   [policy/checkov/](policy/checkov/), results uploaded as SARIF to the
   GitHub Security tab
5. `terraform plan` against AWS using **OIDC** federation — no long-lived
   `AWS_ACCESS_KEY_ID` is ever stored in the repo

The plan job only runs when the `AWS_ROLE_ARN` repository variable is
populated, so you can ship the workflow before AWS is wired up.

### Required GitHub configuration

Split between **Variables** (visible in logs, fine for identifiers) and
**Secrets** (masked in logs, used for anything resembling PII or
credentials).

Repository **Variables** — `Settings → Secrets and variables → Actions → Variables`:

| Name | Example | Notes |
|------|---------|-------|
| `AWS_ROLE_ARN` | `arn:aws:iam::123456789012:role/secdevops-lab-dev-gha-terraform` | Output of the `iam-oidc-github` module. Acts as the on/off switch for the plan job. |
| `AWS_REGION` | `us-east-1` | Optional, defaults to `us-east-1`. |
| `TF_STATE_BUCKET` | `secdevops-lab-tfstate-xyz` | Matches `state_bucket_name`. |
| `TF_STATE_LOCK_TABLE` | `secdevops-lab-tflock` | Matches `state_lock_table_name`. |

Repository **Secrets** — `Settings → Secrets and variables → Actions → Secrets`:

| Name | Example | Notes |
|------|---------|-------|
| `TF_VAR_OWNER` | `you@example.com` | Owner tag value. Stored as a secret because it is PII. |
| `BUDGET_ALERT_EMAIL` | `you@example.com` | Subscriber email for the $1 budget alert. |

The CI workflow never receives long-lived AWS credentials; it federates
into the role via GitHub OIDC.

### Local shift-left (recommended)

```bash
pip install pre-commit checkov
brew install tflint        # or see https://github.com/terraform-linters/tflint
pre-commit install
```

Subsequent `git commit` runs format, lint, validate, Checkov, and a secrets
scan before the commit is created.

## Pre-push safety check

Before your **first** `git push`, run through this checklist from the repo
root. Each command should return what's described — if anything else
appears, do not push until you understand why.

```bash
# 1. Nothing in the working tree but the files we wrote.
git status --short

# 2. Confirm no state, tfvars, backend, plan, or env files would be tracked.
#    Each of these should return EMPTY output.
git ls-files | grep -E '\.tfstate' || echo OK
git ls-files | grep -E '\.tfvars$' || echo OK
git ls-files | grep -E '^.*backend\.hcl$' || echo OK
git ls-files | grep -E '\.tfplan' || echo OK
git ls-files | grep -E '\.env(\..*)?$' || echo OK

# 3. Confirm .terraform.lock.hcl IS tracked after the first init.
#    It pins provider versions for supply-chain integrity.
git ls-files | grep '\.terraform\.lock\.hcl' && echo OK || echo MISSING

# 4. Sanity-check the ignore rules against any local artifacts you have:
git check-ignore -v environments/dev/terraform.tfvars \
                    environments/dev/backend.hcl \
                    environments/dev/terraform.tfstate \
                    environments/dev/.terraform \
                    modules/serverless-api/lambda.zip
# Each should print the matching .gitignore rule.

# 5. Scan once locally for secrets (CI runs gitleaks via pre-commit too).
docker run --rm -v "$PWD":/repo zricethezav/gitleaks:latest \
  detect --source=/repo --no-banner --redact
```

If any of those checks fail, stop and fix `.gitignore` or remove the
offending file before pushing. AWS account IDs, real email addresses, and
real bucket names should never appear in any tracked file.

## SecDevOps checklist

Use this list as a self-grading rubric while you build:

- [ ] State bucket has versioning, encryption, full Block Public Access,
      and a TLS-only bucket policy.
- [ ] State lock table has SSE and point-in-time recovery enabled.
- [ ] No secrets, no `*.tfvars`, and no `*.tfstate` files are tracked in
      git (`git check-ignore -v ...` to verify).
- [ ] All taggable resources carry `Project`, `Environment`, `Owner`, and
      `ManagedBy=terraform`. Custom rule `CKV2_CUSTOM_1` enforces this.
- [ ] No security group ingress from `0.0.0.0/0` on SSH or RDP. Rule
      `CKV2_CUSTOM_2` enforces this.
- [ ] No IAM policy with `Action:*` on `Resource:*`. Rule
      `CKV2_CUSTOM_3` enforces this.
- [ ] GitHub Actions authenticates via OIDC (federated role), not
      long-lived access keys.
- [ ] CI runs `terraform plan` only; `apply` is performed locally or via
      a manual workflow once you trust the pipeline.
- [ ] An AWS Budget alert is configured for the account.
- [ ] You've intentionally broken a rule once and watched CI fail.

## Resource allowlist (stay free)

Only the following AWS services are used by this repo:

- IAM (roles, policies, OIDC provider)
- S3 (state bucket only)
- DynamoDB (state lock table, on-demand)
- Lambda + API Gateway HTTP API + CloudWatch Logs (Phase 3, optional)
- AWS Budgets (alert only, no resource cost)

## Cost traps to never add casually

| Service | Why it costs money |
|---------|--------------------|
| NAT Gateway | ~$32+/month per AZ. Use VPC endpoints, public subnets, or skip VPC entirely for Lambda. |
| ALB / NLB | Hourly + LCU charges. Use API Gateway for HTTP labs. |
| EC2 outside `t*.micro` Free Tier | Compute + often EIP + EBS. |
| EKS | Control plane ~$73/month. Use ECS Fargate spot or skip. |
| RDS, Aurora | Always billed; no Always Free tier after 12 months. |
| Secrets Manager | ~$0.40/secret/month. Use SSM Parameter Store Standard (free) for non-secret config. |
| GuardDuty, Security Hub, AWS Config | Ongoing fees after trial. |
| CloudWatch Logs without retention | Storage creeps. Always set `retention_in_days`. |

## Destroy runbook

End every lab session with a clean teardown:

```bash
cd environments/dev
terraform destroy
```

If `terraform destroy` fails on the state bucket because it is non-empty
(versioned objects + delete markers), empty it manually:

```bash
aws s3api delete-objects \
  --bucket "$TF_STATE_BUCKET" \
  --delete "$(aws s3api list-object-versions \
    --bucket "$TF_STATE_BUCKET" \
    --output=json \
    --query='{Objects: Versions[].{Key:Key,VersionId:VersionId}}')"

aws s3api delete-objects \
  --bucket "$TF_STATE_BUCKET" \
  --delete "$(aws s3api list-object-versions \
    --bucket "$TF_STATE_BUCKET" \
    --output=json \
    --query='{Objects: DeleteMarkers[].{Key:Key,VersionId:VersionId}}')"
```

Then re-run `terraform destroy`. Note that destroying the state bucket
deletes your remote state; you only want to do this when shutting the lab
down.

## Where to go next

- Add a second environment (`environments/staging`) that reuses the same
  modules but a separate state key.
- Add an `apply` workflow gated on a GitHub environment with required
  reviewers, using a separate, narrower IAM role.
- Add OPA/Conftest policies alongside Checkov for unit-style policy tests.
- Introduce a VPC module (without NAT) and practice scoping security groups.
- Add a JWT or IAM authorizer to the serverless API and remove the
  intentional skip from `.checkov.yml`.
- **Pin GitHub Actions to immutable SHAs** instead of floating tags. The
  shipped workflow uses tags (`@v4`, `@v3`) for readability; for production
  use, replace each with the full commit SHA (`@a1b2c3d4...`) and rely on
  Dependabot to bump them. Tools like `pinact` or `ratchet` automate this.
- Add a CodeQL or Trivy workflow if you start storing application code in
  the same repo.
