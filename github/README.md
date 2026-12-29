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

## Files

```
github/                 # which repos, and which rules
├── repos-mine.tf       # my own repos, one entry each
├── repos-forked.tf     # forks
├── repos-archived.tf   # archived repos
├── repos.tf            # joins the three lists
├── presets.tf          # standard and strict
├── main.tf             # one module call for every repo
├── imports.tf          # adopts repos that already exist
├── backend.tf          # where state lives
├── versions.tf         # the provider and its version
└── tests/              # run against a mock provider
modules/github-repo/    # how one repo is built
├── variables.tf        # rejects an unknown setting
├── defaults.tf         # every setting and its default
├── main.tf             # the repo itself
├── rulesets.tf         # branch and tag rules
├── actions.tf          # what may run, and the default token
├── dependabot.tf       # alerts and security updates
├── collaborators.tf    # who else has access
└── versions.tf         # the provider it needs
```

- **The root holds the choices, and the module holds the mechanics.** A new repo is one entry, and the module stays the same.
- **The lists are split by kind.** Forks have Actions turned off, and archived repos get no rulesets.

## Presets

`standard` is the baseline. `strict` lists only what it changes:

```hcl
strict = merge(local.standard, {
  required_checks      = ["check"]
  tag_ruleset          = true
  sha_pinning_required = true
})
```

An override wins over its preset. It sits in the repo's own entry.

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

## Adopting existing repos

```hcl
import {
  for_each = local.existing_repos
  to       = module.repo[each.key].github_repository.this[0]
  id       = each.key
}
```

- **One block covers every existing repo.** A misspelled name fails the plan, instead of creating a new repo.
- **A script drafts the entries.** It reads a repo's live settings and prints a starting entry.
- **The block stays in the code.** It's inactive once a repo is in state, and ready if state is ever rebuilt.

## Hard to delete

```hcl
archive_on_destroy = true

lifecycle {
  prevent_destroy = true
}
```

Dropping a repo from the map fails the plan. If a destroy ever runs, the repo is archived.

## Tested without touching GitHub

The setting is `has_wiki`. This test passes only if the typo fails the plan:

```hcl
run "rejects_unknown_setting" {
  command = plan

  module {
    source = "../modules/github-repo"
  }

  variables {
    settings = { has_wikis = true }
  }

  expect_failures = [var.settings]
}
```

- **No token needed.** The tests run against `mock_provider`.
- **The deletion guard has its own test.** It drops a repo from the map and expects the plan to fail.
- **Older state versions can be checked.** A script downloads one to a private folder and confirms that OpenTofu can read it. Live state is only read.

## A real plan

This one made [iac-shared-workflows](https://github.com/kinskiwu/iac-shared-workflows) public:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../docs/images/plan-dark.png">
  <img alt="I comment /plan github. The reply says 0 to add, 1 to change, 0 to destroy. The plan adds a description and topics to iac-shared-workflows, changes its visibility from private to public, and ends with an /apply line. The IDs are blurred." src="../docs/images/plan-light.png">
</picture>

*Redrawn from the real comment. The plan is shortened and the IDs are blurred.*
