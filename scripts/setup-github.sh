#!/usr/bin/env bash
# =============================================================================
# ForgeFlow — GitHub Environments & Branch Protection Setup
# Run once after pushing to GitHub:  bash scripts/setup-github.sh
#
# Prerequisites: gh CLI authenticated (gh auth login)
# =============================================================================
set -euo pipefail

REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
APP=$(basename "$REPO")
echo "Configuring GitHub for: $REPO"

# ---------------------------------------------------------------------------
# 1. Create GitHub Environments  (JSON body via --input to avoid escaping issues)
# ---------------------------------------------------------------------------
echo "Creating environments..."

gh api --method PUT "repos/$REPO/environments/staging" \
  --input - <<'ENDJSON'
{"wait_timer": 0, "deployment_branch_policy": null}
ENDJSON
echo "  ✅ staging environment created"

gh api --method PUT "repos/$REPO/environments/production" \
  --input - <<'ENDJSON'
{"wait_timer": 5, "deployment_branch_policy": null}
ENDJSON
echo "  ✅ production environment created (5-min wait timer)"
echo "  ℹ️  Add required reviewers: GitHub → Settings → Environments → production"

# ---------------------------------------------------------------------------
# 2. Add environment variables
# ---------------------------------------------------------------------------
echo ""
echo "Setting environment variables..."

gh variable set STAGING_URL --env staging --body "https://staging.$APP.yourdomain.com" 2>/dev/null || true
echo "  ✅ STAGING_URL set for staging"

gh variable set PROD_URL --env production --body "https://$APP.yourdomain.com" 2>/dev/null || true
echo "  ✅ PROD_URL set for production"
echo "  ℹ️  Update with real URLs: GitHub → Settings → Environments → [env] → Variables"

# ---------------------------------------------------------------------------
# 3. Bootstrap GitHub Actions secrets (placeholder values — fill in real ones)
# ---------------------------------------------------------------------------
echo ""
echo "Bootstrapping GitHub Actions secrets..."
echo "  (Created with placeholders — fill in real values in GitHub → Settings → Secrets)"
echo ""

bootstrap_secret() {
  local name="$1"
  local placeholder="$2"
  local description="$3"
  if gh secret list 2>/dev/null | grep -q "^$name"; then
    echo "  ⏭️  $name already set — skipping"
  else
    echo -n "$placeholder" | gh secret set "$name"
    echo "  ✅ $name  ←  $description"
  fi
}

# AWS / Cloud
bootstrap_secret "AWS_ACCESS_KEY_ID"     "REPLACE_WITH_REAL_VALUE" "IAM access key"
bootstrap_secret "AWS_SECRET_ACCESS_KEY" "REPLACE_WITH_REAL_VALUE" "IAM secret key"
bootstrap_secret "AWS_ACCOUNT_ID"        "REPLACE_WITH_REAL_VALUE" "12-digit AWS account ID"
bootstrap_secret "AWS_REGION"            "us-east-1"               "AWS region for EKS"
bootstrap_secret "EKS_CLUSTER_NAME"      "REPLACE_WITH_REAL_VALUE" "EKS cluster name (terraform output)"

# ArgoCD
bootstrap_secret "ARGOCD_SERVER"         "REPLACE_WITH_REAL_VALUE" "ArgoCD server host (kubectl get svc -n argocd argocd-server)"
bootstrap_secret "ARGOCD_AUTH_TOKEN"     "REPLACE_WITH_REAL_VALUE" "ArgoCD API token (argocd account generate-token)"

# Code quality & scanning
bootstrap_secret "SONAR_TOKEN"           "REPLACE_WITH_REAL_VALUE" "SonarCloud token (sonarcloud.io → Account → Security)"
bootstrap_secret "SNYK_TOKEN"            "REPLACE_WITH_REAL_VALUE" "[optional] Snyk API token"
bootstrap_secret "SLACK_WEBHOOK_URL"     "REPLACE_WITH_REAL_VALUE" "[optional] Slack Incoming Webhook URL"

echo ""
echo "  ⚠️  Open GitHub → Settings → Secrets → Actions"
echo "     Replace every REPLACE_WITH_REAL_VALUE entry."
echo "     See RUNBOOK.md for step-by-step instructions."
echo ""

# ---------------------------------------------------------------------------
# 4. Branch protection on main  (use --input with heredoc for clean JSON)
# ---------------------------------------------------------------------------
echo ""
echo "Configuring branch protection on main..."

gh api --method PUT "repos/$REPO/branches/main/protection" \
  --input - <<'ENDJSON'
{
  "required_status_checks": {
    "strict": true,
    "contexts": ["lint", "test-unit", "test-integration", "build"]
  },
  "enforce_admins": false,
  "required_pull_request_reviews": {
    "required_approving_review_count": 1,
    "dismiss_stale_reviews": true,
    "require_code_owner_reviews": false
  },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
ENDJSON
echo "  ✅ Branch protection on main:"
echo "     - 1 PR approval required"
echo "     - Stale reviews dismissed on new commits"
echo "     - CI (lint, test, build) must pass before merge"

# ---------------------------------------------------------------------------
# 5. Summary
# ---------------------------------------------------------------------------
echo ""
echo "================================================================"
echo " GitHub setup complete for $REPO"
echo "================================================================"
echo ""
echo " ✅ Done automatically:"
echo "   - staging + production environments created"
echo "   - STAGING_URL and PROD_URL variables set (update with real URLs)"
echo "   - All required secrets bootstrapped with placeholder values"
echo "   - Branch protection on main configured"
echo ""
echo " ⚠️  Fill in real secret values:"
echo "   → https://github.com/$REPO/settings/secrets/actions"
echo "   See RUNBOOK.md for where to get each value."
echo ""
echo " ⚠️  Add production reviewer:"
echo "   → https://github.com/$REPO/settings/environments"
echo "      production → Required reviewers → add yourself or your team"
echo ""
echo " Next step — Bootstrap ArgoCD on EKS:"
echo "   export EKS_CLUSTER_NAME=<your-cluster>   # terraform output eks_cluster_name"
echo "   export AWS_REGION=us-east-1"
echo "   export GITHUB_PAT=<repo-scoped-PAT>"
echo "   bash scripts/setup-argocd.sh"
echo ""
echo " Pipeline flow on every merge to main:"
echo "  build → staging → E2E gate + DAST gate → approval → prod"
echo "  → health check → auto-rollback if failed"
echo ""
