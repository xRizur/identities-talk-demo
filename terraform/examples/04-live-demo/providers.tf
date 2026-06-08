provider "azurerm" {
  features {}
  # subscription_id from ARM_SUBSCRIPTION_ID env (azurerm v4 requires it):
  #   $env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
}

provider "github" {
  owner = var.github_org
  # token via GITHUB_TOKEN env var.
}

provider "random" {}

# Cluster + platform state — paths are relative and stable, no need to vary.
data "terraform_remote_state" "cluster" {
  backend = "azurerm"
  config = {
    resource_group_name  = "rg-platform-identities"
    storage_account_name = "stdemov9mt6elm"
    container_name       = "tfstate"
    key                  = "00-demo-cluster.tfstate"
    use_azuread_auth     = true
    subscription_id      = "5774d779-22ab-4a92-b438-29afde245309"
  }
}

data "terraform_remote_state" "platform" {
  backend = "azurerm"
  config = {
    resource_group_name  = "rg-platform-identities"
    storage_account_name = "stdemov9mt6elm"
    container_name       = "tfstate"
    key                  = "01-shared-platform.tfstate"
    use_azuread_auth     = true
    subscription_id      = "5774d779-22ab-4a92-b438-29afde245309"
  }
}

data "azurerm_client_config" "current" {}

data "azurerm_kubernetes_cluster" "shared" {
  name                = data.terraform_remote_state.cluster.outputs.aks_cluster_name
  resource_group_name = data.terraform_remote_state.cluster.outputs.aks_resource_group
}

# Needed because aks-namespace-rbac creates the namespace via kubernetes_namespace_v1
# (so its existence is part of TF state, not implicit from kubectl apply later).
# kube_admin_config bypasses Entra — fine, this runs from the operator's laptop.
provider "kubernetes" {
  host                   = data.azurerm_kubernetes_cluster.shared.kube_admin_config[0].host
  client_certificate     = base64decode(data.azurerm_kubernetes_cluster.shared.kube_admin_config[0].client_certificate)
  client_key             = base64decode(data.azurerm_kubernetes_cluster.shared.kube_admin_config[0].client_key)
  cluster_ca_certificate = base64decode(data.azurerm_kubernetes_cluster.shared.kube_admin_config[0].cluster_ca_certificate)
}
