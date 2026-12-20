run "workspaces_run_the_fleet_tofu_version" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = alltrue(flatten([
      for f in fileset("${path.module}/../../..", "*.tf") : [
        for block in slice(split("resource \"terrakube_workspace_cli\"", file("${path.module}/../../../${f}")), 1, length(split("resource \"terrakube_workspace_cli\"", file("${path.module}/../../../${f}")))) :
        can(regex("iac_type\\s*=\\s*\"tofu\"", split("\n}\n", block)[0])) &&
        can(regex("iac_version\\s*=\\s*var\\.tofu_version", split("\n}\n", block)[0]))
      ]
    ]))
    error_message = "Every terrakube_workspace_cli block must set iac_type = \"tofu\" and iac_version = var.tofu_version."
  }
}

run "workspace_roles_follow_workspace_names" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = can(regex(
      "key\\s*=\\s*\"WORKLOAD_IDENTITY_VAULT_ROLE\"\\s*\\n\\s*value\\s*=\\s*startswith\\(each\\.key, \"tofu-github-\"\\) \\? \"terrakube-tofu-github\" : \"terrakube-\\$\\{each\\.key\\}\"",
      file("${path.module}/../../../workspaces-openbao.tf")
    ))
    error_message = "Each workspace's OpenBao role must be terrakube-<workspace>, shared by the tofu-github-<org> family."
  }
}

run "deployment_workspaces_join_shared_openbao_identity_variables" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = can(regex(
      "workspace_ids\\s*=\\s*merge\\(local\\.existing_workspace_ids, module\\.deployment_workspaces\\.workspace_ids\\)",
      file("${path.module}/../../../workspaces.tf")
      )) && length(regexall(
      "for_each\\s*=\\s*local\\.workspace_ids",
      file("${path.module}/../../../workspaces-openbao.tf")
    )) == 1
    error_message = "Deployment workspace IDs must merge into the fleet map used by the workspace-specific OpenBao role."
  }
}

run "shared_openbao_settings_use_one_collection" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = (
      length(regexall("resource\\s+\"terrakube_collection_item\"", file("${path.module}/../../../collections-openbao.tf"))) == 4 &&
      can(regex("key\\s*=\\s*\"ENABLE_DYNAMIC_CREDENTIALS_VAULT\"", file("${path.module}/../../../collections-openbao.tf"))) &&
      can(regex("key\\s*=\\s*\"WORKLOAD_IDENTITY_VAULT_AUDIENCE\"", file("${path.module}/../../../collections-openbao.tf"))) &&
      can(regex("key\\s*=\\s*\"VAULT_ADDR\"", file("${path.module}/../../../collections-openbao.tf"))) &&
      can(regex("key\\s*=\\s*\"WORKLOAD_IDENTITY_VAULT_AUTH_PATH\"", file("${path.module}/../../../collections-openbao.tf"))) &&
      can(regex("for_each\\s*=\\s*local\\.workspace_ids", file("${path.module}/../../../collections-openbao.tf")))
    )
    error_message = "Shared non-secret OpenBao settings must be collection items referenced by every workspace."
  }
}

run "cli_workspace_variables_are_removed_before_deployment_module_input" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = can(regex(
      "workspace_ids\\s*=\\s*\\{\\s*iac-platform-semaphore\\s*=\\s*terrakube_workspace_cli\\.iac_platform_semaphore\\.id\\s*\\}",
      file("${path.module}/../../../workspaces-deployment-units.tf")
      )) && can(regex(
      "workspace_variables\\s*=\\s*module\\.cli_workspace_variables\\.deployment_workspace_variables",
      file("${path.module}/../../../workspaces-deployment-units.tf")
    ))
    error_message = "Only explicitly mapped CLI workspaces receive their variables, and deployment-units gets the filtered map."
  }
}
