# Module: aks-workload-identity

Runtime (in-cluster) identity for pods, via **AKS Workload Identity**.

Same Workload Identity Federation as the GitHub Actions deploy identity — only
the **issuer** (the AKS cluster's OIDC issuer) and the **subject**
(`system:serviceaccount:<ns>:<sa>`) differ. No stored secret.

## What it creates

- `azurerm_user_assigned_identity` — the workload's identity.
- `azurerm_federated_identity_credential` (one per service account) trusting the
  cluster's OIDC issuer, subject `system:serviceaccount:{namespace}:{sa}`.
- Optional `azurerm_role_assignment`s (e.g. `Storage Blob Data Reader`).

## Cluster prerequisites

The AKS cluster must have **`oidc_issuer_enabled = true`** and
**`workload_identity_enabled = true`** (the second installs the mutating
webhook that injects the federated token into labelled pods).

## Wiring the workload

1. Annotate the ServiceAccount:
   `azure.workload.identity/client-id = <module output client_id>`
2. Label the pod template: `azure.workload.identity/use: "true"`
3. Use that ServiceAccount on the pod. The webhook injects
   `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_FEDERATED_TOKEN_FILE`,
   `AZURE_AUTHORITY_HOST` — `DefaultAzureCredential` (or `az login
   --federated-token`) picks them up automatically.

## Example

```hcl
module "app_identity" {
  source              = "../../modules/aks-workload-identity"
  name                = "id-myapp"
  resource_group_name = "rg-platform-identities"
  location            = "westeurope"
  oidc_issuer_url     = data.azurerm_kubernetes_cluster.shared.oidc_issuer_url

  service_accounts = {
    app = { namespace = "myapp", service_account_name = "workload-sa" }
  }

  role_assignments = {
    blob_read = {
      scope                = azurerm_storage_account.demo.id
      role_definition_name = "Storage Blob Data Reader"
    }
  }
}
```
