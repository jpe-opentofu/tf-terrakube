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
      strcontains(file("${path.module}/../../../executor-read.tf"), "days        = 0") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "hours       = 0") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "minutes     = 1")
    )
    error_message = "The executor team token must last the provider's minimum one minute."
  }

  assert {
    condition = (
      strcontains(file("${path.module}/../../../executor-read.tf"), "name  = \"platform/terrakube/main/ro\"") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "data_json_wo = sensitive(jsonencode({") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "TERRAKUBE_TOKEN = terrakube_team_token.executor_read.value") &&
      strcontains(file("${path.module}/../../../executor-read.tf"), "data_json_wo_version = 1")
    )
    error_message = "The sensitive team token must be written only at the read-only OpenBao path."
  }

  assert {
    condition = !strcontains(file("${path.module}/../../../outputs.tf"), "executor_read")
    error_message = "The generated team token must not be exposed as a root output."
  }
}
