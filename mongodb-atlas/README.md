# MongoDB Atlas

**Each project is one entry in a map: its cluster, database users and address list. One module manages it all.**

```hcl
"example-app" = {
  name        = "example-app"
  cluster     = { name = "example-cluster", cloud = "AWS", region = "EU_WEST_1" }
  users       = { example-app = ["readWrite@example"] }
  access_list = { "203.0.113.0/24" = "The app's host" }
}
```

*The names and address in the code are made up.*

## Files

```
mongodb-atlas/                   # which projects, and what is in them
├── projects.tf                  # one entry per project
├── main.tf                      # one module call for every project
├── backend.tf                   # where state lives
├── versions.tf                  # the provider and its version
└── tests/                       # run against a mock provider
modules/mongodb-atlas-project/   # what one project is made of
├── variables.tf                 # rejects a role without a database
├── main.tf                      # project, cluster, users and address list
├── README.md                    # what an entry holds
└── versions.tf                  # the provider it needs
```

- **Each cluster is a [free one](https://www.mongodb.com/docs/atlas/tutorial/deploy-free-tier-cluster/).** An entry picks the cluster's name, cloud and region.
- **No password is in the code.** I set each one in Atlas.
- **Existing objects are adopted with import blocks,** which are deleted after the apply.

## Each role names its database

A role is written `role@database`. A role without a database, or on a single collection, fails the plan. This is the real check:

```hcl
validation {
  condition = alltrue([
    for role in flatten([for roles in values(var.users) : tolist(roles)]) :
    can(regex("^[^@]+@[^@.]+$", role))
  ])
  error_message = "Project ${var.name}: write each role as role@database."
}
```

## Two Atlas identities

Plan and apply use separate Atlas service accounts, and I give each its own project roles:

- **The plan account** is [read-only](https://www.mongodb.com/docs/atlas/reference/user-roles/#mongodb-authrole-Project-Read-Only) on its projects.
- **The apply account** can also manage [database users](https://www.mongodb.com/docs/atlas/reference/user-roles/#mongodb-authrole-Project-Database-Access-Admin) and [network access](https://www.mongodb.com/docs/atlas/reference/user-roles/#mongodb-authrole-Project-Network-Access-Manager).

Each account's key is a secret in Google Secret Manager, and each pipeline identity is granted only its own. The [Google Cloud page](../gcp/README.md) covers how a run signs in.

## Hard to delete

```hcl
lifecycle {
  prevent_destroy = true
}
```

The project, its cluster and its users carry this guard. Dropping an entry or a user fails the plan.

## A changed comment is ignored

```hcl
# A new comment would delete the range and add it again, which cuts off the app.
lifecycle {
  ignore_changes = [comment]
}
```

The provider [can't edit a comment in place](https://github.com/mongodb/terraform-provider-mongodbatlas/blob/v2.23.0/internal/service/projectipaccesslist/resource_schema.go#L83-L90), only replace the entry. So the code ignores a new comment on an existing range.

## Tested without touching Atlas

- **No key needed.** The tests run against `mock_provider`, and one plans every entry.
- **The module is checked.** A test entry must plan a free cluster, and only its own role and range.
- **Bad roles are refused.** One test leaves out the database, and another names a collection.
- **The guards are checked.** Dropping an entry or a user must fail the plan.

## A real plan

This one cut a database user from `atlasAdmin` down to `readWrite` on one database. A [role on `admin`](https://github.com/mongodb/terraform-provider-mongodbatlas/blob/v2.23.0/docs/resources/database_user.md) can reach other databases too.

```diff
  # module.project["example-app"].mongodbatlas_database_user.this["example-app"] will be updated in-place
-       roles {
-           database_name = "admin" -> null
-           role_name     = "atlasAdmin" -> null
        }
+       roles {
+           database_name = "example"
+           role_name     = "readWrite"
        }
```

*Shortened from the real comment. The names are made up.*
