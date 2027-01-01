# The part of the Proxmox configuration that each state owns. tofu-proxmox keeps the rest.
locals {
  proxmox_scopes = {
    tf-proxmox-firewall       = []
    tf-proxmox-infrastructure = ["cicd", "database", "networking", "proxmox", "security", "storage"]
    tf-proxmox-llm            = ["agents", "hermes", "llm"]
    tf-proxmox-logging        = ["observability"]
    tf-proxmox-media          = ["automation", "media", "productivity", "smarthome", "workstation"]
  }
}

module "proxmox_scope" {
  source = "./modules/cli-workspace-variables"

  organization_id = terrakube_organization.org.id
  workspace_ids   = { for name in keys(local.proxmox_scopes) : name => terrakube_workspace_cli.config[name].id }
  workspace_variables = {
    for name, groups in local.proxmox_scopes : name => {
      guest_groups    = { value = jsonencode(groups), hcl = true }
      manage_shared   = { value = "false", hcl = true }
      manage_firewall = { value = jsonencode(name == "tf-proxmox-firewall"), hcl = true }
    }
  }
}
