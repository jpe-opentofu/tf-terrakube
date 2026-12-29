# Each fixed workspace is declared in config/workspaces.yml.
resource "terrakube_workspace_cli" "config" {
  for_each = local.workspace_data.workspaces

  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.config[each.value.project].id
  name            = each.key
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners[each.key]].id
  description     = each.value.description
  execution_mode  = try(each.value.execution_mode, "remote")
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

data "terrakube_workspace" "tf_proxmox_ai" {
  name         = "tf-proxmox-ai"
  organization = var.organization_name
}

import {
  to = terrakube_workspace_cli.config["tf-proxmox-ai"]
  id = "${terrakube_organization.org.id},${data.terrakube_workspace.tf_proxmox_ai.id}"
}

import {
  to = terrakube_workspace_variable.openbao_role["tf-proxmox-ai"]
  id = "${terrakube_organization.org.id},${data.terrakube_workspace.tf_proxmox_ai.id},00f3ab48-a4e4-45f9-94e6-6b9e927e0ef5"
}

data "vault_generic_secret" "local_workspaces" {
  path = "config/terrakube/local-workspaces"
}

locals {
  terrakube_local_workspaces = toset(jsondecode(nonsensitive(data.vault_generic_secret.local_workspaces.data_json)).workspaces)
}

data "terrakube_workspace" "local" {
  for_each = local.terrakube_local_workspaces

  name         = each.key
  organization = var.organization_name
}

resource "terrakube_workspace_cli" "local" {
  for_each = local.terrakube_local_workspaces

  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.config["platform"].id
  name            = each.key
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners[each.key]].id
  description     = "Locally executed workspace"
  execution_mode  = "local"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_github_org" {
  for_each = local.tofu_github_orgs

  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.config["github"].id
  name            = "tofu-github-${each.key}"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-github-${each.key}"]].id
  description     = "GitHub org governance as code (rulesets, labels, repo settings)"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

locals {
  workspace_ids = merge(local.existing_workspace_ids, module.deployment_workspaces.workspace_ids)

  github_events_ids = {
    for name in ["aws-github-events", "aws-github-events-role"] : name => terrakube_workspace_cli.config[name].id
  }

  existing_workspace_ids = merge(
    { for name, workspace in terrakube_workspace_cli.config : name => workspace.id },
    { for org, workspace in terrakube_workspace_cli.tofu_github_org : "tofu-github-${org}" => workspace.id },
  )
}

# OpenTofu 1.7+ supports for_each in import blocks:
# https://opentofu.org/docs/v1.7/language/import/
import {
  for_each = local.terrakube_local_workspaces
  to       = terrakube_workspace_cli.local[each.key]
  id       = "${terrakube_organization.org.id},${data.terrakube_workspace.local[each.key].id}"
}
