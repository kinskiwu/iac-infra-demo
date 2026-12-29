locals {
  github_actions_app_id = 15368

  settings = {
    for name, repo in local.repos : name => merge(local.presets[repo.preset], try(repo.overrides, {}))
  }
}

resource "github_repository" "this" {
  for_each = local.repos

  name                   = each.key
  visibility             = each.value.visibility
  allow_merge_commit     = false
  allow_squash_merge     = false
  allow_rebase_merge     = true
  delete_branch_on_merge = true

  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "github_repository_ruleset" "main" {
  for_each = local.settings

  name        = "protect main"
  repository  = github_repository.this[each.key].name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  rules {
    deletion         = true
    non_fast_forward = true

    pull_request {
      allowed_merge_methods           = ["rebase"]
      required_approving_review_count = each.value.required_approvals
    }

    dynamic "required_status_checks" {
      for_each = length(each.value.required_checks) > 0 ? [true] : []

      content {
        dynamic "required_check" {
          for_each = each.value.required_checks

          content {
            context        = required_check.value
            integration_id = local.github_actions_app_id
          }
        }
      }
    }
  }
}

resource "github_repository_ruleset" "tags" {
  for_each = { for name, settings in local.settings : name => settings if settings.protect_tags }

  name        = "protect version tags"
  repository  = github_repository.this[each.key].name
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/tags/v*"]
      exclude = []
    }
  }

  rules {
    deletion         = true
    update           = true
    non_fast_forward = true
  }
}
