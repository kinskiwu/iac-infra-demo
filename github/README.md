# GitHub

**One line gives a repo its rules.**

```hcl
"example-api" = { preset = "strict", visibility = "private" }
```

That line blocks direct pushes to `main`, requires a passing check, and locks version tags.

This is a small version of the code that manages my GitHub repos, with made-up names. The tests never touch GitHub settings, so you can break it safely.

## Try it

**You need:** [mise](https://mise.jdx.dev). You don't need a GitHub login, because the tests use a mock provider. The first run downloads OpenTofu and the GitHub provider.

1. **Get the code.**

   ```bash
   git clone https://github.com/kinskiwu/iac-infra-demo.git && cd iac-infra-demo
   ```

2. **Run the tests.**

   ```bash
   mise trust && mise install && mise run test
   ```

   **Expected result:** `Success! 3 passed, 0 failed.`

3. **Weaken a rule.** In [presets.tf](presets.tf), change `protect_tags` to `false` in the `strict` preset.

4. **Run the tests again.**

   ```bash
   mise run test
   ```

   **Expected result:** a failure that says `Only strict repos have locked version tags.`

5. **Undo your change.**

   ```bash
   git checkout github/presets.tf
   ```

## What you get

- **Two presets.** `standard` makes every change to `main` a pull request. `strict` adds a required check and locked version tags.
- **Visible exceptions.** A repo that differs says so in its own `overrides`, like `example-payments` in [repos.tf](repos.tf).
- **No bypass list.** The rules apply to admins too, me included.
- **Hard to delete by accident.** A plan that drops a repo fails, and a destroy archives it instead.

[main.tf](main.tf) turns the list and the presets into repos and rulesets.

## How the real one runs

My private repo adds the pipeline. A comment starts it, and a gate checks the comment before anything runs.

![I comment on a pull request in iac-infra. Its iac.yml calls plan.yml or apply.yml in iac-shared-workflows. A gate job checks the comment, then a run job reads or changes the GitHub repos.](../docs/images/github-flow.svg)

[See a real plan and apply](../README.md#follow-one-real-change).
