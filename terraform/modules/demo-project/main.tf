# =============================================================================
# demo-project — one self-contained project (2 UAMIs + repo + values)
# =============================================================================
# Used with for_each from 04-live-demo. Each instance provisions everything
# needed for one app: deploy-time identity, runtime identity, namespace + RBAC,
# GitHub repo created FROM the platform template, and a single values.yaml.
#
# Storage account + blob live in 01-shared-platform (demo content, not
# per-project structure). We just receive the coordinates here and wire up
# the role assignment + chart values.
# =============================================================================

locals {
  repo_name = var.github_repo_name != "" ? var.github_repo_name : var.project_name
  hostname  = "${var.project_name}.${var.gateway_ip}.nip.io"

  # ServiceAccount name is coupled to the chart and to the runtime FIC subject
  # (system:serviceaccount:<ns>:<this>). Changing it means changing the chart
  # too. Keep hardcoded so there's no way to drift these out of sync.
  service_account_name = "web"
}

# --- Deploy-time identity: GitHub Actions OIDC -> Azure ----------------------
module "deploy_identity" {
  source = "../project-identity"

  name                = "id-${var.project_name}-deploy"
  resource_group_name = var.resource_group_name
  location            = var.location

  federated_credentials = {
    prod_env = {
      repo         = "${var.github_org}/${local.repo_name}"
      subject_type = "environment"
      value        = var.environment_name
    }
  }
}

# --- Namespace + Azure RBAC (Writer) for the deploy identity -----------------
module "namespace_rbac" {
  source = "../aks-namespace-rbac"

  aks_cluster_id = var.aks_cluster_id
  namespace_name = var.project_name
  principal_id   = module.deploy_identity.principal_id

  namespace_labels = {
    "app.kubernetes.io/name" = var.project_name
  }
}

# --- Runtime identity: the pod's ServiceAccount -> Storage -------------------
module "workload_identity" {
  source = "../aks-workload-identity"

  name                = "id-${var.project_name}-app"
  resource_group_name = var.resource_group_name
  location            = var.location

  oidc_issuer_url = var.aks_oidc_issuer_url

  service_accounts = {
    app = {
      namespace            = var.project_name
      service_account_name = local.service_account_name
    }
  }

  role_assignments = {
    blob_read = {
      scope                = var.demo_storage_account_id
      role_definition_name = "Storage Blob Data Reader"
    }
  }
}

# --- Per-project values.yaml (single file committed to the project repo) ----
locals {
  values_yaml = yamlencode({
    projectName              = var.project_name
    namespace                = var.project_name
    serviceAccountName       = local.service_account_name
    workloadIdentityClientId = module.workload_identity.client_id
    image = {
      repository = var.image_repository
      tag        = var.image_tag
    }
    storage = {
      account   = var.demo_storage_account_name
      container = var.demo_storage_container_name
      blob      = var.demo_blob_name
    }
    hostname = local.hostname
    gatewayRef = {
      name        = var.shared_gateway_name
      namespace   = var.envoy_gateway_namespace
      sectionName = "http"
    }
  })
}

# --- Resolve GitHub IDs for environment reviewers ----------------------------
# Reviews go through a TEAM: GitHub's API rejects adding the PAT owner as a USER
# reviewer on their own repo (silent drift), but accepts a TEAM the PAT owner
# belongs to (team_id != caller_id).
data "github_team" "reviewers" {
  for_each = toset(var.environment_reviewer_teams)
  slug     = each.value
}

# --- GitHub repo: created FROM TEMPLATE, only values.yaml is per-project ----
module "gh_project" {
  source = "../github-project-setup"

  repository_name       = local.repo_name
  create_repository     = true
  repository_visibility = "public"
  default_branch        = var.default_branch
  environment_name      = var.environment_name

  template_repository = {
    owner = var.template_repo_owner
    name  = var.template_repo_name
  }

  # Environment protection: workflow pauses at deploy job until a reviewer
  # approves. Demo gate + propagation buffer in one trick.
  environment_reviewer_team_ids = [for t in data.github_team.reviewers : tonumber(t.id)]

  azure_client_id       = module.deploy_identity.client_id
  azure_tenant_id       = module.deploy_identity.tenant_id
  azure_subscription_id = var.azure_subscription_id
  aks_cluster_name      = var.aks_cluster_name
  aks_resource_group    = var.aks_resource_group_name
  k8s_namespace         = module.namespace_rbac.namespace_name

  extra_repository_variables = {
    PROJECT_NAME = var.project_name
  }

  manifest_files = {
    "values.yaml" = local.values_yaml
  }

  topics = ["azure", "aks", "workload-identity-federation", "oidc", "gateway-api"]
}
