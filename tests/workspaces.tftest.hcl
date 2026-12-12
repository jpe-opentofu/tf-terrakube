run "workspaces_run_the_fleet_tofu_version" {
  command = plan

  module {
    source = "./tests/fixtures/noop"
  }

  assert {
    condition = (
      length(regexall("iac_type\\s*=\\s*\"tofu\"", file("${path.module}/../../../workspaces.tf"))) ==
      length(regexall("iac_version\\s*=\\s*var\\.tofu_version", file("${path.module}/../../../workspaces.tf")))
    ) && length(regexall("iac_type\\s*=\\s*\"terraform\"", file("${path.module}/../../../workspaces.tf"))) == 0
    error_message = "Every declared workspace must run OpenTofu at var.tofu_version."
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
