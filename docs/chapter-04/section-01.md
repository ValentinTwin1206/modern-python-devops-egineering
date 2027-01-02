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

An administrator can inspect **Settings → Rules → Rulesets** or **Settings → Branches** for the rules targeting `main`. To enforce the contributor policy, require a pull request, one approving review and the stable [`ci-ok` check](section-02.md#aggregate-ci-status). With ownership rules in place, require code-owner approval if the matching team must sign off. Under **Settings → General → Pull Requests**, inspect the squash-merge option and the default squash commit title. Only the GitHub settings show which rules are actually enforced.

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

## Version Handling

Shared tool versions let CI workflows use consistent pins without tying tool updates to application releases. IrisLab's `load-versions` action can validate `versions.env` before exporting values for later steps. Validation and export are separate checks.

### Workflow Caller

[`security.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/6f6b4369cbc117ffe97753f0ea8c9b4fcce7c744/.github/workflows/security.yml) shows how IrisLab selects a CI tool version independently of an application release. It calls `load-versions` to validate `versions.env` and export values for later steps. Tracing the Trivy pin through this job shows why a valid catalog alone is not enough to make the pin available to the scanner.

The `load-versions` composite action has no GitHub event trigger of its own. In the [Security example](section-05.md#workflow-triggers), a PR targeting `main` or a push to `main` starts the caller. A scheduled run on Monday at 05:00 UTC or a manual dispatch can start it as well. In each case the `trivy-fs` job calls the loader after checkout, so it reads the catalog from the revision being scanned.

```mermaid
flowchart LR
    PR["PR targeting main"] --> W["security.yml"]
    Push["Push to main"] --> W
    Weekly["Monday 05:00 UTC"] --> W
    Manual["Manual dispatch"] --> W
    W --> J["trivy-fs job"]
    J -->|"step after checkout"| Load["load-versions action"]
```

### Changed Paths

The caller's `on:` mapping below contains no path filter. The catalog need not change: even a weekly scan of an unchanged checkout reads its tool pins again. Other callers select [component jobs](section-02.md#changed-paths) or [integration runs](section-03.md#changed-paths) using their own path conditions.

```yaml
on:
  pull_request:
    branches: [main]
  push:
    branches: [main]
  schedule:
    # Weekly, to catch vulnerabilities published after the last change.
    - cron: '0 5 * * 1'
  workflow_dispatch:
```

### Load shared tool versions

| Source | Question it answers |
| --- | --- |
| [`versions.env`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/6f6b4369cbc117ffe97753f0ea8c9b4fcce7c744/versions.env) | Which shared tool and runtime versions should builds use? Comments list consumers and manual mirrors. |
| Local `.env` | Which credentials, endpoints, or build overrides does this development stack need? |
| Component `uv.lock` | Which dependency versions were resolved for this project? |
| Component tag / stack tag | Which release of one artifact / combination of component releases is identified? |

Follow `TRIVY_VERSION=0.76.2` from the catalog to the scan. The caller delegates validation and export to one local action:

```yaml
- name: Load shared tool versions
  uses: ./.github/actions/load-versions
  with:
    validate: true
```

- `validate` - Runs catalog validation before exporting the version pins.

The [loader](https://github.com/ValentinTwin1206/irislab-compose-project/blob/6f6b4369cbc117ffe97753f0ea8c9b4fcce7c744/.github/actions/load-versions/action.yml) runs from the checkout. Its optional Python validator checks assignments, supported and required keys, duplicates, and version formats. The separate export step still runs when validation is disabled. It checks assignment syntax and allowed keys, then writes values to `GITHUB_ENV` so later steps in the job can read them. Both steps recognize the same nine keys, including `POETHEPOET_VERSION` and `RATTLER_INDEX_VERSION`. A successful local validation does not test export; if the loader fails, the job stops before the scan or component tests.

After export, the [Trivy repository scan](section-05.md#trivy-repository-scan) adds its own `v` prefix to the exported value. The [local scan](section-05.md#scan-the-repository) uses the literal Docker tag `aquasec/trivy:0.76.2`. Unlike the workflow expression, the command in `CONTRIBUTING.md` needs a manual update when the catalog changes.

### Run the Commands Locally

From `/workspace` in the development container, check the tracked catalog with the same Python validator invoked by CI:

```bash
python3 .github/workflows/scripts/validate-versions.py versions.env
```

To see a failure without touching tracked pins, make a temporary copy in the same terminal:

```bash
catalog=$(mktemp) && cp versions.env "$catalog"
```

Add a second assignment to the copy:

```bash
printf '\nTRIVY_VERSION=0.76.2\n' >> "$catalog"
```

Run the validator on that path. Expect a duplicate-key diagnostic, then remove the copy with `rm -- "$catalog"`:

```bash
python3 .github/workflows/scripts/validate-versions.py "$catalog"
```

The tracked file should produce `Validated version catalog (9 required keys): versions.env` and exit zero. The duplicate produces a line-specific error and exit status one. The validator checks assignments, supported and required keys, duplicates, and version formats. It cannot tell whether a Docker tag in prose or a fallback in `compose.yml` still matches.

#### Future Task: Renovate

No Renovate configuration is tracked at this revision. Sketch a proposed update PR for Trivy: which value would the bot change, which literal example should change alongside it, and which consumers already interpolate the catalog? Review the filesystem and image scan results as well as catalog validation. Grouping these edits is a future automation task; the contributor guide's mention of grouped PRs does not establish that automation is installed.
