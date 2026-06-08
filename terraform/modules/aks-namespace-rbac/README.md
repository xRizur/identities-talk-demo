# Module: `aks-namespace-rbac`

Creates a Kubernetes namespace and grants an Azure AD principal an
**Azure-RBAC-for-Kubernetes** role on that **namespace scope only**.

## Prerequisites

- The AKS cluster must have **Azure RBAC for Kubernetes Authorization**
  enabled (`role_based_access_control_enabled = true` and
  `azure_active_directory_role_based_access_control { azure_rbac_enabled = true }`).
- The Terraform `kubernetes` provider must be configured with credentials
  that can create namespaces in the target cluster (typically the
  AKS admin kubeconfig from `azurerm_kubernetes_cluster.this.kube_admin_config`).

## Usage

```hcl
module "namespace_rbac" {
  source = "../../modules/aks-namespace-rbac"

  aks_cluster_id = data.azurerm_kubernetes_cluster.shared.id
  namespace_name = "project-x"
  principal_id   = module.project_identity.principal_id

  # Defaults to "Azure Kubernetes Service RBAC Writer".
  # Use "Reader" for read-only CI consumers, "Admin" if the workflow needs
  # to manage RBAC inside the namespace itself (rare).
  role_definition_name = "Azure Kubernetes Service RBAC Writer"

  namespace_labels = {
    "app.kubernetes.io/managed-by" = "terraform"
    "platform.example/team"        = "team-foo"
  }
}
```

## Why namespace scope?

Cluster-scope is the lazy default, and the lazy default is wrong for shared
clusters - one over-permissioned identity becomes a cluster-admin foothold.
Namespace scope means a compromised identity can deploy/destroy inside its
namespace and nowhere else.

## RBAC propagation delay

When you grant an Azure RBAC role, it can take up to ~5 minutes for the AKS
authorization webhook to see it. If your workflow runs immediately after
`terraform apply` and gets `forbidden`, that's why - retry, don't panic.
