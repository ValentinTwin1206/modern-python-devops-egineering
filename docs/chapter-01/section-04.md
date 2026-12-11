# Python Dev Containers

This page explains how a Dev Container turns a Python project environment into a complete editor-backed development environment.

## Applied Project

The applied project is `IrisLab CLI`, an interactive command-line client for the IrisLab API that logs in through Keycloak in the browser. It is built on [Click](https://click.palletsprojects.com/) and [Requests](https://requests.readthedocs.io/) and packaged for APT installation. This makes it a good fit for Dev Containers because Debian packaging and signing require system tools alongside the Python development environment.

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
- ⚠️ Centered on Linux containers, so Windows environments are not supported.

### Install Dev Containers

The `devcontainer` CLI offers an IDE-independent way to create and manage Dev Containers on Linux, macOS, or Windows; you need a supported container runtime, such as Docker or Podman, and network access to download images and dependencies. IDEs also provide built-in integrations, including [Visual Studio Code](https://code.visualstudio.com/docs/devcontainers/containers) and [JetBrains IDEs](https://www.jetbrains.com/help/idea/connect-to-devcontainer.html). The tabs below explain how to install the CLI on each platform.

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

```json
{
    "name": "Python Dev Container",
    "dockerComposeFile": "compose.yml",
    "service": "irislab-cli",
    "build": {
        "args": {
            "HOST_UID": "${localEnv:UID:1000}",
            "HOST_GID": "${localEnv:GID:1000}"
        }
    },
    "runServices": [
        "irislab-cli",
        "irislab-api",
        "mongodb",
        "keycloak"
    ],
    "workspaceFolder": "/workspaces/modern-python-engineering/projects/proj4_irislab_cli",
    "customizations": {
        "vscode": {
            "extensions": [
                "ms-python.python",
                "ms-python.vscode-pylance",
                "charliermarsh.ruff"
            ],
            "settings": {
                "python.defaultInterpreterPath": "${containerWorkspaceFolder}/.venv/bin/python",
                "python.terminal.activateEnvironment": true
            }
        },
        "jetbrains": {
            "plugins": [
                "Python"
            ]
        }
    },
    "postCreateCommand": "uv venv --clear --python 3.14 && uv sync --group dev",
    "remoteUser": "alice"
}
```

- `name`: Gives the development environment a display name in compatible tools.
- `dockerComposeFile`: Points to the *(Docker) Compose* file (`compose.yml`) that defines the development container and supporting services: Keycloak for OIDC, MongoDB for API persistence, and the published `irislab-api:0.0.2` image.
- `service`: Selects `irislab-cli` as the service VS Code attaches to.
- `runServices`: Starts the CLI, API, MongoDB, and Keycloak services.
- `workspaceFolder`: Sets the path where the project is opened inside the container.
- `customizations`: Declares IDE-specific configuration for integrations that support it. 
- `postCreateCommand`: Clears any stale mounted environment, creates a project-local `.venv`, and installs the project and development dependencies with `uv` after the workspace is mounted.
- `remoteUser`: Selects `alice` for terminals, tools, and lifecycle commands. The Dockerfile creates this account with the host UID/GID so lifecycle commands can modify files in the bind-mounted workspace.

##### Container image

The `Dockerfile` defines the content of the container image, such as preinstalled system tools, users, shells, and permissions, while `devcontainer.json` controls how the IDE integrates with that image and which lifecycle commands to run.

```dockerfile
# DEVELOPMENT IMAGE:
#   - uses the Ubuntu Dev Containers base image
#   - installs uv and Python 3 virtual-environment tooling
#   - installs the Debian packaging tools used by scripts/build-source.sh
#   - runs editor terminals and lifecycle commands as alice
# # # # # # # # # # #
FROM mcr.microsoft.com/devcontainers/base:ubuntu-26.04

# Avoid interactive APT prompts during image build.
ENV DEBIAN_FRONTEND=noninteractive

# Put user-level tools installed by uv on PATH.
ENV PATH="/home/alice/.local/bin:${PATH}"

COPY --from=ghcr.io/astral-sh/uv:0.13.3 /uv /uvx /usr/local/bin/

# Install Python and the Debian packaging, signing, and upload tools.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        coreutils \
        curl \
        debhelper \
        devscripts \
        dpkg-dev \
        git \
        gpg \
        gpg-agent \
        dput \
        python3-pip \
        python3 \
        python3-venv \
        sudo \
    && rm -rf /var/lib/apt/lists/*

# Keep the base image's host-mapped UID/GID while using the project's alice name.
USER root
ARG HOST_UID=1000
ARG HOST_GID=1000
RUN existing_user="$(getent passwd "${HOST_UID}" | cut -d: -f1)" \
    && if [ -n "${existing_user}" ] && [ "${existing_user}" != alice ]; then \
        userdel --remove "${existing_user}"; \
    fi \
    && group_name="$(getent group "${HOST_GID}" | cut -d: -f1)" \
    && if [ -z "${group_name}" ]; then \
        groupadd --gid "${HOST_GID}" alice; \
        group_name=alice; \
    fi \
    && useradd --uid "${HOST_UID}" --gid "${group_name}" \
        --create-home --shell /bin/bash --groups sudo alice \
    && printf 'alice ALL=(root) NOPASSWD:ALL\n' > /etc/sudoers.d/alice \
    && chmod 0440 /etc/sudoers.d/alice \
    && chown -R alice:"${group_name}" /home/alice

# Keep the final image user aligned with devcontainer.json.
USER alice
```

!!! warning "Keep project setup commands out of the `Dockerfile`"
	The image is built before the repository is mounted, so project files are not available during the image build and the workspace mount would hide them later. Put commands that install or update project dependencies in `postCreateCommand` inside `devcontainer.json`, as described in [Lifecycle commands](#lifecycle-commands).

##### Lifecycle commands

Dev Containers support several lifecycle hooks that run at different points in the environment startup flow:

```mermaid
flowchart LR
	A[Create container] --> B[Mount workspace]
	B --> C[postCreateCommand]
	C --> D[Start container]
	D --> E[postStartCommand]
	E --> F[Attach IDE]
	F --> G[postAttachCommand]
	classDef lifecycle fill:#dbeafe,stroke:#2563eb,stroke-width:1.5px,color:#0f172a;
	class A,B,C,D,E,F,G lifecycle;
```

- `postCreateCommand`: runs once after the container is created and the project has been mounted into `workspaceFolder`. It is typically used to create the project environment and install dependencies with commands such as `uv venv --clear && uv sync --group dev` or `npm install`.
- `postStartCommand`: runs each time the container starts, including later restarts. It is useful for repeatable startup tasks such as launching a local service or refreshing a development process.
- `postAttachCommand`: runs each time the IDE attaches to the running container, including later reconnects. It is useful for editor-session setup tasks that should happen after the development environment is ready for interaction.

#### Key Directories and Files

A Dev Container is configured through a `.devcontainer/` folder at the project
root. The required file is `devcontainer.json`, while `Dockerfile` and helper
scripts such as `postCreateCommand.sh` are optional and useful when the project
needs system-level setup or more complex lifecycle commands.

```text
project-root/
├── .devcontainer/
│   ├── devcontainer.json
│   ├── compose.yml           # optional, for supporting services
│   ├── Dockerfile            # optional
│   └── keycloak/
│       └── realm.json        # optional development realm
├── src/
├── tests/
├── pyproject.toml
└── uv.lock
```

- `devcontainer.json`: Defines how the development container is created, including the workspace location, editor settings, and commands that prepare the project.
- `compose.yml` (optional): Configures supporting services, such as a database or identity provider, to run alongside the development container.
- `Dockerfile` (optional): Customizes the container image by installing system packages or adding other operating-system-level setup.

## Development Workflow

### Create the Environment

From the repository root, start the Dev Container and its configured Compose services:

```bash
devcontainer up --workspace-folder projects/proj4_irislab_cli
```

The Dev Container starts the CLI, published IrisLab API 0.0.2, MongoDB, and Keycloak. Open a shell in the CLI container:

```bash
devcontainer exec --workspace-folder projects/proj4_irislab_cli bash
```

The post-create command prepares `.venv`. In VS Code, the `ms-python.python` extension selects this interpreter and automatically activates it in new integrated terminals. When using the Dev Container CLI or another terminal, `uv run` runs commands in the project environment without requiring manual activation.

### Add Additional Packages

Use the appropriate tab for Python dependencies or system tools.

=== "Python dependencies"

	Add a package to the project and synchronize the project environment that uses the Ubuntu system Python:

    ```bash
    uv add {package-name}
    uv sync
    ```

    For instance, add `mypy` as a development-only dependency when type checking is needed:

    ```bash
    uv add --dev mypy
    uv sync --group dev
    ```

=== "System tools"

	Install operating-system packages inside the container:

	```bash
	sudo apt-get update
	sudo apt-get install -y {package-name}
	```

	Use `apt` for compilers, libraries, and command-line tools rather than Python packages.

### Run the Project

The VS Code Python extension selects the configured `.venv` and automatically activates it in new integrated terminals. Run the CLI from the project sources with `PYTHONPATH` pointing at `src`:

```bash
PYTHONPATH=src python -m irislab_cli.cli --help
PYTHONPATH=src python -m irislab_cli.cli
```

The interactive command authenticates with the `kecloak` service started by *(Docker) Compose. The `compose.yml` file also publishes port `8765` for the browser callback. This development stack verifies login and session startup; API-backed commands need the IrisLab API to be running separately.

### Inspect the Environment

Run these commands to check the workspace mount, container user and IDs, and system Python interpreter:

```bash
pwd
whoami
id
which python3
python3 --version
```

Confirm that the project environment uses the system interpreter:

```bash
uv run python --version
uv run python -c 'import sys; print(sys.executable); print(sys.implementation.name)'
uv run python -c 'import sys; print(sys.executable)'
```

Display the active Dev Container configuration from the mounted workspace:

```bash
cat .devcontainer/devcontainer.json
```

### Quality Gates

Run the IrisLab CLI test suite from the project root:

```bash
uv run pytest tests/
```

Lint the project with Ruff:

```bash
uv run ruff check .
```

Typecheck the CLI source with mypy:

```bash
uv run mypy src/irislab_cli
```
