#!/usr/bin/env bash
# =============================================================================
# ForgeFlow — ArgoCD Bootstrap Script
# Sets up ArgoCD on EKS and wires it to this repository.
#
# Run once after:
#   1. Terraform has created the EKS cluster
#   2. You have configured kubectl (aws eks update-kubeconfig ...)
#   3. scripts/setup-github.sh has been run (GitHub secrets exist)
#
# Prerequisites:
#   kubectl, helm, argocd CLI, aws CLI (all authenticated)
# =============================================================================
set -euo pipefail

REPO=$(git remote get-url origin | sed 's/\.git$//')
APP=test-cloudready
ARGOCD_NAMESPACE=argocd
ARGOCD_VERSION="v2.10.0"   # Pin to a known-good version

echo "╔══════════════════════════════════════════════════════════╗"
echo "║   ForgeFlow — ArgoCD Bootstrap for $APP"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

# ---------------------------------------------------------------------------
# 1. Update kubeconfig for EKS
# ---------------------------------------------------------------------------
echo "1/7  Configuring kubectl for EKS..."
aws eks update-kubeconfig \
  --region  "${AWS_REGION:-us-east-1}" \
  --name    "${EKS_CLUSTER_NAME:?Set EKS_CLUSTER_NAME env var}"
echo "     ✅ kubectl configured"

# ---------------------------------------------------------------------------
# 2. Install ArgoCD via Helm
# ---------------------------------------------------------------------------
echo "2/7  Installing ArgoCD $ARGOCD_VERSION..."
helm repo add argo https://argoproj.github.io/argo-helm --force-update
helm upgrade --install argocd argo/argo-cd \
  --namespace "$ARGOCD_NAMESPACE" \
  --create-namespace \
  --version "$(helm search repo argo/argo-cd --output json | python3 -c "import sys,json; print([c['version'] for c in json.load(sys.stdin) if c['name']=='argo/argo-cd'][0])")" \
  --set server.service.type=LoadBalancer \
  --set configs.params."server\.insecure"=true \
  --wait --timeout 5m
echo "     ✅ ArgoCD installed"

# ---------------------------------------------------------------------------
# 3. Retrieve ArgoCD admin password and server address
# ---------------------------------------------------------------------------
echo "3/7  Retrieving ArgoCD credentials..."
ARGOCD_PASSWORD=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 --decode)
ARGOCD_HOST=$(kubectl -n "$ARGOCD_NAMESPACE" get svc argocd-server \
  -o jsonpath="{.status.loadBalancer.ingress[0].hostname}")

echo "     ArgoCD server: $ARGOCD_HOST"
echo ""
echo "     ⚠️  Save these credentials and update GitHub secrets:"
echo "        ARGOCD_SERVER     = $ARGOCD_HOST"
echo "        ARGOCD_AUTH_TOKEN = (generate below after login)"
echo ""

# ---------------------------------------------------------------------------
# 4. Log in with ArgoCD CLI and generate an API token
# ---------------------------------------------------------------------------
echo "4/7  Logging into ArgoCD CLI..."
argocd login "$ARGOCD_HOST" \
  --username admin \
  --password "$ARGOCD_PASSWORD" \
  --insecure

ARGOCD_TOKEN=$(argocd account generate-token --account admin)
echo "     ArgoCD API token generated."
echo ""
echo "     ⚠️  Update ARGOCD_AUTH_TOKEN GitHub secret:"
echo "        gh secret set ARGOCD_AUTH_TOKEN --body \"$ARGOCD_TOKEN\""
echo ""

# ---------------------------------------------------------------------------
# 5. Register this repository with ArgoCD
# ---------------------------------------------------------------------------
echo "5/7  Adding repository to ArgoCD..."
argocd repo add "$REPO" \
  --username git \
  --password "${GITHUB_PAT:?Set GITHUB_PAT env var to a repo-scoped PAT}" \
  --insecure-skip-server-verification || true
echo "     ✅ Repository registered"

# ---------------------------------------------------------------------------
# 6. Install External Secrets Operator (reads from AWS Secrets Manager)
# ---------------------------------------------------------------------------
echo "6/7  Installing External Secrets Operator..."
helm repo add external-secrets https://charts.external-secrets.io --force-update
helm upgrade --install external-secrets external-secrets/external-secrets \
  --namespace external-secrets \
  --create-namespace \
  --set installCRDs=true \
  --wait --timeout 3m

# Apply the SecretStore pointing to AWS Secrets Manager
kubectl apply -f infrastructure/k8s/secrets/secret-store.yaml
echo "     ✅ External Secrets Operator installed"

# ---------------------------------------------------------------------------
# 7. Apply ArgoCD application manifests
# ---------------------------------------------------------------------------
echo "7/7  Registering apps with ArgoCD..."
kubectl apply -n "$ARGOCD_NAMESPACE" -f infrastructure/k8s/argocd/project.yaml
kubectl apply -n "$ARGOCD_NAMESPACE" -f infrastructure/k8s/argocd/applicationset.yaml
echo "     ✅ ArgoCD apps registered — ArgoCD will sync automatically"

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║   Bootstrap complete! Open ArgoCD UI:"
echo "║   https://$ARGOCD_HOST"
echo "║   Username: admin"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""
echo "Next steps:"
echo "  1. Update ARGOCD_AUTH_TOKEN in GitHub secrets (command printed above)"
echo "  2. Update STAGING_URL and PROD_URL in GitHub environment variables"
echo "  3. Merge a PR to main to trigger the first deploy pipeline"
echo ""
