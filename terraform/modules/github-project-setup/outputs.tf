output "repo_name" {
  description = "Repository name (without org)."
  value       = local.repo_name
}

output "repo_full_name" {
  description = "Repository full name in 'org/name' form. Use for federated credential subjects."
  value       = local.repo_full_name
}

output "repo_url" {
  description = "HTML URL of the repository."
  value       = local.repo_url
}

output "default_branch" {
  description = "Default branch of the repository."
  value       = local.default_branch
}

output "environment_name" {
  description = "GitHub Environment the deploy job targets (drives the FIC environment subject)."
  value       = github_repository_environment.this.environment
}

output "repository_variables" {
  description = "All non-secret variables managed by this module (scoped to the environment)."
  value       = local.all_variables
}
