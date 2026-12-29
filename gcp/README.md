# Google Cloud

**Each project is one file, and the pipeline stores no Google key.** This page shows how that works, and why each guard is there.

*The project names and IDs are made up.*

## Two roots

```
gcp/
├── projects/   # what exists: one file per project
└── trust/      # who may sign in, and what they may do
```

They are separate because they carry different risks. The pipeline applies `projects/` from a pull request. If it could apply `trust/` too, one bad change could give it more access.

## One project, one file

```hcl
# projects/example_payments.tf
resource "google_project" "example_payments" {
  project_id      = "example-payments"
  name            = "example-payments"
  org_id          = "000000000000"
  billing_account = "000000-000000-000000"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_service" "example_payments" {
  for_each = toset([
    "run.googleapis.com",
    "sqladmin.googleapis.com",
  ])

  project = google_project.example_payments.project_id
  service = each.key
}
```

- **The first block records the project.** If someone changes its name or billing link by hand, the weekly plan shows it.
- **The second turns on its APIs.** `for_each` makes each API its own resource, so a new one is one line and `1 to add`.
- **There is no module.** You can read a whole project without opening a second file.

A project moves to its own root when it needs its own access, or when the state gets too big.

## Signing in without a key

A stored key works for anyone who copies it. So each run proves who it is instead:

1. GitHub gives the run a signed token that describes it.
2. Google checks the token against the rules in `trust/`.
3. If every rule passes, the run gets short-lived credentials for one identity.

These are the rules for an apply:

| The token must say | Which stops |
|---|---|
| The workflow is the shared `apply.yml` | Any other workflow |
| It runs from `main` | A workflow edited in a pull request |
| My comment started it | Anyone else's comment |
| It is the first attempt | Re-running an old apply |
| The environment belongs to this target | Using another target's identity |

Google checks these itself, and doesn't rely on the workflow to do it. [Read the rules in code](https://github.com/kinskiwu/iac-shared-workflows/blob/main/modules/gcp-trust/main.tf).

## Choosing the roles

```hcl
project_roles = {
  "example-payments" = {
    plan  = ["roles/browser", "roles/serviceusage.serviceUsageViewer"]
    apply = ["roles/browser", "roles/serviceusage.serviceUsageAdmin"]
  }
}
```

A plan runs code I haven't approved yet. So the test for each role is what bad code could do with it.

- **Plan** can see the project and which APIs are on. It can't change them.
- **Apply** can also manage APIs and their quotas. It can't delete the project or change who has access.
- **`roles/viewer` looks like the safe choice, but isn't.** It can also read the values of API keys.
- **API keys stay out of the code.** Managing one would put its value in state.

## Adopting an existing project

An `import` block tells OpenTofu that something already exists. It then records the project instead of creating it.

```hcl
import {
  to = google_project.example_payments
  id = "example-payments"
}
```

1. Write the file to match the live project, with an import for the project and each API.
2. Plan. The result should be imports only, with nothing to add, change or destroy.
3. If the plan wants a change, fix the code and plan again.
4. Apply, then delete the import blocks. Their work is done.

**Step 3 happened to me.** This was the first plan for a real project:

```diff
  # google_project.example_payments will be updated in-place
-       org_id = "000000000000" -> null

Plan: 0 to add, 1 to change, 0 to destroy.
```

*Shortened from the real comment.*

The `-` line means the plan would remove the project from its organization. I had left `org_id` out of the file. Adding it brought the plan to `0 to change`, and only then did I apply.

## Hard to delete

Each guard covers a different mistake:

| If | Then |
|---|---|
| A change would replace the project | `prevent_destroy` fails the plan |
| The project's file is deleted | The provider refuses, because `deletion_policy` is `PREVENT` by default |
| A delete still reaches Google | The apply identity has no permission to do it |

`prevent_destroy` sits in the file, so it disappears with the file. The other two don't.
