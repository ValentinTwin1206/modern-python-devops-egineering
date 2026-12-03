# IrisLab CLI

IrisLab CLI is a Click-based interactive client for the authenticated IrisLab API. It logs in through Keycloak in the browser, then keeps the access token in memory while the shell is running. Exiting or interrupting the process ends the session; the next run requires a fresh login.

## Installation

### Ubuntu

Add the Launchpad PPA and install IrisLab CLI:

```bash
sudo add-apt-repository ppa:valentintwin1206/ppa
sudo apt update
sudo apt install irislab-cli
```

The package runs with Ubuntu's system Python (3.12 or newer). APT installs `python3-click` and `python3-requests` from the Ubuntu repositories.

### Windows

Install Python 3.12 or newer, then download and run the latest `irislab-cli-<version>.msi` from the project's releases. On first launch, the MSI-installed wrapper creates a per-user virtual environment and installs the bundled dependencies; it does not download packages from PyPI.

## Configuration

IrisLab CLI needs a Keycloak realm with a public client configured for authorization code with PKCE S256 (no client secret). The client's allowed redirect URI must match the CLI callback, normally `http://127.0.0.1:8765/callback`.

Set these environment variables before starting the CLI:

| Variable | Value | Notes |
| --- | --- | --- |
| `IRIS_OIDC_ISSUER` | `http://keycloak.localhost:8081/realms/iris-analysis` | Required; `OIDC_ISSUER_URL` is also accepted. |
| `IRIS_CLI_CLIENT_ID` | `iris-analysis-cli` | Required; must match the Keycloak client. |
| `IRIS_API_URL` | `http://localhost:8080` | API base URL. |
| `IRIS_CLI_CALLBACK_PORT` | `8765` | Callback port; must match Keycloak's redirect URI. |
| `IRIS_API_TIMEOUT` | `60` | Request timeout in seconds. |

## Usage

### Run in the Dev Container

Open the project in VS Code and run **Dev Containers: Reopen in Container** (Docker must be running). In the container terminal, start the CLI manually; it does not auto-start:

```bash
irislab-cli --help
irislab-cli
```

Configure the OIDC issuer, client ID, and API URL. For Docker, publish callback port `8765`, bind to `0.0.0.0`, and allow `http://127.0.0.1:8765/callback` in Keycloak. Keycloak must be reachable from the container and browser.

To run the built image directly when Keycloak and the API publish ports `8081` and `8080` on the Docker host:

```bash
docker build -f .devcontainer/Dockerfile -t irislab-cli-devcontainer .
docker run --rm -it \
	-p 127.0.0.1:8765:8765 \
	--add-host=keycloak.localhost:host-gateway \
	--add-host=host.docker.internal:host-gateway \
	-e IRIS_OIDC_ISSUER=http://keycloak.localhost:8081/realms/iris-analysis \
	-e IRIS_CLI_CLIENT_ID=iris-analysis-cli \
	-e IRIS_API_URL=http://host.docker.internal:8080 \
	-e IRIS_CLI_CALLBACK_BIND_HOST=0.0.0.0 \
	--entrypoint bash \
	irislab-cli-devcontainer
```

### Show Help and Version

```bash
irislab-cli --help
irislab-cli --version
```

### Start a Session

```bash
irislab-cli
```

The browser opens for Keycloak login. Once it returns to the loopback callback, the `iris>` prompt accepts the commands below. Each command prints JSON; `--output` writes it to a file instead.

### Analyze an Image

```text
iris> analyze --image ./portrait.jpg --output ./analysis.json
```

Uploads a PNG or JPEG image and returns the analysis result.

### Show the Analysis History

```text
iris> history --output ./history.json
```

Returns the analyses of the logged-in user.

### Show the Reference Colors

```text
iris> reference-colors
```

### End the Session

```text
iris> help
iris> exit
```

`help` lists the commands. `exit`, `quit`, or Ctrl+D ends the session and discards the access token.

## License

Apache-2.0, see [LICENSE](LICENSE).
