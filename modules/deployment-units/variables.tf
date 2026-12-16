variable "organization_id" {
  description = "Organization in which to create the deployment workspaces."
  type        = string
}

variable "tofu_version" {
  description = "OpenTofu version used by the deployment workspaces."
  type        = string
}

variable "existing_workspace_names" {
  description = "Workspace names already managed by the caller; deployment units cannot reuse them."
  type        = set(string)
  default     = []
}

variable "deployment_units" {
  description = "Deployment units keyed by stable selector key, with repository root, workspace name, stage, and optional prerequisites."
  type = map(object({
    root      = string
    workspace = string
    stage     = number
    requires  = optional(set(string), [])
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for key, unit in var.deployment_units :
      can(regex("^[a-z][a-z0-9_]*$", key)) &&
      can(regex("^[a-z][a-z0-9-]*$", unit.workspace)) &&
      can(regex("^[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*$", unit.root)) &&
      contains([0, 1], unit.stage)
    ])
    error_message = "Unit keys must be lowercase snake_case, workspace names lowercase kebab-case, roots relative paths without dot segments, and stages 0 or 1."
  }

  validation {
    condition = (
      length(distinct([for unit in var.deployment_units : unit.workspace])) == length(var.deployment_units) &&
      length(distinct([for unit in var.deployment_units : unit.root])) == length(var.deployment_units) &&
      alltrue([for unit in var.deployment_units : !contains(var.existing_workspace_names, unit.workspace)])
    )
    error_message = "Each deployment unit must have a unique root and workspace name that does not collide with an existing workspace."
  }

  validation {
    condition = alltrue([
      for key, unit in var.deployment_units : alltrue([
        for dependency in unit.requires :
        unit.stage == 1 && try(var.deployment_units[dependency].stage == 0, false)
      ])
    ])
    error_message = "Only stage 1 units may declare prerequisites, and every prerequisite must name an existing stage 0 unit."
  }
}

variable "deployment_repository" {
  description = "HTTPS repository clone URL, without credentials; required when deployment units are configured."
  type        = string
  default     = ""

  validation {
    condition     = length(var.deployment_units) == 0 || can(regex("^https://[A-Za-z0-9.-]+/[A-Za-z0-9_./-]+$", var.deployment_repository))
    error_message = "Configured deployment units require an HTTPS repository URL without credentials, query parameters, or fragments."
  }
}

variable "deployment_branch" {
  description = "Default repository branch for deployment workspaces; the action can pin a job to a commit."
  type        = string
  default     = "main"

  validation {
    condition     = trimspace(var.deployment_branch) != ""
    error_message = "deployment_branch must not be empty."
  }
}

variable "deployment_vcs_id" {
  description = "Existing Terrakube VCS connection ID, when the repository requires authentication."
  type        = string
  default     = null
}

variable "deployment_approval_team" {
  description = "Existing approval team authorized to release saved deployment plans."
  type        = string
  default     = ""

  validation {
    condition     = length(var.deployment_units) == 0 || trimspace(var.deployment_approval_team) != ""
    error_message = "Configured deployment units require an explicit existing approval team; configure its permissions separately."
  }
}
