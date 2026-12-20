locals {
  proxmox_cli_workspace_names = toset([
    "tofu-proxmox",
    "tofu-proxmox-aws-infra",
    "tofu-proxmox-servarr-config",
  ])

  proxmox_deployment_workspace_names = toset(concat(
    [
      for _, unit in var.deployment_units : unit.workspace
      if(
        can(regex("(^|/)(tofu-proxmox|tf-proxmox[^/]*)(\\.git)?$", trimspace(var.deployment_repository))) ||
        can(regex("^(tofu-proxmox|tf-proxmox[^/]*)$", basename(unit.root)))
      )
    ],
    [
      for _, unit in var.catalog_areas : unit.workspace
      if(
        can(regex("(^|/)(tofu-proxmox|tf-proxmox[^/]*)(\\.git)?$", trimspace(unit.tofu_repo))) ||
        can(regex("^(tofu-proxmox|tf-proxmox[^/]*)$", basename(unit.tofu_root)))
      )
    ],
  ))

  proxmox_workspace_names = setunion(
    local.proxmox_cli_workspace_names,
    local.proxmox_deployment_workspace_names,
  )

  proxmox_workspace_ids = {
    for name, id in local.workspace_ids : name => id
    if contains(local.proxmox_workspace_names, name)
  }
}

resource "terrakube_collection" "proxmox_api" {
  organization_id = terrakube_organization.org.id
  name            = "proxmox-api"
  description     = "Limit Proxmox API runs to two concurrent operations."
  priority        = 10
}

resource "terrakube_collection_item" "proxmox_api_plan" {
  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.proxmox_api.id
  key             = "TF_CLI_ARGS_plan"
  value           = "-parallelism=2"
  description     = "Limit Proxmox plan concurrency."
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

resource "terrakube_collection_item" "proxmox_api_apply" {
  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.proxmox_api.id
  key             = "TF_CLI_ARGS_apply"
  value           = "-parallelism=2"
  description     = "Limit Proxmox apply concurrency."
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

resource "terrakube_collection_reference" "proxmox_api" {
  for_each = local.proxmox_workspace_ids

  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.proxmox_api.id
  workspace_id    = each.value
  description     = "Proxmox API concurrency settings."
}
