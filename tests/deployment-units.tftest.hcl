mock_provider "terrakube" {}

variables {
  organization_id = "00000000-0000-0000-0000-000000000001"
  tofu_version    = "1.12.2"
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
    deployment_repository    = "https://github.com/example/apps.git"
    deployment_approval_team = "github-actions-apply"
    deployment_units = {
      biz_docker = { root = "deployments/biz/docker", workspace = "apps-biz-docker", stage = 0 }
      biz_apps   = { root = "deployments/biz/apps", workspace = "apps-biz-apps", stage = 1, requires = ["biz_docker"] }
    }
  }

  assert {
    condition = (
      length(terrakube_workspace_vcs.unit) == 2 &&
      terrakube_workspace_vcs.unit["biz_docker"].folder == "deployments/biz/docker" &&
      terrakube_workspace_vcs.unit["biz_docker"].name == "apps-biz-docker" &&
      terrakube_workspace_vcs.unit["biz_docker"].repository == var.deployment_repository &&
      terrakube_workspace_vcs.unit["biz_docker"].branch == "main" &&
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
      [for step in yamldecode(terrakube_organization_template.apply[0].content).flow : step.type] == ["terraformPlan", "approval", "terraformApply"] &&
      yamldecode(terrakube_organization_template.apply[0].content).flow[1].team == "github-actions-apply" &&
      yamldecode(terrakube_organization_template.apply[0].content).flow[2].requireSavedPlan &&
      output.apply_template_name == "Deployment unit plan and apply"
    )
    error_message = "The v2 template must approve and apply the saved plan in the same job."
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

run "reject_unknown_dependency" {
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
