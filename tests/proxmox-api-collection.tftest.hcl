run "selects_cli_and_proxmox_deployment_workspaces" {
  command = plan

  module {
    source = "./modules/proxmox-workspace-selection"
  }

  variables {
    cli_workspace_names = [
      "tofu-proxmox",
      "tofu-proxmox-aws-infra",
      "tofu-proxmox-servarr-config",
    ]
    deployment_repository = "https://github.com/jpe-opentofu/tofu-proxmox.git"
    deployment_units = {
      proxmox = {
        root      = "deployments/base"
        workspace = "tofu-proxmox-base"
        stage     = 0
      }
    }
    catalog_areas = {
      proxmox = {
        tofu_repo = "jpe-opentofu/tf-homelab-apps"
        tofu_root = "deployments/tf-proxmox-guests-apps"
        workspace = "tf-proxmox-guests-apps"
      }
      github = {
        tofu_repo = "jpe-opentofu/tofu-github"
        tofu_root = "deployments/tofu-github"
        workspace = "tofu-github-catalog"
      }
    }
  }

  assert {
    condition = output.names == toset([
      "tofu-proxmox",
      "tofu-proxmox-aws-infra",
      "tofu-proxmox-servarr-config",
      "tofu-proxmox-base",
      "tf-proxmox-guests-apps",
    ])
    error_message = "Selection must include exactly the three CLI names, the Proxmox repository deployment, and the Proxmox guests catalog workspace."
  }

  assert {
    condition     = !contains(output.names, "tofu-github-catalog")
    error_message = "Catalog areas on tofu-github must not be selected."
  }
}

run "excludes_deployment_workspaces_from_another_repository" {
  command = plan

  module {
    source = "./modules/proxmox-workspace-selection"
  }

  variables {
    cli_workspace_names = [
      "tofu-proxmox",
      "tofu-proxmox-aws-infra",
      "tofu-proxmox-servarr-config",
    ]
    deployment_repository = "https://github.com/jpe-opentofu/tofu-github.git"
    deployment_units = {
      github = {
        root      = "deployments/github"
        workspace = "tofu-github-deployment"
        stage     = 0
      }
    }
    catalog_areas = {
      github = {
        tofu_repo = "jpe-opentofu/tofu-github"
        tofu_root = "deployments/tofu-github"
        workspace = "tofu-github-catalog"
      }
    }
  }

  assert {
    condition = output.names == toset([
      "tofu-proxmox",
      "tofu-proxmox-aws-infra",
      "tofu-proxmox-servarr-config",
    ])
    error_message = "A deployment unit from another repository and a tofu-github catalog area must be excluded."
  }

  assert {
    condition = (
      !contains(output.names, "tofu-github-deployment") &&
      !contains(output.names, "tofu-github-catalog")
    )
    error_message = "Non-Proxmox deployment and catalog workspaces must not be selected."
  }
}
