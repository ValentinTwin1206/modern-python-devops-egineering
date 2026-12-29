# Security

Security scans look for known vulnerabilities in dependencies and exposed secrets in repository files, complementing functional tests. IrisLab's `security.yml` scans the checkout on pull requests, pushes, a weekly schedule, or manual dispatch, providing a signal separate from its quality and integration tests.

## Target Workflow

The target workflow that implements the *Security* checks of `irislab` is [`security.yml`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.github/workflows/security.yml), which uses Trivy to check locked dependencies for known vulnerabilities and repository files for exposed secrets. It applies the same scan policy to proposed changes and to scheduled checks of the checkout. Its result is a separate signal from `ci-ok` and does not depend on a release.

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

The `trivy-fs` job checks out the repository and asks the local composite action to validate and export the tool pins:

```yaml
- name: Load shared tool versions
  uses: ./.github/actions/load-versions
  with:
    validate: true
```

- `uses` resolves the composite action from the checkout.
- `with.validate` requests a catalog check before the action exports the versions that subsequent steps need.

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

- `uses` pins the GitHub Action by commit; `with.version` separately selects the Trivy executable from the catalog.
- `scan-type`, `scan-ref` and `scanners` select a filesystem scan of the checkout for vulnerabilities and secrets.
- `severity` filters for critical findings; `ignore-unfixed` excludes vulnerabilities without fixes. `exit-code` makes a matching finding fail the step, and `format` puts the findings in a table in the job log.

### Workflow Results

A completed scan with no matching findings exits zero. A matching finding exits one; for vulnerabilities, the policy selects critical issues with a fix. A scanner or database error is not evidence of a vulnerable package. If the job stops at **Load shared tool versions**, there is no scan report: [Version Handling](section-06.md#workflow-results) traces the export failure at this revision.

### Run the Commands Locally

#### Interpret a Trivy Scan

On the **Docker host**, start at the root of a clean IrisLab checkout with Docker running and network access to download Trivy and its database. This invocation from the contributor guide scans the mounted directory, so untracked local files can make your result differ from CI:

```bash
docker run --rm -v "$PWD:/src" aquasec/trivy:0.76.2 fs \
  --scanners vuln,secret --severity CRITICAL --ignore-unfixed --exit-code 1 /src
```

Optionally compare the filesystem report with a scan of packages installed in a built image. `security.yml` does not build or scan images; the [integration](section-03.md) and [release](section-04.md) workflows scan them where they are built. This example requires a **local** API image tagged `irislab-api:dev`; substitute the actual reference from `docker compose images` if you built it with Compose. Trivy uses the host Docker socket to read it:

```bash
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock aquasec/trivy:0.76.2 image \
  --scanners vuln --severity CRITICAL --ignore-unfixed --exit-code 1 irislab-api:dev
```

Read the report and exit status together. Expect zero only if the scan completed and found no policy matches. A newer vulnerability database can change the result for the same checkout or image. Neither command exercises GitHub's event triggers.
