variable "organization_name" {
  description = "Terrakube organization holding every workspace (mirrors the GitHub org login)."
  type        = string
  default     = "dryvist"
}

variable "admin_group" {
  description = "Organization-qualified admin team slug matching TERRAKUBE_ADMIN_GROUP."
  type        = string
  default     = "terrakube-admins"
}

variable "tofu_version" {
  description = "OpenTofu version pinned across all workspaces."
  type        = string
  default     = "1.13.14"

  validation {
    condition     = can(regex("^\\d+\\.\\d+\\.\\d+$", var.tofu_version))
    error_message = "tofu_version must be a plain semver like 1.13.14."
  }
}

variable "terrakube_endpoint" {
  description = "HTTPS URL of the Terrakube API, supplied at apply time."
  type        = string

  validation {
    condition     = can(regex("^https://", var.terrakube_endpoint))
    error_message = "terrakube_endpoint must be an HTTPS URL."
  }
}

variable "openbao_address" {
  description = "Internal HTTPS address of OpenBao, supplied at apply time."
  type        = string

  validation {
    condition     = can(regex("^https://", var.openbao_address))
    error_message = "openbao_address must be an HTTPS URL."
  }
}

variable "openbao_workload_audience" {
  description = "Audience for Terrakube job identity in every OpenBao JWT role."
  type        = string
  default     = "openbao.workload.identity"
}

variable "openbao_workload_auth_path" {
  description = "OpenBao JWT auth mount path, such as `auth/<path>/login`."
  type        = string
  default     = "terrakube"
}

variable "desired_state_repo" {
  description = "Repository trusted for GitHub Actions OIDC; empty disables its team, credential, and template."
  type        = string
  default     = ""
}

variable "desired_state_ref" {
  description = "Git ref claim required in the trusted token."
  type        = string
  default     = "refs/heads/main"
}

variable "clerk_workspaces" {
  description = "Workspaces the clerk team manages; empty disables its team and template."
  type        = list(string)
  default     = []
}

variable "deployment_units" {
  description = "Deployment units keyed by selector; defaults to Biz Docker and is validated by its module."
  type = map(object({
    root      = string
    workspace = string
    stage     = number
    requires  = optional(set(string), [])
    # Settings of the workspace, see modules/workspace-settings.
    runner      = optional(string)
    proxmox_api = optional(bool)
  }))
  default = {
    biz_docker = {
      root      = "deployments/biz/docker"
      workspace = "tf-homelab-apps-biz-docker"
      stage     = 0
    }
    biz_nexus = {
      root      = "deployments/biz/nexus"
      workspace = "tf-homelab-apps-biz-nexus"
      stage     = 0
    }
    biz_nexus_repositories = {
      root      = "deployments/biz/nexus-repositories"
      workspace = "tf-homelab-apps-biz-nexus-repositories"
      stage     = 1
      requires  = ["biz_nexus"]
    }
  }
  nullable = false
}

variable "catalog_areas" {
  description = "Catalog area workspace mappings; extra entries create deployment workspaces and supply all, area, and app selectors."
  type = map(object({
    tofu_repo = string
    tofu_root = string
    workspace = string
    # Settings of the workspace, see modules/workspace-settings.
    runner      = optional(string)
    proxmox_api = optional(bool)
  }))
  default  = {}
  nullable = false
}

variable "deployment_repository" {
  description = "HTTPS repository clone URL for the default deployment unit."
  type        = string
  default     = "https://github.com/jpe-opentofu/tf-homelab-apps.git"
}

variable "deployment_branch" {
  description = "Branch of the deployment workspaces; remote-content runs the uploaded code, main runs the repository."
  type        = string
  default     = "remote-content"
}

variable "deployment_vcs_id" {
  description = "Terrakube VCS connection ID for deployment units, if required."
  type        = string
  default     = null
}

variable "deployment_approval_team" {
  description = "Approval team authorized to release saved plans."
  type        = string
  default     = "TERRAFORM_CLI"
}

variable "workspace_variables" {
  description = "Non-secret deployment and CLI workspace variables; private values come from OpenBao."
  type = map(map(object({
    value       = string
    hcl         = optional(bool, false)
    sensitive   = optional(bool, false)
    description = optional(string, "")
  })))
  default  = {}
  nullable = false
}
