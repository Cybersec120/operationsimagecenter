# DevSecOps Container Pipeline — Solution Overview

## What this delivers
A production-grade path from code commit to running, scaled containers, with security
gates enforced at every stage rather than bolted on after the fact.

```
Code push
   │
   ▼
[Secrets scan]  [SAST]  [IaC scan]  [SCA/dependency scan]   ← parallel, all must pass
   │
   ▼
Build container image
   │
   ▼
[Container image CVE scan]   ← blocks on CRITICAL/HIGH
   │
   ▼
Push to Azure Container Registry (OIDC auth, no stored secrets)
   │
   ▼
Deploy to AKS (rolling update)
   │
   ▼
Autoscale (HPA, CPU-based, 2–10 replicas)
```

## Why each piece is there

| Stage | Tool | Catches |
|---|---|---|
| Secrets scan | gitleaks | Committed API keys, tokens, credentials |
| SAST | Semgrep | Vulnerable code patterns (injection, unsafe deserialization, etc.) |
| IaC scan | tfsec + Checkov | Misconfigured Terraform (open security groups, unencrypted storage, etc.) |
| SCA | Trivy (fs mode) | Vulnerable third-party dependencies |
| Image scan | Trivy (image mode) | CVEs baked into the final container image |

Every scan runs **before** the image is pushed or deployed — findings block the pipeline,
they don't just get reported after the fact.

## Identity model
No long-lived credentials anywhere in the pipeline. The CI system authenticates to Azure
via OIDC/workload identity federation (`terraform/pipeline-identity.tf`), and AKS pods
use workload identity to reach other Azure resources. Registry push/pull and cluster
deploy rights are scoped with least-privilege RBAC roles, not admin credentials.

## Sample app
- `app/app.py` — minimal Flask app with `/health` (liveness) and `/ready` (readiness) endpoints
- `app/requirements.txt` — pinned dependencies (this is what the SCA scan checks)
- `Dockerfile` — multi-stage, non-root user, healthcheck built in
- `manifests/deployment.yaml` — K8s Deployment; pipeline substitutes the real image tag on each run
- `manifests/service.yaml` — ClusterIP Service exposing the app inside the cluster

The Deploy stage applies these manifests directly, so the **first pipeline run bootstraps
the Deployment/Service from scratch**, and every run after that just updates the image tag —
no manual `kubectl apply` needed before the first push.

## Infrastructure (Terraform)
- `providers.tf` / `variables.tf` — provider config and inputs
- `acr.tf` — Container Registry (Premium tier, Defender scanning enabled)
- `aks.tf` — AKS cluster with autoscaling, Azure RBAC, network policy, OIDC issuer
- `pipeline-identity.tf` — federated identity the CI pipeline authenticates as
- `outputs.tf` — values needed to wire the pipeline (registry URL, cluster name, etc.)

## Pipeline
- `.github/workflows/devsecops.yml` — the full gated GitHub Actions pipeline described above

## To deploy
1. Set `terraform.tfvars` with `acr_name`, `pipeline_oidc_issuer` (`https://token.actions.githubusercontent.com`),
   and `pipeline_oidc_subject` (`repo:<org>/<repo>:ref:refs/heads/main`)
2. `terraform init && terraform plan` in `terraform/` — review before applying
3. `terraform apply` — provisions ACR, AKS, Log Analytics, and the pipeline's federated identity
4. Set GitHub repo secrets: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`
   (from Terraform outputs `pipeline_client_id` and your tenant/subscription IDs)
5. Set GitHub repo variables: `ACR_LOGIN_SERVER`, `AKS_CLUSTER_NAME`, `AKS_RESOURCE_GROUP`
   (from Terraform outputs)
6. Push to `main` — pipeline runs end to end

## Notes for handoff
- Node sizes, autoscale bounds, and severity thresholds are all variables — tune per client workload
- Scan tools currently run via official GitHub Actions (gitleaks-action, semgrep-action, tfsec-action,
  checkov-action, trivy-action) — swap for self-hosted runners if the client has network restrictions
  that block pulling these actions from the marketplace
- Consider adding a DAST stage (OWASP ZAP baseline scan) against a staging environment post-deploy
  as a phase 2 addition
