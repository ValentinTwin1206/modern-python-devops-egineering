# Version Handling

Shared tool versions let CI workflows use consistent pins without tying tool updates to application releases. IrisLab's `load-versions` action validates `versions.env` and exports values for later steps, but a catalog that passes validation can still fail during export before tests begin.

## Target Workflow

[`security.yml`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.github/workflows/security.yml) shows how IrisLab selects a CI tool version independently of an application release. It calls `load-versions` to validate `versions.env` and export values for later steps. Tracing the Trivy pin through this job explains why a valid catalog is necessary but not sufficient for the scanner to run.

## Workflow Design

### Workflow Triggers

#### Workflow Events

The `load-versions` composite action has no GitHub event trigger of its own. In the [Security example](section-05.md#workflow-events), a PR targeting `main` or a push to `main` starts the caller. A scheduled run on Monday at 05:00 UTC or a manual dispatch can start it as well. In each case the `trivy-fs` job calls the loader after checkout, so it reads the catalog from the revision being scanned.

```mermaid
flowchart LR
    PR["PR targeting main"] --> W["security.yml"]
    Push["Push to main"] --> W
    Weekly["Monday 05:00 UTC"] --> W
    Manual["Manual dispatch"] --> W
    W --> J["trivy-fs job"]
    J -->|"step after checkout"| Load["load-versions action"]
```

#### Changed Paths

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

### Workflow Steps

| Source | Question it answers |
| --- | --- |
| [`versions.env`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/versions.env) | Which shared tool and runtime versions should builds use? Comments list consumers and manual mirrors. |
| Local `.env` | Which credentials, endpoints, or build overrides does this development stack need? |
| Component `uv.lock` | Which dependency versions were resolved for this project? |
| Component tag / stack tag | Which release of one artifact / combination of component releases is identified? |

#### Load shared tool versions

Follow `TRIVY_VERSION=0.76.2` from the catalog to the scan. The caller delegates validation and export to one local action:

```yaml
- name: Load shared tool versions
  uses: ./.github/actions/load-versions
  with:
    validate: true
```

- `uses` loads the implementation from the checkout. It writes allowed values to `GITHUB_ENV` so later steps in this job can read them.
- `with.validate` enables the Python validator before export. If export finishes, the [Trivy repository scan](section-05.md#trivy-repository-scan) adds its own `v` prefix to the exported value.

The [local scan](section-05.md#interpret-a-trivy-scan) uses the literal Docker tag `aquasec/trivy:0.76.2`. Unlike the workflow expression, the command in `CONTRIBUTING.md` needs a manual update when the catalog changes.

### Workflow Results

The [loader](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.github/actions/load-versions/action.yml) has two distinct checks. At this revision, the Python validator requires nine keys, but the export step allows only seven. The tracked catalog therefore passes validation and then fails export at `POETHEPOET_VERSION`; `RATTLER_INDEX_VERSION` is also absent from the allowlist. Disabling optional validation does not skip export. A job that stops here has not reached its scan or component tests.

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

The tracked file should produce `Validated version catalog: versions.env` and exit zero. The duplicate produces a line-specific error and exit status one. The validator checks assignments, supported and required keys, duplicates, and version formats. It cannot tell whether a Docker tag in prose or a fallback in `compose.yml` still matches.

#### Future Task: Renovate

No Renovate configuration is tracked at this revision. Sketch a proposed update PR for Trivy: which value would the bot change, which literal example should change alongside it, and which consumers already interpolate the catalog? Review the filesystem and image scan results as well as catalog validation. Grouping these edits is a future automation task; the contributor guide's mention of grouped PRs does not establish that automation is installed.
