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

run "clerk_template_rejects_deletes_before_its_own_approval" {
  command = plan

  module {
    source = "./modules/organization-templates"
  }

  variables {
    organization_id = "00000000-0000-0000-0000-000000000001"
    workspace_ids   = { first = "workspace-id-1" }
    clerk_team_name = "example:terrakube-clerk"
  }

  assert {
    condition = [
      for step in yamldecode(terrakube_organization_template.this["clerk_plan_apply"].content).flow : step.name
    ] == ["Plan", "Reject delete actions", "Approve Apply", "Apply"]
    error_message = "The clerk template must reject delete actions between its plan and its approval."
  }

  assert {
    condition = [
      for key, template in terrakube_organization_template.this : key
      if anytrue([for step in yamldecode(template.content).flow : try(step.team, "") == "example:terrakube-clerk"])
    ] == ["clerk_plan_apply"]
    error_message = "Only the clerk template may name the clerk team as its approver."
  }
}
