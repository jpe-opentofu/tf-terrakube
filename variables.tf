variable "organization_name" {
  description = "Terrakube organization holding every workspace (mirrors the GitHub org login)."
  type        = string
  default     = "dryvist"
}

variable "admin_group" {
  description = "Admin team slug, qualified by the organization name to match TERRAKUBE_ADMIN_GROUP."
  type        = string
  default     = "terrakube-admins"
}

variable "tofu_version" {
  description = "OpenTofu version every workspace runs (single fleet-wide pin; bump deliberately)."
  type        = string
  default     = "1.12.2"

  validation {
    condition     = can(regex("^\\d+\\.\\d+\\.\\d+$", var.tofu_version))
    error_message = "tofu_version must be a plain semver like 1.12.2."
  }
}

variable "terrakube_endpoint" {
  description = "HTTPS URL of the Terrakube API, supplied at apply time because the real domain is not committed."
  type        = string

  validation {
    condition     = can(regex("^https://", var.terrakube_endpoint))
    error_message = "terrakube_endpoint must be an HTTPS URL."
  }
}

variable "openbao_address" {
  description = "Internal HTTPS address of OpenBao, supplied at apply time because the real domain is not committed."
  type        = string

  validation {
    condition     = can(regex("^https://", var.openbao_address))
    error_message = "openbao_address must be an HTTPS URL."
  }
}

variable "openbao_workload_audience" {
  description = "Audience bound by every OpenBao JWT role for Terrakube job identity."
  type        = string
  default     = "openbao.workload.identity"
}

variable "openbao_workload_auth_path" {
  description = "OpenBao JWT auth mount path used for login, such as `auth/<path>/login`."
  type        = string
  default     = "terrakube"
}

variable "desired_state_repo" {
  description = "Repository whose GitHub Actions OIDC token is trusted; empty disables the team, credential, and template."
  type        = string
  default     = ""
}

variable "desired_state_ref" {
  description = "Git ref claim required in the trusted token."
  type        = string
  default     = "refs/heads/main"
}

variable "clerk_workspaces" {
  description = "Workspaces the clerk team may manage; an empty list disables the team and its template."
  type        = list(string)
  default     = []
}

variable "deployment_units" {
  description = "Deployment units keyed by selector. Defaults to the Biz Docker workspace; validated by the deployment-units module."
  type = map(object({
    root      = string
    workspace = string
    stage     = number
    requires  = optional(set(string), [])
  }))
  default = {
    biz_docker = {
      root      = "deployments/biz/docker"
      workspace = "tf-homelab-apps-biz-docker"
      stage     = 0
    }
  }
  nullable = false
}

variable "catalog_areas" {
  description = "Catalog-backed area workspace mappings. Additional entries create deployment workspaces and supply data for all, area, and app scope selection."
  type = map(object({
    tofu_repo = string
    tofu_root = string
    workspace = string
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
  description = "Default repository branch for deployment units."
  type        = string
  default     = "main"
}

variable "deployment_vcs_id" {
  description = "Existing Terrakube VCS connection ID for deployment units, when required."
  type        = string
  default     = null
}

variable "deployment_approval_team" {
  description = "Existing approval team authorized to release saved deployment plans."
  type        = string
  default     = "TERRAFORM_CLI"
}

variable "workspace_variables" {
  description = "Terraform variables per deployment workspace, keyed by workspace then variable name. Set from private workspace inputs, never committed."
  type = map(map(object({
    value       = string
    hcl         = optional(bool, false)
    sensitive   = optional(bool, false)
    description = optional(string, "")
    # Bump to rewrite a sensitive value; sensitive values are write-only.
    value_version = optional(number, 1)
  })))
  default  = {}
  nullable = false
}
