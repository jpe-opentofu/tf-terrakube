mock_provider "terrakube" {}

run "executor_team_is_read_only_and_token_is_stored_write_only" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = (
      strcontains(file("${path.module}/../../../executor-read.tf"), "resource \"terrakube_team\" \"executor_read\"") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "name            = \"$${var.organization_name}:executor-read\"") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "role            = \"read\"")
    )
    error_message = "The executor-read team must use Terrakube's read-only role."
  }

  assert {
    condition = (
      strcontains(file("${path.module}/../../../executor-read.tf"), "resource \"terrakube_team_token\" \"executor_read\"") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "team_name   = terrakube_team.executor_read.name") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "days        = 30") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "hours       = 0") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "minutes     = 0")
    )
    error_message = "The executor team token must last 30 days."
  }

  assert {
    condition = (
      strcontains(file("${path.module}/../../../providers.tf"), "source  = \"hashicorp/time\"") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "resource \"time_rotating\" \"executor_read\"") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "rotation_days = 25") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "replace_triggered_by = [time_rotating.executor_read]")
    )
    error_message = "The executor team token must be replaced on the first apply after 25 days."
  }

  assert {
    condition = (
      strcontains(file("${path.module}/../../../executor-read.tf"), "mount        = \"int\"") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "name         = \"terrakube/main/ro\"") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "data_json_wo = sensitive(jsonencode({") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "token = terrakube_team_token.executor_read.value") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "data_json_wo_version = time_rotating.executor_read.unix")
    )
    error_message = "The sensitive team token must be written to int/terrakube/main/ro under token and rewritten on rotation."
  }

  assert {
    condition     = !strcontains(file("${path.module}/../../../outputs.tf"), "executor_read")
    error_message = "The generated team token must not be exposed as a root output."
  }
}
