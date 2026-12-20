mock_provider "terrakube" {}

mock_provider "vault" {}

override_data {
  target = data.vault_generic_secret.github_orgs
  values = {
    data_json = jsonencode({ orgs = ["JacobPEvans-ai"] })
  }
}

override_data {
  target = data.vault_generic_secret.local_workspaces
  values = {
    data_json = jsonencode({ workspaces = [] })
  }
}

override_data {
  target = data.vault_generic_secret.workspace_variables
  values = {
    data_json = jsonencode({ workspaces = {} })
  }
}

variables {
  terrakube_endpoint = "https://"
  openbao_address    = "https://"
  catalog_areas = {
    proxmox = {
      tofu_repo = "jpe-opentofu/tf-proxmox-platform"
      tofu_root = "deployments/proxmox"
      workspace = "tf-proxmox-platform"
    }
    application = {
      tofu_repo = "jpe-opentofu/tf-app-platform"
      tofu_root = "deployments/application"
      workspace = "tf-app-platform"
    }
  }
}

run "proxmox_api_collection_has_only_proxmox_workspaces" {
  command = plan

  assert {
    condition     = terrakube_collection.proxmox_api.name == "proxmox-api"
    error_message = "The Proxmox API collection must be named proxmox-api."
  }

  assert {
    condition = (
      terrakube_collection_item.proxmox_api_plan.key == "TF_CLI_ARGS_plan" &&
      terrakube_collection_item.proxmox_api_plan.value == "-parallelism=2" &&
      terrakube_collection_item.proxmox_api_plan.category == "ENV" &&
      terrakube_collection_item.proxmox_api_plan.sensitive == false &&
      terrakube_collection_item.proxmox_api_apply.key == "TF_CLI_ARGS_apply" &&
      terrakube_collection_item.proxmox_api_apply.value == "-parallelism=2" &&
      terrakube_collection_item.proxmox_api_apply.category == "ENV" &&
      terrakube_collection_item.proxmox_api_apply.sensitive == false
    )
    error_message = "Plan and apply collection items must have the expected key, value, ENV category, and non-sensitive setting."
  }

  assert {
    condition = toset(keys(terrakube_collection_reference.proxmox_api)) == toset([
      "tofu-proxmox",
      "tofu-proxmox-aws-infra",
      "tofu-proxmox-servarr-config",
      "tf-proxmox-platform",
    ])
    error_message = "Collection references must include the three Proxmox CLI workspaces and the Proxmox deployment workspace only."
  }
}
