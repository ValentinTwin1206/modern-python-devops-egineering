# Testing

## Applied Project

This section builds on the previous [section](./section-02.md) by adding a Dev Container as another project component. Dev Containers were first introduced in [Chapter 01, Section 04](../../chapter-01/section-04.md) as a way to provide a reproducible development environment. Here, the container includes the heavier configuration and tooling needed to test the complete application stack in a more realistic, end-to-end environment. 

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

**docker-compose.yaml**

The `devcontainer` service is assigned to the `dev` profile; the API, frontend, databases, and monitoring services use the `prod` profile. Both profiles use the same project `.env` file and are not enabled together automatically. Selecting `dev` directly starts only the Dev Container. Its `runServices` list below controls which supporting services VS Code starts when it bootstraps the Dev Container. The container reaches the published Keycloak port through the Compose gateway (`extra_hosts`) and receives test credentials from `.env`.

```yaml
services:
  devcontainer:
    profiles: [dev]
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

	...

```

**Dockerfile**

The Dev Container image uses Microsoft's JavaScript and Node.js image on Debian Trixie. It installs `irislab-cli` from the signed Cloudsmith Ubuntu Noble APT repository. It also installs Bun, Playwright, and Artillery.

```dockerfile
FROM mcr.microsoft.com/devcontainers/javascript-node:24-trixie

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG HTTP_PROXY
ARG HTTPS_PROXY
ARG NO_PROXY
ENV HTTP_PROXY=${HTTP_PROXY}
ENV HTTPS_PROXY=${HTTPS_PROXY}
ENV NO_PROXY=${NO_PROXY}
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

USER root
RUN apt-get update && apt-get upgrade -y \
  && apt-get install -y bats bats-support bats-assert bats-file dnsutils ca-certificates curl gnupg \
	&& rm -rf /var/lib/apt/lists/*

# TODO: use prefix dev !!!!!!!!!!!!!!!!!!!
RUN curl -fsSL https://dl.cloudsmith.io/public/pravi-brothers/modern-python-engineering/gpg.key \
  | gpg --dearmor -o /usr/share/keyrings/cloudsmith-repository.gpg \
  && printf 'Types: deb\nURIs: https://dl.cloudsmith.io/public/pravi-brothers/modern-python-engineering/deb/ubuntu\nSuites: noble\nComponents: main\nSigned-By: /usr/share/keyrings/cloudsmith-repository.gpg\n' \
  > /etc/apt/sources.list.d/cloudsmith.sources \
  && apt-get update \
  && apt-get install -y --no-install-recommends irislab-cli \
  && rm -rf /var/lib/apt/lists/*

RUN curl -kfsSL https://bun.com/install \
	| sed 's/curl --fail/curl --insecure --fail/' \
	| bash \
	&& cp /root/.bun/bin/bun /usr/local/bin/bun \
	&& cp /root/.bun/bin/bunx /usr/local/bin/bunx

RUN mkdir -p /ms-playwright \
	&& npm install -g @playwright/test@1.58.0 artillery \
	&& apt-get update \
	&& npx playwright install --with-deps \
	&& chown -R node:node /ms-playwright

USER node
WORKDIR /workspace
ENV PATH=/workspace/node_modules/.bin:$PATH

EXPOSE 9323
CMD ["sleep", "infinity"]
```

!!! info "bats-core"
	[Bats-core](https://bats-core.readthedocs.io/en/stable/) is a Bash-based testing framework for writing and running automated tests. It is installed in the Dockerfile, but its use is outside the scope of this section.

**devcontainer.json**

The `devcontainer.json` file connects the development container to the existing Docker Compose application. `service` selects the container VS Code attaches to; `runServices` explicitly lists the supporting services to start during bootstrap. This starts the test stack even though its services belong to the `prod` profile. Port `8765` is forwarded for the CLI's browser-login callback.

```json
{
  "name": "Iris Analysis DevContainer",
  "dockerComposeFile": ["../docker-compose.yml"],
  "service": "devcontainer",
  "workspaceFolder": "/workspace",
  "postCreateCommand": "npm ci",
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
  "customizations": {
    "vscode": {
      "extensions": [
        "ms-azuretools.vscode-docker",
        "ms-playwright.playwright"
      ]
    }
  },
  "forwardPorts": [
    8080,
    8501,
    8081,
    8086,
    3001,
    8765
  ],
  "portsAttributes": {
    "8080": {
      "label": "Backend",
      "onAutoForward": "silent"
    },
    "8501": {
      "label": "Frontend",
      "onAutoForward": "silent"
    },
    "8081": {
      "label": "Keycloak",
      "onAutoForward": "silent"
    },
    "8086": {
      "label": "InfluxDB",
      "onAutoForward": "silent"
    },
    "3001": {
      "label": "Grafana",
      "onAutoForward": "silent"
    }
  },
  "remoteUser": "node",
  "overrideCommand": false
}
```

To start services directly from a terminal, choose a profile:

```bash
docker compose --env-file .env --profile dev up --build -d # only the Dev Container
docker compose --env-file .env --profile prod up -d # application stack, without Dev Container
```

!!! info "Bootstrap selection"
  In a Dev Container setup, edit `runServices` to choose which services Compose starts with the container. `runServices` lists service names, not profile names. Use Compose `--profile` when starting the stack directly from a terminal. The configured list starts supporting services from the `prod` profile alongside the Dev Container.

The installed `irislab-cli` authenticates with Keycloak and calls the backend without the Streamlit frontend. Run `irislab-cli` in the Dev Container terminal; see the [CLI README](../../projects/proj4_irislab_cli/README.md) for usage.

## End-To-End Testing 

### Playwright

[Playwright](https://playwright.dev/) is an end-to-end testing framework for automating browsers and verifying web applications from a user's perspective. It supports Chromium, Firefox, and WebKit through one consistent API.

All browser-testing tools are provided inside the Dev Container: its Dockerfile installs Bun and bunx *(L34-L38)*, then Playwright, Artillery, browser binaries, and required system dependencies *(L41-L46)*. 

The project's [browser test](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/e2e/app.spec.js) verifies the OIDC login flow: it opens Streamlit, follows the redirect to Keycloak, signs in, checks the dashboard upload and the account section, and signs out again.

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

The `page` fixture provides an isolated browser page. `page.goto('/')` uses the frontend base URL from the [Playwright configuration](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/playwright.config.js). Compose supplies the test credentials through environment variables; missing credentials fail the test immediately. The snippet is shortened; the full test also checks that the selected image is not previewed and that the account section is pinned to the bottom of the sidebar.

!!! info "Playwright"
	See the [README](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/README.md) for more details about Playwright and the project configuration.

### Artillery

[Artillery](https://www.artillery.io/) is a load-testing tool for measuring how an application behaves when it receives requests from many concurrent users. It helps identify performance bottlenecks, high error rates, and slow response times before they affect users in production.

Artillery tests are configured in YAML. The `config` section sets the target and the load phases, while `scenarios` define what each virtual user does. With the Playwright engine, a virtual user runs a real browser journey written in JavaScript:

```yaml
config:
  target: "http://backend:8080"

  # Three virtual users start within 10 seconds; each runs the journey once.
  phases:
    - name: "Concurrent users"
      duration: 10
      arrivalCount: 3

  # Number of images each virtual user uploads.
  variables:
    uploads: 20

  engines:
    playwright:
      launchOptions:
        args:
          - --disable-dev-shm-usage
          # Artillery does not load playwright.config.js, so mirror its host mapping.
          - "--host-resolver-rules=MAP localhost 172.30.0.1, MAP keycloak.localhost 172.30.0.1"
  processor: "./helpers/performance-flow.cjs"

  # Fail the run if any virtual user fails.
  plugins:
    ensure:
      conditions:
        - expression: "vusers.failed == 0"

scenarios:
  - name: "Keycloak login, image analysis, and history"
    engine: playwright
    testFunction: runAnalysisJourney
```

Three virtual users each sign in through Keycloak and upload 20 iris images, reading the analysis history after every upload. Artillery reports the duration of the login, upload, and history steps, so slow requests become visible.

!!! info "Artillery"
	For more details on running and interpreting the tests, see the [README](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/README.md).

## Development Workflow

### Create the Environment

The project can be started from VS Code using the `devcontainer.json` configuration. It builds the development container and starts it together with the backend and frontend services defined in Docker Compose.

1. **Install the prerequisites.** Install Docker and the [Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) for VS Code. Make sure Docker is running.

2. **Open the project.** In VS Code, select **File > Open Folder** and open the project folder. The folder contains `.devcontainer/devcontainer.json` and the referenced `docker-compose.yml` file.

3. **Start the container.** Open the Command Palette with **Ctrl+Shift+P** or **Cmd+Shift+P**, then run **Dev Containers: Reopen in Container**. VS Code builds the image and starts all services listed in `runServices`. The first build may take several minutes because Playwright browsers are installed.

4. **Use the application.** Open `http://localhost:8501` for the frontend or `http://localhost:8080` for the backend. To verify the tools, open a VS Code terminal and run:

	```bash
	bunx playwright --version
	artillery --version
	```

Use **Dev Containers: Reopen Folder Locally** to leave the container. After changing the Dockerfile or `devcontainer.json`, use **Dev Containers: Rebuild Container**.


### Run tests in the Dev Container

After opening the project in the Dev Container, run these commands from the project root. All services from `runServices` should be running.

Run the browser-based tests:

```bash
bun run gui-test
```

Run the performance test:

```bash
bun run performance-test
```

Run the pAIguard moderation test, which uploads violent pictures and expects the backend to reject each with `422`:

```bash
bun run moderation-test
```

Run the rate-limit test, which sends enough requests to receive HTTP `429`:

```bash
bun run rate-limit-test
```

!!! info "Further reading"
	For details about the test scenarios, configuration, generated reports, and result evaluation, see the [tests README](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/tests/README.md).

