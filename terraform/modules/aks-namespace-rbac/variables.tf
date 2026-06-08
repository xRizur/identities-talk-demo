variable "aks_cluster_id" {
  description = <<-EOT
    Full resource ID of the AKS cluster, e.g.:
    /subscriptions/.../resourceGroups/.../providers/Microsoft.ContainerService/managedClusters/{name}

    The cluster MUST have Azure RBAC for Kubernetes Authorization enabled.
  EOT
  type        = string

  validation {
    condition     = can(regex("/providers/Microsoft.ContainerService/managedClusters/", var.aks_cluster_id))
    error_message = "aks_cluster_id must be a managedClusters resource ID."
  }
}

variable "namespace_name" {
  description = "Name of the Kubernetes namespace to create."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.namespace_name)) && length(var.namespace_name) <= 63
    error_message = "namespace_name must be a valid DNS-1123 label (lowercase, alphanumeric/dashes, max 63 chars)."
  }
}

variable "principal_id" {
  description = "Object ID of the AAD principal (UAMI service principal) to grant the role to."
  type        = string
}

variable "role_definition_name" {
  description = <<-EOT
    Built-in AKS role to assign on namespace scope. Common choices:
      - "Azure Kubernetes Service RBAC Reader"        - get, list, watch
      - "Azure Kubernetes Service RBAC Writer"        - reader + create/update/delete most resources
      - "Azure Kubernetes Service RBAC Admin"         - writer + RBAC manipulation in the namespace
      - "Azure Kubernetes Service RBAC Cluster Admin" - cluster-wide superuser (do NOT scope to a namespace)
  EOT
  type        = string
  default     = "Azure Kubernetes Service RBAC Writer"
}

variable "grant_cluster_user_role" {
  description = "Also assign 'Azure Kubernetes Service Cluster User Role' at the cluster scope, so the principal can fetch a non-admin kubeconfig via `az aks get-credentials` (required by azure/aks-set-context with admin: false). In-cluster authorization still comes only from the namespace-scoped role above."
  type        = bool
  default     = true
}

variable "grant_gateway_api_access" {
  description = <<-EOT
    Also create a Kubernetes Role + RoleBinding granting the principal access to
    Gateway API resources (HTTPRoute, Gateway, etc.) in this namespace.

    Why: Azure RBAC for Kubernetes Authorization only covers a known set of
    built-in API groups (core, apps, networking.k8s.io, …). Third-party CRDs
    like gateway.networking.k8s.io are NOT included in built-in Azure roles
    (RBAC Writer / Admin). Without this binding, `helm upgrade` of a chart that
    contains an HTTPRoute gets 403 with:
      "User does not have access to the resource in Azure. Update role assignment to allow access."

    K8s RBAC and Azure RBAC are evaluated together — adding this binding does
    not weaken the Azure-side namespace scope.
  EOT
  type        = bool
  default     = true
}

variable "gateway_api_resources" {
  description = "Resources granted under the gateway.networking.k8s.io API group when grant_gateway_api_access is true. Override to extend (e.g. add referencegrants if you need cross-namespace Gateway routing)."
  type        = list(string)
  default     = ["httproutes", "gateways", "tcproutes", "tlsroutes", "udproutes", "grpcroutes"]
}

variable "namespace_labels" {
  description = "Labels applied to the Kubernetes namespace."
  type        = map(string)
  default     = {}
}

variable "namespace_annotations" {
  description = "Annotations applied to the Kubernetes namespace."
  type        = map(string)
  default     = {}
}
