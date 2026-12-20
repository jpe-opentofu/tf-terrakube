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
      can(regex(
        "resource\\s+\"terrakube_workspace_cli\"\\s+\"tofu_proxmox\"\\s*\\{[^}]*project_id\\s*=\\s*terrakube_project\\.proxmox\\.id",
        file("${path.module}/../../../workspaces.tf")
      )) &&
      can(regex(
        "resource\\s+\"terrakube_workspace_cli\"\\s+\"tofu_github\"\\s*\\{[^}]*project_id\\s*=\\s*terrakube_project\\.github\\.id",
        file("${path.module}/../../../workspaces-tofu-github.tf")
      ))
    )
    error_message = "The Proxmox and tofu-github workspaces must use their corresponding Terrakube project IDs."
  }
}
