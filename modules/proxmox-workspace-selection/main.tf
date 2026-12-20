locals {
  proxmox_cli_workspace_names = var.cli_workspace_names

  proxmox_deployment_workspace_names = toset(concat(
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
}
