# Policies enforced in CI

Two layers run together via Checkov:

## 1. Built-in Checkov checks

The full `aws` ruleset runs unmodified. Important ones for this lab:

| ID | What it enforces |
|----|------------------|
| `CKV_AWS_18` | S3 access logging enabled. |
| `CKV_AWS_19` | S3 server-side encryption. |
| `CKV_AWS_21` | S3 versioning. |
| `CKV_AWS_24` | No security group ingress from `0.0.0.0/0` on TCP 22. |
| `CKV_AWS_25` | No security group ingress from `0.0.0.0/0` on TCP 3389. |
| `CKV_AWS_62` | No IAM policy granting `Action:*` on `Resource:*`. |
| `CKV_AWS_115` | Lambda functions specify `reserved_concurrent_executions`. |
| `CKV_AWS_158` | CloudWatch Log Groups have retention configured. |
| `CKV_AWS_173` | Lambda environment variables encrypted with a CMK. |
| `CKV2_AWS_6`  | S3 buckets have a `PublicAccessBlock`. |
| `CKV2_AWS_61` | S3 buckets have a lifecycle policy (informational here). |

## 2. Custom rules (in this directory)

| ID | Severity | What it enforces |
|----|----------|------------------|
| `CKV2_CUSTOM_1` | MEDIUM | All taggable resources must carry `Project`, `Environment`, `Owner`, and `ManagedBy=terraform`. |

The custom rule is loaded via `external-checks-dir` in
[../.checkov.yml](../../.checkov.yml).

## Drilling the gate

Confidence in a CI gate comes from watching it fail on purpose. Pick a
branch and try each of these one at a time:

1. Remove the `Owner` tag from the state bucket — `CKV2_CUSTOM_1` should fail.
2. Disable the `aws_s3_bucket_public_access_block.state` resource — built-in
   `CKV2_AWS_6` should fail.
3. Add a permissive `aws_security_group` rule (port 22 from `0.0.0.0/0`)
   inside a fake module — `CKV_AWS_24` should fail.

Revert each change once you've seen the red.

## Adding a new custom rule

1. Create `<name>.yaml` in this directory following the
   [Checkov custom policy schema](https://www.checkov.io/3.Custom%20Policies/YAML%20Custom%20Policies.html).
2. Document it in the table above.
3. Run `checkov -d . --config-file .checkov.yml` locally to verify.
