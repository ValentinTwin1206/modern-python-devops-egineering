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

A `.deb` file is an AR archive containing a format marker, generated control information, and a filesystem payload:

```text
irislab-cli_0.0.1-0ubuntu1~resolute1_all.deb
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

- `debian-binary`: Records the Debian archive format version.
- `control.tar.*`: Contains the generated `control` metadata and `md5sums` for the installed payload files.
- `data.tar.*`: Contains the files `dpkg` installs, including the launcher under `/usr/bin/` and the Python modules under `/usr/lib/irislab-cli/`. APT installs Python and the libraries as separate Ubuntu packages.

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

Open a shell in the container:

```bash
devcontainer exec --workspace-folder proj4_irislab_cli bash
```

The Dev Container image already provides the build tools, so no manual installation is needed:

- `debhelper`: Provides tools for building Debian packages.
- `dpkg-dev`: Provides low-level Debian package development tools.
- `devscripts`: Supplies release tools such as `debsign`, which signs the upload files using GPG.
- `dput`: Uploads the signed source package and its companion files to the PPA.

Inside the container, synchronize the project environment with `uv`:

```bash
uv sync --group dev
```

### Create the Package

For this exercise, build version `0.0.2` from the project directory inside the Dev Container. Update the version declarations below before building. Debian takes the package version and Ubuntu series from `debian/changelog`; `debian/control` contains package metadata but does not set the version.

| File | Version change |
|------|----------------|
| [`pyproject.toml`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/pyproject.toml) | Set `[project].version` to `0.0.2`. |
| [`__init__.py`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/src/irislab_cli/__init__.py) | Set `__version__` to `0.0.2`. |
| [`debian/changelog`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/debian/changelog) | Set the Ubuntu package version to `0.0.2-0ubuntu1~resolute1` and target `resolute`. |
| [`debian/control`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/debian/control) | No version change; this file contains package metadata. |

Run `uv lock` after updating `pyproject.toml` so the Python lockfile reflects the new project version.

=== "Source Distributions"

    A Debian source package contains the sources and Debian build instructions needed to produce the installable package. Create it locally without a signing key:

    ```bash
    ./scripts/build-source.sh --unsigned
    ```

    The script writes these artifacts to `.build_deb/`:

    - `.orig.tar.xz`: Upstream application sources. Keep this archive unchanged when releasing another Debian revision of the same upstream version.
    - `.debian.tar.xz`: Debian packaging files, including the manifest, build rules, and changelog.
    - `.dsc`: Source package descriptor with metadata and checksums for both archives. `dpkg-source` uses it to unpack the complete source package.
    - `_source.buildinfo`: Records information about the source build environment and artifacts.
    - `_source.changes`: The upload manifest. `dput` reads it to determine which files to send to Launchpad.

=== "Binary Distributions"

    A Debian binary package is an installable `.deb` containing a filesystem payload and metadata such as its version, architecture, and dependencies. It can contain interpreted Python code. Launchpad does not accept direct `.deb` uploads, but you can build one locally from the source package created in the **Source Distributions** tab:

    ```bash
    work_dir=$(mktemp -d .build_deb/local.XXXXXX)
    dpkg-source -x .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1.dsc "$work_dir/source" &&
        (cd "$work_dir/source" && dpkg-buildpackage --build=binary --no-sign) &&
        cp "$work_dir/irislab-cli_0.0.2-0ubuntu1~resolute1_all.deb" .build_deb/
    ```

### Inspect the Package

Inspect the `.deb` built in the **Binary Distributions** tab. `ar` lists the archive members, `dpkg-deb --info` shows the generated metadata and dependencies, and `dpkg-deb --contents` lists the installed paths:

```bash
deb=.build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1_all.deb
ar t "$deb"
dpkg-deb --info "$deb"
dpkg-deb --contents "$deb"
```

To inspect the local source package, read its descriptor and list the Debian packaging files:

```bash
cat .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1.dsc
tar -tJf .build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1.debian.tar.xz
```

### Publish the Package (Do not Reproduce)

!!! warning "Do not reproduce this upload"
    Uploading the package is shown to demonstrate a complete packaging workflow; students should not reproduce the upload. Typically, a CI pipeline with comprehensive quality gates, version bumps, and release checks is responsible for uploading a package to its target registry. You can build and inspect the artifacts locally.

Uploading a source distribution to a Launchpad PPA requires maintainer permission, access to the [private OpenPGP key registered with Launchpad](https://documentation.ubuntu.com/launchpad/user/how-to/import-openpgp-key/), and its passphrase. The distribution field in the current `debian/changelog` entry identifies the target Ubuntu release:

- Ubuntu 26.04 (`resolute`): Add a separate `resolute` changelog entry with version `0.0.2-0ubuntu1~resolute1` and build its source package separately.
- Ubuntu 24.04 (`noble`): Add a separate `noble` changelog entry with version `0.0.2-0ubuntu1~noble1` and build its source package separately.

Install the signing and upload tools on the host with `sudo apt install devscripts dput`. From the project directory, list your secret keys and set the terminal for GPG:

```bash
gpg --list-secret-keys --keyid-format long
export GPG_TTY="$(tty)"
```

Next, sign the source distribution with the key registered with Launchpad by running `debsign`, then upload it to your PPA with `dput`. After upload, Launchpad builds a *Debian Binary Package (`.deb`)* from the source distribution and publishes it to the signed APT index.

=== "Resolute"

   ```bash
   changes=.build_deb/irislab-cli_0.0.2-0ubuntu1~resolute1_source.changes
   debsign -k"<key-fingerprint>" "$changes" &&
       dput ppa:valentintwin1206/ppa "$changes"
   ```

   > Replace `<key-fingerprint>` with your registered Launchpad key

=== "Noble"

   ```bash
   changes=.build_deb/irislab-cli_0.0.2-0ubuntu1~noble1_source.changes
   debsign -k"<key-fingerprint>" "$changes" &&
       dput ppa:valentintwin1206/ppa "$changes"
   ```

    > Replace `<key-fingerprint>` with your registered Launchpad key

## Consumer Workflow

### Install the Package

Once the package is published for your Ubuntu release, add the Launchpad PPA, refresh the signed APT indexes, and install *IrisLab CLI*:

```bash
sudo add-apt-repository ppa:valentintwin1206/ppa
sudo apt update
sudo apt install irislab-cli
```

### Use the Package

Run IrisLab CLI:

```bash
irislab-cli --help
```

With Keycloak and the IrisLab API running, set the environment variables listed in the [project README](https://github.com/ValentinTwin1206/modern-python-devops-egineering/tree/main/projects/proj4_irislab_cli#configuration). Running `irislab-cli` without arguments opens the Keycloak login in the browser, then starts the interactive `iris>` session.

To inspect which files belong to the installed package, use `dpkg`:

```bash
dpkg -L irislab-cli
```

## Useful Links

- [Debian Policy Manual](https://www.debian.org/doc/debian-policy/)
- [Launchpad PPA upload guide](https://documentation.ubuntu.com/launchpad/user/how-to/packaging/ppa-package-upload/)
- [Debian Python Policy](https://www.debian.org/doc/packaging-manuals/python-policy/)
