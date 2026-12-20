variable "organization_id" {
  description = "Terrakube organization that owns the templates."
  type        = string
}

variable "workspace_ids" {
  description = "Workspace IDs keyed by the fleet-wide workspace name."
  type        = map(string)
}

variable "desired_state_team_name" {
  description = "Optional team name for the desired-state apply template."
  type        = string
  default     = null
}

variable "clerk_team_name" {
  description = "Optional team name for the clerk-approved template."
  type        = string
  default     = null
}
