locals {
  workspace_agent_key_by_name = {
    for name in var.managed_workspace_names : name => (
      contains(var.proxmox_workspace_names, name) ? "executor-1" :
      contains(var.cloud_saas_workspace_names, name) ? "executor-2" :
      "executor-3"
    )
  }
}

output "workspace_agent_key_by_name" {
  description = "Executor key assigned to each managed workspace name."
  value       = local.workspace_agent_key_by_name
}
