output "projects" {
  description = "All provisioned projects — paste URLs to verify or share."
  value = {
    for k, m in module.project : k => {
      app_url                       = m.app_url
      repo_url                      = m.repo_url
      namespace                     = m.namespace
      hostname                      = m.hostname
      deploy_identity_client_id     = m.deploy_identity_client_id
      workload_identity_client_id   = m.workload_identity_client_id
      environment_reviewer_team_ids = m.environment_reviewer_team_ids
    }
  }
}

output "app_urls" {
  description = "Just the public URLs (one per project)."
  value       = { for k, m in module.project : k => m.app_url }
}