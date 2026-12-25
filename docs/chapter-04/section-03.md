# Testing

## Applied Project

This section builds on [Monitoring](./section-02.md). You’ll use a [Dev Container](../chapter-01/section-04.md) to run browser and API tests against the complete IrisLab stack.

```mermaid
flowchart LR
    F["Frontend"] --> K["Keycloak OIDC"]
    K --> F
    K --> P["PostgreSQL"]
    F --> A["Backend"]
    A --> M["MongoDB"]
    A --> INFLUXDB["InfluxDB"]
    INFLUXDB --> GRAFANA["Grafana"]
    A -->|logs| ALLOY["Grafana Alloy"]
    ALLOY --> LOKI["Loki"]
    LOKI --> GRAFANA
    subgraph DEVCONTAINER["Dev Container"]
        PW["Playwright"]
        ART["Artillery"]
    end
    PW --> F
    ART --> PW
    ART --> A
```

!!! info "info"
	This section uses Playwright and Artillery, both JavaScript-based tools. Rather than covering them in depth, it focuses on the infrastructure and setup needed to integrate them into the development and testing workflow.

### Project Setup

The [Compose configuration](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/compose.yml) connects the `devcontainer` service to the application network. The tests call the API at `http://backend:8080`.

```yaml
services:
  devcontainer:
    build:
      context: .devcontainer
      dockerfile: Dockerfile
    command: sleep infinity
    volumes:
      - .:/workspace:cached
    working_dir: /workspace
    extra_hosts:
      - "keycloak.localhost:172.30.0.1"
    environment:
      PLAYWRIGHT_HOST_GATEWAY: 172.30.0.1
      KEYCLOAK_TEST_USERNAME: ${KEYCLOAK_TEST_USERNAME}
      KEYCLOAK_TEST_PASSWORD: ${KEYCLOAK_TEST_PASSWORD}
      IRIS_PERF_CLIENT_SECRET: ${IRIS_PERF_CLIENT_SECRET:-}
      IRIS_PERF_UPLOADS: ${IRIS_PERF_UPLOADS:-50}
      IRIS_OIDC_ISSUER: http://keycloak.localhost:8081/realms/iris-analysis
      IRIS_CLI_CLIENT_ID: iris-analysis-cli
      IRIS_API_URL: http://backend:8080
      IRIS_API_TIMEOUT: ${IRIS_API_TIMEOUT:-60}
    networks:
      irislab_network:

```

The [Dockerfile](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/Dockerfile) installs Node.js, Playwright and Artillery.

**devcontainer.json**

The [integration configuration](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/integration/devcontainer.json) tells VS Code which container to open (`service`) and which services to start (`runServices`).

```json
{
  "name": "IrisLab (CI)",
  "dockerComposeFile": "../../compose.yml",
  "service": "devcontainer",
  "workspaceFolder": "/workspace",
  "initializeCommand": "sh \"${localWorkspaceFolder}/.devcontainer/initializeCmd.sh\"",
  "postCreateCommand": "sh .devcontainer/postCreateCmd.sh",
  "runServices": [
    "backend",
    "mongodb",
    "frontend",
    "devcontainer",
    "keycloak",
    "keycloak-db",
    "influxdb",
    "grafana",
    "alloy",
    "loki"
  ],
  "remoteUser": "vscode",
  "overrideCommand": false
}
```

### Project Layout

IrisLab keeps its browser tests in `tests/e2e/` and its Artillery scenarios in `tests/load/`. Both use images from `tests/samples/`.

```text
irislab-compose-project/
├── .devcontainer/
│   └── package.json                 # npm test commands
└── tests/
    ├── playwright.config.mjs        # Browser settings and reports
    ├── e2e/
    │   └── app.spec.mjs             # Login, logout, analysis and reference colors
    ├── load/
    │   ├── helpers/
    │   │   ├── performance-flow.cjs # Keycloak login, upload and history checks
    │   │   └── moderation-flow.cjs  # Upload and moderation checks
    │   ├── performance.yml          # Concurrent uploads and history reads
    │   ├── history.yml              # 30 uploads and 30 history reads
    │   ├── moderation.yml           # Check that pAIguard rejects flagged images
    │   ├── rate-limit.yml           # Check the API request limit
    │   └── smoke.yml                # One login, upload and history read in CI
    └── samples/
        ├── *-eyes.png               # Iris images for upload tests
        └── paiguard/                # Images for moderation tests
```

The [Dev Container’s package.json](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/package.json) defines five shortcuts. The Artillery scripts use `cd ..` to run from the repository root.

```json
{
  "scripts": {
    "gui-test": "npx playwright test --config=../tests/playwright.config.mjs",
    "moderation-test": "cd .. && npx artillery run tests/load/moderation.yml",
    "performance-test": "cd .. && npx artillery run tests/load/performance.yml",
    "rate-limit-test": "cd .. && npx artillery run tests/load/rate-limit.yml",
    "smoke-test": "cd .. && npx artillery run tests/load/smoke.yml"
  }
}
```

The [history test](#run-the-history-test) has no npm shortcut. Run it directly with Artillery. It reuses the same login, upload and history checks as the performance and smoke tests.

## End-To-End Testing 

### Playwright

[Playwright](https://playwright.dev/) is an end-to-end testing framework for automating browsers and verifying web applications from a user's perspective. It supports Chromium, Firefox, and WebKit through one consistent API.

In IrisLab, the `gui-test` script starts Playwright and runs the [GUI tests](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/e2e/app.spec.mjs) against the running Compose services.

```mermaid
flowchart TD
  Package["package.json: gui-test"] -->|starts| Runner["Playwright test runner"]
  Config["tests/playwright.config.mjs"] -->|browser, URLs and reports| Runner
  Spec["tests/e2e/app.spec.mjs"] -->|actions and assertions| Runner
  Compose["compose.yml"] -->|test credentials and gateway| Runner
  Runner -->|drives Chromium| Login["Streamlit → Keycloak → Streamlit callback"]
  Runner -->|writes| Report["HTML report and failure artifacts"]
```

#### Playwright Configuration

The [Playwright configuration](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/playwright.config.mjs) selects Chromium and uses `FRONTEND_URL` as the starting address. During sign-in, the browser visits two services:

| Address | Purpose |
|---|---|
| `http://localhost:8501` | Streamlit opens here by default. After sign-in, Keycloak sends the browser back to `/oauth2callback` at this address. |
| `http://keycloak.localhost:8081` | Keycloak displays the sign-in page. |

For GUI tests, Playwright reads `PLAYWRIGHT_HOST_GATEWAY` from Compose and builds the [Chromium hostname rules](#artillery-playwright-integration). Leave this variable unset when running Playwright directly on the host.

#### Playwright Login Test

Playwright gives each test an isolated browser page. In this shortened example, `page.goto('/')` opens the frontend. The test follows the redirect to Keycloak, signs in and checks that the username appears in the Streamlit sidebar before signing out.

```javascript
import { test, expect } from '@playwright/test';

test('signs in through Keycloak', async ({ page }) => {
  const username = process.env.KEYCLOAK_TEST_USERNAME;
  const password = process.env.KEYCLOAK_TEST_PASSWORD;

  if (!username || !password) {
    throw new Error('Set KEYCLOAK_TEST_USERNAME and KEYCLOAK_TEST_PASSWORD in .env');
  }

  // Not signed in yet: no sign-out button.
  await page.goto('/');
  await expect(page.getByRole('button', { name: 'Continue with Keycloak' })).toBeVisible();
  await expect(page.getByRole('button', { name: /Sign out/ })).toHaveCount(0);
  await page.getByRole('button', { name: 'Continue with Keycloak' }).click();

  // Sign in on the Keycloak login page.
  await expect(page).toHaveURL(
    /keycloak\.localhost:8081\/realms\/iris-analysis\/protocol\/openid-connect\/auth/,
  );
  await page.locator('#username').fill(username);
  await page.locator('#password').fill(password);
  await page.locator('#kc-login').click();

  // The account section in the sidebar shows the user; sign out returns to the login screen.
  const sidebarFooter = page.getByTestId('stSidebar').locator('.st-key-sidebar-footer');
  await expect(sidebarFooter.getByText(username, { exact: true })).toBeVisible();
  await sidebarFooter.getByRole('button', { name: /Sign out/ }).click();
  await expect(page.getByRole('button', { name: 'Continue with Keycloak' })).toBeVisible();
  await expect(page.getByRole('button', { name: /Sign out/ })).toHaveCount(0);
});
```

The other two tests cover image analysis and the reference color gallery.

### Artillery

[Artillery](https://www.artillery.io/) is a load-testing tool for measuring how an application behaves when it receives requests from many concurrent users. It helps identify performance bottlenecks, high error rates, and slow response times before they affect users in production.

Artillery runs a sequence of actions called a **scenario**. You choose how many virtual users start the scenario and when they start. Artillery reports how long the steps take and whether any users failed.

#### Artillery Playwright Integration

Artillery controls the workload. Its Playwright engine runs the [JavaScript test function](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/load/helpers/performance-flow.cjs) for each virtual user. In IrisLab, that function uses two ways to reach the application:

1. **Browser login:** Playwright opens Chromium and signs in through Keycloak.
2. **API requests:** Playwright uses `page.request` and the access token to upload images and read the history directly from `http://backend:8080`. Docker resolves the service name `backend`, so these requests need no browser mapping.

**Chromium arguments in the Dev Container**

Artillery does not load `playwright.config.mjs`. Instead, the YAML below passes two arguments to Chromium through `engines.playwright.launchOptions.args`:

- `--host-resolver-rules` maps `localhost` and `keycloak.localhost` to `172.30.0.1`, the [Compose network gateway](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/compose.yml). Without the mapping, Chromium would look inside the Dev Container for services running in other containers. The gateway lets it reach the host’s published ports while keeping the login and callback URLs unchanged.
- `--disable-dev-shm-usage` tells Chromium to use temporary files when the container’s shared memory is limited. It does not affect networking.

The hostname rules apply only to Chromium. Other clients, such as Streamlit, use Compose’s `extra_hosts` entry to reach Keycloak.

#### Artillery History Test

The [history test](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/load/history.yml) uses one virtual user so you can follow each step. `arrivalCount` sets the number of users. `uploads` sets how many times each user repeats the upload and history check.

```yaml
config:
  target: "http://backend:8080"

  phases:
    - duration: 1
      arrivalCount: 1
  variables:
    uploads: 30
    fixedSample: 1
  engines:
    playwright:
      launchOptions:
        args:
          - --disable-dev-shm-usage
          - "--host-resolver-rules=MAP localhost 172.30.0.1, MAP keycloak.localhost 172.30.0.1"
  processor: "./helpers/performance-flow.cjs"

  plugins:
    ensure:
      conditions:
        - expression: "vusers.failed == 0"

scenarios:
  - name: "Read history after each upload"
    engine: playwright
    testFunction: runAnalysisJourney
```

With `fixedSample: 1`, `runAnalysisJourney` uploads `blue-eyes.png` with a new filename each time, then checks that the filename appears in the history. The one-second phase controls when the user starts, not how long the test runs.

!!! info "Artillery"
	For more details on running and interpreting the tests, see the [README](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/README.md).

## Development Workflow

### Prepare the Setup

Install Docker and the [Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) for VS Code. Start Docker and open `irislab-compose-project` locally in VS Code.

Before building the container, configure the project’s `.env` file. If it does not exist, copy `.env.example` to `.env` in the repository root.

1. **Set the API build version.** Set `IRISLAB_TOOLS_VERSION` to the `context.version` value in the [IrisLab tools recipe](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/recipe/recipe.yml).
2. **Enable Chromium and configure the test account.** The build skips Chromium and its system dependencies by default. Use these settings for the local [Keycloak configuration](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/config/keycloak/realm-export.json):

    ```dotenv
    INSTALL_PLAYWRIGHT_BROWSERS=1
    KEYCLOAK_TEST_USERNAME=example-user
    KEYCLOAK_TEST_PASSWORD=example-password
    IRIS_PERF_CLIENT_SECRET=streamlit-dev-secret
    ```

3. **Check the client secret.** The username and password identify the test user. `IRIS_PERF_CLIENT_SECRET` identifies the `iris-analysis-frontend` application. It must match both the Keycloak client secret and `client_secret` in `services/frontend/.streamlit/secrets.toml`. If the file is missing, VS Code creates it from `secrets.toml.example` during setup.

### Create the Environment

Run **Dev Containers: Reopen in Container** and select **IrisLab (CI)**. If you already built this container without Chromium, run **Dev Containers: Rebuild Container** instead.

VS Code starts the services listed in `runServices` and runs [postCreateCmd.sh](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/postCreateCmd.sh). The script installs the test dependencies with `npm ci` and links `node_modules` at the repository root so the tests can find Playwright.

!!! info "Starting with Docker Compose instead"
    If you start the stack outside VS Code, run these commands from the repository root on the host. Compose does not run the VS Code setup script automatically.

    ```bash
    docker compose up -d --build
    docker compose exec devcontainer sh .devcontainer/postCreateCmd.sh
    docker compose exec devcontainer bash
    ```

Inside the Dev Container, verify both tools from the repository root:

```bash
npx playwright --version
artillery --version
```

Open the [frontend](http://localhost:8501) or the [API](http://localhost:8080) in your browser. Run the following tests from the same container terminal.

### Run the History Test

Use a fresh test account if possible. The 30 analyses remain in its history. Run the test from the repository root in the Dev Container:

```bash
artillery run tests/load/history.yml
```

Check that the virtual user completed 30 uploads and 30 history reads without errors. The API sends the metrics to InfluxDB. Use the start and end times to [plot the run in Grafana](./section-02.md#history-response-size).

### Run the GUI Tests

Run the Playwright suite from the repository root in the Dev Container:

```bash
npm --prefix .devcontainer run gui-test
```

Playwright lists the results in the terminal. For failed tests, it keeps screenshots, videos and traces in `/tmp/playwright-artifacts/results`. Open the HTML report to review each test and its attachments:

```bash
npx playwright show-report /tmp/playwright-artifacts/report
```

### Run Other Tests in the Dev Container

Run the performance test:

```bash
npm --prefix .devcontainer run performance-test
```

Run the pAIguard moderation test, which uploads violent pictures and expects the backend to reject each with `422`:

```bash
npm --prefix .devcontainer run moderation-test
```

Run the rate-limit test, which sends enough requests to receive HTTP `429`:

```bash
npm --prefix .devcontainer run rate-limit-test
```

!!! info "Further reading"
	For details about the test scenarios, configuration, generated reports, and result evaluation, see the [tests README](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/README.md).

