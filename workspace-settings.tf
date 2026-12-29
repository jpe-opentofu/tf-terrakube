# What a workspace gets follows from its attributes, never from its name. Left out means the default of
# modules/workspace-settings, so config/workspaces.yml names only what is special about a workspace.
locals {
  github_attributes = { runner = "executor-2", daily_check = true }

  workspace_attributes = merge(
    { for name, workspace in local.workspace_data.workspaces : name => {
      for field, value in workspace : field => value if !contains(["project", "description", "execution_mode"], field)
    } },
    { for org in local.tofu_github_orgs : "tofu-github-${org}" => local.github_attributes },
    { for name in local.terrakube_local_workspaces : name => {} },
    { for unit in values(var.catalog_areas) : unit.workspace => { runner = unit.runner, proxmox_api = unit.proxmox_api } },
    { for unit in values(var.deployment_units) : unit.workspace => { runner = unit.runner, proxmox_api = unit.proxmox_api } },
  )
}

module "workspace_settings" {
  source = "./modules/workspace-settings"

  organization_id   = terrakube_organization.org.id
  workspace_ids     = local.workspace_ids
  attributes        = local.workspace_attributes
  check_template_id = module.organization_templates.template_ids["drift"]
}

moved {
  from = terrakube_collection.proxmox_api
  to   = module.workspace_settings.terrakube_collection.proxmox_api
}

moved {
  from = terrakube_collection_item.proxmox_api_apply
  to   = module.workspace_settings.terrakube_collection_item.proxmox_api_apply
}

moved {
  from = terrakube_collection_reference.proxmox_api
  to   = module.workspace_settings.terrakube_collection_reference.proxmox_api
}

moved {
  from = module.organization_templates.terrakube_workspace_schedule.drift
  to   = module.workspace_settings.terrakube_workspace_schedule.drift
}
