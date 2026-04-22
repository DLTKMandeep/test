#!/usr/bin/env bash
# =============================================================================
# ForgeFlow — GitHub Secrets Bootstrap
# Reads deploy/secrets/inventory.yaml, prompts for each value, sets via gh.
# Requires: gh CLI (authenticated), jq, yq.
# Run from repo root:  ./deploy/secrets/bootstrap.sh
# =============================================================================
set -euo pipefail
REPO="${REPO:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}"
echo "=== Setting GitHub secrets for $REPO ==="

# GitHub PAT with 'repo' + 'workflow' scope for CI/CD automation
if [ -z "${GH_TOKEN:-}" ]; then
  read -r -s -p "Enter value for GH_TOKEN (GitHub PAT with 'repo' + 'workflow' scope for CI/CD automation): " GH_TOKEN
  echo
fi
gh secret set GH_TOKEN --repo "$REPO" --body "${GH_TOKEN}"
echo "✓ Set GH_TOKEN"

# JSON key for the deployer service account (IAM > Service Accounts)
if [ -z "${GCP_SA_KEY:-}" ]; then
  read -r -s -p "Enter value for GCP_SA_KEY (JSON key for the deployer service account (IAM > Service Accounts)): " GCP_SA_KEY
  echo
fi
gh secret set GCP_SA_KEY --repo "$REPO" --body "${GCP_SA_KEY}"
echo "✓ Set GCP_SA_KEY"

# GCP project id, e.g. divine-data-469116-b2
if [ -z "${GCP_PROJECT_ID:-}" ]; then
  read -r -s -p "Enter value for GCP_PROJECT_ID (GCP project id, e.g. divine-data-469116-b2): " GCP_PROJECT_ID
  echo
fi
gh secret set GCP_PROJECT_ID --repo "$REPO" --body "${GCP_PROJECT_ID}"
echo "✓ Set GCP_PROJECT_ID"

# Primary GCP region, e.g. us-central1
if [ -z "${GCP_REGION:-}" ]; then
  read -r -s -p "Enter value for GCP_REGION (Primary GCP region, e.g. us-central1): " GCP_REGION
  echo
fi
gh secret set GCP_REGION --repo "$REPO" --body "${GCP_REGION}"
echo "✓ Set GCP_REGION"

# Connection string for primary database
if [ -z "${DATABASE_URL:-}" ]; then
  read -r -s -p "Enter value for DATABASE_URL (Connection string for primary database): " DATABASE_URL
  echo
fi
gh secret set DATABASE_URL --repo "$REPO" --body "${DATABASE_URL}"
echo "✓ Set DATABASE_URL"

echo "=== All secrets set ==="
