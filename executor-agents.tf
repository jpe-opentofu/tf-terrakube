locals {
  existing_cli_workspace_names = toset([
    "github-org-secrets",
    "iac-platform",
    "iac-platform-semaphore",
    "slack-apps",
    "tf-cloudflare",
    "tf-smarthome",
    "tofu-aws-production",
    "tofu-github",
    "tofu-github-jpe-cribl-packs",
    "tofu-runs-on",
    "tofu-unifi",
  ])

  workspace_names = setunion(
    local.existing_cli_workspace_names,
    module.proxmox_workspace_selection.names,
    toset([for org in local.tofu_github_orgs : "tofu-github-${org}"]),
    local.terrakube_local_workspaces,
    local.deployment_workspace_names,
  )

  deployment_workspace_names = setunion(
    toset([for _, unit in var.deployment_units : unit.workspace]),
    toset([for _, unit in var.catalog_areas : unit.workspace]),
  )

  managed_workspace_names = local.workspace_names

  # Static cloud/SaaS workspaces and name families route separately; all other
  # managed workspaces use the platform, network, and apps executor.
  cloud_saas_workspace_names = toset([
    for name in local.managed_workspace_names : name
    if contains(toset([
      "github-org-secrets",
      "slack-apps",
      "tf-cloudflare",
      "tofu-aws-production",
      "tofu-runs-on",
      ]), name) || anytrue([
      for prefix in [
        "tofu-github",
        "github-",
        "slack-",
        "tf-aws-",
        "tf-cloud-",
        "tf-cloudflare",
        "cloud-",
        "cloudflare-",
        "saas-",
        "tf-gcp-",
        "gcp-",
        "tf-azure-",
        "azure-",
        "runs-on-",
        "tofu-runs-on",
      ] : startswith(name, prefix)
      ]) || anytrue([
      for pattern in [
        "^tofu-aws-",
        "^tofu-cloud-",
        "^tofu-cloudflare",
        "^tofu-gcp-",
        "^tofu-azure-",
      ] : can(regex(pattern, name))
    ])
  ])

  workspace_agent_key_by_name = module.executor_agent_selection.workspace_agent_key_by_name
}

module "executor_agent_selection" {
  source = "./modules/executor-agent-selection"

  managed_workspace_names    = local.managed_workspace_names
  proxmox_workspace_names    = module.proxmox_workspace_selection.names
  cloud_saas_workspace_names = local.cloud_saas_workspace_names
}

# Terrakube appends /api/v1/terraform-rs to each stored agent base URL.
resource "terrakube_self_hosted_agent" "executor" {
  for_each = {
    "executor-1" = {
      url         = "http://terrakube-executor-1:8090"
      description = "Proxmox workspaces"
    }
    "executor-2" = {
      url         = "http://terrakube-executor-2:8090"
      description = "Cloud and SaaS workspaces"
    }
    "executor-3" = {
      url         = "http://terrakube-executor-3:8090"
      description = "Platform, network, and apps workspaces"
    }
  }

  organization_id = terrakube_organization.org.id
  name            = each.key
  description     = each.value.description
  url             = each.value.url
}
