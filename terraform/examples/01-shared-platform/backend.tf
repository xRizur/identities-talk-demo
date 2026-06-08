terraform {
  backend "azurerm" {
    resource_group_name  = "rg-platform-identities"
    storage_account_name = "stdemov9mt6elm"
    container_name       = "tfstate"
    key                  = "01-shared-platform.tfstate"
    use_azuread_auth     = true
    subscription_id      = "5774d779-22ab-4a92-b438-29afde245309"
  }
}
