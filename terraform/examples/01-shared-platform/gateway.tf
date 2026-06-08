# =============================================================================
# gateway.tf — Envoy Gateway + shared GatewayClass + Gateway + demo storage
# =============================================================================
# k8s / Azure side of the platform. GitHub template repo lives in a sibling
# file (github-template.tf) — same stack, two files, so you can walk audience
# through each piece independently.
#
# Provisions:
#   - Envoy Gateway (helm) into envoy-gateway-system (installs Gateway API CRDs)
#   - One shared GatewayClass + Gateway with HTTP listener on *.nip.io
#   - Shared demo Storage account + container + blob (read by every project's pod)
# =============================================================================

# --- Envoy Gateway -----------------------------------------------------------
resource "helm_release" "envoy_gateway" {
  name             = "envoy-gateway"
  repository       = "oci://docker.io/envoyproxy"
  chart            = "gateway-helm"
  version          = var.envoy_gateway_chart_version
  namespace        = var.envoy_gateway_namespace
  create_namespace = true

  # Gateway API CRDs ship with the chart; no separate install needed.
  wait    = true
  timeout = 300
}

# --- Shared GatewayClass + Gateway ------------------------------------------
# kubectl_manifest (not kubernetes_manifest) — bypasses plan-time schema
# validation, which would otherwise fail because GatewayClass/Gateway CRDs
# don't exist until helm_release.envoy_gateway has applied.
resource "kubectl_manifest" "gatewayclass" {
  depends_on = [helm_release.envoy_gateway]

  yaml_body = yamlencode({
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "GatewayClass"
    metadata = {
      name = "envoy"
    }
    spec = {
      controllerName = "gateway.envoyproxy.io/gatewayclass-controller"
    }
  })
}

# Gateway: one shared listener on HTTP/80 with wildcard hostname matching
# *.nip.io. All project HTTPRoutes attach here.
resource "kubectl_manifest" "shared_gateway" {
  depends_on = [kubectl_manifest.gatewayclass]

  yaml_body = yamlencode({
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "Gateway"
    metadata = {
      name      = "shared"
      namespace = var.envoy_gateway_namespace
    }
    spec = {
      gatewayClassName = "envoy"
      listeners = [
        {
          name     = "http"
          protocol = "HTTP"
          port     = 80
          hostname = var.gateway_listener_hostname_suffix
          allowedRoutes = {
            namespaces = {
              from = "All"
            }
          }
        }
      ]
    }
  })
}

# Give Envoy + Azure LB time to allocate the public IP before we read it.
resource "time_sleep" "wait_for_envoy_lb" {
  depends_on      = [kubectl_manifest.shared_gateway]
  create_duration = var.envoy_lb_wait_seconds
}

# --- Read the public IP that Envoy created for this Gateway ------------------
# Envoy Gateway labels the LB service with owning-gateway-name=shared.
data "kubernetes_resources" "envoy_lb" {
  depends_on = [time_sleep.wait_for_envoy_lb]

  api_version    = "v1"
  kind           = "Service"
  namespace      = var.envoy_gateway_namespace
  label_selector = "gateway.envoyproxy.io/owning-gateway-name=shared"
}

locals {
  envoy_lb_service = try(data.kubernetes_resources.envoy_lb.objects[0], null)
  envoy_lb_ip      = try(local.envoy_lb_service.status.loadBalancer.ingress[0].ip, "")
}

# --- Shared demo storage -----------------------------------------------------
# One storage account, one blob. Every project's runtime UAMI gets Storage Blob
# Data Reader on this scope (granted by 04-live-demo per project). The chart
# reads the same blob; per-project differentiation is via image/values, not blob.
resource "random_string" "demo_sfx" {
  length  = 8
  upper   = false
  special = false
  numeric = true
}

resource "azurerm_storage_account" "demo" {
  name                     = "stdemo${random_string.demo_sfx.result}"
  resource_group_name      = data.terraform_remote_state.cluster.outputs.identity_resource_group_name
  location                 = data.azurerm_kubernetes_cluster.shared.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  tags                     = var.tags
}

resource "azurerm_storage_container" "demo" {
  name                  = "demo"
  storage_account_id    = azurerm_storage_account.demo.id
  container_access_type = "private"
}

resource "azurerm_storage_blob" "demo" {
  name                   = "message.txt"
  storage_account_name   = azurerm_storage_account.demo.name
  storage_container_name = azurerm_storage_container.demo.name
  type                   = "Block"
  source_content         = var.demo_blob_content
}
