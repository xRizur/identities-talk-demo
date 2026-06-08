# --- Kubernetes namespace --------------------------------------------------
resource "kubernetes_namespace_v1" "this" {
  metadata {
    name        = var.namespace_name
    labels      = var.namespace_labels
    annotations = var.namespace_annotations
  }
}

# --- Azure RBAC role assignment on namespace scope -------------------------
locals {
  namespace_scope = "${var.aks_cluster_id}/namespaces/${kubernetes_namespace_v1.this.metadata[0].name}"
}

resource "azurerm_role_assignment" "namespace" {
  scope                = local.namespace_scope
  role_definition_name = var.role_definition_name
  principal_id         = var.principal_id

  skip_service_principal_aad_check = true
}

# --- Cluster User Role (management plane) ----------------------------------
resource "azurerm_role_assignment" "cluster_user" {
  count = var.grant_cluster_user_role ? 1 : 0

  scope                            = var.aks_cluster_id
  role_definition_name             = "Azure Kubernetes Service Cluster User Role"
  principal_id                     = var.principal_id
  skip_service_principal_aad_check = true
}

# --- Kubernetes RBAC for Gateway API CRDs ----------------------------------
resource "kubernetes_role_v1" "gateway_writer" {
  count = var.grant_gateway_api_access ? 1 : 0

  metadata {
    name      = "gateway-api-writer"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  rule {
    api_groups = ["gateway.networking.k8s.io"]
    resources  = var.gateway_api_resources
    verbs      = ["get", "list", "watch", "create", "update", "patch", "delete"]
  }
}

resource "kubernetes_role_binding_v1" "gateway_writer" {
  count = var.grant_gateway_api_access ? 1 : 0

  metadata {
    name      = "gateway-api-writer-deploy"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.gateway_writer[0].metadata[0].name
  }

  subject {
    api_group = "rbac.authorization.k8s.io"
    kind      = "User"
    name      = var.principal_id
  }
}
