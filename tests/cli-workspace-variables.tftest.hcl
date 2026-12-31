mock_provider "terrakube" {}

run "semaphore_variables_reach_only_the_cli_workspace" {
  command = plan

  module {
    source = "./modules/cli-workspace-variables"
  }

  variables {
    organization_id = "00000000-0000-0000-0000-000000000001"
    workspace_ids = {
      iac-platform-semaphore = "00000000-0000-0000-0000-000000000002"
    }
    workspace_variables = {
      iac-platform-semaphore = {
        apps_inventory_s3_uri = {
          value       = "s3://example-bucket/private/inventory"
          description = "Private inventory location"
        }
        alarm_address = { value = "alarm@example.invalid", sensitive = true }
      }
      deployment-workspace = {
        deployment_section = { value = "example-section" }
      }
    }
  }

  assert {
    condition = (
      length(terrakube_workspace_variable.cli) == 2 &&
      terrakube_workspace_variable.cli["iac-platform-semaphore:alarm_address"].sensitive &&
      terrakube_workspace_variable.cli["iac-platform-semaphore:apps_inventory_s3_uri"].workspace_id == "00000000-0000-0000-0000-000000000002" &&
      contains(["apps_inventory_s3_uri"], terrakube_workspace_variable.cli["iac-platform-semaphore:apps_inventory_s3_uri"].key) &&
      terrakube_workspace_variable.cli["iac-platform-semaphore:apps_inventory_s3_uri"].value == "s3://example-bucket/private/inventory" &&
      terrakube_workspace_variable.cli["iac-platform-semaphore:apps_inventory_s3_uri"].category == "TERRAFORM" &&
      !terrakube_workspace_variable.cli["iac-platform-semaphore:apps_inventory_s3_uri"].sensitive
    )
    error_message = "Each explicitly mapped CLI workspace input must become one Terraform variable with its configured key and value, sensitive only when marked."
  }

  assert {
    condition = (
      !contains(keys(output.deployment_workspace_variables), "iac-platform-semaphore") &&
      output.deployment_workspace_variables["deployment-workspace"].deployment_section.value == "example-section"
    )
    error_message = "CLI workspace variables must be removed before the remaining inputs are passed to deployment-units."
  }
}

run "reject_semaphore_reserved_variables" {
  command = plan

  module {
    source = "./modules/cli-workspace-variables"
  }

  variables {
    organization_id = "00000000-0000-0000-0000-000000000001"
    workspace_ids = {
      iac-platform-semaphore = "00000000-0000-0000-0000-000000000002"
    }
    workspace_variables = {
      iac-platform-semaphore = {
        openbao_address        = { value = "https://example.invalid" }
        recurring_jobs_enabled = { value = "false" }
      }
    }
    reserved_variable_names = {
      iac-platform-semaphore = ["openbao_address", "recurring_jobs_enabled"]
    }
  }

  expect_failures = [terrakube_workspace_variable.cli]
}

run "reject_invalid_variable_names" {
  command = plan

  module {
    source = "./modules/cli-workspace-variables"
  }

  variables {
    organization_id = "00000000-0000-0000-0000-000000000001"
    workspace_ids = {
      iac-platform-semaphore = "00000000-0000-0000-0000-000000000002"
    }
    workspace_variables = {
      iac-platform-semaphore = {
        "not-an-identifier" = { value = "x" }
      }
    }
  }

  expect_failures = [terrakube_workspace_variable.cli]
}
