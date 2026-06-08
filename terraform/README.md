# `terraform/` — modules and examples

All Terraform code lives here, split into reusable **modules** and runnable
**examples**. The examples are numbered by intended apply order; `00`, `01`,
and `04` form the canonical demo flow. The intermediate examples (`01-workload-identity-aks`,
`02-full-stack-demo`, `03-aks-workload-identity`) are smaller learning
increments — useful if you want to understand one piece at a time.

## Canonical flow

```
00-demo-cluster  ──remote_state──►  01-shared-platform  ──remote_state──►  04-live-demo
                                                        ──remote_state──►
```

| Stack | Lifecycle | Owns | What's inside |
| --- | --- | --- | --- |
| **00-demo-cluster** | years | platform team | AKS cluster (Azure RBAC + Workload Identity + OIDC issuer enabled), two resource groups |
| **01-shared-platform** | months | platform team | Envoy Gateway (helm), `GatewayClass` + shared `Gateway`, shared demo Storage, GitHub **template repo** with chart + workflow. Code split into `gateway.tf` + `github-template.tf` (same stack, two files) |
| **04-live-demo** | hours / days | app team | Map of projects → per-project UAMIs + repo-from-template + values.yaml |

Apply order: `00` first (cluster), then `01` (platform), then `04` (projects).
Destroy in reverse.

## Modules

| Module | Used by | Purpose |
| --- | --- | --- |
| [`project-identity`](modules/project-identity/)         | `demo-project` | UAMI + GitHub federated credentials (one identity, many FIC entries) |
| [`aks-namespace-rbac`](modules/aks-namespace-rbac/)     | `demo-project` | Kubernetes namespace + namespace-scoped Azure RBAC + optional Cluster User Role |
| [`aks-workload-identity`](modules/aks-workload-identity/) | `demo-project` | UAMI + AKS-OIDC FIC + role assignments (the runtime identity) |
| [`github-project-setup`](modules/github-project-setup/) | `demo-project` | Repo (optionally **from template**) + environment + non-secret env vars + optional starter workflow + optional manifest files |
| [`demo-project`](modules/demo-project/)                 | `04-live-demo` | All-in-one per-project: composes the four above into a single `for_each`-friendly module |

## Examples

### Canonical demo (apply in this order)

| # | Example | One-line |
| --- | --- | --- |
| 00 | [`00-demo-cluster`](examples/00-demo-cluster/) | Throwaway AKS cluster |
| 01 | [`01-shared-platform`](examples/01-shared-platform/) | Envoy Gateway + GitHub template repo |
| 04 | [`04-live-demo`](examples/04-live-demo/) | Map of projects, one-apply bootstrap |

### Learning increments (run any in isolation)

| # | Example | One-line |
| --- | --- | --- |
| 01 | [`01-workload-identity-aks`](examples/01-workload-identity-aks/) | Minimum viable: deploy identity + namespace RBAC, no GitHub |
| 02 | [`02-full-stack-demo`](examples/02-full-stack-demo/) | Single project end-to-end (no template, no Gateway API) |
| 03 | [`03-aks-workload-identity`](examples/03-aks-workload-identity/) | Runtime identity only (pod reads storage via federated token) |

These predate the template-repo / Gateway-API refactor and use `kubectl apply`
on inline manifests. They're kept because they're useful learning artifacts
on their own.

## Prerequisites

- Terraform ≥ 1.6
- `az` CLI logged in (`az login` + `az account set -s <subscription>`)
- For 01 and 04: `GITHUB_TOKEN` env var (PAT with `repo` scope; add
  `delete_repo` if you'll iterate)
- For 01: `helm` provider (auto-fetched by `terraform init`)
- The principal running `terraform apply` needs:
  - `Contributor` on the resource groups
  - `User Access Administrator` (or equivalent) at AKS scope (creates role
    assignments at namespace scope and on storage)
  - `Azure Kubernetes Service Cluster Admin` on the cluster (only for stack 01,
    which uses `kube_admin_config` for helm + kubernetes providers)

## State

All examples use the local `terraform.tfstate` backend by default. For
production, swap to Azure Storage with state locking:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "sttfstate..."
    container_name       = "tfstate"
    key                  = "01-shared-platform.tfstate"
  }
}
```

The `terraform_remote_state` data sources in `01` and `04` would then need
their `backend = "local"` swapped to `backend = "azurerm"` with matching
`config`.

## Reading order

1. [`docs/identity-deep-dive.md`](../docs/identity-deep-dive.md) — the Entra ID objects
2. [`docs/architecture.md`](../docs/architecture.md) — moving parts
3. [`docs/decision-tree.md`](../docs/decision-tree.md) — which mechanism when
4. [`docs/platform-pattern.md`](../docs/platform-pattern.md) — why the stacks are split this way
5. The example READMEs (00 → 01 → 04)
