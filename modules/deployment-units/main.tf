terraform {
  required_version = ">= 1.11"

  required_providers {
    terrakube = {
      source  = "azbuilder/terrakube"
      version = "~> 0.35.0"
    }
  }
}

# The native action checks this exact flow and resumes the same job after
# approval. requireSavedPlan prevents an apply from generating a new plan.
resource "terrakube_organization_template" "apply" {
  count = length(var.deployment_units) > 0 ? 1 : 0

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
  for_each = var.deployment_units

  organization_id = var.organization_id
  name            = each.value.workspace
  description     = "Deployment unit ${each.key} (stage ${each.value.stage})"
  repository      = var.deployment_repository
  branch          = var.deployment_branch
  folder          = each.value.root
  vcs_id          = var.deployment_vcs_id
  template_id     = terrakube_organization_template.apply[0].id
  execution_mode  = "remote"
  iac_type        = "tofu"
  iac_version     = var.tofu_version

  allow_remote_apply       = false
  require_approve_to_apply = true
  global_remote_state      = false
}
