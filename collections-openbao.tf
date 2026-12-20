# These non-secret OpenBao settings are identical for every Terrakube workspace.
resource "terrakube_collection" "openbao" {
  organization_id = terrakube_organization.org.id
  name            = "openbao"
  description     = "Shared OpenBao workload identity settings."
  priority        = 20
}

resource "terrakube_collection_item" "openbao_dynamic_credentials" {
  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.openbao.id
  key             = "ENABLE_DYNAMIC_CREDENTIALS_VAULT"
  value           = "1"
  description     = "Enable Terrakube's OpenBao workload identity exchange"
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

resource "terrakube_collection_item" "openbao_audience" {
  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.openbao.id
  key             = "WORKLOAD_IDENTITY_VAULT_AUDIENCE"
  value           = var.openbao_workload_audience
  description     = "Audience bound by workspace OpenBao JWT roles"
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

resource "terrakube_collection_item" "openbao_address" {
  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.openbao.id
  key             = "VAULT_ADDR"
  value           = var.openbao_address
  description     = "OpenBao HTTPS endpoint"
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

# Terrakube defaults the login mount to auth/jwt/login; the OpenBao JWT method
# is mounted at 'terrakube', so every workspace must override the path or the
# token exchange 404s and the run gets no VAULT_TOKEN.
resource "terrakube_collection_item" "openbao_auth_path" {
  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.openbao.id
  key             = "WORKLOAD_IDENTITY_VAULT_AUTH_PATH"
  value           = var.openbao_workload_auth_path
  description     = "OpenBao JWT auth mount path"
  category        = "ENV"
  sensitive       = false
  hcl             = false
}

resource "terrakube_collection_reference" "openbao" {
  for_each = local.workspace_ids

  organization_id = terrakube_organization.org.id
  collection_id   = terrakube_collection.openbao.id
  workspace_id    = each.value
  description     = "Shared OpenBao workload identity settings."
}
