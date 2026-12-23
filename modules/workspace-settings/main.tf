terraform {
  required_version = ">= 1.11"

  required_providers {
    terrakube = {
      source  = "azbuilder/terrakube"
      version = "~> 0.35.0"
    }
  }
}

locals {
  proxmox_workspace_ids = { for name, id in var.workspace_ids : name => id if var.attributes[name].proxmox_api }

  run_triggers = merge([
    for name, id in var.workspace_ids : {
      for source in var.attributes[name].requires : "${source}:${name}" => { source = var.workspace_ids[source], destination = id }
    }
  ]...)
}

# A plan reads four objects at a time: with OpenTofu's default of ten, Proxmox drops some reads that one node passes on
# to another, and the provider does not repeat them. Writes go one at a time, because the firewall rules of a cluster
# share one file.
resource "terrakube_collection" "proxmox_api" {
  organization_id = var.organization_id
  name            = "proxmox-api"
  description     = "Limits for workspaces that write to the Proxmox API"
  priority        = 10
}

resource "terrakube_collection_item" "proxmox_api_plan" {
  organization_id = var.organization_id
  collection_id   = terrakube_collection.proxmox_api.id
  key             = "TF_CLI_ARGS_plan"
  value           = "-parallelism=4"
  description     = "Limit Proxmox plan concurrency."
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

resource "terrakube_collection_item" "proxmox_api_apply" {
  organization_id = var.organization_id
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

  organization_id = var.organization_id
  collection_id   = terrakube_collection.proxmox_api.id
  workspace_id    = each.value
  description     = "Proxmox API concurrency settings."
}

# No check runs on Sunday, when the nodes restart.
resource "terrakube_workspace_schedule" "drift" {
  for_each = { for name, id in var.workspace_ids : name => id if var.attributes[name].weekly_check }

  workspace_id = each.value
  template_id  = var.check_template_id
  schedule     = var.attributes[each.key].daily_check ? "0 17 5 ? * MON-SAT *" : "0 17 5 ? * SAT *"
}

resource "terrakube_workspace_run_trigger" "dependency" {
  for_each = local.run_triggers

  source_workspace_id      = each.value.source
  destination_workspace_id = each.value.destination
  enabled                  = true
}
