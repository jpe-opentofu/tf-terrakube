moved {
  from = terrakube_project.proxmox
  to   = terrakube_project.config["proxmox"]
}

moved {
  from = terrakube_project.platform
  to   = terrakube_project.config["platform"]
}

moved {
  from = terrakube_project.github
  to   = terrakube_project.config["github"]
}

moved {
  from = terrakube_project.network
  to   = terrakube_project.config["network"]
}

moved {
  from = terrakube_project.cloud
  to   = terrakube_project.config["cloud"]
}

moved {
  from = terrakube_project.apps
  to   = terrakube_project.config["apps"]
}

moved {
  from = terrakube_project.agents
  to   = terrakube_project.config["agents"]
}

moved {
  from = terrakube_workspace_cli.tofu_github
  to   = terrakube_workspace_cli.config["tofu-github"]
}

moved {
  from = terrakube_workspace_cli.slack_apps
  to   = terrakube_workspace_cli.config["slack-apps"]
}

moved {
  from = terrakube_workspace_cli.tofu_github_jpe_cribl_packs
  to   = terrakube_workspace_cli.config["tofu-github-jpe-cribl-packs"]
}

moved {
  from = terrakube_workspace_cli.iac_platform
  to   = terrakube_workspace_cli.config["iac-platform"]
}

moved {
  from = terrakube_workspace_cli.iac_platform_semaphore
  to   = terrakube_workspace_cli.config["iac-platform-semaphore"]
}

moved {
  from = terrakube_workspace_cli.tofu_unifi
  to   = terrakube_workspace_cli.config["tofu-unifi"]
}

moved {
  from = terrakube_workspace_cli.tf_cloudflare
  to   = terrakube_workspace_cli.config["tf-cloudflare"]
}

moved {
  from = terrakube_workspace_cli.tofu_aws_production
  to   = terrakube_workspace_cli.config["tofu-aws-production"]
}

moved {
  from = terrakube_workspace_cli.tofu_runs_on
  to   = terrakube_workspace_cli.config["tofu-runs-on"]
}

moved {
  from = terrakube_workspace_cli.tofu_proxmox
  to   = terrakube_workspace_cli.config["tofu-proxmox"]
}

moved {
  from = terrakube_workspace_cli.tofu_proxmox_aws_infra
  to   = terrakube_workspace_cli.config["tofu-proxmox-aws-infra"]
}

moved {
  from = terrakube_workspace_cli.tofu_proxmox_servarr_config
  to   = terrakube_workspace_cli.config["tofu-proxmox-servarr-config"]
}

moved {
  from = terrakube_workspace_cli.tf_smarthome
  to   = terrakube_workspace_cli.config["tf-smarthome"]
}

moved {
  from = terrakube_workspace_cli.tf_agents
  to   = terrakube_workspace_cli.config["tf-agents"]
}

moved {
  from = terrakube_workspace_cli.github_org_secrets
  to   = terrakube_workspace_cli.config["github-org-secrets"]
}

moved {
  from = terrakube_workspace_cli.github_events["aws-github-events"]
  to   = terrakube_workspace_cli.config["aws-github-events"]
}

moved {
  from = terrakube_workspace_cli.github_events["aws-github-events-role"]
  to   = terrakube_workspace_cli.config["aws-github-events-role"]
}
