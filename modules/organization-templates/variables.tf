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

  # Terrakube encodes the address once more when it sends, so an encoded character arrives broken.
  validation {
    condition     = !strcontains(coalesce(var.drift_alert_url, "none"), "%")
    error_message = "drift_alert_url must not hold percent-encoded characters."
  }
}
