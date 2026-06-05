#!/usr/bin/env bash
#
# Apply branch protection to the default branch as code.
#
# Requires the GitHub CLI (`gh`) authenticated with a token that has the
# `repo` scope (admin on the target repository).
#
# Usage:
#   ./scripts/apply-branch-protection.sh [owner/repo] [branch]
#
# Defaults:
#   owner/repo -> derived from the `origin` remote
#   branch     -> main
#
# The protection rules live in .github/branch-protection/main.json so they
# are reviewable and version-controlled rather than configured by hand in
# the web UI.
set -euo pipefail

REPO="${1:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}"
BRANCH="${2:-main}"
CONFIG="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/.github/branch-protection/main.json"

if [[ ! -f "$CONFIG" ]]; then
  echo "Config not found: $CONFIG" >&2
  exit 1
fi

echo "Applying branch protection to ${REPO}@${BRANCH} from ${CONFIG}"
gh api -X PUT "repos/${REPO}/branches/${BRANCH}/protection" \
  --input "$CONFIG"

echo "Done. Current protection summary:"
gh api "repos/${REPO}/branches/${BRANCH}/protection" \
  -q '{required_pr: .required_pull_request_reviews != null,
       required_checks: .required_status_checks.contexts,
       linear_history: .required_linear_history.enabled,
       force_pushes: .allow_force_pushes.enabled,
       deletions: .allow_deletions.enabled,
       enforce_admins: .enforce_admins.enabled}'
