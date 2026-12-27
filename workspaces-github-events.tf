resource "terrakube_workspace_cli" "github_events" {
  for_each = toset(["aws-github-events-role", "aws-github-events"])

  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.cloud.id
  name            = each.key
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners[each.key]].id
  description     = "GitHub event queue and deployment role"
  # The role root runs by hand; Terrakube keeps only its state.
  execution_mode = each.key == "aws-github-events-role" ? "local" : "remote"
  iac_type       = "tofu"
  iac_version    = var.tofu_version
}
