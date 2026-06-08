output "app_url" {
  description = "Public URL of the deployed app (HTTPRoute on shared Envoy Gateway)."
  value       = "http://${local.hostname}"
}

output "repo_url" {
  description = "Project repository URL."
  value       = module.gh_project.repo_url
}

output "namespace" {
  description = "Kubernetes namespace the app runs in."
  value       = module.namespace_rbac.namespace_name
}

output "deploy_identity_client_id" {
  description = "Deploy UAMI client_id (set as AZURE_CLIENT_ID env var on the repo's production environment)."
  value       = module.deploy_identity.client_id
}

output "deploy_identity_subject" {
  description = "Deploy identity FIC subject(s) — must match the workflow's environment."
  value       = module.deploy_identity.federated_credential_subjects
}

output "workload_identity_client_id" {
  description = "Runtime UAMI client_id (referenced in chart's ServiceAccount annotation)."
  value       = module.workload_identity.client_id
}

output "workload_identity_subject" {
  description = "Runtime identity FIC subject(s) — must match the pod's ServiceAccount."
  value       = module.workload_identity.federated_credential_subjects
}

output "hostname" {
  description = "nip.io hostname under which the app is reachable."
  value       = local.hostname
}

output "environment_reviewer_team_ids" {
  description = "Resolved GitHub numeric team IDs configured as required reviewers. Verify via `gh api repos/<org>/<repo>/environments/production | jq '.protection_rules'`."
  value       = [for t in data.github_team.reviewers : tonumber(t.id)]
}
