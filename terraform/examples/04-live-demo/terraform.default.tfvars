github_org = "xRizr"
# Reviewer-as-team: avoids the "can't add yourself as user reviewer" API quirk.
# Note: do NOT use the special "owners" team — it's the org's built-in admin
# role, treated as a team by data sources but with implicit-only repo access
# that the API can't grant/read explicitly. Use a regular team you create.
environment_reviewer_teams = ["platform-reviewers"]

# One project for the first test apply. After it bootstraps end-to-end
# (~3-4 min) and http://demo-pre.<gateway_ip>.nip.io responds, add more:
#   demo-live = {}
#   payments  = { image_tag = "2.65.0" }
projects = {
  demo-pre = {
    image_repository = "mcr.microsoft.com/azure-cli"
    image_tag        = "2.65.0"
  }
}
