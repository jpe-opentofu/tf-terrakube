resource "terrakube_workspace_cli" "tf_hermes" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.agents.id
  name            = "tf-hermes"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tf-hermes"]].id
  description     = "Hermes group: guests and firewall"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}
