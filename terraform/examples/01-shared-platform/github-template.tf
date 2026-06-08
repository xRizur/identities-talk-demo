# =============================================================================
# github-template.tf — GitHub template repo with the Helm chart + workflow
# =============================================================================
# GitHub side of the platform. Sits next to gateway.tf in the same stack so
# one `terraform apply` provisions everything, but the file split makes it
# easy to walk audience through each piece independently.
#
# Provisions:
#   - GitHub template repository (is_template=true)
#   - 8 seed files in the repo (Helm chart + deploy.yml workflow + README)
#
# 04-live-demo reads template_repo_owner / template_repo_name from this stack's
# outputs and creates per-project repos `from` this template.
# =============================================================================

resource "github_repository" "template" {
  name         = var.template_repo_name
  description  = "Azure Identity demo — Helm chart + OIDC workflow. Used as a GitHub template by terraform/examples/04-live-demo."
  visibility   = var.template_repo_visibility
  has_issues   = true
  has_wiki     = false
  has_projects = false
  auto_init    = true
  is_template  = true

  topics = ["azure", "aks", "workload-identity-federation", "oidc", "gateway-api", "helm"]
}

locals {
  # Repo-path => local file. Stable, small set, no globbing.
  chart_files = {
    "chart/Chart.yaml"                    = "${path.module}/template-content/chart/Chart.yaml"
    "chart/values.yaml"                   = "${path.module}/template-content/chart/values.yaml"
    "chart/templates/serviceaccount.yaml" = "${path.module}/template-content/chart/templates/serviceaccount.yaml"
    "chart/templates/deployment.yaml"     = "${path.module}/template-content/chart/templates/deployment.yaml"
    "chart/templates/service.yaml"        = "${path.module}/template-content/chart/templates/service.yaml"
    "chart/templates/httproute.yaml"      = "${path.module}/template-content/chart/templates/httproute.yaml"
    ".github/workflows/deploy.yml"        = "${path.module}/template-content/.github/workflows/deploy.yml"
    "README.md"                           = "${path.module}/template-content/README.md"
  }
}

resource "github_repository_file" "template_files" {
  for_each = local.chart_files

  repository          = github_repository.template.name
  branch              = "main"
  file                = each.key
  content             = file(each.value)
  commit_message      = "platform: seed ${each.key} (managed by terraform)"
  commit_author       = "terraform"
  commit_email        = "terraform@example.invalid"
  overwrite_on_create = true
}
