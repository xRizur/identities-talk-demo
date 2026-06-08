# --- The identity itself ---------------------------------------------------
resource "azurerm_user_assigned_identity" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

locals {
  github_issuer   = "https://token.actions.githubusercontent.com"
  github_audience = "api://AzureADTokenExchange"

  fic_subjects = {
    for k, fc in var.federated_credentials : k =>
    fc.subject_type == "branch" ? "repo:${fc.repo}:ref:refs/heads/${fc.value}" :
    fc.subject_type == "tag" ? "repo:${fc.repo}:ref:refs/tags/${fc.value}" :
    fc.subject_type == "environment" ? "repo:${fc.repo}:environment:${fc.value}" :
    "repo:${fc.repo}:pull_request"
  }
}

resource "azurerm_federated_identity_credential" "github" {
  for_each = var.federated_credentials

  name                      = each.key
  user_assigned_identity_id = azurerm_user_assigned_identity.this.id
  audience                  = [local.github_audience]
  issuer                    = local.github_issuer
  subject                   = local.fic_subjects[each.key]
}

# --- Role assignments -------------------------------------------------------
# Granted to the identity's *principal* (its service principal object id).
resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  principal_id         = azurerm_user_assigned_identity.this.principal_id

  skip_service_principal_aad_check = true
}
