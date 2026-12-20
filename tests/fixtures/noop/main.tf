# Empty on purpose: `tofu test` plans this provider-free module so the contract
# checks can read the root module's source text. The root module cannot be
# planned under mock providers because its provider configuration depends on an
# ephemeral OpenBao read, which the test framework does not support.

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    terrakube = {
      source = "azbuilder/terrakube"
    }
  }
}
