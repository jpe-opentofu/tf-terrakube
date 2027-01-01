# The part of the Proxmox configuration that each state owns. tofu-proxmox keeps the rest.
locals {
  # The stored entry tofu-proxmox holds the inputs that every Proxmox state shares.
  proxmox_shared = try(local.workspace_variables["tofu-proxmox"], {})

  proxmox_scopes = {
    tf-proxmox-firewall       = []
    tf-proxmox-infrastructure = ["cicd", "database", "networking", "proxmox", "security", "storage"]
    tf-proxmox-llm            = ["agents", "hermes", "llm"]
    tf-proxmox-logging        = ["observability"]
    tf-proxmox-media          = ["automation", "media", "productivity", "smarthome", "workstation"]
  }
}

module "proxmox_scope" {
  source = "./modules/cli-workspace-variables"

  organization_id = terrakube_organization.org.id
  workspace_ids   = { for name in keys(local.proxmox_scopes) : name => terrakube_workspace_cli.config[name].id }
  workspace_variables = {
    for name, groups in local.proxmox_scopes : name => merge(local.proxmox_shared, {
      guest_groups    = { value = jsonencode(groups), hcl = true }
      manage_shared   = { value = "false", hcl = true }
      manage_firewall = { value = jsonencode(name == "tf-proxmox-firewall"), hcl = true }
    })
  }
}

import {
  for_each = {
    for name, id in {
      database_consumers           = "970f7ac0-b1d0-4968-b442-4365b86362fd"
      ssh_ca_trust_rollout_enabled = "c34a6fb0-5704-4894-aab3-da0d12b061b7"
    } : name => id if contains(keys(local.proxmox_shared), name)
  }

  to = module.cli_workspace_variables.terrakube_workspace_variable.cli["tofu-proxmox:${each.key}"]
  id = "${terrakube_organization.org.id},${terrakube_workspace_cli.config["tofu-proxmox"].id},${each.value}"
}

import {
  for_each = {
    for workspace, id in {
      tf-proxmox-infrastructure = "b59f8a77-e1fc-4551-9eb4-c48154b39475"
      tf-proxmox-logging        = "5dbb6ba5-345b-453b-b8a7-e761509dd3bf"
      tf-proxmox-media          = "42d61373-0029-49e5-b765-85fb8bdda2d7"
    } : workspace => id if contains(keys(local.proxmox_shared), "ssh_ca_trust_rollout_enabled")
  }

  to = module.proxmox_scope.terrakube_workspace_variable.cli["${each.key}:ssh_ca_trust_rollout_enabled"]
  id = "${terrakube_organization.org.id},${terrakube_workspace_cli.config[each.key].id},${each.value}"
}
