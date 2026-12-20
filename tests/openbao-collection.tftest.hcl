mock_provider "terrakube" {}

run "shared_openbao_settings_use_one_collection" {
  command = plan

  module {
    source = "./modules/openbao-collection"
  }

  variables {
    organization_id            = "00000000-0000-0000-0000-000000000001"
    workspace_ids              = { test = "00000000-0000-0000-0000-000000000002" }
    openbao_address            = "https://openbao.example.test"
    openbao_workload_audience  = "test-workload-audience"
    openbao_workload_auth_path = "test-auth"
  }

  assert {
    condition = (
      terrakube_collection.openbao.name == "openbao" &&
      terrakube_collection_item.openbao_dynamic_credentials.key == "ENABLE_DYNAMIC_CREDENTIALS_VAULT" &&
      terrakube_collection_item.openbao_dynamic_credentials.value == "1" &&
      terrakube_collection_item.openbao_dynamic_credentials.category == "ENV" &&
      !terrakube_collection_item.openbao_dynamic_credentials.sensitive &&
      !terrakube_collection_item.openbao_dynamic_credentials.hcl &&
      terrakube_collection_item.openbao_audience.key == "WORKLOAD_IDENTITY_VAULT_AUDIENCE" &&
      terrakube_collection_item.openbao_audience.value == var.openbao_workload_audience &&
      terrakube_collection_item.openbao_audience.category == "ENV" &&
      !terrakube_collection_item.openbao_audience.sensitive &&
      !terrakube_collection_item.openbao_audience.hcl &&
      terrakube_collection_item.openbao_address.key == "VAULT_ADDR" &&
      terrakube_collection_item.openbao_address.value == var.openbao_address &&
      terrakube_collection_item.openbao_address.category == "ENV" &&
      !terrakube_collection_item.openbao_address.sensitive &&
      !terrakube_collection_item.openbao_address.hcl &&
      terrakube_collection_item.openbao_auth_path.key == "WORKLOAD_IDENTITY_VAULT_AUTH_PATH" &&
      terrakube_collection_item.openbao_auth_path.value == var.openbao_workload_auth_path &&
      terrakube_collection_item.openbao_auth_path.category == "ENV" &&
      !terrakube_collection_item.openbao_auth_path.sensitive &&
      !terrakube_collection_item.openbao_auth_path.hcl &&
      length(terrakube_collection_reference.openbao) == length(var.workspace_ids) &&
      terrakube_collection_reference.openbao["test"].workspace_id == var.workspace_ids["test"]
    )
    error_message = "The shared OpenBao collection must expose the configured non-secret ENV items and reference every workspace."
  }
}
