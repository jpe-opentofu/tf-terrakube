output "organization_id" {
  description = "Terrakube organization id"
  value       = terrakube_organization.org.id
}

output "tofu_github_workspace_id" {
  description = "Workspace id for the tofu-github consumer"
  value       = terrakube_workspace_cli.tofu_github.id
}

output "workspace_ids" {
  description = "Workspace IDs keyed by Terrakube workspace name."
  value       = local.workspace_ids
}

output "desired_state_apply_template_id" {
  description = "Desired-state gated apply job template ID."
  value       = try(terrakube_organization_template.this["desired_state_apply"].id, null)
}

output "clerk_team_name" {
  description = "Org-qualified name of the clerk team"
  value       = try(terrakube_team.clerk[0].name, null)
}

output "clerk_plan_apply_template_id" {
  description = "Clerk-approved plan and apply job template ID."
  value       = try(terrakube_organization_template.this["clerk_plan_apply"].id, null)
}

output "deployment_unit_workspaces" {
  description = "Deployment-unit workspace mapping."
  value       = module.deployment_workspaces.deployment_units
}

output "deployment_apply_template_name" {
  description = "Template name for the official Terrakube action TEMPLATE input."
  value       = module.deployment_workspaces.apply_template_name
}

output "deployment_apply_template_id" {
  description = "Deployment-unit API template ID."
  value       = module.deployment_workspaces.apply_template_id
}
