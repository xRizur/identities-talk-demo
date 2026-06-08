variable "repository_name" {
  description = "Name of the GitHub repository (without org)."
  type        = string
}

variable "create_repository" {
  description = "If true, create the repository. If false, manage settings on an existing repo."
  type        = bool
  default     = true
}

variable "template_repository" {
  description = <<-EOT
    Optional. If set, create the repository from this template repo (which must have
    is_template=true). When using a template, the workflow file and base files (e.g. Helm
    chart) are inherited from it; this module only commits per-project overrides
    (typically a single values.yaml in var.manifest_files).
  EOT
  type = object({
    owner = string
    name  = string
  })
  default = null
}

variable "repository_description" {
  description = "Repository description (used only when creating)."
  type        = string
  default     = "Per-project deployment to AKS via Workload Identity Federation."
}

variable "repository_visibility" {
  description = "Repository visibility (used only when creating)."
  type        = string
  default     = "private"

  validation {
    condition     = contains(["public", "private", "internal"], var.repository_visibility)
    error_message = "repository_visibility must be one of: public, private, internal."
  }
}

variable "default_branch" {
  description = "Default branch name."
  type        = string
  default     = "main"
}

variable "azure_client_id" {
  description = "Client ID of the project UAMI (passed to azure/login as repo variable)."
  type        = string
}

variable "azure_tenant_id" {
  description = "Entra tenant ID."
  type        = string
}

variable "azure_subscription_id" {
  description = "Azure subscription containing the AKS cluster."
  type        = string
}

variable "aks_cluster_name" {
  description = "AKS cluster name."
  type        = string
}

variable "aks_resource_group" {
  description = "Resource group containing the AKS cluster."
  type        = string
}

variable "k8s_namespace" {
  description = "Kubernetes namespace the workflow will deploy to."
  type        = string
}

variable "extra_repository_variables" {
  description = "Additional non-secret repository variables to set."
  type        = map(string)
  default     = {}
}

variable "manifest_files" {
  description = "Files to commit to the repo (repo path => content). Use to seed Kubernetes manifests so the deploy workflow has something to apply on the first push."
  type        = map(string)
  default     = {}
}

variable "enable_branch_protection" {
  description = "Enable branch protection on the default branch (require PR + checks). Off by default: for this pattern the security boundary is the FIC subject + Azure RBAC, not branch protection. Branch protection on free private repos also requires a paid plan."
  type        = bool
  default     = false
}

variable "environment_name" {
  description = "GitHub Environment the deploy job targets. The OIDC subject becomes repo:{org}/{repo}:environment:{this}, so the project UAMI's federated credential must use subject_type=environment with this value."
  type        = string
  default     = "production"
}

variable "environment_reviewer_user_ids" {
  description = "Optional GitHub user IDs (numeric) that must approve deployments to the environment. Empty = no required reviewers."
  type        = list(number)
  default     = []
}

variable "prevent_self_review" {
  description = "If true, the user who triggered the deployment cannot approve it (only OTHER reviewers can). For solo demo flows you want false — Terraform's PAT triggers the workflow and you approve in the UI as the same identity."
  type        = bool
  default     = false
}

variable "environment_reviewer_team_ids" {
  description = "Optional GitHub team IDs (numeric) that must approve deployments to the environment. The module also grants each team `pull` access to the repo — required by GitHub API, otherwise the reviewer set is silently rejected."
  type        = list(number)
  default     = []
}

variable "reviewer_team_repo_permission" {
  description = "Permission granted to each reviewer team on the repo. `pull` (read) is the minimum GitHub requires for a team to be a valid environment reviewer. Higher (push/admin) only if your reviewers also need to push code."
  type        = string
  default     = "pull"

  validation {
    condition     = contains(["pull", "triage", "push", "maintain", "admin"], var.reviewer_team_repo_permission)
    error_message = "reviewer_team_repo_permission must be one of: pull, triage, push, maintain, admin."
  }
}

variable "required_status_checks" {
  description = "Status check contexts required to merge into default branch."
  type        = list(string)
  default     = []
}

variable "topics" {
  description = "Repository topics."
  type        = list(string)
  default     = []
}

