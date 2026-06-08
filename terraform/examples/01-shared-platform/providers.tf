provider "azurerm" {
  features {}
  # subscription_id from ARM_SUBSCRIPTION_ID env var (azurerm v4 requires it):
  #   $env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
}

provider "github" {
  owner = var.github_org
  # token via GITHUB_TOKEN env var.
}

# Read AKS info from 00-demo-cluster's state (applied separately, before this stack).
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

data "azurerm_kubernetes_cluster" "shared" {
  name                = data.terraform_remote_state.cluster.outputs.aks_cluster_name
  resource_group_name = data.terraform_remote_state.cluster.outputs.aks_resource_group
}

data "azurerm_client_config" "current" {}

# kube_admin_config bypasses Entra; fine here because we're installing platform
# components from the operator's laptop, not from a project's deploy identity.
locals {
  kube_host                   = data.azurerm_kubernetes_cluster.shared.kube_admin_config[0].host
  kube_client_certificate     = base64decode(data.azurerm_kubernetes_cluster.shared.kube_admin_config[0].client_certificate)
  kube_client_key             = base64decode(data.azurerm_kubernetes_cluster.shared.kube_admin_config[0].client_key)
  kube_cluster_ca_certificate = base64decode(data.azurerm_kubernetes_cluster.shared.kube_admin_config[0].cluster_ca_certificate)
}

provider "kubernetes" {
  host                   = local.kube_host
  client_certificate     = local.kube_client_certificate
  client_key             = local.kube_client_key
  cluster_ca_certificate = local.kube_cluster_ca_certificate
}

provider "kubectl" {
  host                   = local.kube_host
  client_certificate     = local.kube_client_certificate
  client_key             = local.kube_client_key
  cluster_ca_certificate = local.kube_cluster_ca_certificate
  load_config_file       = false
}

provider "helm" {
  kubernetes {
    host                   = local.kube_host
    client_certificate     = local.kube_client_certificate
    client_key             = local.kube_client_key
    cluster_ca_certificate = local.kube_cluster_ca_certificate
  }
}
