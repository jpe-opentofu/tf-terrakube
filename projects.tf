locals {
  workspace_data = yamldecode(file("${path.module}/config/workspaces.yml"))
}

resource "terrakube_project" "config" {
  for_each = local.workspace_data.projects

  organization_id = terrakube_organization.org.id
  name            = each.key
  description     = each.value
}
