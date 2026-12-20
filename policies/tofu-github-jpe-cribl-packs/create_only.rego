package terraform.analysis

import rego.v1

deny contains message if {
  change := input.resource_changes[_]
  change.mode == "managed"
  change.type != "restapi_object"
  message := sprintf("%s is not a repository created by the pack-repos root", [change.address])
}

deny contains message if {
  change := input.resource_changes[_]
  change.mode == "managed"
  change.type == "restapi_object"
  change.address != "restapi_object.pack_repo"
  not startswith(change.address, "restapi_object.pack_repo[")
  message := sprintf("%s is not managed by the pack-repos root", [change.address])
}

deny contains message if {
  change := input.resource_changes[_]
  change.mode == "managed"
  change.change.actions != ["create"]
  change.change.actions != ["no-op"]
  message := sprintf("%s has non-create actions %v", [change.address, change.change.actions])
}
