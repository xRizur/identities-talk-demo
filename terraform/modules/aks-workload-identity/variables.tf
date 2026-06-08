variable "name" {
  description = "Name of the user-assigned managed identity for the in-cluster workload."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the UAMI."
  type        = string
}

variable "location" {
  description = "Azure region for the UAMI."
  type        = string
}

variable "oidc_issuer_url" {
  description = "The AKS cluster's OIDC issuer URL (azurerm_kubernetes_cluster.oidc_issuer_url). This is the trusted issuer for the federated credential — different from GitHub's issuer."
  type        = string
}

variable "service_accounts" {
  description = <<-EOT
    Kubernetes service accounts that may assume this identity. One federated
    credential is created per entry. The subject becomes
    system:serviceaccount:{namespace}:{service_account_name}.
  EOT
  type = map(object({
    namespace            = string
    service_account_name = string
  }))

  validation {
    condition     = length(var.service_accounts) <= 20
    error_message = "Azure allows at most 20 federated identity credentials per identity."
  }
}

variable "role_assignments" {
  description = "Azure RBAC role assignments granted to this identity (e.g. Storage Blob Data Reader on a storage account). Keyed by a stable name."
  type = map(object({
    scope                = string
    role_definition_name = string
  }))
  default = {}
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
