# Google Cloud

**Each project is one file: its settings, its billing link and its APIs. There is no module in between.**

```hcl
# example_payments.tf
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
    "places.googleapis.com",
    "routes.googleapis.com",
  ])

  project = google_project.example_payments.project_id
  service = each.key
}
```

*The names and IDs on this page are made up.*

A new API is one line. A project moves to its own root only when it needs its own access, or the state gets too big.

## Two roots

```
gcp/
├── projects/   # planned and applied from the pull request
└── trust/      # who may sign in, and what they may do. Only I apply it
```

## Narrow roles, and no key

A run trades its OIDC token for short-lived Google credentials. This target has no key to store.

The trust root says what each identity may do in each project:

```hcl
project_roles = {
  "example-payments" = {
    plan  = ["roles/browser", "roles/serviceusage.serviceUsageViewer"]
    apply = ["roles/browser", "roles/serviceusage.serviceUsageAdmin"]
  }
}
```

- **Plan only reads.** It sees the project and which APIs are on.
- **Apply also manages APIs and their quotas.** It can't delete the project or change who has access.
- **`roles/viewer` is left out on purpose.** It can read the values of API keys.
- **API keys stay out of the code.** A plan would copy each value into state.

## Adopting an existing project

```hcl
import {
  to = google_project.example_payments
  id = "example-payments"
}
```

Each API gets an import too. I delete the blocks once everything is in state.

## A real plan

The first plan for an existing project should change nothing. This one did:

```diff
  # google_project.example_payments will be updated in-place
-       org_id = "000000000000" -> null

Plan: 5 to import, 0 to add, 1 to change, 0 to destroy.
```

The code had left out the organization, so the plan was to remove it. The code was wrong, not the project. I applied only when the plan said `0 to change`.

*Shortened from the real comment.*

## Hard to delete

- **The apply identity has no permission** to delete a project.
- **The provider refuses.** Its `deletion_policy` is `PREVENT` by default.
- **`prevent_destroy` fails the plan** if a change would replace the project.
