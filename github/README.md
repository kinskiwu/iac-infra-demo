# GitHub

**A list of repos, two presets and one module describe my GitHub repos.** The repo names in the code on this page are made up.

## From the list to GitHub

![In the github folder, the repos files hold one entry per repo, presets.tf holds standard and strict, and imports.tf covers repos that already existed. main.tf adds each repo's exceptions to its preset, then calls modules/github-repo once per repo. The module sets settings, rulesets, Dependabot, Actions and secret scanning. My /plan or /apply comment starts OpenTofu, which plans, then applies, to my GitHub repos. It keeps remote state that is locked and versioned.](../docs/images/architecture.svg)

One module call covers every repo:

```hcl
module "repo" {
  source   = "../modules/github-repo"
  for_each = local.repos

  name     = each.key
  settings = local.settings[each.key]
}
```

- **A typo fails the plan.** The module rejects a setting it doesn't know.
- **State is remote.** It sits in a versioned Cloud Storage bucket, and an apply locks it.
- **Tests run offline.** They use a mock provider, so they need no login.

## Presets and exceptions

`strict` is `standard` plus two settings. [One picture](../README.md#one-line-gives-a-repo-its-rules) shows the rules they turn on.

```hcl
strict = merge(local.standard, {
  required_checks = ["check"]
  tag_ruleset     = true
})
```

A repo that differs says so in its own `overrides`, so the exception sits beside the repo:

```hcl
"example-payments" = {
  preset     = "strict"
  visibility = "private"
  overrides  = { required_approvals = 1 }
}
```

**The code sets no bypass list.** The rules apply to admins too, me included.

## Bring in a repo that already exists

```hcl
import {
  for_each = local.existing_repos
  to       = module.repo[each.key].github_repository.this[0]
  id       = each.key
}
```

- **Importing changes nothing by itself.** The plan shows where the live settings differ from the entry.
- **A wrong name fails the plan.** GitHub has nothing to import.
- **The block stays in the code.** It does nothing once the repo is in state, and it helps rebuild state that is lost.

## Guard against deletion

These two settings sit on every repo:

```hcl
archive_on_destroy = true

lifecycle {
  prevent_destroy = true
}
```

- **`prevent_destroy`** fails a plan that drops a repo from the list.
- **`archive_on_destroy`** archives the repo if a destroy ever runs.

**The limit:** `prevent_destroy` can't stop a change that deletes the resource block itself. I still read every plan.

## How it runs

A comment on the pull request starts a plan or an apply, and a gate checks the comment before anything runs.

![I comment on a pull request in iac-infra. Its iac.yml calls plan.yml or apply.yml in iac-shared-workflows. Each has a gate. A plan runs only for me, uses a read-only key and changes nothing. An apply also needs my approval of the commit. It plans again, and changes the repos only if the changes match the ones I read.](../docs/images/github-flow.svg)

- **A pull request can't change its own gate.** A comment always runs the workflow file on `main`.
- **Each identity trusts one workflow.** Google Cloud's rules check [which workflow is asking](https://github.com/kinskiwu/iac-shared-workflows/blob/main/docs/design.md#google-cloud-access).
- **An apply compares fingerprints.** Both plans must contain the same changes, within [these limits](https://github.com/kinskiwu/iac-shared-workflows/blob/main/docs/threat-model.md#the-fingerprint).

[See a real plan and apply](../README.md#follow-one-real-change).

## What the code leaves out

| Setting | Why |
|---|---|
| Secrets and variables | Their values would sit in state |
| Files inside repos | The apply identity would need the power to push code |
| Merge settings on existing repos | Reading them takes write access, which a plan never gets. I set them by hand |
