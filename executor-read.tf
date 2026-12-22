# Read-only organization access for delegated workstation executors.
resource "terrakube_team" "executor_read" {
  name            = "${var.organization_name}:executor-read"
  organization_id = terrakube_organization.org.id
  role            = "read"
}

# Rotate on the first apply after 25 days, before the 30-day token expires.
resource "time_rotating" "executor_read" {
  rotation_days = 25
}

resource "terrakube_team_token" "executor_read" {
  description = "Read-only delegated executor token"
  team_name   = terrakube_team.executor_read.name
  days        = 30
  hours       = 0
  minutes     = 0

  lifecycle {
    replace_triggered_by = [time_rotating.executor_read]
  }
}

# The workspace may write this leaf but not read it back.
resource "vault_kv_secret_v2" "executor_read_token" {
  mount        = "int"
  name         = "terrakube/main/ro"
  disable_read = true

  data_json_wo = sensitive(jsonencode({
    token = terrakube_team_token.executor_read.value
  }))

  # Write-only values need a version change to publish each rotated token.
  data_json_wo_version = time_rotating.executor_read.unix
}
