output "namespace_name" {
  description = "Name of the created Kubernetes namespace."
  value       = kubernetes_namespace_v1.this.metadata[0].name
}

output "scope_id" {
  description = "Azure RBAC scope assigned (cluster_id/namespaces/namespace_name)."
  value       = local.namespace_scope
}

output "role_assignment_id" {
  description = "Resource ID of the role assignment."
  value       = azurerm_role_assignment.namespace.id
}

output "role_definition_name" {
  description = "Name of the role assigned."
  value       = azurerm_role_assignment.namespace.role_definition_name
}
