output "id" {
  description = "Resource ID of the UAMI."
  value       = azurerm_user_assigned_identity.this.id
}

output "name" {
  description = "Name of the UAMI."
  value       = azurerm_user_assigned_identity.this.name
}

output "client_id" {
  description = "Client ID — annotate the Kubernetes ServiceAccount with azure.workload.identity/client-id = this."
  value       = azurerm_user_assigned_identity.this.client_id
}

output "principal_id" {
  description = "Principal (object) ID of the UAMI."
  value       = azurerm_user_assigned_identity.this.principal_id
}

output "tenant_id" {
  description = "Tenant ID of the UAMI."
  value       = azurerm_user_assigned_identity.this.tenant_id
}

output "federated_credential_subjects" {
  description = "Subjects configured on the identity (for debugging 'no token issued')."
  value       = { for k, v in azurerm_federated_identity_credential.sa : k => v.subject }
}
