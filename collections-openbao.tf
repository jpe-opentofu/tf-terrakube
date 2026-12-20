# These non-secret OpenBao settings are identical for every Terrakube workspace.
module "variable_collection_openbao" {
  source = "./modules/openbao-collection"

  organization_id            = terrakube_organization.org.id
  workspace_ids              = local.workspace_ids
  openbao_address            = var.openbao_address
  openbao_workload_audience  = var.openbao_workload_audience
  openbao_workload_auth_path = var.openbao_workload_auth_path
}
