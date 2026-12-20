variable "organization_id" {
  description = "Terrakube organization ID to own the collection."
  type        = string
}

variable "workspace_ids" {
  description = "Workspace IDs that receive the shared OpenBao settings."
  type        = map(string)
}

variable "openbao_address" {
  description = "OpenBao HTTPS endpoint exposed to Terrakube workspaces."
  type        = string
}

variable "openbao_workload_audience" {
  description = "Audience bound by workspace OpenBao JWT roles."
  type        = string
}

variable "openbao_workload_auth_path" {
  description = "OpenBao JWT auth mount path used for login."
  type        = string
}
