locals {
  # Keep the Proxmox CLI and deployment selection aligned with the collection
  # selector so every workspace sharing the Proxmox API uses one executor.
  executor_proxmox_cli_workspace_names = toset([
    "tofu-proxmox",
    "tofu-proxmox-aws-infra",
    "tofu-proxmox-servarr-config",
  ])

  existing_cli_workspace_names = toset([
    "github-org-secrets",
    "iac-platform",
    "iac-platform-semaphore",
    "slack-apps",
    "tf-cloudflare",
    "tf-smarthome",
    "tofu-aws-production",
    "tofu-github",
    "tofu-runs-on",
    "tofu-unifi",
  ])

  workspace_names = setunion(
    local.existing_cli_workspace_names,
    local.proxmox_cli_workspace_names,
    toset([for org in local.tofu_github_orgs : "tofu-github-${org}"]),
    local.terrakube_local_workspaces,
    local.deployment_workspace_names,
  )

  deployment_workspace_names = setunion(
    toset([for _, unit in var.deployment_units : unit.workspace]),
    toset([for _, unit in var.catalog_areas : unit.workspace]),
  )

  executor_proxmox_deployment_workspace_names = toset(concat(
    [
      for _, unit in var.deployment_units : unit.workspace
      if(
        can(regex("(^|/)(tofu-proxmox|tf-proxmox[^/]*)(\\.git)?$", trimspace(var.deployment_repository))) ||
        can(regex("^(tofu-proxmox|tf-proxmox[^/]*)$", basename(unit.root)))
      )
    ],
    [
      for _, unit in var.catalog_areas : unit.workspace
      if(
        can(regex("(^|/)(tofu-proxmox|tf-proxmox[^/]*)(\\.git)?$", trimspace(unit.tofu_repo))) ||
        can(regex("^(tofu-proxmox|tf-proxmox[^/]*)$", basename(unit.tofu_root)))
      )
    ],
  ))

  executor_proxmox_workspace_names = setunion(
    local.executor_proxmox_cli_workspace_names,
    local.executor_proxmox_deployment_workspace_names,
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

  workspace_agent_key_by_name = {
    for name in local.managed_workspace_names : name => (
      contains(local.executor_proxmox_workspace_names, name) ? "executor-1" :
      contains(local.cloud_saas_workspace_names, name) ? "executor-2" :
      "executor-3"
    )
  }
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
