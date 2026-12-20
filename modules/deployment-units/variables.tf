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
        contains(keys(var.deployment_units), dependency) &&
        dependency != key &&
        !try(contains(var.deployment_units[dependency].requires, key), false)
      ])
    ])
    error_message = "Every prerequisite must name a different existing unit, and dependency pairs must not form a cycle."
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

variable "catalog_areas" {
  description = "Catalog-backed area workspaces keyed by area name. An entry matching a deployment unit reuses that unit."
  type = map(object({
    tofu_repo = string
    tofu_root = string
    workspace = string
  }))
  default  = {}
  nullable = false

  validation {
    condition = (
      alltrue([
        for area, unit in var.catalog_areas :
        can(regex("^[a-z][a-z0-9_]*$", area)) &&
        !contains(keys(var.deployment_units), "catalog_${area}") &&
        (
          can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", trimspace(unit.tofu_repo))) ||
          can(regex("^https://github[.]com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+([.]git)?$", trimspace(unit.tofu_repo)))
        ) &&
        can(regex("^[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*$", unit.tofu_root)) &&
        can(regex("^[a-z][a-z0-9-]*$", unit.workspace)) &&
        (
          contains([for existing in values(var.deployment_units) : existing.workspace], unit.workspace) ||
          !contains(var.existing_workspace_names, unit.workspace)
        )
      ]) &&
      length(distinct([for unit in values(var.catalog_areas) : unit.workspace])) == length(var.catalog_areas) &&
      length(distinct([for unit in values(var.catalog_areas) : unit.tofu_root])) == length(var.catalog_areas) &&
      alltrue([
        for catalog_unit in values(var.catalog_areas) : alltrue([
          for deployment_unit in values(var.deployment_units) :
          (catalog_unit.workspace != deployment_unit.workspace && catalog_unit.tofu_root != deployment_unit.root) ||
          (
            catalog_unit.workspace == deployment_unit.workspace &&
            catalog_unit.tofu_root == deployment_unit.root &&
            var.deployment_repository == (
              startswith(trimspace(catalog_unit.tofu_repo), "https://")
              ? (endswith(trimspace(catalog_unit.tofu_repo), ".git") ? trimspace(catalog_unit.tofu_repo) : "${trimspace(catalog_unit.tofu_repo)}.git")
              : "https://github.com/${trimsuffix(trimspace(catalog_unit.tofu_repo), ".git")}.git"
            )
          )
        ])
      ])
    )
    error_message = "Catalog areas require valid area ids, GitHub repositories, roots and workspace names. Area workspace/root collisions must exactly reuse an existing unit."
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
    condition     = length(var.deployment_units) + length(var.catalog_areas) == 0 || trimspace(var.deployment_approval_team) != ""
    error_message = "Configured deployment units require an explicit existing approval team; configure its permissions separately."
  }
}

variable "workspace_variables" {
  description = "Non-secret Terraform input variables keyed by deployment workspace name, then variable name. Supply environment-specific values from a private source; none belong in committed configuration. Secrets come from OpenBao, never from these inputs."
  type = map(map(object({
    value       = string
    hcl         = optional(bool, false)
    description = optional(string, "")
  })))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for workspace, inputs in var.workspace_variables :
      contains(concat([for unit in values(var.deployment_units) : unit.workspace], [for unit in values(var.catalog_areas) : unit.workspace]), workspace) &&
      alltrue([for name in keys(inputs) : can(regex("^[A-Za-z_][A-Za-z0-9_]*$", name))])
    ])
    error_message = "Each workspace must be a declared deployment unit or catalog area workspace, and each variable name must be a valid identifier."
  }
}

variable "workspace_agent_keys" {
  description = "Executor key assigned to each managed workspace name."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "executor_agent_ids" {
  description = "Terrakube agent IDs keyed by executor key."
  type        = map(string)
  default     = {}
  nullable    = false
}
