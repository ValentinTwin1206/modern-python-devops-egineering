# Conda Packages

Conda packages distribute Python projects together with managed dependencies from the Conda ecosystem. Unlike Python wheels, which primarily distribute Python packages, Conda packages can bundle Python modules, native libraries, command-line tools, and software from multiple language ecosystems.

The Conda ecosystem covers dependency management, package building, distribution, and installation. the YAML-based package recipes (e.g., `meta.yaml`, `recipe.yaml`) define metadata, dependencies, and build instructions through inline commands or external scripts. The resulting packages bundle the required (Conda package) components, (Conda) channels distribute them, and (Conda) environments install them into a single prefix.

## Applied Project

The applied project is `IrisLab`, a small image-based iris color analysis application. It uses MediaPipe Face Landmarker with a **local machine-learning model** to locate the irises in real photos, then analyzes the extracted pixels with NumPy and CIELAB color space to determine perceptual color features and classify the eye color. The resulting color profile is compared with reference colors using a native C++ library that calculates CIE ΔE color distances and is exposed to Python through `pybind11`. This makes `IrisLab` a good fit for Conda because a single environment manages Python packages, native libraries, compiled C++ code, and local machine-learning dependencies together.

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
{project_root}/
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

- `recipe/meta.yaml`: Defines the two Conda outputs, their dependencies, build steps, entry point, and package tests.
- `cpp/`: Contains the native C++ scoring library, public header, pybind11 bindings, and CMake configuration.
- `src/`: Contains the Python package and CLI.
- `environment.yml`: Defines the development environment, including runtime, native, and testing dependencies, plus the pip-only `mediapipe` package.

### Package Recipe

A Conda package is defined by a YAML recipe that declares package identity, source, build behavior, dependencies, tests, and descriptive metadata. `IrisLab` uses a multi-output recipe so the standalone native library and Python package remain separately reusable.

```yaml
outputs:
  # -------------------------------------------------------------------------
  # libirislab: standalone C++ shared library and headers.
  # -------------------------------------------------------------------------
  - name: libirislab
    script: build-libirislab.sh

    build:
      run_exports:
        - {{ pin_subpackage('libirislab', max_pin='x.x') }}

    requirements:
      build:
        - "{{ compiler('cxx') }}"
        - cmake
        - ninja

  # -------------------------------------------------------------------------
  # irislab-tools: Python package, CLI, and pybind11 extension.
  #
  # The extension is built directly with CMake and links against libirislab.
  # -------------------------------------------------------------------------
  - name: irislab-tools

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
        - python 3.12.*
        - pybind11 >=2.12
        - {{ pin_subpackage('libirislab', exact=True) }}

      run:
        - python >=3.12,<3.13
        - click
        - pillow
        - rich
        - numpy
        - glib
        - libgl
        - libegl
        - libgles
        - {{ pin_subpackage('libirislab', exact=True) }}

    test:
      requires:
        - pip

      commands:
        - python -c "import irislab, irislab._native"
        - python -m pip install mediapipe
        - irislab --help
```

- `libirislab`: Builds the standalone C++ shared library and public header. Its `run_exports` entry provides a compatible library pin to downstream packages.
- `irislab-tools`: Builds the Python package and pybind11 extension. Its exact `pin_subpackage` dependency ensures the extension uses the matching native library.
- `requirements.host`: Supplies Python 3.12 and native build dependencies while the package is compiled. The extension is Python-version-specific, so the runtime requirement also restricts Python to 3.12.
- `requirements.run`: Records the dependencies needed by the installed application.
- `test`: Installs the PyPI-only MediaPipe dependency, then verifies that the extension imports and the generated CLI is available.

### Package Layout

A `.conda` file is a ZIP container with separate compressed metadata and payload archives. `IrisLab` produces two packages from one recipe, allowing C/C++ consumers to install `libirislab` without the Python stack while Python consumers install `irislab-tools` and receive the native library automatically.

=== "`libirislab` — C/C++ payload"

    ```text
    libirislab-0.0.1-<build>.conda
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
    irislab-tools-0.0.1-<build>.conda
    ├── metadata.json
    ├── info-*.tar.zst
    │   └── info/index.json              # depends: libirislab, pillow, rich
    └── pkg-*.tar.zst
        ├── bin/
        │   └── irislab
        └── site-packages/
            ├── irislab/
            │   ├── __init__.py
            │   ├── cli.py
            │   ├── eye_color.py
            │   ├── iris.py
            │   ├── analyze.py
            │   └── _native.<platform>.so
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

For the Conda environment and C++ extension build, see [Python Conda Environments](../chapter-01/section-03.md). Its `Dockerfile.devEnv` image installs Miniconda and the compiler toolchain, configures `conda-forge`, and includes the MediaPipe model and project files. Choose the workflow that matches the local `mpe/proj2_irislab` image:

=== "Build and package locally"

    From the `projects/` directory, use `build.sh` to build the packaging image and open a shell:

    ```bash
    ./build.sh build \
      --path proj2_irislab/Dockerfile.devEnv
    ```

=== "Reuse an existing image"

    From the `projects/` directory, create the host directory for package
    artifacts and run the existing image:

    ```bash
    mkdir -p proj2_irislab/.build
    docker run -it \
      -v "$PWD/proj2_irislab:/app" \
      -v "$PWD/proj2_irislab/.build:/opt/conda/conda-bld" \
      mpe/proj2_irislab \
      /bin/bash
    ```

Install the packaging tools in Conda's `base` environment rather than in the project's `irislab` environment. This separation keeps the *Packaging Workflow* independent from the *Development Workflow*.

```bash
conda install --name base --channel conda-forge \
  pixi=0.85.0 \
  conda-build \
  conda-package-handling
```

- `pixi`: Used to upload the Conda packages to the `valentintwin1206/irislab` channel on `https://prefix.dev`.
- `conda-build`: Reads the Conda recipe, builds its outputs for the target platform, and runs the package tests.
- `conda-package-handling`: Provides the `cph` command to list Conda archives and inspect their metadata and packaged files.

### Create the Package

Before building version `0.0.2`, update both version sources in this table. The recipe applies its version to both Conda outputs, while CMake uses its project version for the native library.

| File | Version change |
|------|----------------|
| [`recipe/meta.yaml`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj2_irislab/recipe/meta.yaml) | Set the shared `version` variable to `0.0.2` for both Conda outputs. |
| [`cpp/CMakeLists.txt`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj2_irislab/cpp/CMakeLists.txt) | Set the CMake project version to `0.0.2`. |

Activate the `base` environment before running the packaging command:

```bash
conda activate base
```

Clear previous (Conda) build artifacts from the default artifact output
directory:

```bash
find "/tmp/conda-bld" -mindepth 1 -delete
```

From the project root, run `conda build` (provided by `conda-build`) to read `recipe/meta.yaml`. It builds `libirislab` first, then builds `irislab-tools`, which contains the Python package and the `_native` extension compiled with
CMake and linked against `libirislab`. The `--channel conda-forge` option supplies the build dependencies. The recipe targets Python 3.12 to match the [IrisLab API](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj3_irislab_api).

```bash
conda build recipe/ --channel conda-forge --croot /tmp/conda-bld
```

Afterwards, the package archives are available in the `/tmp/conda-bld` folder inside the container. Copy the package archives to the bind-mounted directory to make them available on the host:

```bash
mkdir -p /opt/conda/conda-bld
find /tmp/conda-bld -type f \( \
  -name 'libirislab-*.conda' -o -name 'irislab-tools-*.conda' \
\) -exec cp -t /opt/conda/conda-bld {} +
```

The host can then access them in the project `.build` directory.

- `libirislab`: Provides the standalone native C++ library and public header.
- `irislab-tools`: Provides the Python package, CLI, and pybind11 extension.

### Inspect the Package

The two archives have different payloads and dependency metadata, so inspect them separately. The native package should declare compiler runtime dependencies such as `libgcc` and `libstdcxx`, together with a `run_exports` entry. The Python package should declare an exact dependency on the matching `libirislab` build.

=== "libirislab"

    Resolve the native package created in the previous step:

    ```bash
    LIBIRISLAB_PKG="$(find "/opt/conda/conda-bld" -type f -name 'libirislab-*.conda' -print -quit)"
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
    IRISLAB_TOOLS_PKG="$(find "/opt/conda/conda-bld" -type f -name 'irislab-tools-*.conda' -print -quit)"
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
    Uploading the package is shown to demonstrate a complete packaging workflow; students should not reproduce the upload. Typically, a CI pipeline with comprehensive quality gates, version bumps, and release checks is responsible for uploading a package to its target registry. You can build and inspect the artifacts locally. The project's `Dockerfile.devEnv` provides the tools needed for that workflow.

The two Conda packages `libirislab-*.conda` and `irislab-tools-*.conda` are published to the public Conda channel `valentintwin1206/irislab` hosted at `https://prefix.dev`. Inside the development container, verify that both built packages are present:

```bash
ls projects/proj2_irislab/.build/libirislab-0.0.2-*.conda
ls projects/proj2_irislab/.build/irislab-tools-0.0.2-*.conda
```

The package upload is handled via `pixi`, a package and environment manager in the Conda ecosystem. Pixi requires an API key for `prefix.dev` to authenticate uploads and reads it from `PREFIX_API_KEY`. Enter the channel-scoped token without echoing it, then export it to the local environment:

```bash
read -rsp "prefix.dev API token: " PREFIX_API_KEY
printf '\n'
export PREFIX_API_KEY
```

Upload both package artifacts together so consumers can resolve the native library dependency:

```bash
pixi upload prefix --channel valentintwin1206/irislab \
    projects/proj2_irislab/.build/libirislab-0.0.2-*.conda \
    projects/proj2_irislab/.build/irislab-tools-0.0.2-*.conda
```

Verify that both packages are indexed with version `0.0.2` in the public Conda channel by running the following:

```bash
curl -fsSL https://prefix.dev/valentintwin1206/irislab/linux-64/repodata.json | jq
```

## Consumer Workflow

### Install the Package

Create a small consumer project:

```bash
mkdir irislab-consumer && cd irislab-consumer
```

Define the public channels `conda-forge`, `nodefault`, and `prefix.dev/valentintwin1206/irislab` in the `environment.yml`. The package `irislab-tools` has `libirislab` as a direct dependency, so both packages get installed automatically. The `mediapipe` package needs to be set as a nested `pip` dependency.

```yaml
name: irislab-consumer

channels:
  - https://prefix.dev/valentintwin1206/irislab
  - conda-forge
  - nodefaults

dependencies:
  - python=3.12
  - irislab-tools=0.0.1
  - pip
  - pip:
      - mediapipe==0.10.35
```

Create and activate the Conda environment:

```bash
conda env create --file environment.yml
conda activate irislab-consumer
```

To analyze images, also download the Face Landmarker model as described in the
IrisLab project README.

### Use the Package

Use the installed `irislab-tools` package from the `irislab-consumer` environment. It provides both a *Python API* and a *Command-line Interface*.

=== "Python API"

    Activate the consumer environment:

    ```bash
    conda activate irislab-consumer
    ```

    Then,  use the *Python API* by implementing `irislab.analyze()` with the image path. The result exposes the detected eye color and comparison metrics: 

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

    Activate the environment and pass a portrait image to `irislab`. The command prints its iris-color analysis in the terminal:

    ```bash
    conda activate irislab-consumer
    irislab --image samples/blue-eyes.png
    ```
