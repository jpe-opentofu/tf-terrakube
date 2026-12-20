run "proxmox_api_collection_values_and_workspace_references" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = can(regex(
      "resource \\\"terrakube_collection\\\" \\\"proxmox_api\\\" \\{(?s).*?name\\s*=\\s*\\\"proxmox-api\\\"",
      file("${path.module}/../../../collections-proxmox-api.tf")
    ))
    error_message = "The Proxmox API collection must be named proxmox-api."
  }

  assert {
    condition = can(regex(
      "resource \\\"terrakube_collection_item\\\" \\\"proxmox_api_plan\\\" \\{(?s).*?key\\s*=\\s*\\\"TF_CLI_ARGS_plan\\\"(?s).*?value\\s*=\\s*\\\"-parallelism=2\\\"(?s).*?category\\s*=\\s*\\\"ENV\\\"(?s).*?sensitive\\s*=\\s*false(?s).*?hcl\\s*=\\s*false",
      file("${path.module}/../../../collections-proxmox-api.tf")
      )) && can(regex(
      "resource \\\"terrakube_collection_item\\\" \\\"proxmox_api_apply\\\" \\{(?s).*?key\\s*=\\s*\\\"TF_CLI_ARGS_apply\\\"(?s).*?value\\s*=\\s*\\\"-parallelism=2\\\"(?s).*?category\\s*=\\s*\\\"ENV\\\"(?s).*?sensitive\\s*=\\s*false(?s).*?hcl\\s*=\\s*false",
      file("${path.module}/../../../collections-proxmox-api.tf")
    ))
    error_message = "Plan and apply must receive the non-sensitive, non-HCL ENV value -parallelism=2."
  }

  assert {
    condition = (
      length(regexall("(?m)\\\"tofu-proxmox[^\\\"\\n]*\\\"", file("${path.module}/../../../collections-proxmox-api.tf"))) == 3 &&
      can(regex("\\\"tofu-proxmox\\\"", file("${path.module}/../../../collections-proxmox-api.tf"))) &&
      can(regex("\\\"tofu-proxmox-aws-infra\\\"", file("${path.module}/../../../collections-proxmox-api.tf"))) &&
      can(regex("\\\"tofu-proxmox-servarr-config\\\"", file("${path.module}/../../../collections-proxmox-api.tf")))
    )
    error_message = "The static Proxmox CLI workspace set must equal the three configured workspaces."
  }

  assert {
    condition = can(regex(
      "proxmox_workspace_names\\s*=\\s*setunion\\(\\s*local\\.proxmox_cli_workspace_names\\s*,\\s*local\\.proxmox_deployment_workspace_names\\s*,?\\s*\\)",
      file("${path.module}/../../../collections-proxmox-api.tf")
    ))
    error_message = "The Proxmox workspace set must combine CLI and matching deployment workspaces."
  }

  assert {
    condition = can(regex(
      "var\\.deployment_repository(?s).*unit\\.root(?s).*unit\\.tofu_repo(?s).*unit\\.tofu_root",
      file("${path.module}/../../../collections-proxmox-api.tf")
    ))
    error_message = "Deployment workspace selection must check each source repository and working directory."
  }

  assert {
    condition = can(regex(
      "proxmox_workspace_ids\\s*=\\s*\\{\\s*for name, id in local\\.workspace_ids : name => id\\s*if contains\\(local\\.proxmox_workspace_names, name\\)\\s*\\}",
      file("${path.module}/../../../collections-proxmox-api.tf")
    ))
    error_message = "Collection references must use only workspace IDs selected by the Proxmox workspace set."
  }

  assert {
    condition = can(regex(
      "resource \\\"terrakube_collection_reference\\\" \\\"proxmox_api\\\" \\{(?s).*?for_each\\s*=\\s*local\\.proxmox_workspace_ids",
      file("${path.module}/../../../collections-proxmox-api.tf")
    ))
    error_message = "Collection references must iterate over the exact filtered Proxmox workspace ID map."
  }
}
