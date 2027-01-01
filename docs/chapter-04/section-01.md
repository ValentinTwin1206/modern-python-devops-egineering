# GitHub Repository Configuration

## Follow a Frontend Lockfile Change

Imagine a pull request that updates `services/frontend/uv.lock`. Before running tests, establish who should review the change, which environment owns the lock, and how the team decides whether to merge it.

The [contributor guide](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/CONTRIBUTING.md#workflow-github-flow) calls for a short-lived branch and a focused pull request. Before squash-merging to `main`, the PR needs one review, a green `ci-ok` and a Conventional Commit title such as `fix(frontend): update the image decoder`. The title becomes the commit message used in release decisions.

The [title check](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.github/workflows/pr-title.yml) has no base-branch filter. Editing the title alone reruns it:

```yaml
pull_request:
  types: [opened, edited, reopened, synchronize]
```

## Request Reviewers with CODEOWNERS

No CODEOWNERS file is tracked at this revision. To request review when this lock changes, a maintainer could add the following rule to `.github/CODEOWNERS`, replacing the placeholder with a team that has write access:

```text
/services/frontend/uv.lock @example-org/frontend-maintainers
```

GitHub uses the file on the PR's base branch. If several rules match, the last one wins. Requesting that team's review does not by itself make its approval mandatory.

## Protect `main` on GitHub

An administrator can inspect **Settings → Rules → Rulesets** or **Settings → Branches** for the rules targeting `main`. To enforce the contributor policy, require a pull request, one approving review and the stable [`ci-ok` check](section-02.md#workflow-results). With ownership rules in place, require code-owner approval if the matching team must sign off. Under **Settings → General → Pull Requests**, inspect the squash-merge option and the default squash commit title. Only the GitHub settings show which rules are actually enforced.

## Guide the PR Description with a Template

IrisLab does not track a pull request template at this revision. A proposed `.github/pull_request_template.md` could prefill three prompts:

- What changed, and why?
- Which components and lockfiles did you update?
- Which checks did you run, and what did they report?

For the frontend PR, the author could name `services/frontend/uv.lock` and report the frontend gate result. A template prompts the author for evidence; it does not run a check or enforce the policy in `CONTRIBUTING.md`.

## Locate the uv Environments and Poe Tasks

The root [pyproject.toml](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/pyproject.toml) defines a development environment, not a distributable package. Its `[tool.uv.sources]` entries install the API, frontend, and pAIguard from editable local paths. These are **not uv workspace members**: each uv-based component keeps a project manifest and lock for its own builds. IrisLab Tools uses Conda and CMake. The root lock supplies Poe, the task runner; the root manifest names its tasks and shares Ruff and mypy settings across components.

The three editable entries in `[tool.uv.sources]` point to directories in this checkout:

```toml
paiguard = { path = "libs/paiguard", editable = true }
irislab-api = { path = "services/api", editable = true }
iris-analysis-frontend = { path = "services/frontend", editable = true }
```

## Inspect the Checkout

From the root of a Git clone, use the [Dev Container setup](../chapter-01/section-04.md), selecting **IrisLab (local development)**. In `/workspace`, list tracked ownership files, PR templates and Python locks:

```bash
git ls-files '*CODEOWNERS*' ':(icase,glob)**/pull_request_template*' '*uv.lock'
```

Read `[tool.uv.sources]` and `[tool.poe.tasks.irislab-tools-version]` in the root manifest. Use the dev group from the root lock to run the task without starting the API:

```bash
uv run --locked --only-group dev poe irislab-tools-version
```

The five locks belong to the root, `clients/cli`, `libs/paiguard`, `services/api`, and `services/frontend`; neither an ownership file nor a PR template appears. The API combines its uv environment with native dependencies from Conda. The task prints `0.2.0`, the Tools recipe's `context.version`. Keep it for the full-stack build in [Integration Tests](section-03.md). Which part of the merge policy would you still need GitHub settings to verify?
