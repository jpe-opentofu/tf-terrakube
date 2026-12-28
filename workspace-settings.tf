# What a workspace gets follows from its attributes here, never from its name. Left out means the default of
# modules/workspace-settings, so a new workspace needs a line only for what is special about it.
locals {
  github_attributes  = { runner = "executor-2", daily_check = true }
  proxmox_attributes = { runner = "executor-1", proxmox_api = true }

  workspace_attributes = merge(
    {
      aws-github-events      = { runner = "executor-2" }
      aws-github-events-role = { runner = "executor-2", weekly_check = false }
      github-org-secrets     = { runner = "executor-2" }
      iac-platform           = { daily_check = true }
      iac-platform-semaphore = { daily_check = true }
      # A scheduled check needs the code that an apply stores, and these have no apply.
      slack-apps                  = { runner = "executor-2", weekly_check = false }
      tf-agents                   = { runner = "executor-2", weekly_check = false }
      tf-cloudflare               = { runner = "executor-2", weekly_check = false }
      tf-hermes                   = merge(local.proxmox_attributes, { weekly_check = false })
      tf-smarthome                = {}
      tofu-aws-production         = { runner = "executor-2" }
      tofu-github                 = local.github_attributes
      tofu-github-jpe-cribl-packs = local.github_attributes
      tofu-proxmox                = local.proxmox_attributes
      tofu-proxmox-aws-infra      = local.proxmox_attributes
      tofu-proxmox-servarr-config = local.proxmox_attributes
      tofu-runs-on                = { runner = "executor-2" }
      tofu-unifi                  = {}
    },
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
