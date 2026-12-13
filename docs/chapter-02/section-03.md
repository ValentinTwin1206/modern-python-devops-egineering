# Conda Packages

Conda packages distribute Python projects together with managed dependencies from the Conda ecosystem. Unlike Python wheels, which primarily distribute Python packages, Conda packages can bundle Python modules, native libraries, command-line tools, and software from multiple language ecosystems.

The Conda ecosystem covers dependency management, package building, distribution, and installation. the YAML-based package recipes (e.g., `meta.yaml`, `recipe.yaml`) define metadata, dependencies, and build instructions through inline commands or external scripts. The resulting packages bundle the required (Conda package) components, (Conda) channels distribute them, and (Conda) environments install them into a single prefix.

## Applied Project

The applied project is [IrisLab Tools](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/README.md), a library and command-line tool in `libs/irislab-tools` in the [IrisLab monorepo](https://github.com/ValentinTwin1206/irislab-compose-project/tree/main). It uses MediaPipe Face Landmarker to locate irises in photos and compares the extracted colors against reference colors using a native C++ library exposed to Python through `pybind11`. Conda distributes the Python package and native library together with compatible dependencies.

The recipe produces two Conda packages:

| Conda package | Contents |
| ------------- | -------- |
| `libirislab` | Standalone C++ shared library (`libirislab.so`, `.dylib`, or `.dll`) and the public `irislab.hpp` header. |
| `irislab-tools` | Python package, `irislab` CLI, and pybind11 extension. It depends on the matching `libirislab` build. |

## Building Blocks

### Overview

Conda packages are built distributions for multi-language software. Modern Conda packages use the `.conda` format, while older releases may use `.tar.bz2`; both contain a pre-built payload and package metadata so installation does not require compiling software on the target machine. Conda is commonly used for data science, scientific computing, native extensions, and environments that combine Python with C, C++, R, CUDA, or other runtimes.

Conda distribution has four primary building blocks. A **package format** stores the payload and generated metadata, a **recipe** describes how the package is built and which dependencies it requires, a **package manager** resolves dependencies and creates isolated environments, and a **channel** stores packages with searchable indexes. Build tools such as `conda-build` transform a recipe into platform-specific Conda packages before they are published to a channel.

| Building Block | Role | Common Examples |
|----------------|------|-----------------|
| Package Format | Stores the built payload together with generated package metadata. | `.conda`, `.tar.bz2` |
| Build Recipe | Defines package metadata, build instructions, dependencies, and tests. | `recipe/meta.yaml`, `recipe/recipe.yaml` |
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
│   └── meta.yaml
├── samples/
├── src/
│   └── irislab/
├── tests/
├── environment.yml
└── README.md
```

- `recipe`:
    - `meta.yaml`: YAML-based Conda recipe defining package outputs, metadata, dependencies, build steps, entry points, and tests.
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

A Conda recipe declares package identity, source, build steps, dependencies, and tests. The project's [`recipe/meta.yaml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/recipe/meta.yaml) uses two outputs so the standalone native library and Python package remain separately reusable.

```yaml
{% set version = "0.0.0" %}

package:
  name: irislab-split
  version: {{ version }}

source:
  - path: ../cpp
    folder: cpp
  - path: ../src
    folder: src

build:
  number: 0

requirements:
  build:
    - "{{ compiler('cxx') }}"
    - cmake
    - ninja

outputs:

  # -------------------------------------------------------------------------
  # libirislab
  #
  # Standalone C++ color-science library implementing perceptual CIELAB
  # color-distance calculations.
  # -------------------------------------------------------------------------
  - name: libirislab
    version: {{ version }}

    script: build-libirislab.sh  # [unix]
    script: build-libirislab.bat  # [win]

    build:
      run_exports:
        - {{ pin_subpackage('libirislab', max_pin='x.x') }}

    requirements:
      build:
        - "{{ compiler('cxx') }}"
        - cmake
        - ninja

      host: []

      run: []

    test:
      commands:
        - test -f $PREFIX/lib/libirislab${SHLIB_EXT}              # [unix]
        - test -f $PREFIX/include/irislab.hpp                     # [unix]
        - if not exist %LIBRARY_BIN%\\irislab.dll exit 1         # [win]
        - if not exist %LIBRARY_INC%\\irislab.hpp exit 1         # [win]

  # -------------------------------------------------------------------------
  # irislab-tools
  #
  # Python iris-color analysis package, CLI, and pybind11 extension.
  #
  # The Python extension links against libirislab and exposes its native
  # color-distance implementation through irislab._native.
  # -------------------------------------------------------------------------
  - name: irislab-tools
    version: {{ version }}

    script: build-irislab-tools.sh   # [unix]
    script: build-irislab-tools.bat  # [win]

    build:
      entry_points:
        - irislab = irislab.cli:main

    requirements:
      build:
        - "{{ compiler('cxx') }}"
        - cmake
        - ninja

      host:
        - python 3.14.*
        - pybind11 >=2.12
        - {{ pin_subpackage('libirislab', exact=True) }}

      run:
        - python >=3.14,<3.15
        - click
        - pillow
        - rich
        - numpy
        - glib  # [linux]
        - libgl  # [linux]
        - libegl  # [linux]
        - libgles  # [linux]
        - {{ pin_subpackage('libirislab', exact=True) }}

    test:
      requires:
        - pip
        - pytest
        - python-ruff
        - ruff

      commands:
        - python -m pip install mediapipe==1.3.0
        - python -c "import irislab, irislab._native"
        - irislab --help

about:
  home: https://github.com/ValentinTwin1206/modern-python-engineering
  summary: Native and Python tools for iris segmentation and perceptual color analysis.
  description: |
    IrisLab demonstrates a Conda-only Python and C++ application for
    iris-color analysis.

    It ships as two Conda packages:

      * libirislab
        A standalone C++ shared library implementing perceptual CIELAB
        color-distance calculations.

      * irislab-tools
        The Python API, command-line interface, image-analysis pipeline,
        and pybind11 bindings that link against libirislab.

    The application extracts iris pigmentation from images, analyzes color
    characteristics using NumPy, and uses the native C++ library for
    perceptual color-distance calculations.

  license: Apache-2.0
```

- Top-level recipe fields:
    - `package`: Names the parent recipe `irislab-split` and sets its shared version to `0.0.2`.
    - `source`: Stages the C++ and Python source directories in the build environment.
    - `build.number`: Sets the build number, while top-level `requirements.build` lists tools shared by the outputs.
    - `outputs`: Defines the two separately installable packages, and `about` supplies their descriptive metadata.
- `libirislab` output:
    - `script`: Builds and installs the standalone C++ shared library and public header using the platform-specific build script.
    - `requirements.build`: Lists the C++ compiler, CMake, and Ninja needed during compilation; the `host` and `run` lists are empty.
    - `build.run_exports`: Provides downstream consumers with a compatible version pin when they link against this library.
    - `test.commands`: Checks that the library and header were installed at their expected Unix or Windows paths.
- `irislab-tools` output:
    - `script`: Uses CMake to compile the pybind11 extension and installs it with the Python modules. `build.entry_points` creates the `irislab` command from `irislab.cli:main`.
    - `requirements.build`: Supplies the C++ compiler, CMake, and Ninja. `requirements.host` supplies Python 3.x and pybind11 to build the extension, plus the exact `libirislab` output it links against.
    - `requirements.run`: Lists Python, the Python runtime packages, Linux graphics/runtime libraries, and the exact `libirislab` dependency so the matching native library is installed with the tools package.
    - `test.requires`: Adds pip for testing. `test.commands` installs the pinned PyPI-only MediaPipe package, checks that the Python package and native extension import, and verifies that the CLI is available.

### Package Layout

A `.conda` file is a ZIP container with separate compressed metadata and payload archives. `IrisLab` produces two packages from one recipe, allowing C/C++ consumers to install `libirislab` without the Python stack while Python consumers install `irislab-tools` and receive the native library automatically.

=== "`libirislab` — C/C++ payload"

    ```text
    libirislab-0.0.2-<build>.conda
    ├── metadata.json
    ├── info-*.tar.zst
    │   └── info/
    │       ├── about.json
    │       ├── index.json                 # depends: compiler runtimes and run_exports
    │       └── recipe/meta.yaml
    └── pkg-*.tar.zst
        ├── include/
        │   └── irislab.hpp
        └── lib/
            └── libirislab.so
    ```

=== "`irislab-tools` — Python payload"

    ```text
    irislab-tools-0.0.2-<build>.conda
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

    From the repository root on the host, start the stack and open a shell:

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

Create a separate Conda environment named `packaging` for the packaging tools. This keeps them separate from the `irislab` development environment described in [Python Conda Environments](../chapter-01/section-03.md).

```bash
conda create --name packaging --override-channels --channel conda-forge \
  pixi=0.85.0 \
  conda-build \
  conda-package-handling
```

- `pixi`: Used to upload the Conda packages to the `valentintwin1206/irislab` channel on `https://prefix.dev`.
- `conda-build`: Reads the Conda recipe, builds its outputs for the target platform, and runs the package tests.
- `conda-package-handling`: Provides the `cph` command to list Conda archives and inspect their metadata and packaged files.

### Create the Package

The recipe and CMake project both declare `0.0.0` on `main`. For this local exercise, set both versions to `0.0.3`. The recipe applies its version to both Conda outputs, while CMake uses its project version for the native library.

| File | Version change |
|------|----------------|
| `recipe/meta.yaml` | Set the shared `version` variable to `0.0.3` for both Conda outputs. |
| [`cpp/CMakeLists.txt`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/cpp/CMakeLists.txt) | Set the CMake project version to `0.0.3`. |

Activate the `packaging` environment before running the packaging command:

```bash
source /opt/conda/etc/profile.d/conda.sh
conda activate packaging
```

Use a temporary directory for the build work and a fresh output directory under `.build/` for the package archives:

```bash
BUILD_ROOT=$(mktemp -d /tmp/irislab-conda-build.XXXXXX)
mkdir -p "$PWD/.build"
PACKAGE_DIR=$(mktemp -d "$PWD/.build/0.0.3.XXXXXX")
```

From `/workspace/libs/irislab-tools`, run `conda-build` to read `recipe/meta.yaml`. It builds `libirislab` first, then builds `irislab-tools` and links its `_native` extension against that library. The recipe targets Python 3.14 to match the [IrisLab API](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/api/README.md).

```bash
conda-build recipe/ \
  --override-channels \
  --channel conda-forge \
  --croot "$BUILD_ROOT" \
  --output-folder "$PACKAGE_DIR"
```

Conda-build writes the finished archives under `$PACKAGE_DIR`. Because it is inside the mounted workspace, the host can also find the archives under `libs/irislab-tools/.build/` in its checkout. Keep the same shell for the commands below so `$PACKAGE_DIR` remains set.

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
    LIBIRISLAB_PKG="$(find "$PACKAGE_DIR" -type f -name 'libirislab-0.0.3-*.conda' -print -quit)"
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
    IRISLAB_TOOLS_PKG="$(find "$PACKAGE_DIR" -type f -name 'irislab-tools-0.0.3-*.conda' -print -quit)"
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
    LIBIRISLAB_PKG="$(find "$PACKAGE_DIR" -type f -name 'libirislab-0.0.3-*.conda' -print -quit)"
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
    IRISLAB_TOOLS_PKG="$(find "$PACKAGE_DIR" -type f -name 'irislab-tools-0.0.3-*.conda' -print -quit)"
    test -n "$IRISLAB_TOOLS_PKG"
    printf 'Built package:\n%s\n' "$IRISLAB_TOOLS_PKG"
    ```

    After uploading `libirislab`, upload the tools package:

    ```bash
    pixi upload prefix --channel valentintwin1206/irislab "$IRISLAB_TOOLS_PKG"
    ```

Verify that both practice packages are indexed with version `0.0.3` in the public Conda channel by running the following:

```bash
conda search --override-channels --channel https://prefix.dev/valentintwin1206/irislab 'libirislab=0.0.3'
conda search --override-channels --channel https://prefix.dev/valentintwin1206/irislab 'irislab-tools=0.0.3'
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

Create this consumer `environment.yml` to install the published release:

```yaml
name: irislab-consumer

channels:
  - https://prefix.dev/valentintwin1206/irislab
  - conda-forge
  - nodefaults

dependencies:
  - python=3.14
  - irislab-tools=0.0.2
  - pip
  - pip:
      - mediapipe==1.3.0
```

To install the published release, create the environment from that file:

```bash
conda env create --file environment.yml
```

To try the two packages from the local exercise instead, use the same shell in which you built them, with `packaging` still active and `$PACKAGE_DIR` set. Index the build output as a local channel, replace its public channel URL with `file://$PACKAGE_DIR` in the consumer `environment.yml` (using the expanded absolute path), and change the `irislab-tools` pin to `0.0.3`. Then run `conda env create --file environment.yml` instead of creating the published-release environment:

```bash
mkdir -p "$PACKAGE_DIR/noarch"
conda index "$PACKAGE_DIR"
printf 'file://%s\n' "$PACKAGE_DIR"
```

Activate the environment:

```bash
source /opt/conda/etc/profile.d/conda.sh
conda activate irislab-consumer
```

Download the model with the shared [model download script](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/scripts/download-models.sh) and copy a sample image into the consumer project:

```bash
bash /workspace/.devcontainer/scripts/download-models.sh irislab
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
