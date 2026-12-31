terraform {
  required_version = ">= 1.11"

  required_providers {
    terrakube = {
      source  = "azbuilder/terrakube"
      version = "~> 0.36.0"
    }
  }
}

locals {
  deployment_units = merge(
    {
      for key, unit in var.deployment_units : key => merge(unit, {
        repository = var.deployment_repository
      })
    },
    {
      for area, unit in var.catalog_areas : "catalog_${area}" => {
        root      = unit.tofu_root
        workspace = unit.workspace
        stage     = 0
        requires  = toset([])
        repository = (
          startswith(trimspace(unit.tofu_repo), "https://")
          ? (endswith(trimspace(unit.tofu_repo), ".git") ? trimspace(unit.tofu_repo) : "${trimspace(unit.tofu_repo)}.git")
          : "https://github.com/${trimsuffix(trimspace(unit.tofu_repo), ".git")}.git"
        )
      }
      if !contains([for existing in values(var.deployment_units) : existing.workspace], unit.workspace)
    }
  )
}

# The native action checks this exact flow and resumes the same job after
# approval. requireSavedPlan prevents an apply from generating a new plan.
resource "terrakube_organization_template" "apply" {
  count = length(local.deployment_units) > 0 ? 1 : 0

  organization_id = var.organization_id
  name            = "Deployment unit plan and apply"
  description     = "Plan a deployment unit and apply its saved plan after approval"
  version         = "1.0.0"
  content = yamlencode({
    flow = [
      { type = "terraformPlan", name = "Plan", step = 100 },
      { type = "approval", name = "Approve Apply", step = 200, team = var.deployment_approval_team },
      { type = "terraformApply", name = "Apply", step = 300, requireSavedPlan = true },
    ]
  })
}

resource "terrakube_workspace_vcs" "unit" {
  for_each = local.deployment_units

  organization_id = var.organization_id
  name            = each.value.workspace
  description     = "Deployment unit ${each.key} (stage ${each.value.stage})"
  repository      = each.value.repository
  branch          = var.deployment_branch
  folder          = each.value.root
  vcs_id          = var.deployment_vcs_id
  template_id     = terrakube_organization_template.apply[0].id
  project_id      = var.project_id
  execution_mode  = "remote"
  agent_id        = try(var.executor_agent_ids[var.workspace_agent_keys[each.value.workspace]], null)
  iac_type        = "tofu"
  iac_version     = var.tofu_version

  allow_remote_apply       = false
  require_approve_to_apply = true
  global_remote_state      = false

  lifecycle {
    # An apply of uploaded code stores the address of that upload here.
    ignore_changes = [repository]
  }
}

locals {
  unit_key_by_workspace = { for key, unit in local.deployment_units : unit.workspace => key }
  dependency_edges = merge({}, [
    for destination_key, unit in local.deployment_units : {
      for source_key in unit.requires : "${source_key}:${destination_key}" => {
        source_key      = source_key
        destination_key = destination_key
      }
    }
  ]...)
  workspace_variables = merge({}, [
    for workspace, inputs in var.workspace_variables : {
      for name, input in inputs : "${workspace}:${name}" => merge(input, { workspace = workspace, name = name })
    }
  ]...)
}

resource "terrakube_workspace_run_trigger" "dependency" {
  for_each = local.dependency_edges

  source_workspace_id      = terrakube_workspace_vcs.unit[each.value.source_key].id
  destination_workspace_id = terrakube_workspace_vcs.unit[each.value.destination_key].id
  enabled                  = true
}

resource "terrakube_workspace_variable" "unit" {
  for_each = local.workspace_variables

  organization_id = var.organization_id
  workspace_id    = terrakube_workspace_vcs.unit[local.unit_key_by_workspace[each.value.workspace]].id
  key             = each.value.name
  value           = each.value.value
  description     = each.value.description
  category        = "TERRAFORM"
  sensitive       = each.value.sensitive
  hcl             = each.value.hcl
}
