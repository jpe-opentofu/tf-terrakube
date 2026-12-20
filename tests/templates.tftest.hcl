mock_provider "terrakube" {}

run "templates_and_drift_schedules_are_defined" {
  command = plan

  module {
    source = "./modules/organization-templates"
  }

  variables {
    organization_id = "00000000-0000-0000-0000-000000000001"
    workspace_ids   = { first = "workspace-id-1", second = "workspace-id-2" }
  }

  assert {
    condition = (
      terrakube_organization_template.this["plan_pr"].name == "plan-pr" &&
      terrakube_organization_template.this["apply_no_destroy"].name == "apply-no-destroy" &&
      terrakube_organization_template.this["drift"].name == "drift"
    )
    error_message = "The templates module must define plan-pr, apply-no-destroy, and drift templates."
  }

  assert {
    condition = (
      length(terrakube_workspace_schedule.drift) == length(local.workspace_ids) &&
      toset(keys(terrakube_workspace_schedule.drift)) == toset(keys(local.workspace_ids))
    )
    error_message = "Each configured workspace must have exactly one drift schedule."
  }
}
