locals {
  repos = {
    "example-api"  = { preset = "strict", visibility = "private" }
    "example-docs" = { preset = "standard", visibility = "public" }

    "example-payments" = {
      preset     = "strict"
      visibility = "private"
      overrides  = { required_approvals = 1 }
    }
  }
}
