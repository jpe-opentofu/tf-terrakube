output "names" {
  description = "Proxmox CLI and deployment workspace names."
  value = setunion(
    local.proxmox_cli_workspace_names,
    local.proxmox_deployment_workspace_names,
  )
}
