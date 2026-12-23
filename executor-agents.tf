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
