# Security

Security scans look for known vulnerabilities (CVEs) in dependencies and exposed secrets in repository files, complementing functional tests. IrisLab's `security.yml` scans the checkout on pull requests, pushes, a weekly schedule, or manual dispatch, providing a signal separate from its quality and integration tests.

## Target Workflow

The target workflow that implements the *Security* checks of `irislab` is [`security.yml`](https://github.com/ValentinTwin1206/irislab/blob/17fcdac817b311df87f0f8751e5f04b42da92b12/.github/workflows/security.yml), which uses [Trivy](https://trivy.dev/) to check locked dependencies for known vulnerabilities and repository files for exposed secrets. It applies the same scan policy to proposed changes and to scheduled checks of the checkout. Its result is a separate signal from `ci-ok` and does not depend on a release.

## Workflow Design

### Workflow Triggers

The workflow starts for pull requests targeting `main` and pushes to `main`, regardless of which files changed.
Additionally, the weekly schedule (`on.schedule`) selects the default branch (`main`) every Monday at 05:00 UTC, even when no new commit has landed. A manual dispatch scans the selected ref without requiring any input.

```mermaid
flowchart LR
    PR["PR targeting main"] --> W["security.yml"]
    Push["Push to main"] --> W
    Weekly["Monday 05:00 UTC"] --> W
    Dispatch["Manual dispatch"] --> W
    W --> J["trivy-fs"]
```

### Workflow Steps

The `trivy-fs` job checks out the repository and executes the local composite action `load-versions` to validate (`with.validate: true`) the tool version pins in `versions.env` and export them to the *GitHub Environment*:

```yaml
- name: Load shared tool versions
  uses: ./.github/actions/load-versions
  with:
    validate: true
```

#### Trivy Repository Scan

If the export succeeds, the next step runs Trivy to scan the repository for known vulnerabilities and exposed secrets. It selects the scanner version defined in the shared catalog and configures the scan target, enabled scanners, severity threshold, and failure policy. The following configuration shows how these settings are passed to the Trivy GitHub Action:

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

From the IrisLab repository root on the host, run the following filesystem scan with Docker running and network access to download Trivy and its vulnerability database. Trivy scans the repository for exposed secrets and known vulnerabilities in dependency files such as `uv.lock`. The scan is limited to `CRITICAL` vulnerabilities with available fixes. If a matching finding is detected, Trivy returns a nonzero exit code, allowing the scan to act as a quality gate.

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

!!! warning "Exit Code and Result"
    Review the findings and exit status together. A completed scan exits with code `0` if no findings match the configured policy. An exit code of `1` indicates a policy violation, but can also result from scanner, network, or database errors. Always check Trivy's diagnostic output before interpreting a nonzero exit code as a security finding.

#### Example Vulnerability Finding

The following is an illustrative example of how Trivy reports a vulnerability (not an actual finding from the attached lock file):

```text
Library          Vulnerability    Severity   Status    Installed Version   Fixed Version
---------------- ---------------- ---------- --------- ------------------- -------------
example-package  CVE-20XX-0000    CRITICAL   affected  1.2.0               1.2.1
```

#### Scan the Irislab API Image

To scan a locally built IrisLab API image instead of the repository files, you can run a separate Trivy image scan. While `security.yml` focuses on repository files, the [`integration.yml`](section-03.md) and [`release.yml`](section-04.md) workflows also scan the Docker images they build. The following example assumes that the API image is tagged `irislab-api:dev`. If *Docker Compose* uses a different tag, retrieve the correct image reference with `docker compose images`. Trivy accesses the local image through the mounted Docker socket (`/var/run/docker.sock`) and checks it for critical vulnerabilities with available fixes.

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
