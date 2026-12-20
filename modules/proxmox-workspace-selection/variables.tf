variable "cli_workspace_names" {
  description = "Workspace names created for Proxmox CLI consumers."
  type        = set(string)
}

variable "deployment_repository" {
  description = "HTTPS repository clone URL for the default deployment unit."
  type        = string
}

variable "deployment_units" {
  description = "Deployment units keyed by selector."
  type = map(object({
    root      = string
    workspace = string
    stage     = number
    requires  = optional(set(string), [])
  }))
}

variable "catalog_areas" {
  description = "Catalog-backed area workspace mappings."
  type = map(object({
    tofu_repo = string
    tofu_root = string
    workspace = string
  }))
}
