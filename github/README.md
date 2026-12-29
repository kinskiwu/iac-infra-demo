# GitHub

**One line gives a repo its rules.**

```hcl
"example-api" = { preset = "strict", visibility = "private" }
```

That line blocks direct pushes to `main`, requires a passing check, and locks version tags. The repo names on this page are made up.

## What you get

- **Two presets.** `standard` makes every change to `main` a pull request. `strict` adds a required check and locked version tags.
- **Visible exceptions.** A repo that differs says so in its own `overrides`:

  ```hcl
  "example-payments" = { preset = "strict", visibility = "private", overrides = { required_approvals = 1 } }
  ```

- **No bypass list.** The rules apply to admins too, me included.
- **Hard to delete by accident.** A plan that drops a repo fails, and a destroy archives it instead.

## How it runs

A comment on the pull request starts a plan or an apply, and a gate checks the comment before anything runs. A scheduled plan also runs every week and shows any drift.

![I comment on a pull request in iac-infra. Its iac.yml calls plan.yml or apply.yml in iac-shared-workflows. A gate job checks the comment, then a run job reads or changes the GitHub repos.](../docs/images/github-flow.svg)

[See a real plan and apply](../README.md#follow-one-real-change).
