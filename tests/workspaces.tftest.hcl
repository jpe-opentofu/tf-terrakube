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
