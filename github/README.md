# GitHub

**Each repo is one entry in a map. Its preset fills in the rules, and one module builds it.**

```hcl
"example-payments" = {
  preset     = "strict"
  visibility = "private"
  overrides  = { required_approvals = 1 }
}
```

*The repo names in the code are made up.*

## Presets

`standard` is the baseline. `strict` lists only what it changes:

```hcl
strict = merge(local.standard, {
  required_checks      = ["check"]
  tag_ruleset          = true
  sha_pinning_required = true
})
```

An override wins over its preset. It sits in the repo's own entry, so an exception is never hidden.

## A typo fails the plan

A typed object silently drops a key it doesn't know. The module takes `any` and checks the keys itself. This is the real check, with a shorter message:

```hcl
variable "settings" {
  type = any

  validation {
    condition     = length(setsubtract(keys(var.settings), keys(local.defaults))) == 0
    error_message = "Repo ${var.name} has an unknown setting."
  }
}
```

The tests use `mock_provider`, so they need no token.

## Adopting existing repos

```hcl
import {
  for_each = local.existing_repos
  to       = module.repo[each.key].github_repository.this[0]
  id       = each.key
}
```

- **One block covers every repo.** A misspelled name fails, instead of creating a new repo.
- **The block stays in the code.** It's inactive once a repo is in state, and ready if state is ever rebuilt.

## Hard to delete

```hcl
archive_on_destroy = true

lifecycle {
  prevent_destroy = true
}
```

Dropping a repo from the map fails the plan. If a destroy ever runs, the repo is archived.

## A real plan

This one made [iac-shared-workflows](https://github.com/kinskiwu/iac-shared-workflows) public:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../docs/images/plan-dark.png">
  <img alt="I comment /plan github. The reply says 0 to add, 1 to change, 0 to destroy. The plan adds a description and topics to iac-shared-workflows, changes its visibility from private to public, and ends with an /apply line. The IDs are blurred." src="../docs/images/plan-light.png">
</picture>

*Redrawn from the real comment. The plan is shortened and the IDs are blurred.*
