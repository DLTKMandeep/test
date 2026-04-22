# Kubernetes Secrets — How ForgeFlow Manages Them

ForgeFlow uses the [External Secrets Operator](https://external-secrets.io) pattern so
**no plaintext secrets ever touch your Git repo or CI logs**.

## Architecture

```
AWS Secrets Manager         External Secrets Operator        Your Pod
────────────────────   →   ───────────────────────────   →  ──────────
forgeflow/APP/ENV           ExternalSecret CR                env vars
  DATABASE_URL               syncs every 5 min               from K8s Secret
  SECRET_KEY                 creates K8s Secret
```

## Setup (one-time, per environment)

### 1. Create the secret in AWS Secrets Manager
```bash
# Replace YOUR_APP_NAME and YOUR_ENV with your actual values, e.g. demo-api / staging
aws secretsmanager create-secret \
  --name "forgeflow/YOUR_APP_NAME/staging" \
  --secret-string '{
    "DATABASE_URL": "postgres://user:pass@host:5432/db",
    "SECRET_KEY": "your-32-char-random-string"
  }'
```

### 2. Annotate the IRSA service account with your IAM role ARN
```bash
# Get the role ARN from Terraform outputs
terraform -chdir=terraform output external_secrets_role_arn

# Patch the service account
kubectl annotate sa external-secrets-sa \
  -n external-secrets \
  eks.amazonaws.com/role-arn=<ROLE_ARN> \
  --overwrite
```

### 3. Apply the manifests (done automatically by setup-argocd.sh)
```bash
kubectl apply -f infrastructure/k8s/secrets/
```

## Adding new secrets
1. Add the key to the AWS secret: `aws secretsmanager put-secret-value ...`
2. Add the key mapping to `external-secret-staging.yaml` and `external-secret-prod.yaml`
3. Commit and push — ArgoCD syncs within 3 minutes
