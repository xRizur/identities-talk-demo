# 01-shared-platform — Gateway + GitHub template + demo storage

Applied **once** before the talk. Reads AKS cluster info from `00-demo-cluster`'s
state, then provisions everything the platform needs.

Code split across two files (same stack, one `terraform apply`) so you can
walk audience through each piece independently:

- **[`gateway.tf`](gateway.tf)** — Envoy Gateway (helm) + shared `GatewayClass` + `Gateway` + demo Storage (account + container + blob)
- **[`github-template.tf`](github-template.tf)** — GitHub template repo (`is_template=true`) with chart + workflow

The live demo (`04-live-demo`) reads this stack's outputs via
`terraform_remote_state` and per project:
1. provisions deploy + runtime UAMI
2. grants Storage Blob Data Reader on the **shared** storage to the runtime UAMI
3. creates a NEW project repo **from this stack's template**
4. commits a single `values.yaml` — triggers the inherited workflow
5. workflow does `helm upgrade --install` against the AKS namespace
6. HTTPRoute attaches to the shared Gateway; URL = `<project>.<gateway_ip>.nip.io`

## Apply

```powershell
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
$env:GITHUB_TOKEN        = "<PAT with repo scope>"

cp terraform.tfvars.example terraform.tfvars   # set github_org
terraform init
terraform apply
```

## Outputs you'll read in 04

| Output                        | Used by                                       |
| ----------------------------- | --------------------------------------------- |
| `envoy_gateway_public_ip`     | Builds the per-project hostname (nip.io)      |
| `shared_gateway_name`         | HTTPRoute parentRefs.name in the chart        |
| `envoy_gateway_namespace`     | HTTPRoute parentRefs.namespace in the chart   |
| `template_repo_owner`         | `github_repository.template.owner`            |
| `template_repo_name`          | `github_repository.template.repository`       |
| `demo_storage_account_id`     | Scope of per-project Storage Blob Data Reader |
| `demo_storage_account_name`   | `chart values.yaml -> storage.account`        |
| `demo_storage_container_name` | `chart values.yaml -> storage.container`      |
| `demo_blob_name`              | `chart values.yaml -> storage.blob`           |

## Demo storage

A single shared storage account + container + blob lives in this stack — it's
**demo content**, not per-project structure. Every project in `04-live-demo`
points its runtime UAMI at this scope (Storage Blob Data Reader) and the chart
reads the same blob.

Change what the audience sees by editing `demo_blob_content` in
`terraform.tfvars` and re-applying 01. All pods see the new value on next read
(no project re-deploy needed).

## Walk-through during the talk (while 04 applies live)

1. **Portal → AKS cluster** (managed by 00, never touched live).
2. **`kubectl get gateway -n envoy-gateway-system`** → `shared` Gateway, Programmed=True,
   Listener accepts `*.nip.io`.
3. **`kubectl get svc -n envoy-gateway-system`** → Envoy LB service, public IP.
4. **Storage account in Portal** → shared demo blob (this stack owns it).
5. **GitHub → template repo** (managed by 02) → show the chart + workflow.
6. **`terraform apply` on 04** → repo materializes from template, one
   `values.yaml` lands, workflow fires.
7. **GitHub Actions tab** → watch the run.
8. **`http://<project>.<envoy_lb_ip>.nip.io`** → app responds with the blob value
   read at runtime by the pod via Workload Identity.

## Teardown

```powershell
terraform destroy
```

(The AKS cluster — managed by 00 — survives.)
