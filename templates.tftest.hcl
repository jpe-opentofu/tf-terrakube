mock_provider "terrakube" {}
mock_provider "vault" {}

override_data {
  target = data.vault_generic_secret.github_orgs
  values = {
    data_json = "{\"orgs\":[]}"
  }
}

override_data {
  target = data.vault_generic_secret.local_workspaces
  values = {
    data_json = "{\"workspaces\":[]}"
  }
}

override_data {
  target = data.vault_generic_secret.workspace_variables
  values = {
    data_json = "{\"workspaces\":{}}"
  }
}

run "root_templates_and_drift_schedules_are_defined" {
  command = plan

  plan_options {
    target = [
      terrakube_organization_template.this,
      terrakube_workspace_schedule.drift,
    ]
  }

  override_resource {
    target = terrakube_workspace_cli.slack_apps
    values = {
      id = "test-slack-apps-id"
    }
  }

  variables {
    terrakube_endpoint = "https://terrakube.example.invalid"
    openbao_address    = "https://openbao.example.invalid"
  }

  assert {
    condition = (
      terrakube_organization_template.this["plan_pr"].name == "plan-pr" &&
      terrakube_organization_template.this["apply_no_destroy"].name == "apply-no-destroy" &&
      terrakube_organization_template.this["drift"].name == "drift"
    )
    error_message = "The root module must define plan-pr, apply-no-destroy, and drift templates."
  }

  assert {
    condition = (
      length(terrakube_workspace_schedule.drift) == length(local.workspace_ids) &&
      toset(keys(terrakube_workspace_schedule.drift)) == toset(keys(local.workspace_ids))
    )
    error_message = "Each root-module workspace must have exactly one drift schedule."
  }
}
