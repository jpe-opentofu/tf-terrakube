mock_provider "terrakube" {}

run "projects_and_workspace_project_ids_are_declared" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = alltrue([
      for project in ["proxmox", "platform", "github", "network", "cloud", "apps"] : can(regex(
        "resource\\s+\"terrakube_project\"\\s+\"${project}\"\\s*\\{[^}]*name\\s*=\\s*\"${project}\"",
        file("${path.module}/../../../projects.tf")
      ))
    ])
    error_message = "Each Terrakube project must be declared with its matching name."
  }

  assert {
    condition = (
      length(regexall(
        "resource\\s+\"terrakube_workspace_cli\"\\s+\"[^\"]+\"\\s*\\{",
        file("${path.module}/../../../workspaces.tf")
        )) + length(regexall(
        "resource\\s+\"terrakube_workspace_cli\"\\s+\"[^\"]+\"\\s*\\{",
        file("${path.module}/../../../workspaces-tofu-github.tf")
      )) > 0 &&
      length(regexall(
        "resource\\s+\"terrakube_workspace_cli\"\\s+\"[^\"]+\"\\s*\\{",
        file("${path.module}/../../../workspaces.tf")
        )) + length(regexall(
        "resource\\s+\"terrakube_workspace_cli\"\\s+\"[^\"]+\"\\s*\\{",
        file("${path.module}/../../../workspaces-tofu-github.tf")
        )) == length(regexall(
        "resource\\s+\"terrakube_workspace_cli\"\\s+\"[^\"]+\"\\s*\\{[^}]*project_id\\s*=\\s*terrakube_project\\.[a-z_]+\\.id",
        file("${path.module}/../../../workspaces.tf")
        )) + length(regexall(
        "resource\\s+\"terrakube_workspace_cli\"\\s+\"[^\"]+\"\\s*\\{[^}]*project_id\\s*=\\s*terrakube_project\\.[a-z_]+\\.id",
        file("${path.module}/../../../workspaces-tofu-github.tf")
      ))
    )
    error_message = "Every CLI workspace must have a Terrakube project ID."
  }

  assert {
    condition = (
      alltrue([for project in concat(
        regexall(
          "project_id\\s*=\\s*terrakube_project\\.([a-z_]+)\\.id",
          file("${path.module}/../../../workspaces.tf")
        ),
        regexall(
          "project_id\\s*=\\s*terrakube_project\\.([a-z_]+)\\.id",
          file("${path.module}/../../../workspaces-tofu-github.tf")
        ),
        regexall(
          "project_id\\s*=\\s*terrakube_project\\.([a-z_]+)\\.id",
          file("${path.module}/../../../workspaces-deployment-units.tf")
        )
      ) : contains(["proxmox", "platform", "github", "network", "cloud", "apps"], project)]) &&
      can(regex(
        "module\\s+\"deployment_units\"\\s*\\{[^}]*project_id\\s*=\\s*terrakube_project\\.[a-z_]+\\.id",
        file("${path.module}/../../../workspaces-deployment-units.tf")
      ))
    )
    error_message = "Workspace and deployment-unit project IDs must reference one of the declared Terrakube projects."
  }
}
