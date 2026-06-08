# --- Repository (create or reference) --------------------------------------
resource "github_repository" "this" {
  count = var.create_repository ? 1 : 0

  name         = var.repository_name
  description  = var.repository_description
  visibility   = var.repository_visibility
  has_issues   = true
  has_wiki     = false
  has_projects = false
  auto_init = var.template_repository == null
  topics    = var.topics

  dynamic "template" {
    for_each = var.template_repository != null ? [var.template_repository] : []
    content {
      owner                = template.value.owner
      repository           = template.value.name
      include_all_branches = false
    }
  }
}

data "github_repository" "this" {
  count = var.create_repository ? 0 : 1
  name  = var.repository_name
}

locals {
  repo_name      = var.create_repository ? github_repository.this[0].name : data.github_repository.this[0].name
  repo_full_name = var.create_repository ? github_repository.this[0].full_name : data.github_repository.this[0].full_name
  repo_url       = var.create_repository ? github_repository.this[0].html_url : data.github_repository.this[0].html_url
  default_branch = var.default_branch

  base_variables = {
    AZURE_CLIENT_ID       = var.azure_client_id
    AZURE_TENANT_ID       = var.azure_tenant_id
    AZURE_SUBSCRIPTION_ID = var.azure_subscription_id
    AKS_CLUSTER_NAME      = var.aks_cluster_name
    AKS_RESOURCE_GROUP    = var.aks_resource_group
    K8S_NAMESPACE         = var.k8s_namespace
  }

  all_variables = merge(local.base_variables, var.extra_repository_variables)
}

# --- Grant reviewer teams access to the repo --------------------------------
resource "github_team_repository" "reviewer_teams" {
  for_each = toset([for id in var.environment_reviewer_team_ids : tostring(id)])

  team_id    = each.value
  repository = local.repo_name
  permission = var.reviewer_team_repo_permission
  depends_on = [github_repository.this]
}

# --- Deployment environment ------------------------------------------------
resource "github_repository_environment" "this" {
  depends_on = [github_team_repository.reviewer_teams]

  repository  = local.repo_name
  environment = var.environment_name

  prevent_self_review = var.prevent_self_review

  dynamic "reviewers" {
    for_each = (length(var.environment_reviewer_user_ids) > 0 || length(var.environment_reviewer_team_ids) > 0) ? [1] : []
    content {
      users = var.environment_reviewer_user_ids
      teams = var.environment_reviewer_team_ids
    }
  }
}

# --- Environment variables (no secrets!) -----------------------------------
resource "github_actions_environment_variable" "this" {
  for_each = local.all_variables

  repository    = local.repo_name
  environment   = github_repository_environment.this.environment
  variable_name = each.key
  value         = each.value
}

# --- Seed application manifests (so the workflow has something to apply) ----
resource "github_repository_file" "manifest" {
  for_each = var.manifest_files

  depends_on = [
    github_repository_environment.this,
    github_actions_environment_variable.this,
  ]

  repository          = local.repo_name
  branch              = local.default_branch
  file                = each.key
  content             = each.value
  commit_message      = "chore: add ${each.key} (managed by terraform)"
  commit_author       = "terraform"
  commit_email        = "terraform@example.invalid"
  overwrite_on_create = true
}