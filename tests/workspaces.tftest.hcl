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
    condition = length(regexall(
      "each\\.key == \"tofu-github-jpe-cribl-packs\" \\? \"terrakube-tofu-github-jpe-cribl-packs\"",
      file("${path.module}/../../../workspaces-openbao.tf")
      )) == 1 && length(regexall(
      "startswith\\(each\\.key, \"tofu-github-\"\\) \\? \"terrakube-tofu-github\"",
      file("${path.module}/../../../workspaces-openbao.tf")
    )) == 1
    error_message = "The pack repository workspace must use its dedicated OpenBao role while the org workspaces keep their shared role."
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

run "openbao_collection_receives_the_full_workspace_id_map" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = can(regex(
      "module\\s+\\\"variable_collection_openbao\\\"\\s*\\{[^}]*workspace_ids\\s*=\\s*local\\.workspace_ids",
      file("${path.module}/../../../collections-openbao.tf")
    ))
    error_message = "The OpenBao collection module must receive the full local.workspace_ids map."
  }
}

run "cli_workspace_variables_are_removed_before_deployment_module_input" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = can(regex(
      "workspace_ids\\s*=\\s*merge\\(local\\.github_events_ids,\\s*\\{\\s*for name in \\[\"iac-platform-semaphore\", \"tf-cloudflare\", \"tofu-proxmox\", \"tofu-proxmox-aws-infra\"\\] : name => terrakube_workspace_cli\\.config\\[name\\]\\.id\\s*\\}\\)",
      file("${path.module}/../../../workspaces-deployment-units.tf")
      )) && can(regex(
      "workspace_variables\\s*=\\s*module\\.cli_workspace_variables\\.deployment_workspace_variables",
      file("${path.module}/../../../workspaces-deployment-units.tf")
    ))
    error_message = "Only explicitly mapped CLI workspaces receive their variables, and deployment-units gets the filtered map."
  }

  assert {
    condition     = strcontains(file("${path.module}/../../../workspaces-deployment-units.tf"), "name => merge({ sensitive = true }, input)")
    error_message = "A value from the OpenBao record must be sensitive in Terrakube unless its entry says otherwise."
  }

  assert {
    condition = alltrue([
      for setting in ["aws-github-events-role", "aws_region", "boundary_policy_name", "apps/github-events"] :
      strcontains(file("${path.module}/../../../workspaces-deployment-units.tf"), "\"${setting}\"")
    ])
    error_message = "The event queue takes its region and boundary from bootstrap and publishes to its own path."
  }
}
