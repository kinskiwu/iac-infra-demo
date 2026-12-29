# iac-infra-demo

**AI agents write my infrastructure changes. Their identity can't apply them.**

My `iac-infra` repo manages my GitHub repos this way. It's private, so this is the tour: one real change, a map of the folders, and code you can test.

## Follow one real change

This is how [iac-shared-workflows](https://github.com/kinskiwu/iac-shared-workflows) became public.

**1. An agent opens a pull request.** The key line:

```diff
 "iac-shared-workflows" = {
-  visibility = "private"
+  visibility = "public"
 }
```

**2. I ask what it would do.** The reply shows every change, and a line that applies those changes and nothing else.

![I comment /plan github. The reply says 0 to add, 1 to change, 0 to destroy. The plan changes the visibility of iac-shared-workflows from private to public, and ends with an /apply line. The IDs are blurred.](docs/images/plan.png)

**3. With my approval in place, I paste the line back.** The repo goes public, and a second plan confirms that nothing is left to change.

![I comment the /apply line. The reply says Applied: 0 added, 1 changed, 0 destroyed. A fresh plan shows no changes. Merge this pull request now. The IDs are blurred.](docs/images/apply.png)

*The comments are redrawn from the real pull request. The plan is shortened and the IDs are blurred.*

## What if something changes after I look?

An apply plans again first, and stops if the changes differ from the ones I read. A newer commit stops it too. On another pull request, one landed after I asked for the plan:

![I comment an /apply line. The reply says Apply refused: a newer commit landed. Comment /plan again. The IDs are blurred.](docs/images/refused.png)

These other attempts are public, so you can click through:

| Attempt | Result |
|---|---|
| An agent comments `/plan` | [Ignored, with no reply](https://github.com/kinskiwu/iac-shared-workflows/pull/45#issuecomment-8110788215). The same check guards `/apply` |
| I apply before I approve | [Refused](https://github.com/kinskiwu/iac-shared-workflows/pull/15#issuecomment-8053758394) |
| An old command is re-run | [Refused](https://github.com/kinskiwu/iac-shared-workflows/pull/45#issuecomment-8110907138) |

## What's inside the private repo

![The folders in iac-infra. .github/workflows turns my comments into plans and applies. github lists the repos and their rules. modules/github-repo builds one repo. gcp/trust says who may sign in to Google Cloud, and I apply it by hand. scripts and tests bring existing repos under code and check it offline. docs holds the guides.](docs/images/folder-map.svg)

**Try the `github` part yourself:** [the GitHub demo](github/README.md) is a small version you can test with no login.

## Who can do what

| Identity | On GitHub | On Google Cloud |
|---|---|---|
| **Agent** | Pushes branches, opens pull requests, and merges the ones I approve. No admin rights | Nothing |
| **Plan** | Reads the settings and code of every repo. Changes nothing | Reads its own state and key |
| **Apply** | Creates repos and changes settings. GitHub's permission for that also allows deletion, so the code archives instead | Writes its own state, reads its own key |
| **Me** | Approve and start every apply | Set up the trust by hand |

Plan and apply sign in to Google Cloud with short-lived tokens, so GitHub stores no cloud key.

## What still gets through

- **A tool signed in as me counts as me.** Each agent needs its own identity for any of this to work.
- **I approve and apply.** One person holds both roles, so there is no separation of duties.
- **A plan runs the pull request's code before I approve it.** It can't change anything, but it could leak what the plan identity can read. So I read the diff first.
- **Two GitHub App keys are long-lived.** They sit in Google Secret Manager, and each run can read only its own.

The [threat model](https://github.com/kinskiwu/iac-shared-workflows/blob/main/docs/threat-model.md) covers the pipeline's risks in detail.

## Use it on your own repos

[iac-shared-workflows](https://github.com/kinskiwu/iac-shared-workflows) is the public pipeline behind every comment above. Its [setup guide](https://github.com/kinskiwu/iac-shared-workflows/blob/main/docs/setup.md) takes you to your first `/plan` reply.

[MIT](LICENSE)
