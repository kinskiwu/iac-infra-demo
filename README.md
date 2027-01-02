# iac-infra-demo

**I run my infrastructure from one OpenTofu repo. Plan and apply run from the pull request, each with its own identity.**

That repo, `iac-infra`, is private. Here is how it works.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/system-dark.gif">
  <img alt="Two paths that end at one target. /plan with a target passes a gate: my comment, first attempt, no fork. A short-lived OIDC token gives it the plan identity, with read-only access. The plan takes no state lock and returns a fingerprint. /apply with a target, commit and fingerprint passes a gate that also needs an approved head commit and a branch that is not behind. A short-lived OIDC token gives it the apply identity, with write access. It plans again and compares fingerprints. If the plan changed, it stops and applies nothing. Otherwise it applies, and the run fails unless it ends on an empty plan. A target is a root folder with its own state and its own two identities." src="docs/images/system-light.gif">
</picture>

A weekly `plan` checks every target on `main` for drift.

## Platforms

| Platform | What the code manages |
|---|---|
| [GitHub](github/README.md) | Repos, rulesets, Actions and Dependabot |
| [Google Cloud](gcp/README.md) | Projects and their APIs, plus the trust root: sign-in, access and state |
| [MongoDB Atlas](mongodb-atlas/README.md) | Projects, clusters, database users and address lists |

## Layout

```
iac-infra/
├── .github/workflows/   # calls the shared pipeline
├── github/              # each platform has its own folder
├── gcp/                 # cloud projects, sign-in and state
├── mongodb-atlas/       # database projects, users and addresses
├── modules/             # reusable building blocks
├── scripts/             # adopt what exists, check older state
├── tests/               # run without credentials
└── docs/                # design, setup and recovery
```

## Why it works this way

| I chose | Over | Because |
|---|---|---|
| Planning again at apply | Storing the plan file | A saved plan can hold cleartext secrets, and a stored record can be forged |
| Applying before merge | Applying on merge | A failed apply is fixed on the same branch |
| Two identities | One for both commands | A plan runs before approval, so it only gets to read |
| Applying the trust root myself | One pipeline for everything | The pipeline can't widen its own access |
| Reusable workflows | Atlantis | There is no server to run or give credentials to |
| Plain OpenTofu | Terragrunt | The platforms share no inputs |

## See it say no

- [A bot comments `/plan`](https://github.com/kinskiwu/iac-shared-workflows/pull/45#issuecomment-8110788215), and nothing happens.
- [I apply before approving](https://github.com/kinskiwu/iac-shared-workflows/pull/15#issuecomment-8053758394), and it refuses me too.
- [An old command is run again](https://github.com/kinskiwu/iac-shared-workflows/pull/45#issuecomment-8110907138), and it's refused.

The pipeline is public: [iac-shared-workflows](https://github.com/kinskiwu/iac-shared-workflows).

[MIT](LICENSE)
