# Private workspace inputs live in OpenBao KV mount `config`, path
# `terrakube/workspace-variables`, field `workspaces`: a JSON object keyed by
# workspace, then variable name. Committed `workspace_variables` entries win. A stored entry is
# sensitive in Terrakube unless it says `"sensitive": false`.
data "vault_generic_secret" "workspace_variables" {
  path = "config/terrakube/workspace-variables"
}

locals {
  stored_workspace_variables = {
    for workspace, inputs in jsondecode(nonsensitive(data.vault_generic_secret.workspace_variables.data_json)).workspaces :
    workspace => { for name, input in inputs : name => merge({ sensitive = true }, input) }
  }
  workspace_variables = {
    for workspace in setunion(keys(local.stored_workspace_variables), keys(var.workspace_variables)) :
    workspace => merge(try(local.stored_workspace_variables[workspace], {}), try(var.workspace_variables[workspace], {}))
  }
  # The bootstrap workspace also takes broker_user_name. Only the region and boundary apply to both roots.
  github_events_shared = {
    for key, input in try(local.workspace_variables["aws-github-events-role"], {}) :
    key => input if contains(["aws_region", "boundary_policy_name"], key)
  }
}

module "cli_workspace_variables" {
  source = "./modules/cli-workspace-variables"

  organization_id = terrakube_organization.org.id
  workspace_ids = merge(local.github_events_ids, {
    for name in ["iac-platform-semaphore", "tf-cloudflare", "tofu-proxmox", "tofu-proxmox-aws-infra"] : name => terrakube_workspace_cli.config[name].id
  })
  workspace_variables = merge(local.workspace_variables, {
    aws-github-events = merge(local.github_events_shared, {
      vault_secret_path = { value = "apps/github-events" }
    })
  })
  reserved_variable_names = {
    iac-platform-semaphore = ["openbao_address", "recurring_jobs_enabled"]
  }
}

module "deployment_workspaces" {
  source = "./modules/deployment-units"

  organization_id          = terrakube_organization.org.id
  project_id               = terrakube_project.config["apps"].id
  tofu_version             = var.tofu_version
  existing_workspace_names = concat(keys(local.existing_workspace_ids), tolist(local.terrakube_local_workspaces))
  deployment_units         = var.deployment_units
  catalog_areas            = var.catalog_areas
  deployment_repository    = var.deployment_repository
  deployment_branch        = var.deployment_branch
  deployment_vcs_id        = var.deployment_vcs_id
  deployment_approval_team = var.deployment_approval_team
  workspace_variables      = module.cli_workspace_variables.deployment_workspace_variables
  workspace_agent_keys     = module.workspace_settings.runners
  executor_agent_ids       = { for key, agent in terrakube_self_hosted_agent.executor : key => agent.id }
}
