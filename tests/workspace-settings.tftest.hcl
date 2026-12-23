mock_provider "terrakube" {}

variables {
  organization_id   = "00000000-0000-0000-0000-000000000001"
  check_template_id = "00000000-0000-0000-0000-000000000002"
  workspace_ids     = { base = "id-base", app = "id-app", governance = "id-governance", unapplied = "id-unapplied" }
  attributes = {
    base       = { runner = "executor-1", proxmox_api = true }
    app        = { runner = null, proxmox_api = null, requires = ["base"] }
    governance = { runner = "executor-2", daily_check = true }
    local_only = {}
    unapplied  = { weekly_check = false }
  }
}

run "settings_follow_from_attributes_and_not_from_names" {
  command = plan

  module {
    source = "./modules/workspace-settings"
  }

  assert {
    condition     = output.runners == { base = "executor-1", app = "executor-3", governance = "executor-2", local_only = "executor-3", unapplied = "executor-3" }
    error_message = "A workspace takes the runner of its attributes, or executor-3."
  }

  assert {
    condition     = keys(terrakube_collection_reference.proxmox_api) == ["base"] && [terrakube_collection_item.proxmox_api_plan.value, terrakube_collection_item.proxmox_api_apply.value] == ["-parallelism=4", "-parallelism=1"]
    error_message = "Exactly the workspaces that write to the Proxmox API read four objects and write one at a time."
  }

  assert {
    condition = { for name, check in terrakube_workspace_schedule.drift : name => check.schedule } == {
      base       = "0 17 5 ? * SAT *"
      app        = "0 17 5 ? * SAT *"
      governance = "0 17 5 ? * MON-SAT *"
    }
    error_message = "Every workspace needs a weekly check, or a daily one, unless its attributes switch it off."
  }

  assert {
    condition = (
      keys(terrakube_workspace_run_trigger.dependency) == ["base:app"] &&
      terrakube_workspace_run_trigger.dependency["base:app"].source_workspace_id == "id-base" &&
      terrakube_workspace_run_trigger.dependency["base:app"].destination_workspace_id == "id-app"
    )
    error_message = "An apply of a required workspace must start a run in the one that requires it."
  }
}

run "an_unknown_requirement_is_refused" {
  command = plan

  module {
    source = "./modules/workspace-settings"
  }

  variables {
    attributes = {
      base       = { requires = ["missing"] }
      app        = {}
      governance = {}
      unapplied  = {}
    }
  }

  expect_failures = [var.attributes]
}
