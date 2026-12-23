# Private, non-secret workspace inputs live in OpenBao KV mount `config`, path
# `terrakube/workspace-variables`, field `workspaces`: a JSON object keyed by
# workspace, then variable name. Committed `workspace_variables` entries win.
data "vault_generic_secret" "workspace_variables" {
  path = "config/terrakube/workspace-variables"
}

locals {
  stored_workspace_variables = jsondecode(nonsensitive(data.vault_generic_secret.workspace_variables.data_json)).workspaces
  workspace_variables = {
    for workspace in setunion(keys(local.stored_workspace_variables), keys(var.workspace_variables)) :
    workspace => merge(try(local.stored_workspace_variables[workspace], {}), try(var.workspace_variables[workspace], {}))
  }
}

module "cli_workspace_variables" {
  source = "./modules/cli-workspace-variables"

  organization_id = terrakube_organization.org.id
  workspace_ids = {
    iac-platform-semaphore = terrakube_workspace_cli.iac_platform_semaphore.id
  }
  workspace_variables = local.workspace_variables
  reserved_variable_names = {
    iac-platform-semaphore = ["openbao_address", "recurring_jobs_enabled"]
  }
}

module "deployment_workspaces" {
  source = "./modules/deployment-units"

  organization_id          = terrakube_organization.org.id
  project_id               = terrakube_project.apps.id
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
