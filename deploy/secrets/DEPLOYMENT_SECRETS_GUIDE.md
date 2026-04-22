# Deployment Secrets Guide — test

This guide walks through every GitHub secret required for deploying to **GCP**.
Run `./deploy/secrets/bootstrap.sh` to set them all interactively, or set them one at a time with `gh secret set`.

| Secret | Required by | Source |
|---|---|---|
| `GH_TOKEN` | ci_cd, infra | github-actions |
| `GCP_SA_KEY` | infra, cluster, app | github-actions |
| `GCP_PROJECT_ID` | infra, cluster, app | github-actions |
| `GCP_REGION` | infra, cluster | github-actions |
| `DATABASE_URL` | app | github-actions |

## How to obtain each secret

### `GH_TOKEN`

GitHub PAT with 'repo' + 'workflow' scope for CI/CD automation

1. Go to https://github.com/settings/tokens?type=beta
2. Create a fine-grained PAT with **Actions: read/write**, **Contents: read/write**, **Metadata: read** on this repo
3. Copy the token and set it via `gh secret set GH_TOKEN`

### `GCP_SA_KEY`

JSON key for the deployer service account (IAM > Service Accounts)

1. `gcloud iam service-accounts create sevaforge-deployer --project=`
2. `gcloud projects add-iam-policy-binding  --member=serviceAccount:sevaforge-deployer@.iam.gserviceaccount.com --role=roles/editor`
3. `gcloud iam service-accounts keys create gcp-sa-key.json --iam-account=sevaforge-deployer@.iam.gserviceaccount.com`
4. `gh secret set GCP_SA_KEY < gcp-sa-key.json`
5. Delete the local key file: `rm gcp-sa-key.json`

### `GCP_PROJECT_ID`

GCP project id, e.g. divine-data-469116-b2

Your project id: ``. Find it with `gcloud projects list`.

### `GCP_REGION`

Primary GCP region, e.g. us-central1

Pick a region near your users; `us-central1` is the default for free-tier friendliness.

### `DATABASE_URL`

Connection string for primary database

If you are using a managed database, copy the connection string from your provider's console (e.g. Cloud SQL, RDS, Atlas). Format: `postgres://user:pass@host:5432/dbname`

## Rotation policy

- Rotate every 90 days: `GH_TOKEN`, cloud service-account keys, JWT/session secrets.
- Rotate on employee offboarding: any secret owned by the departing user.
- Rotate immediately if leaked: all of the above.

## Storage

All secrets live in **GitHub Actions secrets** for this repository. For production-grade workloads, migrate sensitive values (database URLs, JWT secrets) to a managed secret store:
- GCP: Secret Manager
- AWS: Secrets Manager / SSM Parameter Store
- Azure: Key Vault
- Self-hosted: HashiCorp Vault

