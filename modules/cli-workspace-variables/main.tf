terraform {
  required_version = ">= 1.11"

  required_providers {
    terrakube = {
      source  = "azbuilder/terrakube"
      version = "~> 0.35.0"
    }
  }
}

locals {
  cli_workspace_variables = merge({}, [
    for workspace, inputs in var.workspace_variables : {
      for name, input in inputs : "${workspace}:${name}" => merge(input, { workspace = workspace, name = name })
    } if contains(keys(var.workspace_ids), workspace)
  ]...)

}

resource "terrakube_workspace_variable" "cli" {
  for_each = local.cli_workspace_variables

  organization_id = var.organization_id
  workspace_id    = var.workspace_ids[each.value.workspace]
  key             = each.value.name
  value           = each.value.value
  description     = each.value.description
  category        = "TERRAFORM"
  sensitive       = each.value.sensitive
  hcl             = each.value.hcl

  lifecycle {
    precondition {
      condition     = can(regex("^[A-Za-z_][A-Za-z0-9_]*$", each.value.name))
      error_message = "Variable \"${each.value.name}\" in workspace \"${each.value.workspace}\" is not a valid identifier."
    }
    precondition {
      condition     = !contains(try(var.reserved_variable_names[each.value.workspace], toset([])), each.value.name)
      error_message = "Variable \"${each.value.name}\" in workspace \"${each.value.workspace}\" is managed separately and cannot be set through workspace_variables."
    }
  }
}

output "deployment_workspace_variables" {
  description = "Workspace variables not routed to explicitly mapped CLI workspaces."
  value = {
    for workspace, inputs in var.workspace_variables : workspace => inputs
    if !contains(keys(var.workspace_ids), workspace)
  }
}
