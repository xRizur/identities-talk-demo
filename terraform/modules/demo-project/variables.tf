# =============================================================================
# demo-project — one self-contained project: deploy UAMI + app UAMI + GitHub
#                repo from template + values.yaml. Designed for for_each over
#                a map of projects in 04-live-demo.
# =============================================================================

# --- Per-project (the only things callers ever change per entry) ------------
variable "project_name" {
  description = "Project name. Drives identity names, namespace, repo name (default), and hostname prefix."
  type        = string
}

variable "github_repo_name" {
  description = "GitHub repo name (created from template). Defaults to project_name when empty."
  type        = string
  default     = ""
}

variable "image_repository" {
  description = "Container image repository the chart deploys."
  type        = string
  default     = "mcr.microsoft.com/azure-cli"
}

variable "image_tag" {
  description = "Container image tag. Bumping this is the canonical change-driven demo moment."
  type        = string
  default     = "2.65.0"
}

# --- Shared per-stack (passed in by the calling stack) ---------------------
variable "resource_group_name" {
  description = "RG for the UAMIs."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "github_org" {
  description = "GitHub org that owns the project repo."
  type        = string
}

variable "default_branch" {
  description = "Default branch for the project repo / workflow trigger."
  type        = string
  default     = "main"
}

variable "environment_name" {
  description = "GitHub Environment the deploy job targets (drives the deploy FIC subject)."
  type        = string
  default     = "production"
}

variable "environment_reviewer_teams" {
  description = "GitHub team slugs required to approve deployments to the `production` environment. Recommended path (works via API even when the PAT owner is in the team)."
  type        = list(string)
  default     = []
}

# --- Shared demo storage (from 01-shared-platform's remote state) -----------
variable "demo_storage_account_id" {
  description = "Scope for the runtime UAMI's Storage Blob Data Reader role assignment."
  type        = string
}

variable "demo_storage_account_name" {
  description = "Storage account name passed into chart values.yaml as storage.account."
  type        = string
}

variable "demo_storage_container_name" {
  description = "Container name passed into chart values.yaml as storage.container."
  type        = string
}

variable "demo_blob_name" {
  description = "Blob name passed into chart values.yaml as storage.blob."
  type        = string
}

# --- Platform data (from 01-shared-platform's remote state) -----------------
variable "gateway_ip" {
  description = "Public IP of the shared Envoy Gateway. Hostname = <project_name>.<gateway_ip>.nip.io."
  type        = string
}

variable "template_repo_owner" {
  description = "Owner of the GitHub template repo."
  type        = string
}

variable "template_repo_name" {
  description = "Name of the GitHub template repo."
  type        = string
}

variable "shared_gateway_name" {
  description = "Name of the shared Gateway resource (HTTPRoute parentRefs.name)."
  type        = string
  default     = "shared"
}

variable "envoy_gateway_namespace" {
  description = "Namespace of the shared Gateway."
  type        = string
  default     = "envoy-gateway-system"
}

# --- AKS data (from 00-demo-cluster's remote state) -------------------------
variable "aks_cluster_id" {
  description = "AKS cluster resource ID."
  type        = string
}

variable "aks_cluster_name" {
  description = "AKS cluster name."
  type        = string
}

variable "aks_resource_group_name" {
  description = "AKS cluster resource group."
  type        = string
}

variable "aks_oidc_issuer_url" {
  description = "AKS OIDC issuer URL (for workload identity FIC)."
  type        = string
}

variable "azure_subscription_id" {
  description = "Subscription containing the AKS cluster (passed to repo as AZURE_SUBSCRIPTION_ID)."
  type        = string
}
