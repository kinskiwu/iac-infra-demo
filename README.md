# iac-infra-demo

**I manage my GitHub repos as code. A change starts as one line in a pull request, and I plan and apply it from there.**

The code lives in `iac-infra`, my private [OpenTofu](https://opentofu.org/) repo. This is the tour.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/one-change-dark.gif">
  <img alt="One change in five steps. 1, change a line: the visibility of iac-shared-workflows goes from private to public. 2, plan: 0 to add, 1 to change, 0 to destroy. 3, approve: my approval counts for this commit only. 4, apply: 0 added, 1 changed, 0 destroyed. 5, live on GitHub: iac-shared-workflows is public, and a fresh plan shows no changes." src="docs/images/one-change-light.gif">
</picture>

*The real change that made [iac-shared-workflows](https://github.com/kinskiwu/iac-shared-workflows) public, animated and shortened.*

- **Reusable design.** [One line](#one-line-gives-a-repo-its-rules) gives a repo its rules.
- **Reviewed changes.** [An apply](#follow-one-real-change) must match the plan I asked for.
- **Drift checks.** [A weekly plan](#how-the-code-stays-true) compares the code with GitHub.
- **Least privilege.** [Plan and apply](#who-can-do-what) have separate identities and short-lived cloud sign-ins.

## One line gives a repo its rules

![The line "example-api" = { preset = "strict", visibility = "private" } points to the strict preset. It holds everything in standard: main changes by pull request only, no force pushes to main and no deleting it, pull requests merge by rebase only, Dependabot alerts are on, and workflow tokens default to read-only. For a repo with a check job, it adds that the check job must pass, branches must be up to date with main, and version tags can't be moved or deleted.](docs/images/one-line-rules.svg)

*The repo name is made up.*

A repo that needs something different says so in its own entry. [The GitHub page](github/README.md) shows the code behind the presets.

## Follow one real change

**1. A pull request edits the repo's entry.** The key line:

```diff
 "iac-shared-workflows" = {
-  visibility = "private"
+  visibility = "public"
 }
```

**2. I ask what it would do.** The reply shows every change, and a line that applies those changes and nothing else.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/plan-dark.png">
  <img alt="I comment /plan github. The reply says 0 to add, 1 to change, 0 to destroy. The plan adds a description and topics to iac-shared-workflows, changes its visibility from private to public, and ends with an /apply line. The IDs are blurred." src="docs/images/plan-light.png">
</picture>

**3. With my approval in place, I paste the line back.** The repo goes public, and a second plan confirms that nothing is left to change.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/apply-dark.png">
  <img alt="I comment the /apply line. The reply says Applied: 0 added, 1 changed, 0 destroyed. A fresh plan shows no changes. Merge this pull request now. The IDs are blurred." src="docs/images/apply-light.png">
</picture>

**4. The pull request merges.** Now `main` matches what's live.

*The comments are redrawn from the real pull request. The plan is shortened and the IDs are blurred.*

## What if something changes after I look?

An apply plans again first, and stops if the changes differ from the ones I read. A newer commit stops it too. On another pull request, one landed after I asked for the plan:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/refused-dark.png">
  <img alt="I comment an /apply line. The reply says Apply refused: a newer commit landed. Comment /plan again. The IDs are blurred." src="docs/images/refused-light.png">
</picture>

*Redrawn from the real comments, with the IDs blurred.*

These other attempts are public, so you can click through:

| Attempt | Result |
|---|---|
| A bot comments `/plan` | [Ignored, with no reply](https://github.com/kinskiwu/iac-shared-workflows/pull/45#issuecomment-8110788215). The same check guards `/apply` |
| I apply before I approve | [Refused](https://github.com/kinskiwu/iac-shared-workflows/pull/15#issuecomment-8053758394) |
| An old command is re-run | [Refused](https://github.com/kinskiwu/iac-shared-workflows/pull/45#issuecomment-8110907138) |

## How the code stays true

A setting changed by hand no longer matches the code. That gap is called drift, and a weekly plan looks for it.

![The code says has_wiki = false and GitHub has the wiki off, so they are in sync. Then someone turns the wiki on by hand. The weekly plan compares the two, shows 0 to add, 1 to change, 0 to destroy, and the run fails with "Drift: github has changes". I undo the change, or keep it and update the code to match.](docs/images/drift.svg)

*This one is an illustration. Tests cover the failing run, and the pipeline's [verification page](https://github.com/kinskiwu/iac-shared-workflows/blob/main/docs/verification.md) lists what has run live.*

- **Existing repos are imported.** OpenTofu takes over a repo I already have, instead of building a new one.
- **Repos are hard to delete by accident.** A plan that drops a repo fails, and a destroy archives it instead.

## What's inside the private repo

![The folders in iac-infra. .github/workflows turns my comments into plans and applies. github lists the repos and their rules. modules/github-repo builds one repo. gcp/trust says who may sign in to Google Cloud, and I apply it by hand. scripts and tests bring existing repos under code and check it offline. docs holds the guides.](docs/images/folder-map.svg)

## Who can do what

| Identity | On GitHub | On Google Cloud |
|---|---|---|
| **Me** | Approve and start every apply | Set up the trust by hand |
| **Plan** | Reads the settings and code of every repo. Changes nothing | Reads its own state and key |
| **Apply** | Creates repos and changes settings. GitHub's permission for that also allows deletion, so the code archives instead | Writes its own state, reads its own key |
| **Coding agent** | Pushes branches, opens pull requests, and merges the ones I approve. No admin rights | Nothing |

Google Cloud holds the state and the keys. Plan and apply sign in with short-lived tokens, so GitHub stores no cloud key.

## What still gets through

- **I approve and apply.** One person holds both roles, so there is no separation of duties.
- **A plan runs the pull request's code before I approve it.** It can't change anything, but it could leak what the plan identity can read. So I read the diff first.
- **The weekly plan has blind spots.** Its read-only identity can't see [merge settings](github/README.md#what-the-code-leaves-out) or who may bypass a rule.
- **Two GitHub App keys are long-lived.** They sit in Google Secret Manager, and each run can read only its own.
- **A tool signed in as me counts as me.** Anything I automate needs its own identity.

The [threat model](https://github.com/kinskiwu/iac-shared-workflows/blob/main/docs/threat-model.md) covers the pipeline's risks in detail.

## See the pipeline

[iac-shared-workflows](https://github.com/kinskiwu/iac-shared-workflows) is the public pipeline behind every comment above. Its [design page](https://github.com/kinskiwu/iac-shared-workflows/blob/main/docs/design.md) explains each decision, and what I turned down.

[MIT](LICENSE)
