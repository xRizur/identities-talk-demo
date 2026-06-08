output "id" {
  description = "Resource ID of the user-assigned managed identity."
  value       = azurerm_user_assigned_identity.this.id
}

output "name" {
  description = "Name of the user-assigned managed identity."
  value       = azurerm_user_assigned_identity.this.name
}

output "client_id" {
  description = "Client ID of the identity. Pass this to azure/login as client-id (no secret needed)."
  value       = azurerm_user_assigned_identity.this.client_id
}

output "principal_id" {
  description = "Object ID of the underlying service principal. Use this for role assignments."
  value       = azurerm_user_assigned_identity.this.principal_id
}

output "tenant_id" {
  description = "Entra tenant ID this identity lives in."
  value       = azurerm_user_assigned_identity.this.tenant_id
}

output "federated_credential_subjects" {
  description = "Map of FIC name to the actual subject string Azure will validate against."
  value       = local.fic_subjects
}
