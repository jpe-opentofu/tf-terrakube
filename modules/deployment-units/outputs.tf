output "deployment_units" {
  description = "Deployment-unit and catalog-area mapping with provisioned workspace IDs."
  value = {
    for key, unit in local.deployment_units : key => merge(unit, {
      workspace_id = terrakube_workspace_vcs.unit[key].id
    })
  }
}

output "workspace_ids" {
  description = "Workspace IDs keyed by workspace name."
  value       = { for workspace in terrakube_workspace_vcs.unit : workspace.name => workspace.id }
}

output "workspace_agent_ids" {
  description = "Executor agent IDs keyed by workspace name."
  value       = { for workspace in terrakube_workspace_vcs.unit : workspace.name => workspace.agent_id }
}

output "apply_template_name" {
  description = "Template name for the official Terrakube action TEMPLATE input."
  value       = try(terrakube_organization_template.apply[0].name, null)
}

output "apply_template_id" {
  description = "Template ID for API consumers."
  value       = try(terrakube_organization_template.apply[0].id, null)
}
