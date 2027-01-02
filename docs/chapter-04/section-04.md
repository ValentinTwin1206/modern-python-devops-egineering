# Release and Publish

Release workflows automate *Software Delivery* by combining **version management**, **dependency coordination**, **artifact building**, and **publication**. Their implementation depends on the project's *Branching Model* and how features and fixes are committed, reviewed, and merged into the default branch (see [Repository Configuration](./section-01.md)). These decisions influence how versions are determined and how much of the release process can be automated. The following flow illustrates the general release process using a GitHub workflow model with squash merges, as implemented in the sample project.

```mermaid
flowchart LR
    A["Pull Request<br/>Title Validation"] --> B["Squash Merge<br/>into main"]
    B --> C["Version Dump"]
    C --> D["Dependency<br/>Coordination"]
    D --> E["Build & Publish<br/>Artifacts"]
    E --> F["Release<br/>Announcement"]
```

## Target Workflow

The workflow that runs IrisLab's *Release and Publish* procedure is [`release.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/17fcdac817b311df87f0f8751e5f04b42da92b12/.github/workflows/release.yml), which automates component versioning, artifact building, and publication. Its companion, [`pr-title.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/17fcdac817b311df87f0f8751e5f04b42da92b12/.github/workflows/pr-title.yml), checks that pull request titles follow a conventional format before changes are merged. The release workflow publishes components when they need new versions, coordinating library releases before the API; a separate manual dispatch creates a shared *Github Release* for a tested combination of component versions.

!!! info "Conventional Pull Request Titles"
    Use a type such as `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, or `ci`, followed by an optional scope and a short description:

    ```text
    <type>(<scope>): <description>
    ```

## Workflow Design

### Workflow Triggers

The workflow is triggered by every push to `main`, including commits created when pull requests are merged. It skips release-generated commits starting with `chore(release)` to prevent repeated release cycles. For other commits, it [evaluates component versions](#component-versioning-and-release-detection) and publishes components requiring a new release. A separate manual `workflow_dispatch` requires a stack version (e.g. `0.5.0`) and, when dispatched from `main`, creates a shared GitHub release with generated release notes and a CLI skill archive, without bumping component versions or republishing existing packages.

=== "Push to main"

    ```mermaid
    flowchart LR
        Push["Push to main"] --> Release["release.yml"]
        Release -->         Check{"Release-generated<br/>commit?"}
        Check -->|No| Version["version-dump"]
        Check -->|Yes| Skip["Skip version-dump"]
        Version --> Publish["Publish components<br/>with new versions"]
    ```

=== "Manual Dispatch"

    ```mermaid
    flowchart LR
        Dispatch["Manual workflow dispatch"] --> Input["Require stack version"]
        Input --> Release["release.yml"]
        Release --> Check{"Ref is main?"}
        Check -->|Yes| Stack["release-stack"]
        Check -->|No| Skip["Skip release-stack"]
        Stack --> GitHub["Create shared GitHub release"]
    ```

### Workflow Steps

#### Component Versioning and Release Detection

On pushes to `main`, after checking out the full Git history, `version-dump` first checks whether the latest commit is a generated release commit. If its message starts with `chore(release)`, the job skips versioning to prevent another release cycle. Otherwise, it checks whether each independently released component needs a new version and, where needed, updates its configured version and creates a release commit and tag.

Poe runs a separate versioning task for each component, and each task invokes `python-semantic-release`. This tool reads the Conventional Commit type and scope, then uses the component's configuration to choose a version increment and determine whether the changes affect that component. Typically, `fix` and `perf` commits produce a patch version, `feat` produces a minor version, and documentation-only changes do not trigger a release.

The flowchart shows how commit history and the component configuration feed into `python-semantic-release`, which produces an updated version, release commit, and tag when a release is needed.

```mermaid
flowchart LR
    History["Conventional commit history"] --> Poe["Poe runs the component's<br/>versioning task"]
    Poe --> ReleaseTool["python-semantic-release"]
    Config["Component configuration<br/>path filters, version target,<br/>commit message, and tag format"] --> ReleaseTool
    ReleaseTool --> Decision{"Version change needed?"}
    Decision -->|No| NoRelease["No version update"]
    Decision -->|Yes| Update["Update configured version"]
    Update --> Commit["Create release commit"]
    Commit --> Tag["Create component tag"]
```

=== "pAIguard"

    The pAIguard version task runs from `libs/paiguard` and reads `[tool.semantic_release]` from that component's `pyproject.toml`. It updates the project version and refreshes both relevant lockfiles during its build command. Its configuration defines the `paiguard-v` tag format and the generated release commit message.

    ```toml
    # Root pyproject.toml
    paiguard-version-dump = { cmd = "semantic-release -v version --no-vcs-release", cwd = "libs/paiguard", executor = { type = "simple" } }

    # libs/paiguard/pyproject.toml
    [tool.semantic_release]
    commit_parser = "conventional-monorepo"
    tag_format = "paiguard-v{version}"
    commit_message = """chore(release): paiguard@{version}

    Automatically generated by python-semantic-release"""
    version_toml = ["pyproject.toml:project.version"]
    allow_zero_version = true
    major_on_zero = false

    [tool.semantic_release.commit_parser_options]
    path_filters = ["."]
    ```

=== "IrisLab Tools"

    IrisLab Tools has no `pyproject.toml`, so its Poe task passes `releaserc.toml` explicitly. This configuration updates the recipe version shared by the `irislab-tools` and `libirislab` Conda packages and defines the `irislab-tools-v` tag format. Its build command also aligns the native CMake project version.

    ```toml
    # Root pyproject.toml
    irislab-tools-version-dump = { cmd = "semantic-release -v -c releaserc.toml version --no-vcs-release", cwd = "libs/irislab-tools", executor = { type = "simple" } }

    # libs/irislab-tools/releaserc.toml
    [semantic_release]
    commit_parser = "conventional-monorepo"
    tag_format = "irislab-tools-v{version}"
    commit_message = """chore(release): irislab-tools@{version}

    Automatically generated by python-semantic-release"""
    version_variables = ["recipe/recipe.yml:version"]
    allow_zero_version = true
    major_on_zero = false

    [semantic_release.commit_parser_options]
    path_filters = ["."]
    ```

=== "Frontend"

    The frontend task runs from `services/frontend` and reads `[tool.semantic_release]` from its `pyproject.toml`. It updates the project version and refreshes the component and root lockfiles. Its configuration defines the `frontend-v` tag format and generated release commit message.

    ```toml
    # Root pyproject.toml
    frontend-version-dump = { cmd = "semantic-release -v version --no-vcs-release", cwd = "services/frontend", executor = { type = "simple" } }

    # services/frontend/pyproject.toml
    [tool.semantic_release]
    commit_parser = "conventional-monorepo"
    tag_format = "frontend-v{version}"
    commit_message = """chore(release): frontend@{version}

    Automatically generated by python-semantic-release"""
    version_toml = ["pyproject.toml:project.version"]
    allow_zero_version = true
    major_on_zero = false
    ```

=== "CLI"

    The CLI task runs from `clients/cli` and reads `[tool.semantic_release]` from its `pyproject.toml`. It disables changelog generation because its build command updates `debian/changelog` using the new version. Its configuration defines the `cli-v` tag format and generated release commit message.

    ```toml
    # Root pyproject.toml
    irislab-cli-version-dump = { cmd = "semantic-release -v version --no-vcs-release --no-changelog", cwd = "clients/cli", executor = { type = "simple" } }

    # clients/cli/pyproject.toml
    [tool.semantic_release]
    commit_parser = "conventional-monorepo"
    tag_format = "cli-v{version}"
    commit_message = """chore(release): cli@{version}

    Automatically generated by python-semantic-release"""
    version_toml = ["pyproject.toml:project.version"]
    allow_zero_version = true
    major_on_zero = false
    ```

These versioning tasks run sequentially because each can push a release commit to `main`. API versioning runs later, after any required pAIguard and IrisLab Tools releases have been published.

#### Update and version `irislab-api`

API versioning can proceed only after the initial version decisions succeed and any pAIguard or IrisLab Tools releases required by that run have published successfully. If a library did not need a release, its skipped publication does not block the API. A failed required upload or a stale `main` does.

```mermaid
flowchart LR
    VersionDump["version-dump"] --> PAI{ "pAIguard release needed?" }
    VersionDump --> Tools{ "IrisLab Tools release needed?" }
    PAI -->|"yes: publish"| PyPI["PyPI upload succeeds"]
    PAI -->|"no"| PAIReady["pAIguard ready"]
    PyPI --> PAIReady
    Tools -->|"yes: publish"| Conda["Conda upload succeeds"]
    Tools -->|"no"| ToolsReady["IrisLab Tools ready"]
    Conda --> ToolsReady
    PAIReady --> API["version-api"]
    ToolsReady --> API
    API -->|"new API tag"| Image["publish-api"]
    VersionDump --> Frontend["publish-frontend, if released"]
    VersionDump --> CLI["publish-cli, if released"]
```

The API job confirms the published IrisLab Tools tag is reachable and waits until both `irislab-tools` and `libirislab` appear in the prefix.dev channel for `linux-64` and `linux-aarch64`. It then pins the published pAIguard version in the API manifest and refreshes the API and root lockfiles. Finally, it compares the library tags with the last API tag: if a library changed but the API itself has no larger version bump, the job requests a patch. A larger API bump takes precedence. A library-only change produces one API patch even when both libraries changed.

The API's `[tool.semantic_release]` configuration identifies its own version and tag separately from either library version. Only a new API tag selects the API image publisher.

```toml
# services/api/pyproject.toml
[tool.semantic_release]
commit_parser = "conventional-monorepo"
tag_format = "api-v{version}"
commit_message = "chore(release): api@{version}"
version_toml = ["pyproject.toml:project.version"]

[tool.semantic_release.commit_parser_options]
path_filters = ["."]
```

#### Publish the component artifacts

`release.yml` delegates each successful version decision to the publisher suited to that artifact:

| Component | Build and publication | Destination |
| --- | --- | --- |
| pAIguard | Poe runs `uv build`, then `uv publish --trusted-publishing always`. | PyPI, using trusted publishing. |
| IrisLab Tools | `_release_conda.yml` uses Pixi to run `rattler-build` and native tests for `irislab-tools` and `libirislab` on x86-64 and ARM64. After both builds pass, Pixi uploads the packages. | prefix.dev, channel `valentintwin1206/irislab`. |
| Frontend | `_release_images.yml` builds and Trivy-scans AMD64 and ARM64 Docker images, pushes the scanned images, then assembles the multi-platform tags. Build context: `services/frontend`; image: `irislab-frontend`. | Docker Hub. |
| API | The same image workflow builds and scans both architectures before publishing multi-platform tags. It receives the published IrisLab Tools version as a build argument. Build context: `services/api`; image: `irislab-api`. | Docker Hub. |
| CLI | `release.yml` installs Debian packaging tools, and `clients/cli/scripts/build-source.sh` builds and signs source packages for `noble` and `resolute`; `dput` uploads them. Launchpad builds the binary packages from those source uploads. | Launchpad PPA `ppa:valentintwin1206/ppa`. |

The CLI publication job is enabled in `release.yml`; older contributor prose describing it as disabled is out of date. The tools and image publishers are reusable workflows, so their build/test/scan and destination details are defined in `_release_conda.yml` and `_release_images.yml`.

Manual stack publication is separate from component publication. After a tested combination exists, a dispatch on `main` creates a `stack-v…` GitHub Release with notes listing the component tags reachable from that commit. It attaches the CLI skill ZIP built from the latest reachable CLI release tag; it does not republish the components.

### Run the Commands Locally

Use the IrisLab repository root in a Dev Container with the root development tools installed. Version previews need a full Git clone with tags and a configured release branch; an exported source tree does not contain the history used to calculate a version. Keep `--print` on each command to preview without creating a release commit or tag.

Preview the API decision:

```bash
uv run poe irislab-api-version-dump --print
```

Compare it with the IrisLab Tools decision:

```bash
uv run poe irislab-tools-version-dump --print
```

Compare the proposed versions with the components' most recent tags. For example, if the last API tag is `api-v0.4.2`, the only relevant change is `fix(api): handle an empty upload`, and no library update is pending, the API preview would indicate `0.4.3`. The same commit does not bump IrisLab Tools because it changed only `services/api/`. Your actual preview depends on the checkout's tags and history. These commands do not create commits or tags, update refs, publish artifacts, or run the workflow's hosted dependency-update steps.
