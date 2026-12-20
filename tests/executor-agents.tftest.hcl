run "workspaces_route_to_one_domain_executor" {
  command = plan

  module {
    source = "./modules/executor-agent-selection"
  }

  variables {
    managed_workspace_names = [
      "apps-local",
      "github-local",
      "github-org-secrets",
      "iac-platform",
      "iac-platform-semaphore",
      "slack-apps",
      "tf-cloudflare",
      "tf-homelab-apps-fixture",
      "tf-proxmox-catalog",
      "tf-proxmox-fixture",
      "tf-smarthome",
      "tofu-aws-production",
      "tofu-github",
      "tofu-github-fixture",
      "tofu-proxmox",
      "tofu-proxmox-aws-infra",
      "tofu-proxmox-servarr-config",
      "tofu-runs-on",
      "tofu-unifi",
    ]
    proxmox_workspace_names = [
      "tf-proxmox-catalog",
      "tf-proxmox-fixture",
      "tofu-proxmox",
      "tofu-proxmox-aws-infra",
      "tofu-proxmox-servarr-config",
    ]
    cloud_saas_workspace_names = [
      "github-local",
      "github-org-secrets",
      "slack-apps",
      "tf-cloudflare",
      "tofu-aws-production",
      "tofu-github",
      "tofu-github-fixture",
      "tofu-runs-on",
    ]
  }

  assert {
    condition = (
      length(output.workspace_agent_key_by_name) == 19 &&
      length([for agent_key in values(output.workspace_agent_key_by_name) : agent_key if agent_key == "executor-1"]) == 5 &&
      length([for agent_key in values(output.workspace_agent_key_by_name) : agent_key if agent_key == "executor-2"]) == 8 &&
      length([for agent_key in values(output.workspace_agent_key_by_name) : agent_key if agent_key == "executor-3"]) == 6
    )
    error_message = "Every managed workspace must map once across five Proxmox, eight cloud/SaaS, and six remaining workspaces."
  }

  assert {
    condition = (
      alltrue([
        for name in [
          "tf-proxmox-catalog",
          "tf-proxmox-fixture",
          "tofu-proxmox",
          "tofu-proxmox-aws-infra",
          "tofu-proxmox-servarr-config",
        ] : output.workspace_agent_key_by_name[name] == "executor-1"
      ]) &&
      alltrue([
        for name in [
          "github-local",
          "github-org-secrets",
          "slack-apps",
          "tf-cloudflare",
          "tofu-aws-production",
          "tofu-github",
          "tofu-github-fixture",
          "tofu-runs-on",
        ] : output.workspace_agent_key_by_name[name] == "executor-2"
      ]) &&
      alltrue([
        for name in [
          "apps-local",
          "iac-platform",
          "iac-platform-semaphore",
          "tf-homelab-apps-fixture",
          "tf-smarthome",
          "tofu-unifi",
        ] : output.workspace_agent_key_by_name[name] == "executor-3"
      ])
    )
    error_message = "Proxmox, cloud/SaaS, and all remaining workspaces must use their respective executor."
  }
}
