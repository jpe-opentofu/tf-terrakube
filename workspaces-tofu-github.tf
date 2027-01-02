# Root-module inputs of the tofu-github workspace, declared here instead of set by hand.
data "vault_generic_secret" "github_orgs" {
  path = "config/github/orgs"
}

locals {
  tofu_github_orgs = toset(jsondecode(nonsensitive(data.vault_generic_secret.github_orgs.data_json)).orgs)

  tofu_github_inputs = {
    github_owner = {
      value       = "dryvist"
      description = "GitHub organization managed by this workspace"
      hcl         = false
    }
    automation_bypass_app_ids = {
      value       = "[2740, 29110, 1144995, 1236702, 2956476, 3509510, 3923580, 4241562, 4282473, 4952939]"
      description = "GitHub App IDs allowed to bypass automation rules"
      hcl         = true
    }
    merge_bypass_app_ids = {
      value       = "[2740, 2956476, 3923580, 4282473]"
      description = "GitHub App IDs allowed to update repositories listed in merge-restriction.yml through pull requests"
      hcl         = true
    }
    org_branch_write_restriction_enforcement = {
      value       = "evaluate"
      description = "Organization branch-write restriction enforcement mode"
      hcl         = false
    }
    org_automerge_manual_enforcement = {
      value       = "active"
      description = "Organization manual-automerge enforcement mode"
      hcl         = false
    }
    dryvist_org_extras = {
      value       = "true"
      description = "Enable dryvist-only organization policies"
      hcl         = true
    }
  }

  # Per-org workspaces differ from dryvist only in these inputs.
  tofu_github_org_overrides = {
    org_automerge_manual_enforcement = "evaluate"
    dryvist_org_extras               = "false"
    automation_bypass_app_ids        = "[2956476, 3923580, 4282473]"
    merge_bypass_app_ids             = "[2956476, 3923580]"
  }

  # GitHub rejects a bypass actor whose app is not installed in the org.
  tofu_github_org_bypass_app_ids = {
    JacobPEvans = "[2956476, 3923580, 4241562, 4282473]"
  }

  # Renovate (2740) also merges its own pull requests for these owners.
  # App 4282473 merges its own pull requests in JacobPEvans.
  # App 6385878 merges the pull requests of the work loop.
  tofu_github_org_merge_bypass_app_ids = merge({
    for org in ["JacobPEvans-ai", "jpe-ai-agents", "jpe-nix", "jpe-openbao-plugin-secrets"] :
    org => "[2740, 2956476, 3923580]"
    }, {
    jpe-ansible            = "[2740, 2956476, 3923580, 6385878]"
    jpe-siem-observability = "[2956476, 3923580, 6385878]"
    JacobPEvans            = "[2956476, 3923580, 4282473, 6385878]"
  })

  tofu_github_org_inputs = {
    for pair in setproduct(local.tofu_github_orgs, keys(local.tofu_github_inputs)) : "${pair[0]}:${pair[1]}" => {
      org = pair[0]
      key = pair[1]
      value = (
        pair[1] == "github_owner" ? pair[0] :
        pair[1] == "automation_bypass_app_ids" ? lookup(local.tofu_github_org_bypass_app_ids, pair[0], local.tofu_github_org_overrides[pair[1]]) :
        pair[1] == "merge_bypass_app_ids" ? lookup(local.tofu_github_org_merge_bypass_app_ids, pair[0], local.tofu_github_org_overrides[pair[1]]) :
        lookup(local.tofu_github_org_overrides, pair[1], local.tofu_github_inputs[pair[1]].value)
      )
      description = local.tofu_github_inputs[pair[1]].description
      hcl         = local.tofu_github_inputs[pair[1]].hcl
    }
  }
}

resource "terrakube_workspace_variable" "tofu_github_inputs" {
  for_each = local.tofu_github_inputs

  organization_id = terrakube_organization.org.id
  workspace_id    = terrakube_workspace_cli.config["tofu-github"].id
  key             = each.key
  value           = each.value.value
  description     = each.value.description
  category        = "TERRAFORM"
  sensitive       = false
  hcl             = each.value.hcl
}

# GitHub asks for writes one after the other. Plans only read, so they keep OpenTofu's default.
resource "terrakube_workspace_variable" "tofu_github_apply" {
  for_each = { for name, id in local.existing_workspace_ids : name => id if startswith(name, "tofu-github") }

  organization_id = terrakube_organization.org.id
  workspace_id    = each.value
  key             = "TF_CLI_ARGS_apply"
  value           = "-parallelism=1"
  description     = "Limit GitHub apply concurrency."
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

resource "terrakube_workspace_variable" "tofu_github_jpe_cribl_packs_names" {
  organization_id = terrakube_organization.org.id
  workspace_id    = terrakube_workspace_cli.config["tofu-github-jpe-cribl-packs"].id
  key             = "pack_repo_names"
  value           = "[]"
  description     = "Cribl pack repository names selected for this run"
  category        = "TERRAFORM"
  sensitive       = false
  hcl             = true

  lifecycle {
    ignore_changes = [value]
  }
}

resource "terrakube_policy_set" "tofu_github_jpe_cribl_packs_create_only" {
  organization_id   = terrakube_organization.org.id
  name              = "jpe-cribl-pack-repos-create-only"
  description       = "Allow only repository creates from the pack-repos workspace root"
  enforcement_level = "hard_mandatory"
  opa_version       = "1.0.0"
  repository        = "https://github.com/jpe-opentofu/tf-terrakube.git"
  branch            = "main"
  folder            = "policies/tofu-github-jpe-cribl-packs"
}

resource "terrakube_policy_attachment" "tofu_github_jpe_cribl_packs_create_only" {
  policy_set_id = terrakube_policy_set.tofu_github_jpe_cribl_packs_create_only.id
  workspace_id  = terrakube_workspace_cli.config["tofu-github-jpe-cribl-packs"].id
}

# Adopts the variable that already exists on this owner's workspace.
import {
  to = terrakube_workspace_variable.tofu_github_org_inputs["JacobPEvans-ai:merge_bypass_app_ids"]
  id = "${terrakube_organization.org.id},${terrakube_workspace_cli.tofu_github_org["JacobPEvans-ai"].id},61d5082b-746f-41d0-8520-ef952fe7bc70"
}

resource "terrakube_workspace_variable" "tofu_github_org_inputs" {
  for_each = local.tofu_github_org_inputs

  organization_id = terrakube_organization.org.id
  workspace_id    = terrakube_workspace_cli.tofu_github_org[each.value.org].id
  key             = each.value.key
  value           = each.value.value
  description     = each.value.description
  category        = "TERRAFORM"
  sensitive       = false
  hcl             = each.value.hcl
}
