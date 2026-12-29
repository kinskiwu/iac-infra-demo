# Google Cloud

**Each project is one file. The pipeline holds no Google key, and every plan is assumed to run hostile code.**

```hcl
# gcp/projects/project_a.tf
resource "google_project" "project_a" {
  project_id      = "project-a"
  name            = "project-a"
  org_id          = "000000000000"
  billing_account = "000000-000000-000000"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "project_a" {
  for_each = toset([
    "run.googleapis.com",
    "sqladmin.googleapis.com",
  ])

  project = google_project.project_a.project_id
  service = each.key
}
```

*The project names and IDs in the code are made up.*

- **Adding an API is one line.** The plan says `1 to add`. Google also [turns on the APIs it depends on](https://docs.cloud.google.com/apis/docs/getting-started), and no plan shows those.
- **Removing one is misleading.** The plan says `1 to destroy`, but the API [stays on](https://github.com/hashicorp/terraform-provider-google/blob/main/website/docs/r/google_project_service.html.markdown). The provider only stops managing it, unless `disable_on_destroy` is `true`.
- **There is no module.** Two resources don't need another layer.

## Files

```
gcp/projects/           # which projects, and which APIs
├── project_a.tf        # project A: its settings and APIs
├── project_b.tf        # project B: its settings and APIs
├── backend.tf          # where state lives
└── versions.tf         # the provider and its version
gcp/trust/              # who may sign in, and what they may do
├── main.tf             # sign-in, roles and state buckets
├── outputs.tf          # the names the workflow signs in with
└── versions.tf         # the provider, and where state lives
```

- **The pipeline can't widen its own access.** It applies `projects/`. `trust/` holds its permissions, so I apply that by hand.
- **Each of the two folders is a root, with its own state.** A project gets its own root when it needs separate access, or when the root nears [100 resources](https://docs.cloud.google.com/docs/terraform/best-practices/root-modules).

## No key to steal

GitHub signs a token that describes the run, and Google swaps it for short-lived credentials.

The workflow that runs the apply is public, so anyone can call it. They still can't get in, because Google checks the token first:

| The token must say | Which stops |
|---|---|
| The run belongs to my repo | Another repo calling the same public workflow |
| The workflow is the shared `apply.yml` | Any other workflow |
| The run is on my repo's `main` branch | A workflow edited in a pull request |
| My comment started it | Anyone else's comment |
| It is the first attempt | Re-running an old apply |
| The job uses this root's own GitHub environment | Using another root's identity |

[Read the rules in code](https://github.com/kinskiwu/iac-shared-workflows/blob/main/modules/gcp-trust/main.tf).

These rules pin the workflow and who starts it, not the OpenTofu code. That still comes from the pull request, so the roles have to assume the worst.

## `roles/viewer` can read your API keys

A plan sounds harmless, but it runs code. A pull request can bring its own provider, and the plan runs it before I approve anything. So the question for each role is what hostile code could take.

`roles/viewer` is the obvious pick for a plan. It also [reads the value of every API key](https://docs.cloud.google.com/iam/docs/roles-permissions/apikeys) in the project. Plan and apply sign in as separate service accounts, and neither gets it:

```hcl
# gcp/trust/main.tf
project_roles = {
  "project-a" = {
    plan  = ["roles/browser", "roles/serviceusage.serviceUsageViewer"]
    apply = ["roles/browser", "roles/serviceusage.serviceUsageAdmin"]
  }
}
```

- **The plan identity** sees the project, who has access to it and which APIs are on. It can't change them.
- **The apply identity** can also manage APIs and their quotas. It can't delete the project or change who has access.
- **API keys aren't in the code either.** Managing one would put its value in state. The plan can read state.

## Adopting existing projects

You want a boring first plan: only imports, with nothing to add, change or destroy.

```hcl
# gcp/projects/imports.tf, deleted after the apply
import {
  to = google_project.project_a
  id = "project-a"
}

import {
  for_each = toset(["run.googleapis.com", "sqladmin.googleapis.com"])
  to       = google_project_service.project_a[each.key]
  id       = "project-a/${each.key}"
}
```

1. Give the two identities their roles in `trust/`.
2. Write the project's file and its imports to match what is live.
3. Plan. If it shows a change, the file is wrong and the project is right. Fix the file.
4. Apply and merge. Delete `imports.tf` in the next pull request. Git keeps it in case state is ever rebuilt.

The [GitHub page](../github/README.md) keeps its import block, because one block covers every repo. These name a single project.

## Hard to delete

`prevent_destroy` has a blind spot: it lives in the project's own file. Delete the file, and the guard goes with it. So there are three guards:

| If | Then |
|---|---|
| A change would replace the project | `prevent_destroy` fails the plan |
| The project's file is deleted | The plan shows a destroy, but the provider refuses it at apply. [`deletion_policy`](https://github.com/hashicorp/terraform-provider-google/blob/main/website/docs/r/google_project.html.markdown) is `PREVENT` by default, and state remembers it |
| A delete still reaches Google | The apply identity has no permission to do it |

## A real plan

My first plan for an existing project wasn't boring:

```diff
  # google_project.project_a will be updated in-place
-       org_id = "000000000000" -> null

Plan: 0 to add, 1 to change, 0 to destroy.
```

*Shortened from the real comment. The import count is left out.*

I had left `org_id` out of the file, so the code described a project with no organization. An import-only plan must say `0 to change`. I fixed the file, planned again, and only then applied.
