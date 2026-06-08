# Module: demo-project

All-in-one per-project bootstrap. Wraps `project-identity`, `aks-namespace-rbac`,
`aks-workload-identity`, and `github-project-setup` (template mode) into a single
module ready for `for_each` over a map of projects.

## What it creates per call

1. **Deploy UAMI** + FIC trusting `repo:<org>/<repo>:environment:<env>`
2. **Runtime UAMI** + FIC trusting the AKS OIDC issuer for `system:serviceaccount:<proj>:<sa>`
3. **Namespace** + **AKS RBAC Writer** scoped to that namespace for the deploy UAMI
4. **Role assignment** "Storage Blob Data Reader" for the runtime UAMI on the shared demo storage (passed in via `demo_storage_account_id`)
5. **GitHub repo** created **from a template** (Helm chart + workflow inherited)
6. **values.yaml** committed at repo root (the per-project knobs + the shared storage coordinates)
7. **GitHub Environment** "production" with non-secret env vars (`AZURE_CLIENT_ID`,
   `PROJECT_NAME`, …) scoped to that environment

> Storage account + blob are **not** created here. They live in `01-shared-platform`
> (one shared blob for every project — demo content, not per-project structure).
> The module receives the coordinates via `demo_storage_*` variables.

## Usage (with `for_each`)

```hcl
module "project" {
  source   = "../../modules/demo-project"
  for_each = var.projects

  project_name = each.key
  blob_content = each.value.blob_content
  # ... per-project optional overrides ...

  # Shared infra (passed from the parent stack)
  resource_group_name     = var.resource_group_name
  location                = var.location
  github_org              = var.github_org
  default_branch          = var.default_branch
  environment_name        = var.environment_name
  tags                    = var.tags

  # Platform (from 01-shared-platform remote state)
  gateway_ip              = local.platform.envoy_gateway_public_ip
  template_repo_owner     = local.platform.template_repo_owner
  template_repo_name      = local.platform.template_repo_name
  shared_gateway_name     = local.platform.shared_gateway_name
  envoy_gateway_namespace = local.platform.envoy_gateway_namespace

  # Shared demo storage (also from 01-shared-platform)
  demo_storage_account_id     = local.platform.demo_storage_account_id
  demo_storage_account_name   = local.platform.demo_storage_account_name
  demo_storage_container_name = local.platform.demo_storage_container_name
  demo_blob_name              = local.platform.demo_blob_name

  # AKS (from data source)
  aks_cluster_id          = data.azurerm_kubernetes_cluster.shared.id
  aks_cluster_name        = data.azurerm_kubernetes_cluster.shared.name
  aks_resource_group_name = data.azurerm_kubernetes_cluster.shared.resource_group_name
  aks_oidc_issuer_url     = data.azurerm_kubernetes_cluster.shared.oidc_issuer_url
  azure_subscription_id   = data.azurerm_client_config.current.subscription_id
}
```

## Per-project knobs

| Variable                           | Type     | Default                                 | Purpose                                         |
| ---------------------------------- | -------- | --------------------------------------- | ----------------------------------------------- |
| `project_name`                     | string   | *required*                              | Names identities, namespace, hostname prefix    |
| `github_repo_name`                 | string   | `""` (= project_name)                   | Project repo name                               |
| `image_repository`                 | string   | `mcr.microsoft.com/azure-cli`           | Container image                                 |
| `image_tag`                        | string   | `2.65.0`                                | Image tag                                       |
| `workload_service_account_name`    | string   | `web`                                   | K8s SA name (must match chart)                  |

(Blob content is platform-level — set `demo_blob_content` in `01-shared-platform`.
Per-project differentiation is via `image_tag` or chart values, not via blob.)

## Outputs

| Output                          | What it is                                              |
| ------------------------------- | ------------------------------------------------------- |
| `app_url`                       | `http://<project>.<gateway_ip>.nip.io`                  |
| `repo_url`                      | New project repo URL                                    |
| `namespace`                     | K8s namespace name                                      |
| `hostname`                      | `<project>.<gateway_ip>.nip.io`                         |
| `deploy_identity_client_id`     | UAMI client_id for the deploy identity                  |
| `deploy_identity_subject`       | FIC subject(s) for the deploy identity                  |
| `workload_identity_client_id`   | UAMI client_id for the runtime identity                 |
| `workload_identity_subject`     | FIC subject(s) for the runtime identity                 |

## Why this exists

`for_each` over individual resource modules (`project-identity`,
`aks-namespace-rbac`, `aks-workload-identity`, `github-project-setup`) works,
but the parent `main.tf` ends up with four `for_each` blocks per project plus
the connective tissue between them. Wrapping everything in this module means
`04-live-demo/main.tf` is a single `for_each` and a few lines of remote-state
plumbing.

If you only need *one* of the sub-modules (e.g. just an identity, no GitHub
or storage), use the sub-modules directly. This module is for the
"one apply = full project" flow only.
