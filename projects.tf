resource "terrakube_project" "proxmox" {
  organization_id = terrakube_organization.org.id
  name            = "proxmox"
  description     = "Proxmox infrastructure and its supporting services"
}

resource "terrakube_project" "platform" {
  organization_id = terrakube_organization.org.id
  name            = "platform"
  description     = "Terrakube and infrastructure platform services"
}

resource "terrakube_project" "github" {
  organization_id = terrakube_organization.org.id
  name            = "github"
  description     = "GitHub organization governance"
}

resource "terrakube_project" "network" {
  organization_id = terrakube_organization.org.id
  name            = "network"
  description     = "Network and DNS configuration"
}

resource "terrakube_project" "cloud" {
  organization_id = terrakube_organization.org.id
  name            = "cloud"
  description     = "Cloud provider infrastructure"
}

resource "terrakube_project" "apps" {
  organization_id = terrakube_organization.org.id
  name            = "apps"
  description     = "Application and smart-home workspaces"
}

resource "terrakube_project" "agents" {
  organization_id = terrakube_organization.org.id
  name            = "agents"
  description     = "Coding agents, their sandboxes and their chat apps"
}
