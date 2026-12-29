output "organization_id" {
  description = "Terrakube organization id"
  value       = terrakube_organization.org.id
}

output "tofu_github_workspace_id" {
  description = "Workspace id for the tofu-github consumer"
  value       = terrakube_workspace_cli.config["tofu-github"].id
}

output "workspace_ids" {
  description = "Workspace ids keyed by the fleet-wide Terrakube workspace name"
  value       = local.workspace_ids
}

output "desired_state_apply_template_id" {
  description = "Job template id for the desired-state gated apply workflow input"
  value       = try(module.organization_templates.template_ids["desired_state_apply"], null)
}

output "clerk_team_name" {
  description = "Org-qualified name of the clerk team"
  value       = try(terrakube_team.clerk[0].name, null)
}

output "clerk_plan_apply_template_id" {
  description = "Job template id for the clerk-approved plan and apply workflow"
  value       = try(module.organization_templates.template_ids["clerk_plan_apply"], null)
}

output "deployment_unit_workspaces" {
  description = "Deployment-unit mapping with workspace IDs."
  value       = module.deployment_workspaces.deployment_units
}

output "deployment_apply_template_name" {
  description = "Template name for the official Terrakube action TEMPLATE input."
  value       = module.deployment_workspaces.apply_template_name
}

output "deployment_apply_template_id" {
  description = "Template ID for deployment-unit API consumers."
  value       = module.deployment_workspaces.apply_template_id
}
