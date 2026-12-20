mock_provider "terrakube" {}
mock_provider "vault" {}

variables {
  terrakube_endpoint    = "https://example.invalid"
  openbao_address       = "https://example.invalid"
  deployment_repository = "https://github.com/example/apps.git"
  deployment_units = {
    apps = {
      root      = "deployments/apps"
      workspace = "tf-homelab-apps-fixture"
      stage     = 0
    }
    proxmox = {
      root      = "deployments/tofu-proxmox"
      workspace = "tf-proxmox-fixture"
      stage     = 0
    }
  }
  catalog_areas = {
    proxmox = {
      tofu_repo = "jpe-opentofu/tf-proxmox-catalog"
      tofu_root = "areas/proxmox"
      workspace = "tf-proxmox-catalog"
    }
  }
}

override_data {
  target = data.vault_generic_secret.local_workspaces
  values = {
    data_json = "{\"workspaces\":[\"apps-local\",\"github-local\"]}"
  }
}

override_data {
  target = data.vault_generic_secret.github_orgs
  values = {
    data_json = "{\"orgs\":[\"fixture\"]}"
  }
}

override_data {
  target = data.vault_generic_secret.workspace_variables
  values = {
    data_json = "{\"workspaces\":{}}"
  }
}

run "workspaces_route_to_one_domain_executor" {
  command = plan

  assert {
    condition = alltrue([
      for name in local.executor_proxmox_workspace_names :
      local.workspace_agent_key_by_name[name] == "executor-1"
    ])
    error_message = "Every workspace selected by the Proxmox name, repository, and root rules must use executor-1."
  }

  assert {
    condition = (
      local.workspace_agent_key_by_name["tofu-github"] == "executor-2" &&
      local.workspace_agent_key_by_name["tf-cloudflare"] == "executor-2" &&
      local.workspace_agent_key_by_name["github-local"] == "executor-2"
    )
    error_message = "GitHub and Cloudflare workspaces must use executor-2."
  }

  assert {
    condition = (
      local.workspace_agent_key_by_name["iac-platform"] == "executor-3" &&
      local.workspace_agent_key_by_name["tf-homelab-apps-fixture"] == "executor-3" &&
      local.workspace_agent_key_by_name["apps-local"] == "executor-3"
    )
    error_message = "Platform and apps workspaces must use executor-3."
  }

  assert {
    condition = (
      length(local.managed_workspace_names) == length(local.workspace_agent_key_by_name) &&
      alltrue([
        for name, agent_key in local.workspace_agent_key_by_name :
        contains(keys(terrakube_self_hosted_agent.executor), agent_key)
      ])
    )
    error_message = "Every managed CLI and VCS workspace must map to exactly one declared executor."
  }

  assert {
    condition = (
      alltrue([
        for name, agent_id in merge(
          {
            "github-org-secrets"          = terrakube_workspace_cli.github_org_secrets.agent_id
            "iac-platform"                = terrakube_workspace_cli.iac_platform.agent_id
            "iac-platform-semaphore"      = terrakube_workspace_cli.iac_platform_semaphore.agent_id
            "slack-apps"                  = terrakube_workspace_cli.slack_apps.agent_id
            "tf-cloudflare"               = terrakube_workspace_cli.tf_cloudflare.agent_id
            "tf-smarthome"                = terrakube_workspace_cli.tf_smarthome.agent_id
            "tofu-aws-production"         = terrakube_workspace_cli.tofu_aws_production.agent_id
            "tofu-github"                 = terrakube_workspace_cli.tofu_github.agent_id
            "tofu-proxmox"                = terrakube_workspace_cli.tofu_proxmox.agent_id
            "tofu-proxmox-aws-infra"      = terrakube_workspace_cli.tofu_proxmox_aws_infra.agent_id
            "tofu-proxmox-servarr-config" = terrakube_workspace_cli.tofu_proxmox_servarr_config.agent_id
            "tofu-runs-on"                = terrakube_workspace_cli.tofu_runs_on.agent_id
            "tofu-unifi"                  = terrakube_workspace_cli.tofu_unifi.agent_id
          },
          { for name, workspace in terrakube_workspace_cli.local : name => workspace.agent_id },
          { for _, workspace in terrakube_workspace_cli.tofu_github_org : workspace.name => workspace.agent_id },
        ) :
        agent_id == terrakube_self_hosted_agent.executor[local.workspace_agent_key_by_name[name]].id
      ])
    )
    error_message = "Every CLI workspace resource must use the executor selected by its workspace name."
  }

  assert {
    condition = (
      length(module.deployment_workspaces.workspace_agent_ids) == length(local.deployment_workspace_names) &&
      alltrue([
        for name, agent_id in module.deployment_workspaces.workspace_agent_ids :
        agent_id == terrakube_self_hosted_agent.executor[local.workspace_agent_key_by_name[name]].id
      ])
    )
    error_message = "Every deployment workspace must use the executor selected by its workspace name."
  }

  assert {
    condition = (
      length([for agent_key in values(local.workspace_agent_key_by_name) : agent_key if agent_key == "executor-1"]) == 5 &&
      length([for agent_key in values(local.workspace_agent_key_by_name) : agent_key if agent_key == "executor-2"]) == 8 &&
      length([for agent_key in values(local.workspace_agent_key_by_name) : agent_key if agent_key == "executor-3"]) == 6
    )
    error_message = "The fixture should route five Proxmox, eight cloud/SaaS, and six platform/network/apps workspaces."
  }
}
