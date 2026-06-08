# Module: `github-project-setup`

Bootstraps a GitHub repository for the per-project identity pattern:
- creates (or references) the repo,
- sets repository **variables** (not secrets) needed for `azure/login`,
- commits a starter `deploy.yml` workflow that uses OIDC,
- configures branch protection.

## No secrets, by design

Workload Identity Federation removes the need for a `client_secret`. The
`azure/login` action accepts `client-id` / `tenant-id` / `subscription-id`
as plain values - they are not credentials, they are identifiers. This
module stores them as repository **variables** (publicly visible to the
workflow), not secrets.

## Usage

```hcl
module "gh_project" {
  source = "../../modules/github-project-setup"

  repository_name   = "project-x"
  create_repository = true

  azure_client_id       = module.project_identity.client_id
  azure_tenant_id       = module.project_identity.tenant_id
  azure_subscription_id = data.azurerm_client_config.current.subscription_id
  aks_cluster_name      = data.azurerm_kubernetes_cluster.shared.name
  aks_resource_group    = data.azurerm_kubernetes_cluster.shared.resource_group_name
  k8s_namespace         = module.namespace_rbac.namespace_name

  topics = ["aks", "workload-identity-federation"]
}
```

## Provider configuration

The `github` provider needs an authenticated context. The recommended setup
for the Krakow demo:

```hcl
provider "github" {
  owner = "my-org"
  # token via GITHUB_TOKEN env var, or:
  # app_auth { ... }   # GitHub App, preferred for org automation
}
```
