# One CLI-driven workspace per consuming repo. CLI-driven = the repo's own
# `tofu` (locally or in CI) talks to Terrakube via its cloud block; runs
# execute remotely on the executor; state lives in Terrakube (RustFS bucket).
# Optional VCS deployment workspaces are defined in workspaces-deployment-units.tf;
# GitHub Actions triggers their jobs without requiring inbound webhooks.
#
# Fully-declarative note (drift audit): terrakube_workspace_cli exposes five
# settable attributes — agent_id, description, execution_mode, iac_type, and
# iac_version — and every managed CLI workspace declares all five. branch,
# folder, default_template and allow_remote_apply live only on
# terrakube_workspace_vcs (used by the optional deployment module), so for CLI
# workspaces they are Terrakube-managed values, not configuration: every
# workspace reports the fixed `remote-content` branch sentinel and empty
# folder/template. There is
# therefore no git-branch setting to pin here — a CLI workspace plans against
# whatever content its own repo's CI uploads, not a tracked branch. Any per-
# workspace remote-apply flag is likewise set through the VCS resource only and
# cannot be codified while the CLI model is in force; revisit if a workspace
# migrates to VCS-driven.

# Existing consumer: dryvist/tofu-github (org governance as code).
resource "terrakube_workspace_cli" "tofu_github" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.github.id
  name            = "tofu-github"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-github"]].id
  description     = "GitHub org governance as code (rulesets, labels, repo settings)"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "slack_apps" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.apps.id
  name            = "slack-apps"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["slack-apps"]].id
  description     = "Slack app manifests as code"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

data "terrakube_workspace" "slack_apps" {
  name         = "slack-apps"
  organization = var.organization_name
}

# The slack-apps workspace was created outside this state; adopt it instead of creating a second one.
import {
  to = terrakube_workspace_cli.slack_apps
  id = "${terrakube_organization.org.id},${data.terrakube_workspace.slack_apps.id}"
}

data "vault_generic_secret" "local_workspaces" {
  path = "config/terrakube/local-workspaces"
}

locals {
  terrakube_local_workspaces = toset(jsondecode(nonsensitive(data.vault_generic_secret.local_workspaces.data_json)).workspaces)
}

data "terrakube_workspace" "local" {
  for_each = local.terrakube_local_workspaces

  name         = each.key
  organization = var.organization_name
}

resource "terrakube_workspace_cli" "local" {
  for_each = local.terrakube_local_workspaces

  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.platform.id
  name            = each.key
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners[each.key]].id
  description     = "Locally executed workspace"
  execution_mode  = "local"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_github_org" {
  for_each = local.tofu_github_orgs

  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.github.id
  name            = "tofu-github-${each.key}"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-github-${each.key}"]].id
  description     = "GitHub org governance as code (rulesets, labels, repo settings)"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_github_jpe_cribl_packs" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.github.id
  name            = "tofu-github-jpe-cribl-packs"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-github-jpe-cribl-packs"]].id
  description     = "Create-only GitHub pack repositories in the jpe-cribl organization"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

# Self-hosting workspace: this directory's own state migrates here once the
# instance is healthy (see providers.tf bootstrap note).
resource "terrakube_workspace_cli" "iac_platform" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.platform.id
  name            = "iac-platform"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["iac-platform"]].id
  description     = "Terrakube workspaces-as-code for this instance (self-hosted state)"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

# Semaphore's own object graph (tofu/semaphore/). Separate from the
# iac-platform workspace above because the two have different blast radii and
# different credentials: this one holds only Semaphore's project, repositories,
# inventories, templates and schedules, and authenticates to Semaphore's API
# rather than to Terrakube's.
resource "terrakube_workspace_cli" "iac_platform_semaphore" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.platform.id
  name            = "iac-platform-semaphore"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["iac-platform-semaphore"]].id
  description     = "Semaphore project, repositories, inventories, templates and schedules"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_unifi" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.network.id
  name            = "tofu-unifi"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-unifi"]].id
  description     = "UniFi network configuration and policy"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tf_cloudflare" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.network.id
  name            = "tf-cloudflare"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tf-cloudflare"]].id
  description     = "Cloudflare infrastructure as code"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_aws_production" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.cloud.id
  name            = "tofu-aws-production"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-aws-production"]].id
  description     = "Production AWS infrastructure"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_runs_on" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.platform.id
  name            = "tofu-runs-on"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-runs-on"]].id
  description     = "RunsOn infrastructure for self-hosted GitHub Actions runners"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_proxmox" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.proxmox.id
  name            = "tofu-proxmox"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-proxmox"]].id
  description     = "Core Proxmox homelab infrastructure"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_proxmox_aws_infra" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.cloud.id
  name            = "tofu-proxmox-aws-infra"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-proxmox-aws-infra"]].id
  description     = "Public AWS and Route53 resources supporting the Proxmox homelab"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tofu_proxmox_servarr_config" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.apps.id
  name            = "tofu-proxmox-servarr-config"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tofu-proxmox-servarr-config"]].id
  description     = "Servarr application configuration"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tf_smarthome" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.apps.id
  name            = "tf-smarthome"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tf-smarthome"]].id
  description     = "Home-automation guests"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

resource "terrakube_workspace_cli" "tf_agents" {
  organization_id = terrakube_organization.org.id
  project_id      = terrakube_project.agents.id
  name            = "tf-agents"
  agent_id        = terrakube_self_hosted_agent.executor[module.workspace_settings.runners["tf-agents"]].id
  description     = "Agents group: Slack apps of the agents"
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version
}

locals {
  workspace_ids = merge(local.existing_workspace_ids, module.deployment_workspaces.workspace_ids)

  github_events_ids = { for name, workspace in terrakube_workspace_cli.github_events : name => workspace.id }

  existing_workspace_ids = merge(local.github_events_ids, {
    iac-platform                = terrakube_workspace_cli.iac_platform.id
    iac-platform-semaphore      = terrakube_workspace_cli.iac_platform_semaphore.id
    tofu-github                 = terrakube_workspace_cli.tofu_github.id
    tofu-github-jpe-cribl-packs = terrakube_workspace_cli.tofu_github_jpe_cribl_packs.id
    slack-apps                  = terrakube_workspace_cli.slack_apps.id
    github-org-secrets          = terrakube_workspace_cli.github_org_secrets.id
    tofu-unifi                  = terrakube_workspace_cli.tofu_unifi.id
    tf-cloudflare               = terrakube_workspace_cli.tf_cloudflare.id
    tofu-aws-production         = terrakube_workspace_cli.tofu_aws_production.id
    tofu-runs-on                = terrakube_workspace_cli.tofu_runs_on.id
    tofu-proxmox                = terrakube_workspace_cli.tofu_proxmox.id
    tofu-proxmox-aws-infra      = terrakube_workspace_cli.tofu_proxmox_aws_infra.id
    tofu-proxmox-servarr-config = terrakube_workspace_cli.tofu_proxmox_servarr_config.id
    tf-smarthome                = terrakube_workspace_cli.tf_smarthome.id
    tf-agents                   = terrakube_workspace_cli.tf_agents.id
    tf-hermes                   = terrakube_workspace_cli.tf_hermes.id
    }, {
    for org, workspace in terrakube_workspace_cli.tofu_github_org : "tofu-github-${org}" => workspace.id
  })
}


# OpenTofu 1.7+ supports for_each in import blocks:
# https://opentofu.org/docs/v1.7/language/import/
import {
  for_each = local.terrakube_local_workspaces
  to       = terrakube_workspace_cli.local[each.key]
  id       = "${terrakube_organization.org.id},${data.terrakube_workspace.local[each.key].id}"
}
