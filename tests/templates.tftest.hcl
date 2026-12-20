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

run "cli_apply_template_binds_the_saved_plan" {
  command = plan

  module {
    source = "./modules/organization-templates"
  }

  variables {
    organization_id = "00000000-0000-0000-0000-000000000001"
    workspace_ids   = { first = "workspace-id-1" }
  }

  assert {
    condition = length([
      for step in yamldecode(terrakube_organization_template.this["cli_plan_apply"].content).flow :
      step if step.type == "terraformApply" && try(step.requireSavedPlan, false)
    ]) == 1
    error_message = "The CLI apply template must set requireSavedPlan on its apply step so CLI-driven applies use the plan their own run saved and approved."
  }
}
