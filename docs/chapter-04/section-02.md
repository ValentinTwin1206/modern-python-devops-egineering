# Quality Gates

Quality gates automate the validation of software changes through checks such as linting, type checking, testing, and security scanning. They typically run as part of a CI pipeline when changes are submitted for review or integrated into the default branch.

```mermaid
flowchart LR
    Change["Proposed change"] --> Gates["Selected quality gates"]
    Gates --> Lint["Linting"]
    Gates --> Types["Type checking"]
    Gates --> Tests["Unit and integration tests"]
    Gates --> Builds["Native and package builds"]
    Gates --> Security["Security checks"]
    Lint --> Results["Aggregate Results"]
    Types --> Results
    Tests --> Results
    Builds --> Results
    Security --> Results
```

## Target Workflow

The workflow that runs IrisLab's *Quality Gates* is [`ci.yml`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.github/workflows/ci.yml). For pull requests it programmatically detects changed files and selects checks for affected components; see [Changed Paths](#changed-paths). A component matrix runs the corresponding quality checks in parallel, while a shared Dev Container provides a consistent toolchain between local development and CI. The [*Aggregate CI Status*](#aggregate-ci-status) job reports the results as one status that branch protection can require, even when some component jobs are skipped.

## Workflow Design

### Workflow Triggers

#### Workflow Events

The workflow is triggered by pull requests targeting `main` and manual dispatches. For pull requests, path filters identify changed components and determine which quality gates need to run. The resulting component matrix executes the selected checks in parallel. Manual dispatches bypass change detection and execute all five component quality gates and the Conda package workflow.

=== "Pull Request"

    ```mermaid
    flowchart LR
        PR["Pull request targeting main"] --> Changes["changes job: detect changed files"]
        Changes --> Matrix["Build component matrix"]
        Matrix --> Component["Run selected component gates"]
        Changes --> Conda{"Conda files changed?"}
        Conda -->|Yes| CondaJob["Build and test Conda packages"]
        Conda -->|No| Skip["Skip Conda job"]
        Component --> Result["ci-ok"]
        CondaJob --> Result
        Skip --> Result
    ```

=== "Manual Dispatch"

    ```mermaid
    flowchart LR
        Manual["Manual workflow dispatch"] --> CI["Component Quality Gates"]
        CI --> Changes["changes job"]
        Changes --> Matrix["Select all five components"]
        Matrix --> Component["Run all component gates in parallel"]
        Changes --> Conda["Run Conda package workflow"]
        Component --> Result["ci-ok"]
        Conda --> Result
    ```

#### Changed Paths

#### Changed Paths

The `changes` job in `ci.yml` uses `dorny/paths-filter` to identify changed files and determine which component quality gates need to run. A shared `tooling` filter covers files that can affect all five components, while component-specific filters include their respective source directories and dependencies. This avoids unnecessary CI execution while ensuring that changes to shared tooling trigger all affected component checks.

The `irislab-conda` filter operates independently because Conda packages use a separate build and dependency management workflow. For example, changing `uv.lock` triggers all five component checks but not the Conda workflow. Changes under `libs/irislab-tools/` trigger both the relevant component checks and the Conda package workflow. Similarly, changes under `libs/paiguard/` trigger both `paiguard` and `irislab-api`, since the API depends on pAIguard.

```yaml
- name: Filter paths
  if: ${{ github.event_name == 'pull_request' }}
  id: filter
  uses: dorny/paths-filter@0e4a8c6effa4802afeda77dc8d303f8176d7dfad # v3
  with:
    filters: |
      tooling: &tooling
        - '.devcontainer/Dockerfile'
        - '.devcontainer/.dockerignore'
        - '.github/workflows/ci.yml'
        - '.github/workflows/scripts/quality-gates.sh'
        - '.github/workflows/scripts/validate-versions.py'
        - '.github/actions/load-versions/action.yml'
        - 'compose.yml'
        - '.github/workflows/_release_conda.yml'
        - 'libs/irislab-tools/README.md'
        - 'libs/irislab-tools/environment.yml'
        - 'libs/irislab-tools/recipe/recipe.yml'
        - 'scripts/setup-api.sh'
        - 'services/api/Dockerfile'
        - 'services/api/Dockerfile.local'
        - 'versions.env'
        - 'pyproject.toml'
        - 'uv.lock'
      paiguard:
        - *tooling
        - 'libs/paiguard/**'
      frontend:
        - *tooling
        - 'services/frontend/**'
      irislab-cli:
        - *tooling
        - 'clients/cli/**'
      irislab-api:
        - *tooling
        - 'services/api/**'
        - 'libs/paiguard/**'
        - 'libs/irislab-tools/**'
        - 'scripts/setup-api.sh'
      irislab-tools:
        - *tooling
        - 'libs/irislab-tools/**'
      irislab-conda:
        - 'libs/irislab-tools/**'
        - 'versions.env'
        - '.github/actions/load-versions/action.yml'
        - '.github/workflows/_release_conda.yml'
        - '.github/workflows/ci.yml'
        - '.github/workflows/release.yml'
        - 'services/api/Dockerfile'
        - 'services/api/Dockerfile.local'
```

The filters map changed paths to the corresponding quality gates:

- `tooling` – Shared files affecting all five components.
- `paiguard` – Shared tooling and pAIguard source files.
- `frontend` – Shared tooling and frontend source files.
- `irislab-cli` – Shared tooling and CLI source files.
- `irislab-api` – Shared tooling, API source files, and library dependencies.
- `irislab-tools` – Shared tooling and IrisLab Tools source files.
- `irislab-conda` – Files affecting the Conda package build and release workflow.

### Workflow Steps

#### Generate the Workflow Matrix

The **Build the matrix of changed components** step creates a JSON array containing the affected component names. The `component` job uses this array in its `strategy.matrix.component` configuration to [run the quality gates](#run-component-quality-gates) in parallel, with each gate executing inside the shared IrisLab Dev Container. Manual dispatch bypasses change detection and runs all five component gates alongside the Conda package check. Finally, `ci-ok` aggregates the job results into a single status check for branch protection.

=== "Change in `uv.lock`"

    A change to the root lockfile matches the shared `tooling` paths used by all five component checks. The component matrix is:

    ```json
    [
      "paiguard",
      "frontend",
      "irislab-api",
      "irislab-cli",
      "irislab-tools"
    ]
    ```

=== "Change in `libs/paiguard/src/`"

    A change to a module in this directory matches both the pAIguard and API path filters because the API uses pAIguard. The component matrix is:

    ```json
    [
      "paiguard",
      "irislab-api"
    ]
    ```

#### Build the Container Image

The **Build the shared Dev Container image** step builds the shared (Dev Container) image from `.devcontainer/Dockerfile`. It passes the pinned `UV_VERSION` and `MICROMAMBA_VERSION` as build arguments to ensure consistent tool versions across CI runs. The resulting image is tagged as `irislab-devcontainer:ci` and loaded into the local Docker environment so subsequent workflow jobs can use it.

```yaml
- name: Build the shared Dev Container image
  uses: docker/build-push-action@f9f3042f7e2789586610d6e8b85c8f03e5195baf # v7.2.0
  with:
    context: .devcontainer
    build-args: |
      UV_VERSION=${{ env.UV_VERSION }}
      MICROMAMBA_VERSION=${{ env.MICROMAMBA_VERSION }}
    tags: irislab-devcontainer:ci
    load: true
    cache-from: type=gha,scope=devcontainer
    cache-to: ${{ github.event_name == 'push' && github.ref == 'refs/heads/main' && strategy.job-index == 0 && 'type=gha,scope=devcontainer,mode=max,ignore-error=true' || '' }}
```

- `context` - Selects `.devcontainer` as the Docker build context.
- `build-args` - Passes the shared uv and Micromamba version pins to the build.
- `tags` - Tags the built image as `irislab-devcontainer:ci`.
- `load` - Loads the image into the runner's local Docker image store.
- `cache-from` - Reads cached layers from the GitHub Actions cache under the `devcontainer` scope.
- `cache-to` - Saves build layers to that scope on pushes to `main`, from the first matrix job only.

#### Run Component Quality Gates

The `component` job receives one component name from the matrix and executes the `quality-gates.sh` script inside an instance of the `irislab-devcontainer:ci` image, built in the previous step. The workflow mounts the repository into the container so the script can access the source files required for the quality checks. It also passes the necessary environment variables to configure the home directory and Micromamba paths. The script then prepares the required environments and runs the applicable quality gates for the selected component.

```yaml
- name: Run component quality gates
  env:
    COMPONENT: ${{ matrix.component }}
  run: |
    docker run --rm --user "$(id -u):$(id -g)" \
      --mount "type=bind,source=$GITHUB_WORKSPACE,target=/workspace" \
      -e HOME=/tmp/irislab-ci \
      -e MAMBA_ROOT_PREFIX=/tmp/irislab-ci/conda \
      -e MAMBA_ENVS_DIRS=/tmp/irislab-ci/conda/envs \
      -e MAMBA_PKGS_DIRS=/tmp/irislab-ci/conda/pkgs \
      irislab-devcontainer:ci bash .github/workflows/scripts/quality-gates.sh "$COMPONENT"
```

- `docker run --rm ...` - Runs `quality-gates.sh` in a temporary container as the runner's numeric user and group IDs, mounts the checkout at `/workspace`, and sets temporary home and Micromamba paths. The `COMPONENT` environment variable selects which component the script checks.

The following table provides an overview of the quality gates executed for each project component. All components share the same checks for linting, type checking, and unit testing, while additional gates are applied where required, such as native extension builds, API integration tests, and package builds.

| Component | Build native | Lint | Type check | Unit tests | API integration tests | Build package |
|---|:---:|:---:|:---:|:---:|:---:|:---:|
| `irislab-api` | – | ✓ | ✓ | ✓ | ✓ | – |
| `frontend` | – | ✓ | ✓ | ✓ | – | – |
| `irislab-cli` | – | ✓ | ✓ | ✓ | – | ✓ |
| `irislab-tools` | ✓ | ✓ | ✓ | ✓ | – | – |
| `paiguard` | – | ✓ | ✓ | ✓ | – | ✓ |

#### Aggregate CI Status

The final `ci-ok` job aggregates the results of the dedicated `component` jobs **into a single status check** for the entire CI workflow. It must be configured as a required status check in the `main` branch protection rule. It runs regardless of whether individual jobs succeed or are skipped and fails only if any required CI job fails or is cancelled. This ensures that path-filtered jobs can be skipped without blocking pull requests.

```yaml
ci-ok:
  name: ci-ok
  needs: [changes, component, irislab-conda]
  if: ${{ always() }}
  runs-on: ubuntu-latest
  steps:
    - name: Fail if any gate failed or was cancelled
      if: ${{ contains(needs.*.result, 'failure') || contains(needs.*.result, 'cancelled') }}
      run: exit 1
```

### Run the Commands Locally

It is common practice to make pipeline checks executable locally, allowing developers to validate changes before pushing them to the remote repository, catch issues early and increase the likelihood of a successful CI run. In IrisLab, [Poe](https://github.com/nat-n/poethepoet) provides named tasks for individual checks, defined in the root `pyproject.toml` and executed through the shared uv-managed environment. For example, the following excerpt from the root `pyproject.toml` defines a Poe task for the `irislab-api` component's quality gates:

```toml
# Run individual tasks from the root with `uv run poe <task>`.
# Used in CI by .github/workflows/scripts/quality-gates.sh
[tool.poe.tasks]

# paiguard
paiguard-setup = { cmd = "uv sync --locked --all-extras", cwd = "libs/paiguard", executor = { type = "simple" } }
paiguard-version-dump = { cmd = "semantic-release -v version --no-vcs-release", cwd = "libs/paiguard", executor = { type = "simple" } }
paiguard-lint = "ruff check -- libs/paiguard"
paiguard-typecheck = { cmd = "mypy", cwd = "libs/paiguard" }
paiguard-test = { cmd = "pytest", cwd = "libs/paiguard" }
paiguard-build = { cmd = "uv build", cwd = "libs/paiguard", executor = { type = "simple" } }
paiguard-publish = { cmd = "uv publish --trusted-publishing always", cwd = "libs/paiguard", executor = { type = "simple" } }
```

To execute a single Poe task, run following command from the project root:

```bash
uv run poe irislab-api-lint
```

The `quality-gates.sh` script, executed in [Run Component Quality Gates](http://127.0.0.1:8000/chapter-04/section-02/#run-component-quality-gates), uses these tasks to prepare and run the checks for a selected component, following the same approach as CI. To run the full quality-gate sequence for a component, execute `quality-gates.sh` from the project root and pass the component name. The script syncs the root environment, prepares the component’s required environments, and runs its applicable gates:

=== "`irislab-api`"

    ```bash
    bash .github/workflows/scripts/quality-gates.sh irislab-api
    ```

=== "`frontend`"

    ```bash
    bash .github/workflows/scripts/quality-gates.sh frontend
    ```

=== "`irislab-cli`"

    ```bash
    bash .github/workflows/scripts/quality-gates.sh irislab-cli
    ```

=== "`irislab-tools`"

    ```bash
    bash .github/workflows/scripts/quality-gates.sh irislab-tools
    ```

=== "`paiguard`"

    ```bash
    bash .github/workflows/scripts/quality-gates.sh paiguard
    ```

> These commands assume you are in IrisLab’s local development environment at `/workspace` with network access to the package indexes.
