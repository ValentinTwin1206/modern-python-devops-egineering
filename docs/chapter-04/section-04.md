# Release and Publish

Release workflows turn validated changes into versioned and published components. Common release steps include identifying affected components, choosing version increments, building and verifying artifacts, and publishing dependencies before their consumers. IrisLab's `release.yml` versions components independently, publishes dependent libraries before API updates, and can record a tested set of component tags as a stack release.

## Target Workflow

The target workflow that implements the *Release* process of `irislab` is [`release.yml`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.github/workflows/release.yml), which decides which components need a release after a push to `main`. It orders library publication before API updates that depend on those libraries. A separate manual job records a tested combination of component tags as a stack release without republishing the components.

## Workflow Design

### Workflow Triggers

#### Workflow Events

A push to `main` starts the release workflow. The component versioning job skips pushes whose head commit message starts with `chore(release)`, so the workflow's own version commits do not start another release. A manual dispatch instead requires a stack version, such as `0.5.0`. Only a dispatch on `refs/heads/main` runs the stack-release job; it records existing component releases rather than publishing them again.

```mermaid
flowchart LR
    Push["Push to main"] --> W["release.yml"]
    Manual["Manual dispatch with version"] --> W
    W -->|"push; head is not a release commit"| Components["version-dump"]
    W -->|"dispatch on main"| Stack["release-stack"]
```

#### Changed Paths

The `on:` declaration restricts branch pushes but does not filter changed paths. Once versioning starts, the release tool examines the files touched since each component's last tag; `(api)` in a commit title is not a path selector. For affected components, `fix` or `perf` normally earns a patch, `feat` a minor, and a documentation-only commit no release.

```yaml
on:
  push:
    branches: [main]
  workflow_dispatch:
    inputs:
      version:
        description: Stack version (for example 0.5.0, without the v)
        type: string
        required: true
```

### Workflow Steps

#### Update dependencies and tag API

The `version-api` job distinguishes a library that did not need publishing from one whose upload failed:

```yaml
needs: [version-dump, publish-paiguard, publish-irislab]
if: >-
  !cancelled() && needs.version-dump.result == 'success' &&
  (needs.version-dump.outputs.paiguard_released != 'true' || needs.publish-paiguard.result == 'success') &&
  (needs.version-dump.outputs.irislab_tools_released != 'true' || needs.publish-irislab.result == 'success')
```

- `needs` orders API versioning after the initial decisions and both library publication jobs.
- `if` requires a successful version decision and a successful upload for **each library that needed releasing**. An unchanged library may skip publication without blocking the API. The frontend does not have this dependency.

#### publish-api

Once API versioning has produced a new tag, a separate job calls the image workflow:

```yaml
publish-api:
  needs: version-api
  if: needs.version-api.outputs.released == 'true'
  uses: ./.github/workflows/_release_images.yml
  with:
    context: services/api
    image: irislab-api
    version: ${{ needs.version-api.outputs.version }}
    ref: ${{ needs.version-api.outputs.tag }}
    irislab_tools_version: ${{ needs.version-api.outputs.tools_version }}
```

- `needs` and `if` select publication only when `version-api` reports a release.
- `uses` delegates the build, scan and publication to the reusable image workflow. `with` identifies the tagged source, image version, build context and required library version.

Other components publish different artifacts from the same release decisions:

| Component | Release dependency and destination |
| --- | --- |
| pAIguard | The `paiguard-v…` tag identifies the package for PyPI trusted publishing. |
| IrisLab Tools | The reusable Conda workflow tests native Linux packages for x86-64 and ARM64 before publishing to prefix.dev. |
| API | Waits for required library releases, checks availability, updates the pAIguard pin and locks, and checks whether a library change calls for an API patch. A larger API bump takes precedence. The image workflow scans the builds before publishing to Docker Hub. |
| Frontend | Can release its scanned image independently of the library uploads. |
| CLI | A new CLI release selects the Launchpad job to sign and upload Debian source packages. The contributor guide's description of a disabled job does not match the condition at this revision. |

### Workflow Results

A component run can produce no release, a single component tag, or several related tags and artifacts. A required library upload that fails blocks API versioning. A successful stack run instead creates a `stack-v…` GitHub release naming the component tags reachable from that revision and attaches the CLI skill ZIP built from the latest reachable CLI release. Updating protected refs, using environment credentials, signing packages, and uploading artifacts are hosted operations.

### Run the Commands Locally

Use the IrisLab root in a Dev Container with uv, a **full Git clone with tags**, and a configured release branch containing the reviewed tasks. An exported source tree lacks history; `refine-ci-pipelines` itself need not be release-enabled. In either case, use the worked example below instead. The `--print` flag requests a preview; keep it on both commands.

Preview the API decision using its component configuration:

```bash
uv run poe irislab-api-version-dump --print
```

Compare it with the decision based on IrisLab Tools' release configuration:

```bash
uv run poe irislab-tools-version-dump --print
```

Compare each printed version with that component's last tag. For example, suppose the last API tag is `api-v0.4.2`, the only relevant change is `fix(api): handle an empty upload`, and no library update is pending. The API preview would indicate `0.4.3`. The same commit does not earn IrisLab Tools a bump if it touched only `services/api/`. The actual numbers depend on your history. The previews do not create commits or tags, exercise the workflow's dependency-update steps, or publish anything.
