mock_provider "terrakube" {}

variables {
  organization_id = "00000000-0000-0000-0000-000000000001"
  tofu_version    = "1.13.14"
  workspace_agent_keys = {
    "tf-homelab-apps-biz-docker"       = "executor-3"
    "tf-homelab-apps-synthetic-docker" = "executor-3"
  }
  executor_agent_ids = {
    "executor-1" = "executor-1-id"
    "executor-2" = "executor-2-id"
    "executor-3" = "executor-3-id"
  }
}

run "disabled_by_default" {
  command = plan

  module {
    source = "./modules/deployment-units"
  }

  assert {
    condition     = length(terrakube_workspace_vcs.unit) == 0 && length(terrakube_organization_template.apply) == 0 && length(output.workspace_ids) == 0
    error_message = "An omitted deployment mapping must create no workspaces or templates."
  }
}

run "scoped_saved_plan" {
  command = plan

  module {
    source = "./modules/deployment-units"
  }

  variables {
    deployment_repository    = "https://github.com/jpe-opentofu/tf-homelab-apps.git"
    deployment_approval_team = "TERRAFORM_CLI"
    project_id               = "apps-project"
    deployment_units = {
      biz_docker = { root = "deployments/biz/docker", workspace = "tf-homelab-apps-biz-docker", stage = 0 }
    }
    catalog_areas = {
      biz = {
        tofu_repo = "https://github.com/jpe-opentofu/tf-homelab-apps.git"
        tofu_root = "deployments/biz/docker"
        workspace = "tf-homelab-apps-biz-docker"
      }
      synthetic = {
        tofu_repo = "jpe-opentofu/tf-homelab-apps-synthetic"
        tofu_root = "deployments/synthetic/docker"
        workspace = "tf-homelab-apps-synthetic-docker"
      }
    }
  }

  assert {
    condition = (
      length(terrakube_workspace_vcs.unit) == 2 &&
      terrakube_workspace_vcs.unit["biz_docker"].folder == "deployments/biz/docker" &&
      terrakube_workspace_vcs.unit["biz_docker"].name == "tf-homelab-apps-biz-docker" &&
      terrakube_workspace_vcs.unit["biz_docker"].repository == var.deployment_repository &&
      terrakube_workspace_vcs.unit["biz_docker"].project_id == var.project_id &&
      terrakube_workspace_vcs.unit["biz_docker"].branch == "remote-content" &&
      terrakube_workspace_vcs.unit["biz_docker"].agent_id == "executor-3-id" &&
      terrakube_workspace_vcs.unit["biz_docker"].iac_type == "tofu" &&
      terrakube_workspace_vcs.unit["biz_docker"].iac_version == var.tofu_version &&
      terrakube_workspace_vcs.unit["biz_docker"].require_approve_to_apply &&
      !terrakube_workspace_vcs.unit["biz_docker"].allow_remote_apply &&
      !terrakube_workspace_vcs.unit["biz_docker"].global_remote_state
    )
    error_message = "Each deployment workspace must use its scoped root and configured repository, OpenTofu, and apply guards."
  }

  assert {
    condition = (
      terrakube_workspace_vcs.unit["catalog_synthetic"].folder == "deployments/synthetic/docker" &&
      terrakube_workspace_vcs.unit["catalog_synthetic"].name == "tf-homelab-apps-synthetic-docker" &&
      terrakube_workspace_vcs.unit["catalog_synthetic"].repository == "https://github.com/jpe-opentofu/tf-homelab-apps-synthetic.git" &&
      terrakube_workspace_vcs.unit["catalog_synthetic"].project_id == var.project_id &&
      terrakube_workspace_vcs.unit["catalog_synthetic"].agent_id == "executor-3-id" &&
      output.deployment_units["catalog_synthetic"].workspace_id == terrakube_workspace_vcs.unit["catalog_synthetic"].id &&
      contains(keys(output.workspace_ids), "tf-homelab-apps-synthetic-docker")
    )
    error_message = "Synthetic catalog areas must create a workspace from their repo/root/name and appear in module outputs."
  }

  assert {
    condition = (
      [for step in yamldecode(terrakube_organization_template.apply[0].content).flow : step.type] == ["terraformPlan", "approval", "terraformApply"] &&
      yamldecode(terrakube_organization_template.apply[0].content).flow[1].team == "TERRAFORM_CLI" &&
      yamldecode(terrakube_organization_template.apply[0].content).flow[2].requireSavedPlan &&
      output.apply_template_name == "Deployment unit plan and apply"
    )
    error_message = "The v2 template must approve and apply the saved plan in the same job."
  }
}

run "requires_creates_workspace_run_trigger" {
  command = apply

  module {
    source = "./modules/deployment-units"
  }

  variables {
    deployment_repository    = "https://github.com/example/deployments.git"
    deployment_approval_team = "TERRAFORM_CLI"
    deployment_units = {
      core = { root = "deployments/core", workspace = "core-workspace", stage = 0 }
      app  = { root = "deployments/app", workspace = "app-workspace", stage = 1, requires = ["core"] }
    }
  }

  assert {
    condition = (
      length(terrakube_workspace_run_trigger.dependency) == 1 &&
      terrakube_workspace_run_trigger.dependency["core:app"].source_workspace_id == terrakube_workspace_vcs.unit["core"].id &&
      terrakube_workspace_run_trigger.dependency["core:app"].destination_workspace_id == terrakube_workspace_vcs.unit["app"].id &&
      terrakube_workspace_run_trigger.dependency["core:app"].enabled
    )
    error_message = "Each declared prerequisite must trigger its dependent workspace after a successful apply."
  }
}

run "proxmox_workspace_uses_executor_one" {
  command = plan

  module {
    source = "./modules/deployment-units"
  }

  variables {
    deployment_repository    = "https://github.com/example/tofu-proxmox.git"
    deployment_approval_team = "example-apply-team"
    deployment_units = {
      proxmox = {
        root      = "deployments/tofu-proxmox"
        workspace = "tf-proxmox-fixture"
        stage     = 0
      }
    }
    workspace_agent_keys = {
      "tf-proxmox-fixture" = "executor-1"
    }
    executor_agent_ids = {
      "executor-1" = "executor-1-id"
    }
  }

  assert {
    condition     = terrakube_workspace_vcs.unit["proxmox"].agent_id == "executor-1-id"
    error_message = "A Proxmox deployment workspace must use the selected executor agent ID."
  }
}

run "reject_traversal" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "github-actions-apply"
    deployment_units = {
      invalid = { root = "deployments/../other", workspace = "apps-invalid", stage = 0 }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_duplicate_workspace" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "github-actions-apply"
    deployment_units = {
      first  = { root = "deployments/first", workspace = "apps-shared", stage = 0 }
      second = { root = "deployments/second", workspace = "apps-shared", stage = 1 }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_existing_workspace" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "github-actions-apply"
    existing_workspace_names = ["existing-workspace"]
    deployment_units = {
      invalid = { root = "deployments/first", workspace = "existing-workspace", stage = 0 }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_missing_dependency" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "github-actions-apply"
    deployment_units = {
      invalid = { root = "deployments/first", workspace = "apps-first", stage = 1, requires = ["missing"] }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_self_dependency" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "github-actions-apply"
    deployment_units = {
      self = { root = "deployments/self", workspace = "apps-self", stage = 1, requires = ["self"] }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_mutual_dependency" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "github-actions-apply"
    deployment_units = {
      first  = { root = "deployments/first", workspace = "apps-first", stage = 1, requires = ["second"] }
      second = { root = "deployments/second", workspace = "apps-second", stage = 1, requires = ["first"] }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_missing_repository" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_approval_team = "github-actions-apply"
    deployment_units = {
      first = { root = "deployments/first", workspace = "apps-first", stage = 0 }
    }
  }
  expect_failures = [var.deployment_repository]
}

run "reject_missing_approval_team" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository = "https://github.com/example/apps.git"
    deployment_units = {
      first = { root = "deployments/first", workspace = "apps-first", stage = 0 }
    }
  }
  expect_failures = [var.deployment_approval_team]
}

run "reject_duplicate_root" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "example-apply-team"
    deployment_units = {
      first  = { root = "deployments/shared", workspace = "apps-first", stage = 0 }
      second = { root = "deployments/shared", workspace = "apps-second", stage = 1 }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_invalid_stage" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "example-apply-team"
    deployment_units = {
      invalid = { root = "deployments/first", workspace = "apps-first", stage = 2 }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_stage_zero_dependency" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "example-apply-team"
    deployment_units = {
      invalid = { root = "deployments/first", workspace = "apps-first", stage = 0, requires = ["invalid"] }
    }
  }
  expect_failures = [var.deployment_units]
}

run "reject_repository_credentials" {
  command = plan
  module {
    source = "./modules/deployment-units"
  }
  variables {
    deployment_repository    = "https://example-user@github.com/example/apps.git"
    deployment_approval_team = "example-apply-team"
    deployment_units = {
      first = { root = "deployments/first", workspace = "apps-first", stage = 0 }
    }
  }
  expect_failures = [var.deployment_repository]
}

run "workspace_variables_reach_their_workspace" {
  command = plan

  module {
    source = "./modules/deployment-units"
  }

  variables {
    deployment_repository    = "https://github.com/example/deployments.git"
    deployment_approval_team = "TERRAFORM_CLI"
    deployment_units = {
      example = { root = "deployments/example", workspace = "example-workspace", stage = 0 }
    }
    workspace_variables = {
      example-workspace = {
        deployment_section = { value = "example_section" }
        network_key        = { value = "example", hcl = false }
        alarm_address      = { value = "alarm@example.invalid", sensitive = true }
      }
    }
  }

  assert {
    condition = (
      length(terrakube_workspace_variable.unit) == 3 &&
      terrakube_workspace_variable.unit["example-workspace:alarm_address"].sensitive &&
      terrakube_workspace_variable.unit["example-workspace:deployment_section"].value == "example_section" &&
      terrakube_workspace_variable.unit["example-workspace:deployment_section"].category == "TERRAFORM" &&
      !terrakube_workspace_variable.unit["example-workspace:deployment_section"].hcl &&
      !terrakube_workspace_variable.unit["example-workspace:network_key"].sensitive
    )
    error_message = "Each declared input must become a Terraform variable on its own workspace."
  }
}

run "reject_variables_for_undeclared_workspace" {
  command = plan

  module {
    source = "./modules/deployment-units"
  }

  variables {
    deployment_repository    = "https://github.com/example/deployments.git"
    deployment_approval_team = "TERRAFORM_CLI"
    deployment_units = {
      example = { root = "deployments/example", workspace = "example-workspace", stage = 0 }
    }
    workspace_variables = {
      other-workspace = { deployment_section = { value = "example_section" } }
    }
  }

  expect_failures = [var.workspace_variables]
}
