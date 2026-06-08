# 04-live-demo — map-of-projects bootstrap

Iterates over `var.projects` and provisions one full project per entry:
deploy UAMI + FIC, runtime UAMI + Workload Identity FIC, namespace +
namespace-scoped Azure RBAC, per-project Storage account with seed blob,
GitHub repository **created from the platform template**, and a single
`values.yaml` committed at repo root. That commit triggers
`.github/workflows/deploy.yml` (inherited from template), which does
`azure/login` via OIDC and `helm upgrade --install` against the cluster.

Reads:
- `00-demo-cluster` — for AKS cluster details (via remote state)
- `01-shared-platform` — for Envoy Gateway IP + template repo coordinates (via remote state)

Adding a project = adding an entry to the map and re-applying.

## Quickstart

```powershell
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
$env:GITHUB_TOKEN        = "<PAT with repo scope>"

cd terraform/examples/04-live-demo
# edit terraform.tfvars: set github_org and any projects you want
terraform init
terraform apply
terraform output app_urls
```

Each app is reachable at `http://<project_name>.<envoy_gateway_ip>.nip.io`
within ~3–4 minutes after `terraform apply` returns (TF apply itself is
~60–120s; GitHub workflow + pod readiness adds another ~2 min).

## The map

`terraform.tfvars`:

```hcl
github_org = "xRizr"

projects = {
  demo-pre  = {}
  demo-live = {}
}
```

Each entry can override the following (all optional, sane defaults):

| Field                           | Default                        | What it does |
| ------------------------------- | ------------------------------ | ------------ |
| `github_repo_name`              | `""` (= project_name)          | GitHub repo name (created from template) |
| `image_repository`              | `mcr.microsoft.com/azure-cli`  | Container image |
| `image_tag`                     | `2.65.0`                       | Image tag — change this to show the "one variable, watch cascade" moment |
| `workload_service_account_name` | `web`                          | K8s ServiceAccount name (must match chart) |

> The pod reads a **shared** demo blob from `01-shared-platform` (same content
> for every project). Change the blob content by setting `demo_blob_content`
> in `01-shared-platform/terraform.tfvars` and re-applying 01.

## How the live demo uses this

### Pre-stage (the night before)

Apply with `demo-pre` in the map. After ~3–4 min:
- `http://demo-pre.<gateway_ip>.nip.io` returns "It works. Zero secrets." with
  the value of the shared demo blob (set in `01-shared-platform/terraform.tfvars`).
- Audience can verify everything is real before you start.

### On stage

Add `demo-live` to the map. Run `terraform apply`. While it runs:
- Show the existing `demo-pre` URL working.
- Walk the audience through Portal: UAMIs, federated credentials, namespace
  role assignment, Storage account with a blob.
- Switch to GitHub: the template repo with its chart and workflow.
- By the time you're back to the terminal, the new `demo-live` repo has
  materialized; switch to it and show the workflow log.

### After the talk

`terraform destroy` removes all per-project Azure resources and repos. The
platform (`01`) and cluster (`00`) stay up for next time.

## Outputs

```powershell
terraform output app_urls        # { demo-pre = "http://demo-pre.X.X.X.X.nip.io"; demo-live = ... }
terraform output projects        # full per-project details (storage account, client_ids, ...)
terraform output watch_command   # kubectl one-liner to watch every project converge
```

## Common gotchas

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `AuthorizationFailed` on `listClusterUserCredential` in the workflow | Cluster User Role missing on the cluster scope | Already handled by `aks-namespace-rbac` module (`grant_cluster_user_role = true` default) |
| `no token issued` in `azure/login` step | Workflow's `environment:` != FIC subject | Workflow uses `environment: production`; FIC `environment_name` defaults to `production` — keep both aligned if you change one |
| `Identity not found` in role assignments after partial destroy | UAMI got deleted before its role assignment | Re-run destroy, or clean manually in Portal → IAM |
| Pod can't read blob (`value not readable yet`) | Azure RBAC propagation delay | Wait 30–60s and restart the pod |
| `kubelogin not found` in workflow | Pinned version mismatch | Workflow pins `v0.2.17`; bump in the **template repo** and propagate |
| Hostname returns 404 | HTTPRoute didn't attach to shared Gateway | `kubectl describe httproute -n <project>` — check `parentRefs` and the Gateway's `allowedRoutes` |

## Why a separate stack and not all-in-one?

Because the cluster (00) and the projects (04) have very different lifecycles.
The cluster lives for the talk and rehearsals — you don't want a stray
project apply touching cluster state. State separation makes destroys safe
and per-project changes fast.
