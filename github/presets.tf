locals {
  standard = {
    required_approvals = 0
    required_checks    = []
    protect_tags       = false
  }

  presets = {
    standard = local.standard

    strict = merge(local.standard, {
      required_checks = ["check"]
      protect_tags    = true
    })
  }
}
