terraform {
  required_version = ">= 1.6"

  required_providers {
    azurerm = {
      source                = "hashicorp/azurerm"
      version               = "~> 4.16"
      configuration_aliases = []
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.4"
    }
  }
}
