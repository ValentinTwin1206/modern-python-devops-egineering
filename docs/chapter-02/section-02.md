# Debian Packages

Debian packages distribute applications as `.deb` archives that APT can discover, verify, install, upgrade, and remove. IrisLab CLI uses Ubuntu's system Python and declares its runtime dependencies for APT to install. The project is uploaded to a Launchpad PPA as a signed Debian source package; Launchpad builds the installable `.deb` packages.

## Applied Project

The applied project is `IrisLab CLI`, an interactive client built with [Click](https://click.palletsprojects.com/) and [Requests](https://requests.readthedocs.io/) that authenticates through a Keycloak OpenID Connect (OIDC) issuer and calls the IrisLab API. The Dev Container provides a repeatable Ubuntu environment for editing, testing, and packaging the CLI.

## Building Blocks

### Overview

Debian packages are AR-based `.deb` artifacts used by Debian, Ubuntu, and related Linux distributions. A package combines an installable filesystem payload with metadata that describes its identity, architecture, dependencies, and lifecycle. They are commonly used for system utilities and command-line applications that should be installed and maintained by the operating system.

| Building Block | Role | IrisLab CLI Example |
|----------------|------|--------------------|
| Package Format | Stores the generated metadata and installable filesystem payload. | `.deb` |
| Maintainer Files | Define package identity, dependencies, build rules, installed paths, and release history. | `debian/control`, `debian/rules`, `debian/changelog` |
| Package Manager | Resolves dependencies, installs files, and records package state. | `apt`, `dpkg` |
| Remote Repository | Builds and publishes Ubuntu packages from uploaded Debian source packages. | Launchpad PPA |

### Project Layout

The project keeps Debian maintainer files and distribution build scripts next to the Python source:

```text
proj4_irislab_cli/
├── .devcontainer/
│   ├── devcontainer.json
│   └── Dockerfile
├── debian/
│   ├── patches/
│   │   ├── 0001-support-container-oidc-callback.patch
│   │   └── series
│   ├── source/
│   │   └── format
│   ├── changelog
│   ├── control
│   ├── copyright
│   ├── irislab-cli.wrapper
│   └── rules
├── msi/
│   ├── scripts/
│   └── wix/
├── scripts/
│   └── build-source.sh            # Debian workflow
├── src/irislab_cli/
├── tests/
├── pyproject.toml
└── uv.lock
```

- `src/irislab_cli/`: Contains the CLI, API client, and OIDC login code.
- `pyproject.toml`: Defines the Python entry point and dependency ranges.
- `debian/`:
    - `changelog`: Records the package version, target Ubuntu series, and release history. Its target series determines where a source upload is built.
    - `control`: Declares the package identity, build requirements, and runtime dependencies.
    - `copyright`: Documents the package license.
    - `irislab-cli.wrapper`: Provides the installed launcher, which uses `/usr/bin/python3` and the libraries managed by APT.
    - `patches/`: Holds Debian-specific changes to upstream sources; `series` lists the patches applied during the package build.
    - `rules`: Stages the Python modules and launcher in the package filesystem.
    - `source/format`: Selects `3.0 (quilt)`, which separates the upstream sources from Debian packaging.
- `scripts/build-source.sh`: Stages the sources in a temporary build tree and writes the source archives and upload metadata to `.build_deb/`. It can sign during the build or leave signing to the release maintainer.

### Application Interfaces

A terminal application typically provides a *Command-line Interface (CLI)* that allows users to interact with the application by entering commands and options in a terminal. A Python package can define an installed command in `pyproject.toml` using the `[project.scripts]` table. Each entry maps the command name to a Python function using the `package.module:function` format; installers create a launcher for that function in the environment's scripts directory. For example, this project can expose a command named `irislab-cli` that calls the `main` function in `irislab_cli.cli`:

```toml
[project.scripts]
irislab-cli = "irislab_cli.cli:main"
```

After installing the project into the active environment, users can invoke the command directly in a terminal. Here, `--help` displays the available commands and options:

```bash
irislab-cli --help
```

### Package Manifest

The `debian/control` file defines the package identity, build requirements, runtime dependencies, and description:

```text
Source: irislab-cli
Section: utils
Priority: optional
Maintainer: Valentin Pravtchev <vpravtchev@gmail.com>
Build-Depends: debhelper-compat (= 13)
Standards-Version: 4.7.0
Rules-Requires-Root: no
Homepage: https://github.com/ValentinTwin1206/modern-python-devops-egineering

Package: irislab-cli
Architecture: all
Depends:
 ${misc:Depends},
 python3 (>= 3.12),
 python3-click (>= 8.1.6),
 python3-requests (>= 2.31.0)
Description: interactive command-line client for the IrisLab API
 irislab-cli is a Click-based interactive client for the IrisLab API. It logs
 in through Keycloak in the browser and uploads eye images for analysis.
 The CLI uses Ubuntu's Python interpreter and packaged Python libraries.
```

- `Source`: Names the Debian source package.
- `Section`; Categorizes the package; `utils` places this CLI in the utilities section.
- `Priority`: Indicates the package's importance to the system; `optional` is appropriate for this standalone application.
- `Build-Depends`: Selects the Debhelper build tools and compatibility level; here, `debhelper-compat (= 13)` selects compatibility level 13.
- `Package`: Names the installable binary package, which is the name users pass to `apt install`.
- `Architecture`: `all` means the package contains architecture-independent Python code and a shell launcher.
- `Depends` lists packages APT must install alongside the CLI. The minimum versions for `python3`, `python3-click`, and `python3-requests` work with Ubuntu 24.04 (`noble`) and 26.04 (`resolute`). APT also resolves their transitive dependencies; the exact installed versions can differ by release.
- `${misc:Depends}` is replaced at build time with any extra dependencies introduced by Debhelper.

### Package Layout

Debian packages can be published in two forms. A ***Source Distribution*** contains the upstream source and Debian packaging files needed to build packages for a target release, while a ***Binary Distribution*** is an installable `.deb` containing the files to install and metadata APT uses to resolve dependencies. IrisLab CLI is packaged as a *Source Distribution* as Launchpad's PPA build service accepts source-package uploads, builds the `.deb` for the target Ubuntu release, and publishes the resulting package to the PPA's APT index; see the [Packaging Workflow](#packaging-workflow) below.

=== "Binary Distribution"

    ```text
    irislab-cli_0.0.1-0ubuntu2~resolute1_all.deb
    ├── debian-binary
    ├── control.tar.*
    │   ├── control
    │   └── md5sums
    └── data.tar.*
        └── usr/
            ├── bin/
            │   └── irislab-cli
            ├── lib/
            │   └── irislab-cli/src/irislab_cli/
            │       ├── __init__.py
            │       ├── cli.py
            │       ├── api.py
            │       └── auth.py
            └── share/doc/irislab-cli/
                ├── changelog.Debian.gz
                └── copyright
    ```

    - `control.tar.*`: Contains package metadata, including `control` and checksums for the installed files.
    - `data.tar.*`: Contains the installed files, including the launcher and Python modules. APT installs Python and the libraries as separate Ubuntu packages.

=== "Source Distribution"

    The upstream `.orig.tar.xz` archive contains the application source, tests, and Python project and lock files. Including tests in a source distribution is common because downstream packagers can run them to verify the package; tests are not necessarily installed with the binary package.

    ```text
    irislab-cli_0.0.1.orig.tar.xz
    └── irislab-cli-0.0.1/
        ├── LICENSE
        ├── pyproject.toml
        ├── src/
        │   └── irislab_cli/
        │       ├── __init__.py
        │       ├── api.py
        │       ├── auth.py
        │       └── cli.py
        ├── tests/
        │   ├── test_api.py
        │   ├── test_auth.py
        │   └── test_commands.py
        └── uv.lock
    ```

    The Debian `.debian.tar.xz` archive contains the packaging metadata and build instructions:

    ```text
    irislab-cli_0.0.1-0ubuntu2~resolute1.debian.tar.xz
    └── debian/
        ├── changelog
        ├── control
        ├── copyright
        ├── irislab-cli.wrapper
        ├── patches/
        │   ├── 0001-support-container-oidc-callback.patch
        │   └── series
        ├── rules
        └── source/
            └── format
    ```

## Tradeoffs

### Pros

- ✅ Integrates with the OS lifecycle
- ✅ Manages system dependencies through APT
- ✅ Installs into standard system paths
- ✅ Supports signed package repositories

### Cons

- ⚠️ Stable releases may provide stale versions
- ⚠️ Limited to Debian-based systems
- ⚠️ Builds must target Ubuntu releases with Python 3.12 or newer
- ⚠️ Packaging policies increase maintenance

## Packaging Workflow

### Create the Environment

!!! info "Development Environment"
    The development environment is provided inside a fully-equipped *Dev Container*. The `devcontainer` CLI is required on the Linux host to create and manage the development environment. Check whether the command is available, otherwise follow the [installation guide](./../chapter-01/section-04.md#install-dev-containers).

From the `projects/` directory, start the project Dev Container:

```bash
devcontainer up --workspace-folder proj4_irislab_cli
```

This Dev Container uses `.devcontainer/compose.yml` to start the CLI, Keycloak, MongoDB, and the published `docker.io/pravilicious89/irislab-api:0.0.2` image. Keycloak imports a development realm, and the CLI waits for the API and identity provider to become healthy. Verify the services:

```bash
docker compose -f proj4_irislab_cli/.devcontainer/compose.yml ps
```

Open a shell in the container:

```bash
devcontainer exec --workspace-folder proj4_irislab_cli bash
```

The Dev Container uses `mcr.microsoft.com/devcontainers/base:ubuntu-26.04`, runs project commands as `alice`, and installs Python 3 plus `uv`. Docker-outside-of-Docker provides the host Docker CLI/socket without a nested daemon. The image includes Debian package-building tools such as `debhelper` and `dpkg-dev`. When the container is created, `postCreateCommand` creates a fresh Python 3 virtual environment and installs the development dependencies. The CLI connects to the API over the Compose network at `http://irislab-api:8080`; the API connects to MongoDB at `mongodb:27017`. Keycloak's browser login URL remains available on host port 8081, and the CLI callback is exposed on host port 8765.

### Create the Package

#### Update the Project and Package Versions

For this exercise, release the next upstream version, `0.0.2`, from the project directory inside the Dev Container. Update the version in `pyproject.toml` and `__init__.py`, then add a matching `debian/changelog` entry for the Ubuntu series you are building. The changelog sets the package version and target Ubuntu series; `debian/control` contains package metadata but does not set the version. Create a new `.orig.tar.xz` archive for `0.0.2` and leave the existing `0.0.1` archive unchanged.

| File | Version change |
|------|----------------|
| [`pyproject.toml`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/pyproject.toml) | Set `[project].version` to `0.0.2`. |
| [`__init__.py`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/src/irislab_cli/__init__.py) | Set `__version__` to `0.0.2`. |
| [`debian/changelog`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/debian/changelog) | Use `0.0.2-0ubuntu1~resolute1` targeting `resolute`. Add a separate entry with the matching series suffix for each other Ubuntu release. |
| [`debian/control`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/debian/control) | No version change; this file contains package metadata. |

The upstream `.orig.tar.xz` is immutable once uploaded. Debian-specific changes must be authored as patches in `debian/patches/` and listed in `debian/patches/series`; the `3.0 (quilt)` build applies them automatically but does not create them. For example, the project’s OIDC patch adds `host.docker.internal` as an allowed callback host. Patch files use unified diff notation: `-` marks removed lines, and `+` marks added lines.

```diff
Description: Allow the CLI OIDC flow to reach Keycloak from a dev container.

--- a/src/irislab_cli/auth.py
+++ b/src/irislab_cli/auth.py
@@ -81,7 +86,8 @@
     # Accept HTTPS everywhere and HTTP only for localhost development.
     hostname = parsed.hostname
     is_local = hostname and (
-        hostname in {"localhost", "127.0.0.1"} or hostname.endswith(".localhost")
+        hostname in {"localhost", "127.0.0.1", "host.docker.internal"}
+        or hostname.endswith(".localhost")
     )
     is_https = parsed.scheme == "https"
     is_local_http = parsed.scheme == "http" and is_local
```

#### Build the Source Distribution

A *Debian Source Distribution* contains the upstream source and Debian packaging instructions used to build an installable package. For IrisLab CLI, `build-source.sh` script uses the requested `--distribution` value to select the matching entry from [`debian/changelog`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/debian/changelog), prepares or reuses the upstream source archive, and builds the source package:

=== "`noble` (Ubuntu 24.04)"

    ```bash
    ./scripts/build-source.sh --unsigned --distribution noble
    ```

=== "`resolute` (Ubuntu 26.04)"

    ```bash
    ./scripts/build-source.sh --unsigned --distribution resolute
    ```

#### Build the Binary Distribution

A *Debian Binary Distribution* is an installable `.deb` file containing a filesystem payload and metadata such as its version, architecture, and dependencies; APT uses the metadata to resolve dependencies. After creating the *Source Distributio*, you can execute `build-deb.sh` to build an additional binary package locally:

=== "`noble` (Ubuntu 24.04)"

    ```bash
    ./scripts/build-deb.sh --distribution noble
    ```

=== "`resolute` (Ubuntu 26.04)"

    ```bash
    ./scripts/build-deb.sh --distribution resolute
    ```

!!! info "Install from Local File"
    Run the install command inside the Dev Container to test the packaged launcher and installed files. APT resolves runtime dependencies from the configured Ubuntu repositories:

    ```bash
    sudo apt install .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1_all.deb
    irislab-cli --version
    ```

### Inspect the Package

To inspect the built *Source Distribution*, run the following commands. Its `.dsc` descriptor contains package metadata and checksums for the upstream source and Debian packaging archives; `tar -tJf` lists the files inside each archive:

```bash
cat .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1.dsc
tar -tJf .build_deb/irislab-cli_0.0.2.orig.tar.xz
tar -tJf .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1.debian.tar.xz
```

To inspect the built *Binary Distribution*, run the following commands. First, use `ar t` to list the archive members:

```bash
ar t .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1_all.deb
```

The `dpkg-deb --info` command displays the package metadata, including its version, architecture, and dependencies:

```bash
dpkg-deb --info .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1_all.deb
```

The `dpkg-deb --contents` command lists the filesystem paths the package installs:

```bash
dpkg-deb --contents .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1_all.deb
```

### Publish the Package (Do not Reproduce)

!!! warning "Do not reproduce this upload"
    Uploading the package is shown to demonstrate a complete packaging workflow; students should not reproduce the upload. Typically, a CI pipeline with comprehensive quality gates, version bumps, and release checks is responsible for uploading a package to its target registry. You can build and inspect the artifacts locally.

Publishing the built *Source Distribution* to the Launchpad PPA `ppa:valentintwin1206/ppa` requires upload permissions, a [private OpenPGP key](https://documentation.ubuntu.com/launchpad/user/how-to/import-openpgp-key/) registered with Launchpad, and the key's passphrase. Install the signing and upload tools on the host with `sudo apt install devscripts dput`, then list your secret keys and set the terminal for GPG from the project directory:

```bash
gpg --list-secret-keys --keyid-format long
export GPG_TTY="$(tty)"
```

Before signing, confirm that the `debian/changelog` entry contains the intended Ubuntu release. Use version `0.0.2-0ubuntu1~resolute1` for Ubuntu 26.04 (`resolute`) or `0.0.2-0ubuntu1~noble1` for Ubuntu 24.04 (`noble`). Then sign the *Debian Source Distribution* with the OpenPGP key registered with Launchpad using `debsign`, and upload it to the PPA with `dput`.

=== "`noble` (Ubuntu 24.04)"

    ```bash
    changes=.build_deb/irislab-cli_0.0.2-0ubuntu1~noble1_source.changes
    debsign -k"<key-fingerprint>" "$changes" &&
        dput ppa:valentintwin1206/ppa "$changes"
    ```

    > Replace `<key-fingerprint>` with your registered Launchpad key

=== "`resolute` (Ubuntu 26.04)"

    ```bash
    changes=.build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1_source.changes
    debsign -k"<key-fingerprint>" "$changes" &&
        dput ppa:valentintwin1206/ppa "$changes"
    ```

    > Replace `<key-fingerprint>` with your registered Launchpad key


!!! info "Launchpad Builds the Binary Package"
    After upload, Launchpad builds a *Debian Binary Package (`.deb`)* from the source distribution and publishes it to the PPA's signed APT index.

## Consumer Workflow

### Install the Package

Once the package is published for your Ubuntu release, add the Launchpad PPA,
refresh the signed APT indexes, and install *IrisLab CLI* on Ubuntu:

```bash
sudo add-apt-repository ppa:valentintwin1206/ppa
sudo apt update
sudo apt install irislab-cli
```

On Windows, install Python 3.12 or newer and run the latest
`irislab-cli-<version>.msi` from the project releases. On first launch its
wrapper creates a per-user virtual environment and installs the bundled
dependencies without downloading packages from PyPI.

### Configure and Use the Package

Configure a Keycloak realm with a public authorization-code client using PKCE
S256 (no client secret) and allow the CLI callback URI, normally
`http://127.0.0.1:8765/callback`. Set the CLI and API configuration before
starting a session:

```bash
export IRIS_OIDC_ISSUER="http://host.docker.internal:8081/realms/iris-analysis"
export IRIS_CLI_CLIENT_ID="iris-analysis-cli"
export IRIS_API_URL="http://localhost:8080"
export IRIS_CLI_CALLBACK_PORT="8765"
export IRIS_API_TIMEOUT="60"
irislab-cli
```

The browser opens for Keycloak login, then the interactive `iris>` prompt
accepts commands. Commands print JSON by default; `--output` writes results to
a file:

```text
iris> analyze --image ./portrait.jpg --output ./analysis.json
iris> history --output ./history.json
iris> reference-colors
iris> help
iris> exit
```



## Useful Links

- [Configure a Launchpad:PPA](https://oneuptime.com/blog/post/2026-03-02-how-to-create-a-launchpad-ppa-on-ubuntu/view)
- [Launchpad PPA upload guide](https://documentation.ubuntu.com/launchpad/user/how-to/packaging/ppa-package-upload/)
- [Debian Policy Manual](https://www.debian.org/doc/debian-policy/)
- [Debian Python Policy](https://www.debian.org/doc/packaging-manuals/python-policy/)
