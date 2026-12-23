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

The [Compose configuration](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/compose.yml) connects the `devcontainer` service to the application network. The tests call the API at `http://backend:8080`. Chromium uses the Compose gateway to reach the same login URLs as your browser.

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

The [Dockerfile](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/Dockerfile) installs Node.js, Playwright and Artillery. Set `INSTALL_PLAYWRIGHT_BROWSERS=1` before building to include Chromium and its system dependencies.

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

## End-To-End Testing 

### Playwright

[Playwright](https://playwright.dev/) is an end-to-end testing framework for automating browsers and verifying web applications from a user's perspective. It supports Chromium, Firefox, and WebKit through one consistent API.

The project's [browser tests](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/e2e/app.spec.mjs) cover login, analysis and reference colors. This short example combines login, file selection and logout.

```javascript
import { test, expect } from '@playwright/test';
import { fileURLToPath } from 'url';

const SAMPLE_IMAGE = fileURLToPath(new URL('../samples/blue-eyes.png', import.meta.url));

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

  // Back in Streamlit: the dashboard hero contains the upload.
  const hero = page.locator('.st-key-iris-hero');
  const startButton = hero.getByRole('button', { name: /Start analysis/ });
  await expect(startButton).toBeDisabled();
  await hero.locator('input[type="file"]').setInputFiles(SAMPLE_IMAGE);
  await expect(startButton).toBeEnabled();

  // The account section in the sidebar shows the user; sign out returns to the login screen.
  const sidebarFooter = page.getByTestId('stSidebar').locator('.st-key-sidebar-footer');
  await expect(sidebarFooter.getByText(username, { exact: true })).toBeVisible();
  await sidebarFooter.getByRole('button', { name: /Sign out/ }).click();
  await expect(page.getByRole('button', { name: /Sign out/ })).toHaveCount(0);
});
```

The `page` fixture provides an isolated browser page. `page.goto('/')` uses the frontend base URL from the [Playwright configuration](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/playwright.config.mjs). Compose supplies the test credentials through environment variables.

!!! info "Playwright"
	See the [README](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/README.md) for more details about Playwright and the project configuration.

### Artillery

[Artillery](https://www.artillery.io/) is a load-testing tool for measuring how an application behaves when it receives requests from many concurrent users. It helps identify performance bottlenecks, high error rates, and slow response times before they affect users in production.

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

`runAnalysisJourney` signs in through Keycloak once. With `fixedSample: 1`, it uploads `blue-eyes.png` with a new filename each time, then checks that the filename appears in the history. The one-second phase controls when the user starts, not how long the test runs.

!!! info "Artillery"
	For more details on running and interpreting the tests, see the [README](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/README.md).

## Development Workflow

### Create the Environment

The project can be started from VS Code using the `devcontainer.json` configuration. It builds the development container and starts it together with the backend and frontend services defined in Docker Compose.

1. **Install the prerequisites.** Install Docker and the [Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) for VS Code. Make sure Docker is running.

2. **Open the project.** Open `irislab-compose-project` and complete [test preparation](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/README.md#preparation), including the browser flag and test credentials.

3. **Start the container.** Run **Dev Containers: Reopen in Container** and select **IrisLab (CI)**. VS Code starts the services in `runServices`.

4. **Use the application.** Open `http://localhost:8501` for the frontend or `http://localhost:8080` for the backend. To verify the tools, open a VS Code terminal and run:

	```bash
  npx playwright --version
	artillery --version
	```

Use **Dev Containers: Reopen Folder Locally** to leave the container. After changing the Dockerfile or `devcontainer.json`, use **Dev Containers: Rebuild Container**.


### Run the History Test

Use a fresh test account if possible. The 30 analyses remain in its history. Run the test from the repository root in the Dev Container:

```bash
artillery run tests/load/history.yml
```

Check that the virtual user completed 30 uploads and 30 history reads without errors. The API sends the metrics to InfluxDB. Use the start and end times to [plot the run in Grafana](./section-02.md#history-response-size).

### Run Other Tests in the Dev Container

After opening the project in the Dev Container, run these commands from the project root. All services from `runServices` should be running.

Run the browser-based tests:

```bash
npm --prefix .devcontainer run gui-test
```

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

