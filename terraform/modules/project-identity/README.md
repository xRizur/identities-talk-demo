# Module: `project-identity`

Creates a per-project **User-Assigned Managed Identity (UAMI)** with optional
**federated identity credentials** for GitHub Actions and optional RBAC role
assignments.

This is the core building block of the per-project identity pattern: one
project = one identity = one blast radius.

## Why UAMI, not System-Assigned?

| | UAMI | System-Assigned MI |
|---|---|---|
| Lifecycle | Independent | Tied to a single Azure resource |
| Reusable | Yes (across resources) | No (1:1) |
| Useful for CI/CD federation | **Yes** | No (no compute to attach to) |

For an external workload (GitHub Actions) there is no Azure compute to attach
a System-Assigned identity to. UAMI + federated credential is the only modern
secret-less option.

## Usage

```hcl
module "project_identity" {
  source = "../../modules/project-identity"

  name                = "id-project-x"
  resource_group_name = "rg-platform-identities"
  location            = "westeurope"

  federated_credentials = {
    main_branch = {
      repo         = "my-org/project-x"
      subject_type = "branch"
      value        = "main"
    }
    prod_env = {
      repo         = "my-org/project-x"
      subject_type = "environment"
      value        = "prod"
    }
    pull_requests = {
      repo         = "my-org/project-x"
      subject_type = "pull_request"
    }
  }

  role_assignments = {
    acr_pull = {
      scope                = "/subscriptions/.../resourceGroups/rg-shared/providers/Microsoft.ContainerRegistry/registries/myacr"
      role_definition_name = "AcrPull"
    }
  }

  tags = {
    project = "project-x"
    owner   = "team-foo"
  }
}
```

## Subject formats produced

| `subject_type` | Subject string |
|---|---|
| `branch` | `repo:{repo}:ref:refs/heads/{value}` |
| `tag` | `repo:{repo}:ref:refs/tags/{value}` |
| `environment` | `repo:{repo}:environment:{value}` |
| `pull_request` | `repo:{repo}:pull_request` (no value) |

## Hard limits

- **20 federated credentials per identity.** Plan for shared identities or
  pattern-based subjects (issuer-claim wildcards) if you exceed this.

## Outputs

| Name | Use |
|---|---|
| `client_id` | Pass to `azure/login@v2` as `client-id` |
| `principal_id` | Use as `principal_id` in `azurerm_role_assignment` |
| `id`, `name`, `tenant_id` | Identity metadata |
| `federated_credential_subjects` | Computed subjects, useful for debugging "no token issued" errors |
