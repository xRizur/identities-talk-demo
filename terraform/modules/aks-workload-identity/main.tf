# =============================================================================
# aks-workload-identity — runtime (in-cluster) identity via AKS Workload Identity
# =============================================================================
# Same Workload Identity Federation mechanism as the GitHub Actions deploy
# identity, but the trusted issuer is the AKS cluster's OIDC issuer and the
# subject is a Kubernetes ServiceAccount. A pod that uses the annotated SA
# (and carries the azure.workload.identity/use=true label) gets a federated
# token it can exchange for an Entra access token — no stored secret.
# =============================================================================

resource "azurerm_user_assigned_identity" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

# One federated credential per Kubernetes service account.
resource "azurerm_federated_identity_credential" "sa" {
  for_each = var.service_accounts

  name                      = "fic-${each.key}"
  user_assigned_identity_id = azurerm_user_assigned_identity.this.id
  audience                  = ["api://AzureADTokenExchange"]
  issuer                    = var.oidc_issuer_url
  subject                   = "system:serviceaccount:${each.value.namespace}:${each.value.service_account_name}"
}

# Data-plane access for the workload (e.g. read blobs from a storage account).
resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                            = each.value.scope
  role_definition_name             = each.value.role_definition_name
  principal_id                     = azurerm_user_assigned_identity.this.principal_id
  skip_service_principal_aad_check = true
}
