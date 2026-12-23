variable "organization_id" {
  description = "Terrakube organization that owns the templates."
  type        = string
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

variable "drift_alert_url" {
  description = "Webhook that receives drift results; null sends none."
  type        = string
  default     = null
}
