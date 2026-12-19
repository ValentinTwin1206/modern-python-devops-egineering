# Conda Packages

Conda packages distribute Python projects together with managed dependencies from the Conda ecosystem. Unlike Python wheels, which primarily distribute Python packages, Conda packages can bundle Python modules, native libraries, command-line tools, and software from multiple language ecosystems.

The Conda ecosystem covers dependency management, package building, distribution, and installation. A YAML recipe defines metadata, dependencies, and build instructions. Channels distribute the resulting packages, and a package manager installs them together into a single environment.

## Applied Project

The applied project is [IrisLab Tools](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/README.md), a library and command-line tool in `libs/irislab-tools` in the [IrisLab monorepo](https://github.com/ValentinTwin1206/irislab-compose-project/tree/main). It uses MediaPipe Face Landmarker to locate irises in photos and compares the extracted colors against reference colors using a native C++ library exposed to Python through `pybind11`. Conda distributes the Python package and native library together with compatible dependencies.

The recipe produces two Conda packages:

| Conda package | Contents |
| ------------- | -------- |
| `libirislab` | Standalone C++ shared library (`libirislab.so` on Linux or `irislab.dll` on Windows) and the public `irislab.hpp` header. |
| `irislab-tools` | Python package, `irislab` CLI, and pybind11 extension. It depends on the matching `libirislab` build. |

## Building Blocks

### Overview

Conda packages are built distributions for multi-language software. Modern Conda packages use the `.conda` format, while older releases may use `.tar.bz2`; both contain a pre-built payload and package metadata so installation does not require compiling software on the target machine. Conda is commonly used for data science, scientific computing, native extensions, and environments that combine Python with C, C++, R, CUDA, or other runtimes.

Conda distribution has four primary building blocks. A **package format** stores the payload and generated metadata, a **recipe** describes how the package is built and which dependencies it requires, a **package manager** resolves dependencies and creates isolated environments, and a **channel** stores packages with searchable indexes. Rattler Build turns the recipe into platform-specific Conda packages before they are published to a channel.

| Building Block | Role | Common Examples |
|----------------|------|-----------------|
| Package Format | Stores the built payload together with generated package metadata. | `.conda`, `.tar.bz2` |
| Build Recipe | Defines package metadata, build instructions, dependencies, and tests. | `recipe/recipe.yml`, `recipe/variants.yaml` |
| Package Manager | Resolves dependencies and creates or updates isolated environments. | `conda`, `mamba`, `micromamba`, `pixi` |
| Remote Repository | Publishes packages and channel indexes for supported platforms and architectures. | conda-forge, Anaconda.org, prefix.dev |

### Project Layout

A Conda package is built with a dedicated recipe directory alongside the project source code.

```text
libs/irislab-tools/
├── cpp/
│   ├── CMakeLists.txt
│   ├── bindings.cpp
│   ├── irislab.cpp
│   └── irislab.hpp
├── recipe/
│   ├── build-irislab-tools.bat
│   ├── build-irislab-tools.sh
│   ├── build-libirislab.bat
│   ├── build-libirislab.sh
│   ├── recipe.yml
│   └── variants.yaml
├── samples/
├── src/
│   └── irislab/
├── tests/
├── environment.yml
└── README.md
```

- `recipe`:
    - `recipe.yml`: Defines package outputs, metadata, dependencies, build steps, entry points, and tests.
    - `variants.yaml`: Selects platform-specific build dependencies and settings.
    - `*.sh`: Unix build scripts that compile and install the native library and Python extension.
    - `*.bat`: Windows build scripts that perform the equivalent platform-specific builds and installs.
- `cpp/`: Contains the native C++ scoring library, public header, pybind11 bindings, and CMake configuration.
- `src/`: Contains the Python package and CLI.
- `environment.yml`: Defines the development environment, including runtime, native, and testing dependencies, plus the pip-only `mediapipe` package.

### Application Interfaces

The `irislab-tools` Conda package provides both a **Python API** and a **command-line interface (CLI)**. Its [`__init__.py`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/src/irislab/__init__.py) defines the public Python interface used by consumers such as the IrisLab API. The `consumer.py` tab shows a standalone example using a sample image from the project directory.

=== "`__init__.py`"

    ```python
    """IrisLab: iris-color analysis from portrait images."""

    from .analyze import ColorAnalysisResult, EyeColorDetectionError, analyze

    __all__ = ["ColorAnalysisResult", "EyeColorDetectionError", "analyze"]
    ```

=== "`consumer.py`"

    ```python
    from pathlib import Path

    from irislab import analyze

    result = analyze(Path("samples/blue-eyes.png"))

    print(result.eye_color)
    print(result.delta_e)
    ```

The same package installs the `irislab` CLI through the recipe's `entry_points` setting. Pass an image path with `--image` to run the analysis from a terminal:

```bash
irislab --image samples/blue-eyes.png
```

### Package Recipe

A Conda recipe declares package identity, source, build steps, dependencies, and tests. The project's [`recipe/recipe.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/recipe/recipe.yml) uses the [v1 recipe format](https://rattler-build.prefix.dev/latest/reference/recipe_file/) for modern Conda package managers such as Pixi. Rattler Build reads it and produces two separately installable packages.

```yaml
schema_version: 1

context:
  version: "0.2.0"

recipe:
  name: irislab-split
  version: ${{ version }}

source:
  - path: ../cpp
    target_directory: cpp
  - path: ../src
    target_directory: src

build:
  number: 0
  skip:
    - not (linux or win64)

outputs:
  - package:
      name: libirislab
    build:
      script:
        - if: win
          then: build-libirislab.bat
          else: build-libirislab.sh
    requirements:
      build:
        - ${{ compiler('cxx') }}
        - ${{ stdlib('c') }}
        - cmake
        - ninja
      run_exports:
        - ${{ pin_subpackage('libirislab', upper_bound='x.x') }}
    tests:
      - if: win
        then:
          package_contents:
            files:
              - Library/bin/irislab.dll
              - Library/lib/irislab.lib
              - Library/include/irislab.hpp
        else:
          script:
            - test -f "$PREFIX/lib/libirislab.so"
            - test -f "$PREFIX/include/irislab.hpp"

  - package:
      name: irislab-tools
    build:
      script:
        - if: win
          then: build-irislab-tools.bat
          else: build-irislab-tools.sh
      python:
        entry_points:
          - irislab = irislab.cli:main
    requirements:
      build:
        - ${{ compiler('cxx') }}
        - ${{ stdlib('c') }}
        - cmake
        - ninja
      host:
        - python 3.14.*
        - pybind11 >=3.0.2
        - ${{ pin_subpackage('libirislab', exact=True) }}
      run:
        - python >=3.14,<3.15
        - click
        - pillow
        - rich
        - numpy
        - if: linux
          then:
            - glib
            - libgl
            - libegl
            - libgles
        - ${{ pin_subpackage('libirislab', exact=True) }}
    tests:
      - requirements:
          run:
            - pip
        script:
          - python -m pip install mediapipe==1.3.0
          - python -c "import irislab; from irislab._native import delta_e; assert delta_e(0, 0, 0, 3, 4, 0) == 5"
          - irislab --help

about:
  homepage: https://github.com/ValentinTwin1206/modern-python-engineering
  license: Apache-2.0
  summary: Native and Python tools for iris segmentation and perceptual color analysis.
  description: |
    libirislab is a standalone C++ shared library for perceptual CIELAB
    color-distance calculations. irislab-tools provides the image-analysis
    pipeline, Python API, CLI, and pybind11 bindings that link against it.
```

- Top-level recipe fields:
    - `schema_version` and `context`: Select v1 and define the shared version. The expression `${{ version }}` inserts the value from `context`.
    - `recipe`: Names the parent recipe `irislab-split` and reads the shared version from `context`.
    - `source`: Stages the C++ and Python source directories in the build environment.
    - `build`: Sets the build number and skips targets other than Linux and 64-bit Windows. The release workflow currently builds Linux packages for AMD64 and ARM64.
    - `outputs`: Defines the two separately installable packages, and `about` supplies their descriptive metadata.
- `libirislab` output:
    - `build.script`: Selects the platform-specific script that builds and installs the C++ library and header.
    - `requirements.build`: Lists the C++ compiler, standard library, CMake, and Ninja.
    - `requirements.run_exports`: Gives downstream packages a compatible version pin when they link against this library.
    - `tests`: Check that the library and header are present at the expected Linux or Windows paths.
- `irislab-tools` output:
    - `build.script`: Compiles and installs the pybind11 extension with the Python modules. `build.python.entry_points` creates the `irislab` command.
    - `requirements.host`: Supplies Python 3.14, pybind11, and the exact `libirislab` build the extension links against.
    - `requirements.run`: Lists Python, the Python runtime packages, Linux graphics/runtime libraries, and the exact `libirislab` dependency so the matching native library is installed with the tools package.
    - `tests`: Install MediaPipe with pip, exercise the native extension, and run `irislab --help`.

The adjacent [`variants.yaml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/recipe/variants.yaml) selects the Visual Studio standard library on Windows and a sysroot on Linux. On Linux, it sets the glibc baseline to `2.28`:

```yaml
c_stdlib:
  - if: win
    then: vs
    else: sysroot
c_stdlib_version:
  - if: linux
    then: "2.28"
```

### Package Layout

A `.conda` file is a ZIP container with separate compressed metadata and payload archives. `IrisLab` produces two packages from one recipe, allowing C/C++ consumers to install `libirislab` without the Python stack while Python consumers install `irislab-tools` and receive the native library automatically.

=== "`libirislab` — C/C++ payload"

    ```text
    libirislab-1.1.0-<build>.conda
    ├── metadata.json
    ├── info-*.tar.zst
    │   └── info/
    │       ├── about.json
    │       ├── index.json                 # package identity and dependencies
    │       └── run_exports.json          # dependency pins for downstream builds
    └── pkg-*.tar.zst
        ├── include/
        │   └── irislab.hpp
        └── lib/
            └── libirislab.so
    ```

=== "`irislab-tools` — Python payload"

    ```text
    irislab-tools-1.1.0-<build>.conda
    ├── metadata.json
    ├── info-*.tar.zst
    │   └── info/index.json              # depends: libirislab, pillow, rich
    └── pkg-*.tar.zst
        ├── bin/
        │   └── irislab
        └── lib/
            └── python3.14/
                └── site-packages/
                    └── irislab/
                        ├── __init__.py
                        ├── cli.py
                        ├── eye_color.py
                        ├── iris.py
                        ├── analyze.py
                        └── _native.<platform>.so
    ```

## Tradeoffs

### Pros

- ✅ Manages Python and native dependencies
- ✅ Supports compiled libraries
- ✅ Creates isolated environments
- ✅ Provides platform-specific channels

### Cons

- ⚠️ Dependency solving can be slow
- ⚠️ Requires platform-specific builds
- ⚠️ Mixing pip can reduce reproducibility
- ⚠️ Channel priorities add complexity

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

    In the container shell, move into the IrisLab Tools project:

    ```bash
    cd /workspace/libs/irislab-tools
    ```

=== "VS Code"

    Install the *Dev Containers extension* and open the `irislab-compose-project` root folder. In the Command Palette, run **Dev Containers: Reopen in Container**. When the workspace opens, start an integrated terminal and move into the IrisLab Tools project:

    ```bash
    cd /workspace/libs/irislab-tools
    ```

Create a separate Conda environment named `packaging` for the packaging tools. This keeps them separate from the `irislab` development environment described in [Python Conda Environments](../chapter-01/section-03.md). Use Micromamba to create and activate it:

```bash
micromamba create --name packaging \
  --override-channels \
  --channel conda-forge \
  pixi=0.85.0 \
  rattler-build=0.81.0 \
  rattler-index=0.34.12 \
  conda-package-handling
```

- `pixi`: Uploads the built packages to prefix.dev.
- `rattler-build`: Builds and tests the Conda packages from the recipe.
- `rattler-index`: Indexes the build output as a local Conda channel.
- `conda-package-handling`: Provides the `cph` command to list Conda archives and inspect their metadata and packaged files.

### Create the Package

#### Update Package Version

!!! warning "Version updates in CI"
    In larger software projects, CI often updates versions automatically. IrisLab uses [`python-semantic-release`](https://github.com/python-semantic-release/python-semantic-release) to version each component separately. For IrisLab Tools, the tool starts from the latest `irislab-tools-v*` tag and checks the commit messages for changes in `libs/irislab-tools`. It writes one version to `recipe.yml` for both Conda packages. The release step also sets the native library to the same version in `cpp/CMakeLists.txt`.

Assume `libirislab` and `irislab-tools` version `1.0.0` are already published. In `libs/irislab-tools/recipe/recipe.yml`, set `context.version` to `"1.1.0"`. Both outputs take their package version from this field. The recipe pins `irislab-tools` to the exact `libirislab` build it links against, so Conda installs a matching pair.

#### Run the Build

Activate the `packaging` environment before running the packaging command:

```bash
eval "$(micromamba shell hook --shell bash)"
micromamba activate packaging
```

Use a fresh output directory under `.build/` for the package archives:

```bash
mkdir -p "$PWD/.build"
PACKAGE_DIR=$(mktemp -d "$PWD/.build/1.1.0.XXXXXX")
```

The `packaging` environment includes Rattler Build, which turns the recipe into installable Conda packages. From `/workspace/libs/irislab-tools`, run it with the same options as CI. It reads `recipe.yml` and the adjacent `variants.yaml`, builds `libirislab` before `irislab-tools`, and tests both outputs for the current platform. The Python package targets Python 3.14 to match the [IrisLab API](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/api/README.md):

```bash
rattler-build build \
  --recipe recipe/recipe.yml \
  --channel conda-forge \
  --package-format conda \
  --output-dir "$PACKAGE_DIR" \
  --test native
```

Rattler Build writes the archives to platform subdirectories under `$PACKAGE_DIR`. The host can also find them under `libs/irislab-tools/.build/`. Keep the same shell for the commands below so `$PACKAGE_DIR` remains set.

```bash
find "$PACKAGE_DIR" -type f -name '*.conda' -print
```

- `libirislab`: Provides the standalone native C++ library and public header.
- `irislab-tools`: Provides the Python package, CLI, and pybind11 extension.

### Inspect the Package

The two archives have different payloads and dependency metadata, so inspect them separately. The native package should declare compiler runtime dependencies such as `libgcc` and `libstdcxx`, together with a `run_exports` entry. The Python package should declare an exact dependency on the matching `libirislab` build.

=== "libirislab"

    Resolve the native package created in the previous step:

    ```bash
    LIBIRISLAB_PKG="$(find "$PACKAGE_DIR" -type f -name 'libirislab-1.1.0-*.conda' -print -quit)"
    ```

    List the package contents:

    ```bash
    cph list "$LIBIRISLAB_PKG"
    ```

    Extract and inspect its metadata:

    ```bash
    cph extract --info --dest /tmp/libirislab-info "$LIBIRISLAB_PKG"
    cat /tmp/libirislab-info/info/index.json
    ```

=== "irislab-tools"

    Resolve the Python package created in the previous step:

    ```bash
    IRISLAB_TOOLS_PKG="$(find "$PACKAGE_DIR" -type f -name 'irislab-tools-1.1.0-*.conda' -print -quit)"
    ```

    List the package contents:

    ```bash
    cph list "$IRISLAB_TOOLS_PKG"
    ```

    Extract and inspect its metadata:

    ```bash
    cph extract --info --dest /tmp/irislab-tools-info "$IRISLAB_TOOLS_PKG"
    cat /tmp/irislab-tools-info/info/index.json
    ```

### Publish the Package (Do not Reproduce)

!!! warning "Do not reproduce this upload"
    Uploading the Conda packages is shown to demonstrate a complete packaging workflow; students should not reproduce the upload. In practice, CI pipelines typically automate package publishing and run extensive quality gates before release, including tests, linting, and integration checks.

The package upload is handled via `pixi`, a package and environment manager in the Conda ecosystem. Pixi requires an API key for `prefix.dev` to authenticate uploads and reads it from `PREFIX_API_KEY`. Enter the channel-scoped token without echoing it, then export it to the local environment:

```bash
read -rsp "prefix.dev API token: " PREFIX_API_KEY
printf '\n'
export PREFIX_API_KEY
```

Upload `libirislab` before `irislab-tools` because the tools package depends on the native library. In each tab, first verify the built artifact, then upload it to the public `valentintwin1206/irislab` channel on `https://prefix.dev`:

=== "libirislab"

    Find and verify the built native-library package:

    ```bash
    LIBIRISLAB_PKG="$(find "$PACKAGE_DIR" -type f -name 'libirislab-1.1.0-*.conda' -print -quit)"
    test -n "$LIBIRISLAB_PKG"
    printf 'Built package:\n%s\n' "$LIBIRISLAB_PKG"
    ```

    Upload the package:

    ```bash
    pixi upload prefix --channel valentintwin1206/irislab "$LIBIRISLAB_PKG"
    ```

=== "irislab-tools"

    Find and verify the built tools package:

    ```bash
    IRISLAB_TOOLS_PKG="$(find "$PACKAGE_DIR" -type f -name 'irislab-tools-1.1.0-*.conda' -print -quit)"
    test -n "$IRISLAB_TOOLS_PKG"
    printf 'Built package:\n%s\n' "$IRISLAB_TOOLS_PKG"
    ```

    After uploading `libirislab`, upload the tools package:

    ```bash
    pixi upload prefix --channel valentintwin1206/irislab "$IRISLAB_TOOLS_PKG"
    ```

After publishing, check that the channel indexes both `1.1.0` packages:

```bash
micromamba search --override-channels --channel https://prefix.dev/valentintwin1206/irislab 'libirislab=1.1.0'
micromamba search --override-channels --channel https://prefix.dev/valentintwin1206/irislab 'irislab-tools=1.1.0'
```

## Consumer Workflow

### Install the Package

In the Dev Container, create a separate example consumer project in your home directory:

```bash
mkdir -p "$HOME/irislab-consumer"
```

Move into the consumer project:

```bash
cd "$HOME/irislab-consumer"
```

Create this consumer `environment.yml` to install the assumed `1.0.0` release. The solver selects the matching `libirislab` build automatically:

```yaml
name: irislab-consumer

channels:
  - https://prefix.dev/valentintwin1206/irislab
  - conda-forge
  - nodefaults

dependencies:
  - python=3.14
  - irislab-tools=1.0.0
  - pip
  - pip:
      - mediapipe==1.3.0
```

To install the published release, create the environment from that file:

```bash
micromamba env create --file environment.yml
```

To try your local build instead, keep `packaging` active and `$PACKAGE_DIR` set. Index the build output, replace the public IrisLab channel URL in `environment.yml` with the printed `file://` URL, and change the `irislab-tools` pin to `1.1.0`. Then run `micromamba env create --file environment.yml` with that configuration:

```bash
mkdir -p "$PACKAGE_DIR/noarch"
rattler-index fs "$PACKAGE_DIR"
printf 'file://%s\n' "$PACKAGE_DIR"
```

Activate the environment:

```bash
micromamba activate irislab-consumer
```

Download the model with the shared [model download script](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/scripts/download-models.sh) and copy a sample image into the consumer project:

```bash
bash /workspace/scripts/download-models.sh irislab
export IRISLAB_MODEL_PATH=/workspace/.devcontainer/models/face_landmarker.task
mkdir -p samples
cp /workspace/libs/irislab-tools/samples/blue-eyes.png samples/
```

### Use the Package

Use the Python API or CLI from the consumer environment:

=== "Python API"

    Analyze an image with the Python API:

    ```python
    from pathlib import Path

    from irislab import analyze

    result = analyze(Path("samples/blue-eyes.png"))

    print(result.eye_color)
    print(result.lab)
    print(result.closest_profile)
    print(result.delta_e)
    ```

=== "CLI"

    Analyze an image with the CLI:

    ```bash
    irislab --image samples/blue-eyes.png
    ```

## Useful Links

- [Conda Enhancement Proposals (CEP) 13](https://github.com/conda/ceps/blob/main/cep-0013.md)
- [Conda Enhancement Proposals (CEP) 14](https://github.com/conda/ceps/blob/main/cep-0014.md)
