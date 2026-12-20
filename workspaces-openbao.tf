# OpenBao role remains workspace-specific; shared non-secret settings live in
# collections-openbao.tf.
resource "terrakube_workspace_variable" "openbao_role" {
  for_each = local.workspace_ids

  organization_id = terrakube_organization.org.id
  workspace_id    = each.value
  key             = "WORKLOAD_IDENTITY_VAULT_ROLE"
  value           = startswith(each.key, "tofu-github-") ? "terrakube-tofu-github" : "terrakube-${each.key}"
  description     = "Least-privilege OpenBao JWT role for this workspace"
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

# Terrakube defaults the login mount to auth/jwt/login; the OpenBao JWT method
# is mounted at 'terrakube', so every workspace must override the path or the
# token exchange 404s and the run gets no VAULT_TOKEN.
# The semaphore workspace's root module takes openbao_address as a TERRAFORM
# variable and derives every endpoint from it. Terrakube does not forward a CLI
# -var or a local TF_VAR_* to a remote run, so the value must exist on the
# workspace itself or the run stops at input validation. Same non-secret value
# as VAULT_ADDR above, declared separately because the categories differ.
resource "terrakube_workspace_variable" "semaphore_openbao_address" {
  organization_id = terrakube_organization.org.id
  workspace_id    = terrakube_workspace_cli.iac_platform_semaphore.id
  key             = "openbao_address"
  value           = var.openbao_address
  description     = "Root input the Semaphore workspace derives its endpoints from"
  category        = "TERRAFORM"
  sensitive       = false
  hcl             = false
}

# Turns on the Semaphore schedules gated by the root's recurring_jobs_enabled
# variable. Set on the workspace for the same reason as openbao_address above.
resource "terrakube_workspace_variable" "semaphore_recurring_jobs_enabled" {
  organization_id = terrakube_organization.org.id
  workspace_id    = terrakube_workspace_cli.iac_platform_semaphore.id
  key             = "recurring_jobs_enabled"
  value           = "true"
  description     = "Enables the Semaphore schedules gated by recurring_jobs_enabled"
  category        = "TERRAFORM"
  sensitive       = false
  hcl             = false
}

# OpenTofu 1.7+ supports for_each in import blocks:
# https://opentofu.org/docs/v1.7/language/import/
