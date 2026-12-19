module "deployment_workspaces" {
  source = "./modules/deployment-units"

  organization_id          = terrakube_organization.org.id
  tofu_version             = var.tofu_version
  existing_workspace_names = concat(keys(local.existing_workspace_ids), tolist(local.terrakube_local_workspaces))
  deployment_units         = var.deployment_units
  catalog_areas            = var.catalog_areas
  deployment_repository    = var.deployment_repository
  deployment_branch        = var.deployment_branch
  deployment_vcs_id        = var.deployment_vcs_id
  deployment_approval_team = var.deployment_approval_team
  workspace_variables      = var.workspace_variables
}
