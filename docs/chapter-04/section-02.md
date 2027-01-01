# Quality Gates

Quality gates run automated checks on a target component affected by a change, helping catch defects before they reach the default branch. Common, tool-agnostic gates include linting, type checking, and unit tests; projects may also add integration, security, or package-build checks.

## Target Workflow

The workflow that runs IrisLab's *Quality Gates* is [`ci.yml`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.github/workflows/ci.yml). For pull requests and pushes to `main`, it finds changed files and selects checks for affected components; see [Changed Paths](#changed-paths). The [*Aggregate CI Status*](#aggregate-ci-status) job reports the results as one status that branch protection can require, even when some component jobs are skipped.

## Workflow Design

### Workflow Triggers

#### Workflow Events

The workflow starts for pull requests targeting `main` and pushes to `main`, regardless of which files changed. Its first job, `changes`, uses `dorny/paths-filter` to match changed files against the configured paths and decide which component gates to run. Manual dispatch bypasses path matching and selects all five components plus the native Conda package check.

```mermaid
flowchart LR
    PR["PR targeting main"] --> CI["ci.yml"]
    Push["Push to main"] --> CI
    Manual["Manual dispatch"] --> CI
    CI --> Changes["changes job"]
    Changes -->|PR or push| Filter["Select gates by path"]
    Changes -->|dispatch| All["Five components + Conda"]
```

#### Changed Paths

The `changes` job in `ci.yml` uses `dorny/paths-filter` to detect which files have changed and decide which quality checks need to run. This avoids running all five component checks on every pull request or push, saving CI time and compute resources. The shared `tooling` list covers files that can affect all components, except `irislab-tools`, which uses its own Conda-based setup. 

For example, changing a file under `libs/paiguard/` triggers checks for both `paiguard` and `irislab-api`, since `irislab-api` sets `paiguard` as a direct dependency in its `pyproject.toml`. Changing only the root `README.md` starts the workflow but does not trigger any component checks. Changing `uv.lock`, however, triggers checks for all five components, while the Conda package check is skipped because it uses a separate dependency management setup.

```yaml
- name: Filter paths
  if: ${{ github.event_name != 'workflow_dispatch' }}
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
        # Shared tooling is installed from the root lockfile.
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

### Workflow Steps

#### Generate the Workflow Matrix

The workflow step **Build the matrix of changed components** creates a JSON array containing the names of those components affected by the changed file(s). The subsequent `component` job then uses this array in its `strategy.matrix.component` configuration to [run the quality gates](#run-component-quality-gates) of the affected component in parallel.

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

  - `tags` - Specify the tag / name the built image to `irislab-devcontainer:ci`.
  - `cache-from` - Ensures that a previously saved build layer is loaded from the *GH Actions Cache* with the `devcontainer` scope.
  - `cache-to` - Ensures that build layers are saved to the *GH Actions Cache* on pushes to `main`, from the first matrix job only.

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

  - `docker run --rm --user ...` - starts a temporary `irislab-devcontainer:ci` container as the current user, mounts the repository at `/workspace`, passes the component and environment paths, and removes the container when the gate script exits.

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
irislab-api-build = { cmd = "docker compose build backend", uses = { IRISLAB_TOOLS_VERSION = "irislab-tools-version" }, executor = { type = "simple" } }
irislab-api-setup = { cmd = "bash scripts/setup-api.sh", executor = { type = "simple" } }
irislab-api-version-dump = { cmd = "semantic-release -v version --no-vcs-release", cwd = "services/api", executor = { type = "simple" } }
irislab-api-lint = "ruff check -- services/api"
irislab-api-typecheck = { cmd = "mypy", cwd = "services/api" }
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