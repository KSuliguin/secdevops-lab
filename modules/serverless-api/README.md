# Module: serverless-api

Optional Phase 3 lab. Deploys a minimal HTTP API:

- A Node.js 20 Lambda (`src/index.js`) that returns a JSON greeting.
- An API Gateway v2 HTTP API with a `GET /hello` route, access logs, and
  per-route throttling (5 rps, burst 10) to cap surprise costs.
- A least-privilege execution role that can only write to its own
  CloudWatch log group (no `logs:*` wildcard).
- X-Ray active tracing enabled for observability practice.

The API is intentionally unauthenticated so you can drill on adding auth as
a follow-up exercise (API key, JWT authorizer, IAM auth, Cognito).

## Free Tier notes

- Lambda: 1M requests + 400k GB-seconds per month free.
- API Gateway HTTP API: 1M requests/month free for the first 12 months.
- CloudWatch Logs: 5 GB ingestion free. Retention is set to 7 days here.

Set `enable_serverless_api = true` in `environments/dev/terraform.tfvars`
to deploy. Remember to `terraform destroy` when done.

## Known caveat: API Gateway CloudWatch role

API Gateway will only write access logs after a one-time, account-wide
CloudWatch Logs role is configured (via `aws_api_gateway_account` on a v1
REST API, which the v2 HTTP API inherits). If you've never configured this
in the target account, the API will still work but the
`aws_cloudwatch_log_group.api` group will stay empty. Setting up that role
is left as an exercise; see
[the AWS docs](https://docs.aws.amazon.com/apigateway/latest/developerguide/set-up-logging.html)
for the one-time configuration.
