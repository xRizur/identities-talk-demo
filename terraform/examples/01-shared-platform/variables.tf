# --- GitHub template (github-template.tf) -----------------------------------
variable "github_org" {
  description = "GitHub org (or user) that owns the template repo."
  type        = string
}

variable "template_repo_name" {
  description = "Name of the GitHub template repository to create (is_template=true)."
  type        = string
  default     = "azure-identity-app-template"
}

variable "template_repo_visibility" {
  description = "Visibility of the template repo."
  type        = string
  default     = "public"
}

# --- Envoy Gateway (gateway.tf) ----------------------------------------------
variable "envoy_gateway_chart_version" {
  description = "envoyproxy/gateway-helm chart version. v1.2+ provides Gateway API v1 + GA features."
  type        = string
  default     = "v1.2.6"
}

variable "envoy_gateway_namespace" {
  description = "Namespace into which Envoy Gateway is installed and where the shared Gateway lives."
  type        = string
  default     = "envoy-gateway-system"
}

variable "gateway_listener_hostname_suffix" {
  description = "Hostname suffix accepted by the shared Gateway's listener. nip.io = wildcard DNS that resolves *.<ip>.nip.io to <ip>, perfect for plain-HTTP demos."
  type        = string
  default     = "*.nip.io"
}

variable "envoy_lb_wait_seconds" {
  description = "Seconds to wait after creating the Gateway before reading its LB IP. Azure LB allocation usually completes within 60-90s on a warm region."
  type        = string
  default     = "90s"
}

# --- Shared demo storage (the one blob every project reads via Workload Identity) ---
# Lives here because the storage account + blob are *demo content*, not per-project
# structure. All `04-live-demo` projects' runtime UAMIs get Storage Blob Data Reader
# on this single account; the chart reads {{ .Values.storage.* }} from values.yaml.

variable "demo_blob_content" {
  description = "Value of the shared demo blob. Every project's pod fetches and displays this — same content for all, since this is a demo of Workload Identity, not of per-project content."
  type        = string
  default     = "Hello Kraków — this came from Azure Storage, fetched with no secret."
}

variable "tags" {
  description = "Tags applied to Azure resources this stack creates (Envoy LB svc, storage)."
  type        = map(string)
  default = {
    managed_by = "terraform"
    talk       = "azure-identity-meetup"
    example    = "01-shared-platform"
  }
}
