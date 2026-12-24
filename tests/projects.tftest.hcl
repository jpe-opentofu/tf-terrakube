mock_provider "terrakube" {}

run "projects_and_workspace_project_ids_are_declared" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = alltrue([
      for project in ["proxmox", "platform", "github", "network", "cloud", "apps", "agents"] : can(regex(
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
      length(regexall(
        "project_id\\s*=\\s*terrakube_project\\.[a-z0-9_-]+\\.id",
        file("${path.module}/../../../workspaces.tf")
        )) + length(regexall(
        "project_id\\s*=\\s*terrakube_project\\.[a-z0-9_-]+\\.id",
        file("${path.module}/../../../workspaces-tofu-github.tf")
        )) + length(regexall(
        "project_id\\s*=\\s*terrakube_project\\.[a-z0-9_-]+\\.id",
        file("${path.module}/../../../workspaces-deployment-units.tf")
        )) == length(regexall(
        "project_id\\s*=\\s*terrakube_project\\.(proxmox|platform|github|network|cloud|apps|agents)\\.id",
        file("${path.module}/../../../workspaces.tf")
        )) + length(regexall(
        "project_id\\s*=\\s*terrakube_project\\.(proxmox|platform|github|network|cloud|apps|agents)\\.id",
        file("${path.module}/../../../workspaces-tofu-github.tf")
        )) + length(regexall(
        "project_id\\s*=\\s*terrakube_project\\.(proxmox|platform|github|network|cloud|apps|agents)\\.id",
        file("${path.module}/../../../workspaces-deployment-units.tf")
      ))
    )
    error_message = "Every project ID reference must use one of the declared Terrakube projects."
  }

  assert {
    condition = can(regex(
      "module\\s+\"deployment_workspaces\"\\s*\\{[^}]*project_id\\s*=\\s*terrakube_project\\.[a-z0-9_-]+\\.id",
      file("${path.module}/../../../workspaces-deployment-units.tf")
    ))
    error_message = "The deployment workspaces module must receive a Terrakube project ID."
  }
}
