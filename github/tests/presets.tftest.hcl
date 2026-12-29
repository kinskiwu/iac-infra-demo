mock_provider "github" {}

run "strict_adds_a_check_and_locked_tags" {
  command = plan

  assert {
    condition     = one(one(github_repository_ruleset.main["example-api"].rules[0].required_status_checks).required_check).context == "check"
    error_message = "A strict repo must require the check."
  }

  assert {
    condition     = toset(keys(github_repository_ruleset.tags)) == toset(["example-api", "example-payments"])
    error_message = "Only strict repos have locked version tags."
  }
}

run "an_override_changes_one_repo" {
  command = plan

  assert {
    condition = {
      for name, ruleset in github_repository_ruleset.main :
      name => ruleset.rules[0].pull_request[0].required_approving_review_count
    } == { "example-api" = 0, "example-docs" = 0, "example-payments" = 1 }
    error_message = "Only the repo with the override needs an approval."
  }
}

run "no_repo_escapes_the_rules" {
  command = plan

  assert {
    condition     = keys(github_repository_ruleset.main) == keys(github_repository.this)
    error_message = "Every repo must have the main ruleset."
  }

  assert {
    condition     = alltrue([for ruleset in github_repository_ruleset.main : length(ruleset.bypass_actors) == 0])
    error_message = "Nobody may bypass the main ruleset."
  }

  assert {
    condition     = alltrue([for repo in github_repository.this : repo.archive_on_destroy])
    error_message = "A destroy must archive the repo, not delete it."
  }
}
