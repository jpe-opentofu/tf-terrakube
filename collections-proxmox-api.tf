module "proxmox_workspace_selection" {
  source = "./modules/proxmox-workspace-selection"

  cli_workspace_names = toset([
    "tofu-proxmox",
    "tofu-proxmox-aws-infra",
    "tofu-proxmox-servarr-config",
  ])
  deployment_repository = var.deployment_repository
  deployment_units      = var.deployment_units
  catalog_areas         = var.catalog_areas
}

locals {
  proxmox_workspace_ids = {
    for name, id in local.workspace_ids : name => id
    if contains(module.proxmox_workspace_selection.names, name)
  }
}

resource "terrakube_collection" "proxmox_api" {
  organization_id = terrakube_organization.org.id
  name            = "proxmox-api"
  description     = "Limit concurrent Proxmox API operations: plans read in parallel, applies write one at a time."
  priority        = 10
}

resource "terrakube_collection_item" "proxmox_api_plan" {
  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.proxmox_api.id
  key             = "TF_CLI_ARGS_plan"
  value           = "-parallelism=10"
  description     = "Limit Proxmox plan concurrency."
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

resource "terrakube_collection_item" "proxmox_api_apply" {
  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.proxmox_api.id
  key             = "TF_CLI_ARGS_apply"
  value           = "-parallelism=1"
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
