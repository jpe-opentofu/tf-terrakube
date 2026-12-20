variable "managed_workspace_names" {
  description = "All managed CLI and deployment workspace names."
  type        = set(string)
}

variable "proxmox_workspace_names" {
  description = "Workspace names selected by the Proxmox workspace selection module."
  type        = set(string)
}

variable "cloud_saas_workspace_names" {
  description = "Managed GitHub, Cloudflare, and other cloud or SaaS workspace names."
  type        = set(string)
}
