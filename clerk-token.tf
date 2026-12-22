# Token for the clerk team, which may start jobs only in the clerk workspaces and approve only its own template (see main.tf).
# Rotate on the first apply after 25 days, before the 30-day token expires.
resource "time_rotating" "clerk" {
  count = local.clerk_enabled ? 1 : 0

  rotation_days = 25
}

resource "terrakube_team_token" "clerk" {
  count = local.clerk_enabled ? 1 : 0

  description = "Clerk token for plans and applies in the clerk workspaces"
  team_name   = terrakube_team.clerk[0].name
  days        = 30
  hours       = 0
  minutes     = 0

  lifecycle {
    replace_triggered_by = [time_rotating.clerk[0]]
  }
}

# The workspace may write this leaf but not read it back.
resource "vault_kv_secret_v2" "clerk_token" {
  count = local.clerk_enabled ? 1 : 0

  mount        = "int"
  name         = "terrakube/clerk/rw"
  disable_read = true

  data_json_wo = sensitive(jsonencode({
    token = terrakube_team_token.clerk[0].value
  }))

  # Write-only values need a version change to publish each rotated token.
  data_json_wo_version = time_rotating.clerk[0].unix
}
