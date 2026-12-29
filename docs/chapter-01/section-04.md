# Python Dev Containers

A Dev Container defines a reproducible, container-based development environment for a project. It can provide system tools, runtimes, editor integration, and setup commands in addition to Python dependencies, which is useful when development needs extend beyond a project-local Python environment.

## Applied Project

The applied project is [IrisLab CLI](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/README.md), an interactive command-line client for the IrisLab API that logs in through Keycloak in the browser. It lives in `clients/cli` in the [IrisLab monorepo](https://github.com/ValentinTwin1206/irislab-compose-project/tree/main). It is built on [Click](https://click.palletsprojects.com/) and [Requests](https://requests.readthedocs.io/) and packaged for APT installation. The shared Dev Container provides the system tools for Debian packaging and runs the services the CLI needs for local development.

## Dev Containers Environment Model

Dev Containers emerged in VS Code workflows in 2019 to make full development machines reproducible, not just Python package sets. The open [Development Containers Specification](https://containers.dev/implementors/spec/) generalizes this model beyond VS Code, with popular examples including JetBrains IDEs and GitHub Codespaces. Its most important building blocks are a `devcontainer.json` configuration file, a container image, optional Features and Templates, and lifecycle commands that prepare the workspace. 

Development environments combine two complementary layers. An ***OS Environment*** isolates processes, system libraries, and tools (containers, VMs, or microVMs). An ***Application Environment*** isolates a project's runtime and dependencies (Python's `venv` or `virtualenv`, or Conda for Python and non-Python packages). The layers can be combined, such as a `.venv` inside a Dev Container. A Dev Container configures the broader development setup—image, system packages, runtimes, editor extensions, lifecycle hooks, workspace, user, and setup commands—while the project manages its dependencies separately inside it.

| Capability | `venv` | Conda | Dev Containers |
| ---------- | ------ | ----- | -------------- |
| Project package isolation | ✅ | ✅ | ✅ |
| Pinned Python version | ❌ | ✅ | ✅ |
| Non-Python runtime packages | ❌ | ✅ | ✅ |
| OS-level libraries | ❌ | ❌ | ✅ |
| Tools and compiler dependencies | ❌ | Limited | ✅ |
| Editor extensions and workspace settings | ❌ | ❌ | ✅ |
| CI environment parity | ❌ | ❌ | ✅ |

### When to Use Dev Containers?

Dev Containers are a strong fit for machine-learning, data-science, and scientific-computing projects, native-extension and systems projects, and applications using databases, browser automation, or multiple runtimes. They are also a strong choice when a project depends on other systems, such as Keycloak or an API. *(Docker) Compose* can start those services alongside the development container, making it straightforward to scaffold, debug, and test the integrated system. These projects often need system libraries, compilers, command-line tools, and fixed runtime versions in addition to Python packages. Defining them in the container image and Dev Container configuration makes onboarding reproducible and keeps local development aligned with CI.

### Tradeoffs

#### Pros

- ✅ Reproduces the operating system, tools, and project setup.
- ✅ Minimizes host machine dependencies.
- ✅ Simplifies native toolchains and multi-runtime setups.

#### Cons

- ⚠️ Heavier than plain `venv` or Conda workflows because the boundary is an entire containerized machine.
- ⚠️ Depends on container tooling and editor integration, which adds setup overhead.
- ⚠️ Build, startup, and image maintenance costs are higher than interpreter-only workflows.
- ⚠️ This project uses Linux containers, so Windows hosts need Docker configured to run Linux containers.

### Install Dev Containers

The `devcontainer` CLI offers an IDE-independent way to create and manage Dev Containers on Linux, macOS, or Windows. For IrisLab, install Docker Desktop or Docker Engine with Docker Compose 2.38 or newer, and allow about 20 GB of free disk space for the stack. If you use [Visual Studio Code](https://code.visualstudio.com/docs/devcontainers/containers) with the [Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers), you can skip the standalone CLI installation. The tabs below explain how to install the CLI on each platform.

=== "Linux (Debian-based)"

	Use the official install script. It downloads the Dev Containers CLI together with a bundled Node.js runtime, so no separate `node` or `npm` installation is required:

	```bash
	curl -fsSL https://raw.githubusercontent.com/devcontainers/cli/main/scripts/install.sh | sh
	export PATH="$HOME/.devcontainers/bin:$PATH"
	```

	Check that the CLI is available:

	```bash
	devcontainer --version
	```

=== "Windows"

	Install Node.js LTS with Windows Package Manager, then install the Dev Containers CLI with npm:

	```powershell
	winget install OpenJS.NodeJS.LTS
	npm install -g @devcontainers/cli
	```

	Check that the CLI is available:

	```powershell
	devcontainer --version
	```

=== "macOS"

	Use the official install script. It supports both Intel and Apple Silicon Macs and installs the Dev Containers CLI together with a bundled Node.js runtime:

	```bash
	curl -fsSL https://raw.githubusercontent.com/devcontainers/cli/main/scripts/install.sh | sh
	export PATH="$HOME/.devcontainers/bin:$PATH"
	```

	Check that the CLI is available:

	```bash
	devcontainer --version
	```

### Environment Layout

#### Environment Definition

The Dev Container environment is defined by a `.devcontainer/devcontainer.json` file and, when needed, a `Dockerfile`, Features, or Templates. The configuration describes how to build the image, mount the workspace, declare editor support, and prepare the development environment. The `devcontainer.json` file is the central configuration file that tells a compatible IDE or CLI how to build and start the development container. The CLI handles the container, Features, and lifecycle commands, while an IDE integration handles IDE-specific customizations such as extensions and plugins.

IrisLab shares one development image across all components. The default [`.devcontainer/devcontainer.json`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/devcontainer.json) is for local source development. Choose the [full-stack configuration](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/integration/devcontainer.json) when you also need Compose to start the API and frontend:

```json
{
  "name": "IrisLab (local development)",
  "dockerComposeFile": "../compose.yml",
  "service": "devcontainer",
  "workspaceFolder": "/workspace",
  "initializeCommand": "sh \"${localWorkspaceFolder}/.devcontainer/initializeCmd.sh\"",
  "postCreateCommand": "sh .devcontainer/postCreateCmd.sh",
  "runServices": [
    "devcontainer",
    "mongodb",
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
        "ms-playwright.playwright",
        "ms-python.python",
        "charliermarsh.ruff",
        "gruntfuggly.todo-tree"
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
      "label": "Backend (source)",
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
    },
    "8765": {
      "label": "IrisLab CLI login callback",
      "onAutoForward": "silent"
    }
  },
  "remoteEnv": {
    "IRIS_API_URL": "http://localhost:8080"
  },
  "remoteUser": "vscode",
  "overrideCommand": false
}
```

- `name`: Gives the development environment a display name in compatible tools.
- `dockerComposeFile`: Points to the root [`compose.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/compose.yml), which defines the development container and the services it works with.
- `service`: Selects `devcontainer` as the service the CLI and editor connect to.
- `runServices`: Starts the development container, MongoDB, Keycloak with PostgreSQL, and monitoring. The full-stack configuration also builds and starts the API and frontend from the checkout.
- `workspaceFolder`: Opens the full repository at `/workspace` inside the container.
- `customizations`: Lists extensions for VS Code to install in the container.
- `initializeCommand`: Runs on the host before Compose starts, creating missing `.env` and Streamlit `secrets.toml` file.
- `postCreateCommand`: Runs the [post-create script](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/postCreateCmd.sh), which installs the Node.js test dependencies and links `node_modules` into `/workspace`.
- `forwardPorts`: Identifies ports for compatible tools to forward. Compose defines the actual host port bindings for the stack.
- `remoteEnv`: Points Dev Container sessions at the API when it runs from source in the same container.
- `remoteUser`: Selects the base image's `vscode` account for terminals, tools, and lifecycle commands.

##### Container image

The development [`Dockerfile`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/Dockerfile) defines the shared tools, runtimes, and user account for the container. `devcontainer.json` configures editor integration and lifecycle commands.

```dockerfile
# DEVELOPMENT IMAGE:
#   - uses the Ubuntu Dev Containers base image
#   - includes Python, C/C++, and Debian packaging tools
#   - installs Micromamba, uv, and Node.js with its bundled npm
#   - includes uv, Playwright, Artillery, and Bats for project testing
#   - includes D-Bus and GNOME Keyring tools for Linux Secret Service credentials
#   - supports `add-apt-repository` so the IrisLab CLI can be installed from Launchpad
#   - runs editor terminals and workspace commands as vscode
#
# VERSION HANDLING:
#   Versions are maintained in 'versions.env' catalog. Direct builds of this
#   Dockerfile builds must pass:
#       --build-arg UV_VERSION=<version>
#       --build-arg MICROMAMBA_VERSION=<version>
#
# # # # # # # # # # #
ARG UV_VERSION
FROM ghcr.io/astral-sh/uv:${UV_VERSION} AS uv-bin

#
# BASE IMAGE
# # # #
FROM mcr.microsoft.com/devcontainers/base:ubuntu26.04 AS devcontainer

SHELL ["/bin/bash", "-o", "pipefail", "-c"]
USER root

# Global definition of the default username for the container.
ARG USERNAME=vscode

# Pass optional proxy settings to build-time package downloads.
ARG HTTP_PROXY
ARG HTTPS_PROXY
ARG NO_PROXY
ENV HTTP_PROXY=${HTTP_PROXY}
ENV HTTPS_PROXY=${HTTPS_PROXY}
ENV NO_PROXY=${NO_PROXY}

# Keep Playwright browsers outside the workspace node_modules directory.
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
ENV NODE_USE_SYSTEM_CA=1
ENV REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt

# Install native build, Debian packaging, Python, and system test tools.
# software-properties-common provides `add-apt-repository`, and gnupg lets it
# import the Launchpad signing key, so the IrisLab CLI can be installed with:
#   sudo add-apt-repository ppa:valentintwin1206/ppa
#   sudo apt-get install irislab-cli
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bats \
        bats-assert \
        bats-file \
        bats-support \
        build-essential \
        ca-certificates \
        cmake \
        curl \
        dbus-daemon \
        dbus-x11 \
        debhelper \
        devscripts \
        dnsutils \
        dpkg-dev \
        dput \
        git \
        gnome-keyring \
        gnupg \
        libgl1 \
        libglib2.0-0t64 \
        libportaudio2 \
        libsecret-tools \
        ninja-build \
        pkg-config \
        python3 \
        python3-dev \
        python3-pip \
        python3-venv \
        software-properties-common \
        unzip \
        zip \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js from NodeSource. The package bundles the matching npm and npx.
ARG NODE_VERSION=24.x
RUN mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
        | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODE_VERSION} nodistro main" \
        > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update \
    && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# Copy architecture-specific uv binaries from the official uv image.
COPY --from=uv-bin /uv /uvx /usr/local/bin/

# Install the shared Python and Conda workflow tools. Named environments and
# package caches live in the developer's home directory.
ARG TARGETARCH
ARG MICROMAMBA_VERSION
RUN if [ "${TARGETARCH}" = "amd64" ]; then \
        MICROMAMBA_ARCH="linux-64"; \
    elif [ "${TARGETARCH}" = "arm64" ]; then \
        MICROMAMBA_ARCH="linux-aarch64"; \
    else \
        echo "Unsupported architecture: ${TARGETARCH}" >&2; \
        exit 1; \
    fi \
    && curl -fsSL "https://micro.mamba.pm/api/micromamba/${MICROMAMBA_ARCH}/${MICROMAMBA_VERSION}" \
        | tar -xvj -C /tmp bin/micromamba \
    && install -m 0755 /tmp/bin/micromamba /usr/local/bin/micromamba \
    && rm -rf /tmp/bin

# Configure Micromamba to use the developer's home directory
# for environments and package caches.
ENV MAMBA_ROOT_PREFIX=/home/${USERNAME}/.local/share/conda \
    MAMBA_ENVS_DIRS=/home/${USERNAME}/.local/share/conda/envs \
    MAMBA_PKGS_DIRS=/home/${USERNAME}/.cache/conda/pkgs \
    UV_LINK_MODE=copy

# Create writable directories for Micromamba, uv and developer tools.
RUN mkdir -p \
        /home/${USERNAME}/.local/share/conda/envs \
        /home/${USERNAME}/.cache/conda/pkgs \
        /home/${USERNAME}/.cache/uv \
        /home/${USERNAME}/.local/bin \
    && chown -R ${USERNAME}:${USERNAME} \
        /home/${USERNAME}/.local \
        /home/${USERNAME}/.cache

# Install Playwright and Artillery globally. Match the Playwright
# version in package-lock.json so the local workspace can use the
# browser binaries.
ARG PLAYWRIGHT_VERSION=1.62.1
ARG ARTILLERY_VERSION=2.0.34
RUN PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm install -g \
        "@playwright/test@${PLAYWRIGHT_VERSION}" "artillery@${ARTILLERY_VERSION}"

# Opt in to Chromium and its system dependencies with
# INSTALL_PLAYWRIGHT_BROWSERS=1 in .env or the Integration workflow.
ARG INSTALL_PLAYWRIGHT_BROWSERS
RUN if [ "${INSTALL_PLAYWRIGHT_BROWSERS:-}" = "1" ]; then \
        playwright install --with-deps chromium \
        && chown -R ${USERNAME}:${USERNAME} "$PLAYWRIGHT_BROWSERS_PATH" \
        && rm -rf /var/lib/apt/lists/*; \
    fi

# Set up the workspace and use the base image's vscode account.
USER ${USERNAME}
WORKDIR /workspace

# Prefer project-local Node.js tools when present.
ENV PATH=/workspace/node_modules/.bin:/home/${USERNAME}/.local/bin:$PATH

# Confirm the test tools are available in the final image.
RUN bats --version \
    && micromamba --version \
    && uv --version \
    && python3 --version \
    && cmake --version \
    && node --version \
    && npm --version \
    && playwright --version \
    && artillery --version \
    && command -v dpkg-buildpackage debuild dput \
    && command -v add-apt-repository \
    && command -v dbus-run-session dbus-launch gnome-keyring-daemon secret-tool

EXPOSE 9323

CMD ["sleep", "infinity"]
```
!!! warning "Keep project setup commands out of the `Dockerfile`"
	The shared image is built from `.devcontainer/` before the repository is mounted. Install shared system tools in the image, use [lifecycle commands](#lifecycle-commands) for shared workspace setup, and synchronize Python dependencies from the component directory you are working on.

##### Lifecycle commands

Dev Containers support several lifecycle hooks that run at different points in the environment startup flow:

```mermaid
flowchart LR
	A[Create container with workspace mount] --> B[Start container]
	B --> C[postCreateCommand on first creation]
	C --> E[postStartCommand]
	E --> F[Attach IDE]
	F --> G[postAttachCommand]
	classDef lifecycle fill:#dbeafe,stroke:#2563eb,stroke-width:1.5px,color:#0f172a;
	class A,B,C,E,F,G lifecycle;
```

- `postCreateCommand`: runs once after the container is created and the project has been mounted into `workspaceFolder`. It is typically used to create the project environment and install dependencies with commands such as `uv venv --clear && uv sync --group dev` or `npm install`.
- `postStartCommand`: runs each time the container starts, including later restarts. It is useful for repeatable startup tasks such as launching a local service or refreshing a development process.
- `postAttachCommand`: runs each time the IDE attaches to the running container, including later reconnects. It is useful for editor-session setup tasks that should happen after the development environment is ready for interaction.

#### Key Directories and Files

The [repository layout](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/README.md#repository-layout) separates the shared development configuration from the dependencies and source code of each component:

```text
irislab-compose-project/
├── .devcontainer/
│   ├── devcontainer.json
│   ├── Dockerfile
│   ├── integration/devcontainer.json
│   └── postCreateCmd.sh
├── clients/
│   └── cli/
│       ├── debian/
│       ├── src/irislab_cli/
│       ├── tests/
│       ├── pyproject.toml
│       └── uv.lock
├── ...
├── .env.example
└── compose.yml
```

- `.devcontainer/`: Defines the shared development workspace.
    - `devcontainer.json`: Configures the Dev Container.
    - `integration/devcontainer.json`: Starts the full stack for integration work.
    - `Dockerfile`: Defines its Linux-based development image.
- `clients/cli/`: Contains the CLI sources, unit tests, uv environment files, and Debian packaging metadata.
- `compose.yml`: Defines the development stack and publishes the CLI's browser callback at `127.0.0.1:8765` on the host. In full-stack mode, the CLI reaches the API at `http://backend:8080` inside the Compose network.

## Development Workflow

### Create the Environment

The Dev Container is configured to start the IrisLab Stack directly. Its development-tool versions, including `uv`, Micromamba, etc., are defined in the root `versions.env` file and loaded into the container by `compose.yml`. To start the environment, use the Dev Containers CLI from a host terminal or open it in VS Code.

=== "Dev Containers CLI"

    From the repository root on the host, start the full stack and open a shell:

    ```bash
    devcontainer up --workspace-folder . --config .devcontainer/integration/devcontainer.json
    devcontainer exec --workspace-folder . --config .devcontainer/integration/devcontainer.json bash
    ```

    In the container shell, move into the CLI project:

    ```bash
    cd /workspace/clients/cli
    ```

=== "VS Code"

    Install the *Dev Containers extension* and open the `irislab-compose-project` root folder. Run **Dev Containers: Reopen in Container** and select **IrisLab (full stack)**. When the workspace opens, start an integrated terminal and move into the CLI project:

    ```bash
    cd /workspace/clients/cli
    ```

From that directory in either tab, use the checked-in lockfile to create the CLI's `.venv` and install the project and its development dependencies:

```bash
uv sync --locked --all-extras
```

### Add Additional Packages

=== "Python dependencies"

    To add an additional package to an `uv`-managed project, run this command from the project directory. It records `mypy` in the `dev` dependency group and updates the lockfile and environment:

    ```bash
    uv add --dev mypy
    ```

    The CLI's [`pyproject.toml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/pyproject.toml) already lists `mypy` in its `dev` group, so after syncing the checkout you can run it directly:

    ```bash
    uv run --no-sync python -m mypy
    ```

=== "System tools"

	Install operating-system packages inside the container:

	```bash
	sudo apt-get update
	sudo apt-get install -y {package-name}
	```

	Use `apt` for tools or libraries that belong to the operating system. Interactive installs are lost when the Dev Container is rebuilt. For shared tools that should survive a rebuild, add them to [`.devcontainer/Dockerfile`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/Dockerfile) and rebuild the Dev Container.

### Run the Project

Run the console script defined in the `[project.scripts]` table of the [`pyproject.toml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/pyproject.toml) and installed by `uv sync` from `/workspace/clients/cli`. Compose starts both Keycloak and the IrisLab API, sets the CLI's API URL to `http://backend:8080` inside the Compose network, and publishes the browser callback at `127.0.0.1:8765` on the host. If the CLI prints a Keycloak sign-in URL, open it in your host browser:

```bash
uv run --no-sync irislab-cli
```

### Inspect the Environment

From `/workspace/clients/cli`, run these commands to check the current workspace directory, container user and IDs, and the Python interpreter on the shell's `PATH`:

```bash
pwd
whoami
id
which python3
python3 --version
```

Compare the project interpreter selected by `uv` with the `python3` on your shell's `PATH`. They usually report the same Python version, but can differ if `uv` selected another interpreter. The commands below also show the project interpreter's path and its base Python prefix:

```bash
uv run --no-sync python --version
uv run --no-sync python -c 'import sys; print(sys.executable); print(sys.base_prefix)'
```

Display the active Dev Container configuration from the mounted workspace:

```bash
cat /workspace/.devcontainer/devcontainer.json
```

### Quality Gates

After syncing the CLI environment, lint with Ruff, type-check with mypy, run the tests, and verify that the package builds. The [CI quality gates](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/scripts/quality-gates.sh) run the same checks. You can use either Dev Container configuration for these checks.

=== "Via Terminal"

    Activate the CLI environment from the component directory:

    ```bash
    cd /workspace/clients/cli
    source .venv/bin/activate
    ```

    Lint the CLI code with Ruff to catch common Python errors:

    ```bash
    ruff check .
    ```

    Check that the CLI source uses types consistently with mypy:

    ```bash
    mypy
    ```

    Run the CLI test suite with pytest:

    ```bash
    pytest
    ```

    Verify that the Python distribution for the CLI builds successfully:

    ```bash
    uv build
    ```

=== "Via Poe"

    From the repository root, activate the CLI environment:

    ```bash
    cd /workspace
    source clients/cli/.venv/bin/activate
    ```

    Run linting, type checking, tests, and the Python package build together with the task defined in the root `pyproject.toml`:

    ```bash
    uvx --from poethepoet==$POETHEPOET_VERSION poe -e simple gates-cli
    ```
