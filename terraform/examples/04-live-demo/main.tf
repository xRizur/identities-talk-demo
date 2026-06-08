# =============================================================================
# Example 04 — LIVE multi-project bootstrap (map of projects, Gateway API)

locals {
  platform = data.terraform_remote_state.platform.outputs
  cluster  = data.terraform_remote_state.cluster.outputs
}

module "project" {
  source   = "../../modules/demo-project"
  for_each = var.projects

  project_name     = each.key
  github_repo_name = each.value.github_repo_name
  image_repository = each.value.image_repository
  image_tag        = each.value.image_tag

  github_org                 = var.github_org
  default_branch             = "main"
  environment_name           = var.environment_name
  environment_reviewer_teams = var.environment_reviewer_teams

  # Azure — RG comes from 00 (identity_resource_group_name); location from cluster.
  resource_group_name = local.cluster.identity_resource_group_name
  location            = data.azurerm_kubernetes_cluster.shared.location

  # Platform (from 01-shared-platform)
  gateway_ip                  = local.platform.envoy_gateway_public_ip
  shared_gateway_name         = local.platform.shared_gateway_name
  envoy_gateway_namespace     = local.platform.envoy_gateway_namespace
  template_repo_owner         = local.platform.template_repo_owner
  template_repo_name          = local.platform.template_repo_name
  demo_storage_account_id     = local.platform.demo_storage_account_id
  demo_storage_account_name   = local.platform.demo_storage_account_name
  demo_storage_container_name = local.platform.demo_storage_container_name
  demo_blob_name              = local.platform.demo_blob_name

  # AKS (live data source — for OIDC issuer URL which isn't in 00's outputs)
  aks_cluster_id          = data.azurerm_kubernetes_cluster.shared.id
  aks_cluster_name        = data.azurerm_kubernetes_cluster.shared.name
  aks_resource_group_name = data.azurerm_kubernetes_cluster.shared.resource_group_name
  aks_oidc_issuer_url     = data.azurerm_kubernetes_cluster.shared.oidc_issuer_url
  azure_subscription_id   = data.azurerm_client_config.current.subscription_id
}
