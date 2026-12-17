# Debian Packages

Debian packages distribute applications as `.deb` archives that APT can discover, verify, install, upgrade, and remove. IrisLab CLI uses Ubuntu's system Python and declares its runtime dependencies for APT to install. The project is uploaded to a Launchpad PPA as a signed Debian source package; Launchpad builds the installable `.deb` packages.

## Applied Project

The applied project is [IrisLab CLI](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/README.md), an interactive client in `clients/cli` in the [IrisLab monorepo](https://github.com/ValentinTwin1206/irislab-compose-project/tree/main). It uses [Click](https://click.palletsprojects.com/) and [Requests](https://requests.readthedocs.io/), authenticates through Keycloak using OpenID Connect (OIDC), and calls the IrisLab API. The shared Dev Container provides the Ubuntu tools used to build the Debian packages.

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
clients/cli/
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
│   ├── build-source.sh
│   ├── build-deb.sh
│   └── stamp-debian-changelog.sh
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

A terminal application typically provides a *Command-line Interface (CLI)* for entering commands and options in a terminal. The project's [`pyproject.toml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/pyproject.toml) uses `[project.scripts]` to map `irislab-cli` to the `main` function in `irislab_cli.cli`. Python installers create a launcher from this entry point; the Debian package provides its own launcher in `debian/irislab-cli.wrapper`.

```toml
[project.scripts]
irislab-cli = "irislab_cli.cli:main"
```

After installing the project into the active environment, users can invoke the command directly in a terminal. Here, `--help` displays the available commands and options:

```bash
irislab-cli --help
```

### Package Manifest

The [`debian/control`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/debian/control) file defines the package identity, build requirements, runtime dependencies, and description:

```text
Source: irislab-cli
Section: utils
Priority: optional
Maintainer: Valentin Pravtchev <vpravtchev@gmail.com>
Build-Depends:
 debhelper-compat (= 13)
Standards-Version: 4.7.0
Rules-Requires-Root: no
Homepage: https://github.com/ValentinTwin1206/modern-python-devops-egineering

Package: irislab-cli
Architecture: all
Depends: ${misc:Depends}, python3 (>= 3.12), python3-click (>= 8.1.6),
 python3-requests (>= 2.31.0)
Description: interactive command-line client for the IrisLab API
 irislab-cli is a Click-based interactive client for the IrisLab API. It logs
 in through Keycloak in the browser and uploads eye images for analysis.
 The CLI uses Ubuntu's Python interpreter and packaged Python libraries.
```

- `Source`: Names the Debian source package.
- `Section`: Categorizes the package; `utils` places this CLI in the utilities section.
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
    irislab-cli_1.1.0-0ubuntu1~resolute1_all.deb
    ├── debian-binary
    ├── control.tar.*
    │   ├── control
    │   └── md5sums
    └── data.tar.*
        └── usr/
            ├── bin/
            │   └── irislab-cli
            ├── lib/
            │   └── irislab-cli/
            │       ├── pyproject.toml
            │       └── src/irislab_cli/
            │           ├── __init__.py
            │           ├── cli.py
            │           ├── api.py
            │           └── auth.py
            └── share/doc/irislab-cli/
                ├── changelog.Debian.gz
                └── copyright
    ```

    - `control.tar.*`: Contains package metadata, including `control` and checksums for the installed files.
    - `data.tar.*`: Contains the launcher, Python modules, and `pyproject.toml`, which the CLI uses to read its version. APT installs Python and the libraries as separate Ubuntu packages.

=== "Source Distribution"

    The upstream `.orig.tar.xz` archive contains the application source, tests, and Python project and lock files. Including tests in a source distribution is common because downstream packagers can run them to verify the package; tests are not necessarily installed with the binary package.

    ```text
    irislab-cli_1.1.0.orig.tar.xz
    └── irislab-cli-1.1.0/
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
    irislab-cli_1.1.0-0ubuntu1~resolute1.debian.tar.xz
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

Before starting the Dev Container, open a host terminal at the root of your local checkout of the IrisLab Stack. On first setup, copy the [`.env.example`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.env.example) and [`secrets.toml.example`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/frontend/.streamlit/secrets.toml.example) to their local filenames. Keep any local configuration files you already have.

```bash
cp .env.example .env
cp services/frontend/.streamlit/secrets.toml.example services/frontend/.streamlit/secrets.toml
```

With the local configuration in place, the Dev Container is ready to start. Choose one of the following options: use the Dev Containers CLI from a host terminal or start it from VS Code.

=== "Dev Containers CLI"

    From the repository root on the host, start the default Dev Container and open a shell:

    ```bash
    devcontainer up --workspace-folder .
    devcontainer exec --workspace-folder . bash
    ```

    !!! warning "Install the CLI"
        If the `devcontainer` command is unavailable, see [Install Dev Containers](../chapter-01/section-04.md#install-dev-containers).

    In the container shell, move into the CLI project:

    ```bash
    cd /workspace/clients/cli
    ```

=== "VS Code"

    Install the *Dev Containers extension* and open the `irislab-compose-project` root folder. In the Command Palette, run **Dev Containers: Reopen in Container**. When the workspace opens, start an integrated terminal and move into the CLI project:

    ```bash
    cd /workspace/clients/cli
    ```

The shared Dev Container provides `debhelper`, `dpkg-dev`, and the other tools needed to package the CLI. Run the package build from `/workspace/clients/cli`; the Debian build uses system Python and does not require the project's `.venv`.

### Create the Package

#### Update Package Version

"Version updates in CI"
    In larger software projects, CI often updates versions automatically. IrisLab uses [`python-semantic-release`](https://github.com/python-semantic-release/python-semantic-release) to version each component separately. For the CLI, the tool starts from the latest `cli-v*` tag and checks the commit messages for changes in `clients/cli` to decide how much to bump the version. Its `version_toml` setting updates `pyproject.toml`; the configured build command also refreshes `uv.lock` and runs the [`stamp-debian-changelog.sh`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/scripts/stamp-debian-changelog.sh), which adds entries for both supported Ubuntu releases to `debian/changelog`.

Assume CLI version `1.0.0` is already published to `ppa:valentintwin1206/ppa`. In `/workspace/clients/cli`, set `[project].version` in `pyproject.toml` to `1.1.0`. This is the upstream version the CLI reports at runtime.

Debian also needs a package version for each target Ubuntu release. Refresh `uv.lock`, then run the script below to add `1.1.0-0ubuntu1~resolute1` and `1.1.0-0ubuntu1~noble1` to [`debian/changelog`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/debian/changelog). Both entries build the same CLI version; the suffix identifies the Ubuntu series. The Debian build reads the version from the changelog. `debian/control` describes the package and its dependencies.

```bash
uv lock
./scripts/stamp-debian-changelog.sh 1.1.0
```

#### Build the Source Distribution

Keep the upstream `.orig.tar.xz` unchanged while building Debian revisions of the same upstream release. Debian-specific changes live in `debian/patches/`; `3.0 (quilt)` applies the patches listed in `debian/patches/series`. The excerpt below shows how the [historical OIDC patch](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/debian/patches/0001-support-container-oidc-callback.patch) allowed a local issuer at `host.docker.internal`. In a unified diff, `-` marks removed lines and `+` marks added lines.

```diff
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

The current upstream `src/irislab_cli/auth.py` already includes this patch, so remove its entry from `debian/patches/series` before building a new source archive from `main`. Retain the patch file itself for reference.

A *Debian Source Distribution* contains the upstream source and Debian packaging instructions used to build an installable package. The [`build-source.sh`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/scripts/build-source.sh) script selects the matching `debian/changelog` entry using `--distribution`. It creates or reuses `irislab-cli_1.1.0.orig.tar.xz` and writes the source package files to `.build_deb/`:

=== "`noble` (Ubuntu 24.04)"

    ```bash
    ./scripts/build-source.sh --unsigned --distribution noble
    ```

=== "`resolute` (Ubuntu 26.04)"

    ```bash
    ./scripts/build-source.sh --unsigned --distribution resolute
    ```

#### Build the Binary Distribution

A *Debian Binary Distribution* is an installable `.deb` file containing the application files and the metadata APT uses to resolve dependencies. After creating the source package, run [`build-deb.sh`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/clients/cli/scripts/build-deb.sh) for the same Ubuntu series. The local build runs on the Dev Container's Ubuntu version; Launchpad builds published packages on the target series.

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
    sudo apt install .build_deb/irislab-cli_1.1.0-0ubuntu1~resolute1_all.deb
    irislab-cli --version
    ```

### Inspect the Package

To inspect the built *Source Distribution*, run the following commands. Its `.dsc` descriptor contains package metadata and checksums for the upstream source and Debian packaging archives; `tar -tJf` lists the files inside each archive:

```bash
cat .build_deb/irislab-cli_1.1.0-0ubuntu1~resolute1.dsc
tar -tJf .build_deb/irislab-cli_1.1.0.orig.tar.xz
tar -tJf .build_deb/irislab-cli_1.1.0-0ubuntu1~resolute1.debian.tar.xz
```

To inspect the built *Binary Distribution*, run the following commands. First, use `ar t` to list the archive members:

```bash
ar t .build_deb/irislab-cli_1.1.0-0ubuntu1~resolute1_all.deb
```

The `dpkg-deb --info` command displays the package metadata, including its version, architecture, and dependencies:

```bash
dpkg-deb --info .build_deb/irislab-cli_1.1.0-0ubuntu1~resolute1_all.deb
```

The `dpkg-deb --contents` command lists the filesystem paths the package installs:

```bash
dpkg-deb --contents .build_deb/irislab-cli_1.1.0-0ubuntu1~resolute1_all.deb
```

### Publish the Package (Do not Reproduce)

!!! warning "Do not reproduce this upload"
    Uploading the Debian source package is shown to demonstrate a complete packaging workflow; students should not reproduce the upload. In practice, CI pipelines typically automate package publishing and run extensive quality gates before release, including tests, linting, and integration checks.

Publishing the built *Source Distribution* to the Launchpad PPA `ppa:valentintwin1206/ppa` requires upload permissions, a [private OpenPGP key](https://documentation.ubuntu.com/launchpad/user/how-to/import-openpgp-key/) registered with Launchpad, and the key's passphrase. Install the signing and upload tools on the host with `sudo apt install devscripts dput`, then list your secret keys and set the terminal for GPG from the project directory:

```bash
gpg --list-secret-keys --keyid-format long
export GPG_TTY="$(tty)"
```

Before signing, confirm that the `debian/changelog` entry contains the intended Ubuntu release. Use version `1.1.0-0ubuntu1~resolute1` for Ubuntu 26.04 (`resolute`) or `1.1.0-0ubuntu1~noble1` for Ubuntu 24.04 (`noble`). Then sign the *Debian Source Distribution* with the OpenPGP key registered with Launchpad using `debsign`, and upload it to the PPA with `dput`.

=== "`noble` (Ubuntu 24.04)"

    ```bash
    changes=.build_deb/irislab-cli_1.1.0-0ubuntu1~noble1_source.changes
    debsign -k"<key-fingerprint>" "$changes" &&
        dput ppa:valentintwin1206/ppa "$changes"
    ```

    > Replace `<key-fingerprint>` with your registered Launchpad key

=== "`resolute` (Ubuntu 26.04)"

    ```bash
    changes=.build_deb/irislab-cli_1.1.0-0ubuntu1~resolute1_source.changes
    debsign -k"<key-fingerprint>" "$changes" &&
        dput ppa:valentintwin1206/ppa "$changes"
    ```

    > Replace `<key-fingerprint>` with your registered Launchpad key


!!! info "Launchpad Builds the Binary Package"
    After upload, Launchpad builds a *Debian Binary Package (`.deb`)* from the source distribution and publishes it to the PPA's signed APT index.

## Consumer Workflow

### Install the Package

On Ubuntu, add the Launchpad PPA:

```bash
sudo add-apt-repository ppa:valentintwin1206/ppa
```

Refresh APT and install the assumed `1.0.0` release. On Ubuntu 26.04, use:

```bash
sudo apt update && sudo apt install 'irislab-cli=1.0.0-0ubuntu1~resolute1'
```

On Ubuntu 24.04, use `1.0.0-0ubuntu1~noble1` instead. To try your local `1.1.0` build, install the `.deb` as shown above. On Windows, install Python 3.12+, then download and run `irislab-cli-1.0.0.msi` from the project releases.

### Configure and Use the Package

For the local IrisLab stack, select the [full-stack Dev Container](../chapter-01/section-04.md#create-the-environment). It starts the API and Keycloak, supplies the CLI settings, and publishes port `8765` for the browser callback. In this setup, skip the exports below and start `irislab-cli`.

For a separate deployment, configure a public Keycloak client for authorization-code flow with PKCE S256 and allow `http://127.0.0.1:8765/callback`. Replace the example issuer and API URLs below with that deployment's URLs. The callback port must be free on the machine running the CLI.

```bash
export IRIS_OIDC_ISSUER="https://login.example.org/realms/iris-analysis" IRIS_CLI_CLIENT_ID="iris-analysis-cli"
```

Set the API URL, callback port, and timeout:

```bash
export IRIS_API_URL="https://api.example.org" IRIS_CLI_CALLBACK_PORT="8765" IRIS_API_TIMEOUT="60"
```

Start the CLI:

```bash
irislab-cli
```

Log in in the browser, then enter commands at the `iris>` prompt:

```text
iris> analyze --image ./portrait.jpg --output ./analysis.json
iris> history --output ./history.json
iris> reference-colors
iris> exit
```



## Useful Links

- [Configure a Launchpad:PPA](https://oneuptime.com/blog/post/2026-03-02-how-to-create-a-launchpad-ppa-on-ubuntu/view)
- [Launchpad PPA upload guide](https://documentation.ubuntu.com/launchpad/user/how-to/packaging/ppa-package-upload/)
- [Debian Policy Manual](https://www.debian.org/doc/debian-policy/)
- [Debian Python Policy](https://www.debian.org/doc/packaging-manuals/python-policy/)
