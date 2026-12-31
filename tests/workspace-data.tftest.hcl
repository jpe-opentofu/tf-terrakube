run "workspace_data_has_only_known_projects_and_fields" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = length(setsubtract(
      keys(yamldecode(file("${path.module}/../../../config/workspaces.yml"))), ["projects", "workspaces"]
    )) == 0
    error_message = "config/workspaces.yml has a top-level key that nothing reads."
  }

  assert {
    condition = alltrue([
      for workspace in values(yamldecode(file("${path.module}/../../../config/workspaces.yml")).workspaces) :
      contains(keys(yamldecode(file("${path.module}/../../../config/workspaces.yml")).projects), workspace.project) &&
      length(setsubtract(keys(workspace), [
        "project", "description", "execution_mode", "runner", "proxmox_api", "daily_check", "weekly_check", "requires"
      ])) == 0
    ])
    error_message = "A workspace in config/workspaces.yml names an undeclared project or has a field that nothing reads."
  }
}
