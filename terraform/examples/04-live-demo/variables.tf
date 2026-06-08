# =============================================================================
# 04-live-demo — variables
# =============================================================================
# Five knobs. Everything else (RG, location, default branch, paths) is read
# from the upstream stacks' state or hardcoded — this is a demo, not a
# multi-tenant platform config.

variable "projects" {
  description = <<-EOT
    Map of project_name => per-project config. Each entry provisions a full
    project (UAMI deploy + UAMI app + repo from template + values.yaml).

    Add an entry, terraform apply, ~3-4 min later the app is reachable at
    http://<project_name>.<envoy_gateway_ip>.nip.io
  EOT

  type = map(object({
    github_repo_name = optional(string, "")
    image_repository = optional(string, "mcr.microsoft.com/azure-cli")
    image_tag        = optional(string, "2.65.0")
  }))

  default = {}
}

variable "github_org" {
  description = "GitHub org that will own the new project repositories and host the reviewer team."
  type        = string
}

variable "environment_name" {
  description = "GitHub Environment the deploy job targets. Drives the deploy FIC subject (repo:<org>/<repo>:environment:<this>) — keep aligned with workflow's `environment:` key."
  type        = string
  default     = "production"
}

variable "environment_reviewer_teams" {
  description = "GitHub team slugs (in var.github_org) required to approve deployments. Recommended path: works via API even when the PAT owner is in the team."
  type        = list(string)
  default     = []
}
