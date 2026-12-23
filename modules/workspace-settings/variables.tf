variable "organization_id" {
  description = "Terrakube organization that owns the workspaces."
  type        = string
}

variable "workspace_ids" {
  description = "IDs of the remotely executed workspaces, keyed by workspace name."
  type        = map(string)
}

variable "check_template_id" {
  description = "Template that a scheduled check runs."
  type        = string
}

variable "attributes" {
  description = <<-EOT
    What is special about a workspace, keyed by its name. runner: executor that takes its runs. proxmox_api: it writes to
    the Proxmox API. daily_check: compare code and live state every day instead of once a week. weekly_check: false leaves
    the workspace without a scheduled check. requires: workspaces whose apply starts a run here.
  EOT
  type = map(object({
    runner       = optional(string, "executor-3")
    proxmox_api  = optional(bool, false)
    daily_check  = optional(bool, false)
    weekly_check = optional(bool, true)
    requires     = optional(set(string), [])
  }))

  validation {
    condition     = alltrue([for settings in values(var.attributes) : contains(["executor-1", "executor-2", "executor-3"], settings.runner)])
    error_message = "runner must be executor-1, executor-2 or executor-3."
  }

  validation {
    condition = alltrue(flatten([
      for name, settings in var.attributes : [for source in settings.requires : source != name && contains(keys(var.attributes), source)]
    ]))
    error_message = "requires may only name other workspaces of this map."
  }
}
