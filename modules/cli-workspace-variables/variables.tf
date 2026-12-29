variable "organization_id" {
  description = "Existing Terrakube organization ID."
  type        = string
}

variable "workspace_ids" {
  description = "CLI workspace IDs keyed by workspace name."
  type        = map(string)
}

variable "workspace_variables" {
  description = "Terraform variables keyed by workspace, then variable name."
  type = map(map(object({
    value       = string
    hcl         = optional(bool, false)
    sensitive   = optional(bool, false)
    description = optional(string, "")
  })))
}

variable "reserved_variable_names" {
  description = "Variable names managed elsewhere, keyed by workspace name."
  type        = map(set(string))
  default     = {}
}
