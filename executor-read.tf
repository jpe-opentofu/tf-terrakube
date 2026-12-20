# Read-only organization access for delegated workstation executors.
resource "terrakube_team" "executor_read" {
  name            = "${var.organization_name}:executor-read"
  organization_id = terrakube_organization.org.id
  role            = "read"
}

# Terrakube team tokens use minute precision; one minute is the shortest
# duration supported by the provider resource.
resource "terrakube_team_token" "executor_read" {
  description = "Read-only delegated executor token"
  team_name   = terrakube_team.executor_read.name
  days        = 0
  hours       = 0
  minutes     = 1
}

# Store the token alongside the main Terrakube token under its read-only path.
resource "vault_kv_secret_v2" "executor_read_token" {
  mount = "secret"
  name  = "platform/terrakube/main/ro"

  data_json_wo = sensitive(jsonencode({
    TERRAKUBE_TOKEN = terrakube_team_token.executor_read.value
  }))

  data_json_wo_version = 1
}
