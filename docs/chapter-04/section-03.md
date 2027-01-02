# Integration Tests

Integration tests verify that connected parts of an application work together in a running system. They exercise workflows that cross service boundaries, such as signing in through an identity provider, submitting a request through a frontend, and checking the API response. IrisLab's `integration.yml` tests the frontend and API against the same Compose services with Playwright and Artillery.

## Building Blocks

Native AMD64 and ARM64 runners each use the Dev Containers CI action to build and start a Compose stack. By default, the API image installs published IrisLab Tools and pAIguard packages. A manual run with `build_libs` enabled builds those libraries from the checkout instead. Both modes build the API image.

The workflow waits for the backend and frontend to become ready before running either test suite. Playwright uses Chromium to check what a user can do through the frontend. Artillery uses a browser to sign in and then exercises an authenticated API upload. Trivy examines the built service images for known vulnerabilities, a separate check from whether the services work together.

| Building block | What it does | Role in this workflow |
| --- | --- | --- |
| Native runners, Dev Containers CI, and Compose | Build and start the services on each architecture. | Exercise a stack built from the checkout on AMD64 and ARM64. |
| `build_libs` | Switches the API build from published libraries to checkout builds. | Lets a manual run test unreleased library changes. |
| Readiness checks | Wait for the backend and frontend to respond. | Prevent tests from starting while services are still coming up. |
| Playwright | Runs browser assertions against the frontend. | Checks user journeys through the running stack. |
| Artillery | Runs a browser-authenticated API smoke scenario. | Checks that a user can submit an authenticated API request. |
| Trivy | Scans locally built service images. | Checks for known vulnerabilities in the images tested by CI. |

## Target Workflow

The target workflow that implements the *Integration Tests* of `irislab` is [`integration.yml`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.github/workflows/integration.yml), which builds the Compose stack on native AMD64 and ARM64 runners. It runs the Playwright GUI suite and an Artillery API smoke scenario, then scans the locally built service images. Together these checks tell contributors whether the assembled application works across service boundaries on each architecture.

## Workflow Design

### Workflow Triggers

#### Workflow Events

GitHub considers integration tests for pull requests targeting `main` and pushes to `main`. For either event, at least one changed file must match a stack-related path. Manual dispatch starts the workflow regardless of paths and accepts the optional `build_libs` input, which defaults to false. Every selected run uses the same two native architectures; the input changes the API build inputs, not the matrix.

```mermaid
flowchart LR
    PR["PR targeting main"] --> Match{"Matching path?"}
    Push["Push to main"] --> Match
    Match -->|yes| W["integration.yml"]
    Match -->|no| Skip["No run"]
    Manual["Manual dispatch: build_libs defaults to false"] --> W
    W --> A["AMD64 stack"]
    W --> B["ARM64 stack"]
```

#### Changed Paths

GitHub applies the identical native `paths` lists below before creating a push or PR run. A change under `libs/paiguard/` selects the whole stack, but does not enable `build_libs`. A change to the root `README.md` alone selects no integration run. Unlike the [component gates](section-02.md#changed-paths), no job needs to inspect the diff after the workflow starts.

```yaml
on:
  pull_request:
    branches: [main]
    paths:
      - 'services/**'
      - 'libs/**'
      - 'config/**'
      - 'tests/**'
      - '.devcontainer/**'
      - 'compose.yml'
      - '.github/actions/load-versions/action.yml'
      - '.env.example'
      - 'versions.env'
      - '.github/workflows/integration.yml'
  push:
    branches: [main]
    paths:
      - 'services/**'
      - 'libs/**'
      - 'config/**'
      - 'tests/**'
      - '.devcontainer/**'
      - 'compose.yml'
      - '.github/actions/load-versions/action.yml'
      - '.env.example'
      - 'versions.env'
      - '.github/workflows/integration.yml'
  workflow_dispatch:
    inputs:
      build_libs:
        description: Build irislab-tools and paiguard from libs/ instead of installing them from their package indexes
        type: boolean
        default: false
```

- `build_libs` - Builds IrisLab Tools and pAIguard from the checkout when enabled on a manual run. The default is `false`.

### Workflow Steps

#### Read the production API build argument

Each runner needs the version of IrisLab Tools to install in the production API image. The workflow gets it from the checkout rather than duplicating the recipe version:

```yaml
- name: Read the production API build argument
  run: |

    set -eu

    # Install "dev" dependencies
    echo "::notice::Syncing the root virtual environment"
    uv sync --locked --only-group dev

    # Retrieve the version for "irislab-tools"
    echo "::notice::Reading the production API build argument with Poe"
    version=$(.venv/bin/poe -q irislab-tools-version)
    echo "IRISLAB_TOOLS_VERSION=$version" >> "$GITHUB_ENV"
```

- `--locked` - Requires uv to use the existing lockfile without changing it.
- `--only-group` - Installs just the `dev` dependency group for the lookup.
- `-q` - Runs Poe quietly so the shell can capture the recipe version without task logging.

The step installs the root development tools and uses their Poe task to read the recipe. It writes `IRISLAB_TOOLS_VERSION` to `GITHUB_ENV` for the later Compose build. This is a library version, not an API image tag.

#### Build, run and test the stack

On AMD64 (`ubuntu-latest`) and ARM64 (`ubuntu-24.04-arm`), the same action starts the stack and executes both test suites:

```yaml
- name: Build, run and test the stack
  id: stack
  uses: devcontainers/ci@513af61f4de4f75d37e4438f184ba4358f0fc1ca # v0.3
  env:
    BUILDX_BAKE_ENTITLEMENTS_FS: '0'
    COMPOSE_ENV_FILES: ${{ github.workspace }}/.env
    INSTALL_PLAYWRIGHT_BROWSERS: '1'
    IRISLAB_API_PLATFORM: linux/${{ matrix.arch }}
    IRISLAB_API_DOCKERFILE: ${{ inputs.build_libs && 'Dockerfile.local' || 'Dockerfile' }}
  with:
    configFile: .devcontainer/integration/devcontainer.json
    push: never
    env: |
      CI=true
      CI_ARTIFACTS_DIR=/workspace/ci-artifacts
      TEST_RESULTS_DIR=/workspace/ci-artifacts/playwright
    runCmd: |

      set -eu

      # Readiness loop for backend and frontend services
      for url in http://backend:8080/health/ready http://frontend:8501/_stcore/health; do
        echo "Waiting for $url"
        if ! timeout 60s curl --fail --silent --show-error --output /dev/null \
          --max-time 5 --retry 30 --retry-all-errors --retry-delay 2 "$url"; then
          echo "::error::$url did not become ready within 60 seconds"
          exit 1
        fi
      done
      status=0

      # Run functional GUI tests
      echo '::notice::Running functional GUI tests (Playwright)'
      npm --prefix .devcontainer run gui-test || status=1

      # Run API smoke tests using Artillery
      echo '::notice::Running API smoke test (Artillery)'
      npm --prefix .devcontainer run smoke-test || status=1
      exit "$status"
```

- `configFile` - Selects [the integration configuration](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/.devcontainer/integration/devcontainer.json), which points to `../../compose.yml`.
- `push` - Uses `never` to prevent image publication while still allowing builds.
- `env` - Passes test settings into the running shell, including where Playwright should write artifacts.
- `runCmd` - Waits for both readiness endpoints and runs both suites. A GUI failure does not suppress the smoke test, and either failure makes the command fail.

The step's environment variables select the architecture, Dockerfile, and browser installation before the pinned Dev Containers CI action starts the stack. The configuration's `runServices` starts the development shell, backend, frontend, MongoDB, Keycloak, and supporting services. Tests run in `/workspace` in the `devcontainer` service, not inside `backend`.

**Is the API rebuilt?** Yes, on a fresh runner that reaches stack startup. In [the root Compose file](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/compose.yml), `backend.build.context` is `./services/api`, and `dockerfile` is `${IRISLAB_API_DOCKERFILE:-Dockerfile}`. Compose builds the API image from the checkout and starts it; it does not simply pull a released API image or require every layer to be rebuilt without cache. The frontend has a separate `./services/frontend` build context.

**Which libraries go into that image?** On a PR, push or default dispatch, the [production Dockerfile](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/services/api/Dockerfile) installs published IrisLab Tools and pAIguard packages. On dispatch with `build_libs: true`, the action selects [`Dockerfile.local`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/services/api/Dockerfile.local). That file uses Compose's named `libs: ./libs` build context to build the Conda packages and pAIguard wheel from source. Both modes build the API; only the second tests it with libraries built from this checkout.

The [Playwright suite](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/tests/e2e/app.spec.mjs) exercises sign-in and sign-out, image analysis, and the reference color gallery in Chromium. The browser visits `localhost:8501` for the frontend and callback, and `keycloak.localhost:8081` for login. Inside the Dev Container those browser names must reach the **host's published ports**: `tests/playwright.config.mjs` uses `PLAYWRIGHT_HOST_GATEWAY` from Compose to map them to the gateway.

#### Artillery Playwright Integration

Artillery controls how many users run a scenario. Its Playwright engine performs the browser login, then the helper uses an access token to call the API at `http://backend:8080`. Compose resolves `backend` directly on the service network. Artillery does not read the GUI suite's Playwright config, so [`tests/load/smoke.yml`](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/tests/load/smoke.yml) sets its own Chromium hostname rules. It specifies one arrival and one upload, and checks that no virtual user failed.

The scenario's `ensure` condition, `vusers.failed == 0`, makes a failed user fail the smoke test.

### Run the Commands Locally

#### Prepare the Setup

Use Docker Desktop or Docker Engine with Compose 2.38+, VS Code with Dev Containers, and about 20 GB of free disk. At the IrisLab root **on the host**, create `.env` from `.env.example` if it is missing. Set `INSTALL_PLAYWRIGHT_BROWSERS=1` there before building. Set `IRISLAB_TOOLS_VERSION` to the recipe version from [GitHub Setup](section-01.md) (`0.2.0` at this revision). This build argument selects the published Conda library used by the backend image.

Use the dev test user from `config/keycloak/realm-export.json`: `KEYCLOAK_TEST_USERNAME` and `KEYCLOAK_TEST_PASSWORD` in `.env` must match that account. `IRIS_PERF_CLIENT_SECRET` identifies the **frontend client**, not the user. It must match the realm's `iris-analysis-frontend` client and the `client_secret` in `services/frontend/.streamlit/secrets.toml`. The repository examples provide matching development values.

#### Create the Environment

Stop any source API and frontend processes using ports 8080 and 8501. Open **Dev Containers: Reopen in Container** and select **IrisLab (CI)** (`.devcontainer/integration/devcontainer.json`); rebuild if the image was built without Chromium. Unlike the local-development configuration, this one starts the backend and frontend containers. The initialize hook creates missing configuration files from the examples. The post-create hook runs `npm ci` in `.devcontainer` and links `node_modules` at the repository root.

In `/workspace` inside the integration container, check the API first:

```bash
curl -fsS http://backend:8080/health/ready
```

Then check Streamlit. Both requests must succeed before the browser tests are meaningful:

```bash
curl -fsS http://frontend:8501/_stcore/health
```

#### Run the GUI Tests

From `/workspace`, start Playwright through the npm script defined in `.devcontainer/package.json`:

```bash
npm --prefix .devcontainer run gui-test
```

#### Run the Smoke Test

From the same directory, run the Artillery journey with the dev account:

```bash
npm --prefix .devcontainer run smoke-test
```

Look for passing Chromium assertions and one completed Artillery user with zero failures. Inspect the Playwright HTML report with `npx playwright show-report /tmp/playwright-artifacts/report` (Ctrl+C to exit). Failure screenshots, traces and videos are under `/tmp/playwright-artifacts/results` by default. If readiness succeeded but login failed, check the browser gateway, callback address, and test credentials before investigating the API.

One local run exercises one stack. After inspecting its reports, close the Dev Container and run `docker compose down` at the host checkout root to stop the stack while preserving its named volumes.
