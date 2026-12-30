# Security

Security scans look for known vulnerabilities (CVEs) in dependencies and exposed secrets in repository files, complementing functional tests. IrisLab's `security.yml` scans the checkout on pull requests, pushes, a weekly schedule, or manual dispatch, providing a signal separate from its quality and integration tests.

## Target Workflow

The target workflow that implements the *Security* checks of `irislab` is [`security.yml`](https://github.com/ValentinTwin1206/irislab/blob/17fcdac817b311df87f0f8751e5f04b42da92b12/.github/workflows/security.yml), which uses [Trivy](https://trivy.dev/) to check locked dependencies for known vulnerabilities and repository files for exposed secrets. It applies the same scan policy to proposed changes and to scheduled checks of the checkout. Its result is a separate signal from `ci-ok` and does not depend on a release.

## Workflow Design

### Workflow Triggers

#### Workflow Events

A pull request targeting `main` starts a scan of the PR checkout. A push to `main` scans the updated branch. The weekly schedule selects the default branch every Monday at 05:00 UTC, even when no new commit has landed. A manual dispatch scans the selected ref without requiring any input.

```mermaid
flowchart LR
    PR["PR targeting main"] --> W["security.yml"]
    Push["Push to main"] --> W
    Weekly["Monday 05:00 UTC"] --> W
    Dispatch["Manual dispatch"] --> W
    W --> J["trivy-fs"]
```

#### Changed Paths

Neither branch event has a changed-path condition. Every qualifying event selects the same `trivy-fs` job, even for a documentation-only change. The scanner's `scan-ref` sets the directory to inspect after checkout; it does not decide whether the workflow starts.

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

The `trivy-fs` job checks out the repository and executes the local composite action `load-versions` to validate (`with.validate: true`) and export the tool version pins to the *GitHub Environment*:

```yaml
- name: Load shared tool versions
  uses: ./.github/actions/load-versions
  with:
    validate: true
```

#### Trivy repository scan

If export succeeds, the next step selects the catalog's scanner version. Its inputs specify the scan target, scanners and failure policy:

```yaml
- name: Trivy repository scan
  uses: aquasecurity/trivy-action@ed142fd0673e97e23eac54620cfb913e5ce36c25 # v0.36.0
  with:
    version: v${{ env.TRIVY_VERSION }}
    scan-type: fs
    scan-ref: .
    scanners: vuln,secret
    severity: CRITICAL
    ignore-unfixed: 'true'
    exit-code: '1'
    format: table
```

- `with.scan-type` - Selects filesystem scanning rather than container-image scanning. It does not limit the scan to particular file extensions; `with.scan-ref` sets the directory Trivy examines.
- `with.scan-ref` - Points the filesystem scan at `.`: the checked-out repository root.
- `with.scanners` - Runs vulnerability and secret scanning. The vulnerability scanner reads supported dependency lock files it finds under the target, including `uv.lock` and `package-lock.json` if present; the secret scanner checks target files for exposed secrets. Trivy excludes development dependencies by default.
- `with.severity` - Limits vulnerability findings to the `CRITICAL` severity level.
- `with.ignore-unfixed` - Excludes vulnerabilities that do not have a fix available.
- `with.exit-code` - Uses status `1` when the scan finds issues matching its policy, causing the workflow step to fail.
- `with.format` - Prints the findings as a table in the GitHub Actions job log.

### Run the Commands Locally

#### Scan the Repository

From the IrisLab repository root on the **Docker host**, run this filesystem scan with Docker running and network access to download Trivy and its vulnerability database. The image tag matches `TRIVY_VERSION` in the checked-in version catalog. The scan checks repository files for secrets and lock files for critical vulnerabilities with fixes, following the workflow's failure policy:

```bash
docker run --rm \
  -v "$PWD:/src" \
  aquasec/trivy:{TRIVY_VERSION} fs \
  --scanners vuln,secret \
  --severity CRITICAL \
  --ignore-unfixed \
  --exit-code 1 \
  /src
```

> Replace `${TRIVY_VERSION}` with the version provided in `versions.env` file

Review the findings and exit status together. A completed scan exits zero when it finds no issues matching the configured policy. With `--exit-code 1`, Trivy returns status `1` when a completed scan finds a policy match; inspect the table to see whether it is a vulnerability or a secret. A scanner, network, or database error can also stop the command, so check Trivy's diagnostics before interpreting a nonzero status as a finding. Local files that are not in the GitHub checkout, including untracked files, can make the report differ from CI.

#### Scan the Irislab API Image

This separate example scans packages in a locally built API image. `security.yml` scans the repository, not images; the [integration](section-03.md) and [release](section-04.md) workflows scan images they build. The example requires a local image tagged `irislab-api:dev`; if Compose gave it another tag, use the reference shown by `docker compose images`. Trivy reads the image through the host Docker socket:

```bash
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  aquasec/trivy:{TRIVY_VERSION} image \
  --scanners vuln \
  --severity CRITICAL \
  --ignore-unfixed \
  --exit-code 1 \
  irislab-api:dev
```

> Replace `${TRIVY_VERSION}` with the version provided in `versions.env` file

!!! warning "CVE Database Updates"
    A newer vulnerability database can change results for the same repository or image.
