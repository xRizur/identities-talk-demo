output "envoy_gateway_public_ip" {
  description = "Public IP of the shared Envoy Gateway. Use in 04-live-demo as gateway_ip; hostnames become <project>.<this>.nip.io."
  value       = local.envoy_lb_ip
}

output "envoy_gateway_namespace" {
  description = "Namespace where Envoy Gateway and the shared Gateway live."
  value       = var.envoy_gateway_namespace
}

output "shared_gateway_name" {
  description = "Name of the shared Gateway resource (HTTPRoutes parentRefs.name)."
  value       = "shared"
}

# --- Shared demo storage (consumed by every project in 04-live-demo) --------
output "demo_storage_account_id" {
  description = "Scope for the runtime UAMI's 'Storage Blob Data Reader' role assignment (granted per project in 04)."
  value       = azurerm_storage_account.demo.id
}

output "demo_storage_account_name" {
  description = "Storage account name passed into the chart via values.yaml (storage.account)."
  value       = azurerm_storage_account.demo.name
}

output "demo_storage_container_name" {
  description = "Container name passed into the chart via values.yaml (storage.container)."
  value       = azurerm_storage_container.demo.name
}

output "demo_blob_name" {
  description = "Blob name passed into the chart via values.yaml (storage.blob)."
  value       = azurerm_storage_blob.demo.name
}

output "ready_to_use" {
  description = "Sanity-check block: paste into 04-live-demo/terraform.tfvars if not using remote_state."
  value       = <<-EOT
    envoy_gateway_ip            = "${local.envoy_lb_ip}"
    template_repo_owner         = "${var.github_org}"
    template_repo_name          = "${github_repository.template.name}"
    demo_storage_account_name   = "${azurerm_storage_account.demo.name}"
    demo_storage_container_name = "${azurerm_storage_container.demo.name}"
    demo_blob_name              = "${azurerm_storage_blob.demo.name}"
  EOT
}

# --- GitHub template repo (github-template.tf) -------------------------------
output "template_repo_owner" {
  description = "GitHub owner of the template repository (consumed by 04-live-demo)."
  value       = var.github_org
}

output "template_repo_name" {
  description = "Name of the GitHub template repository."
  value       = github_repository.template.name
}

output "template_repo_url" {
  description = "Click-through URL to the template repo."
  value       = github_repository.template.html_url
}
