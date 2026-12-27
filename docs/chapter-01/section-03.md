# Python Conda Environments

This page covers Conda environments and the Conda package ecosystem. In this project, use the `micromamba` command-line tool to create and manage those environments. This workflow can replace the usual `pip` plus `venv` setup when one environment needs Python, Python packages, native libraries, and other non-Python dependencies.

## Applied Project

The applied project is [IrisLab Tools](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/README.md), a library and command-line tool in `libs/irislab-tools` in the [IrisLab monorepo](https://github.com/ValentinTwin1206/irislab-compose-project/tree/main). It uses MediaPipe Face Landmarker with a local model to locate irises in photos, then analyzes the extracted pixels with NumPy and the CIELAB color space. A native C++ library calculates CIE ΔE color distances to compare the resulting color profile with reference colors and is exposed to Python through `pybind11`. Conda is a good fit because the same environment provides the Python packages, native libraries, and build tools.

## Conda Environment Model

Conda can manage the Python interpreter version itself and install non-Python dependencies from Conda channels. One Conda environment can therefore bundle the interpreter, Python packages, native shared libraries, headers, and other runtime files that would otherwise come from the host operating system.

Conda is more than an environment directory. It is an ecosystem made of remote package repositories, channels such as `conda-forge`, a package manager, an environment manager, and conventions for publishing binary scientific software. This is especially useful for projects such as `IrisLab` that combine scientific Python packages, image processing, local machine-learning inference, and compiled C++ code within a single environment.

The simplified diagram compares a plain `venv` workflow with a Conda workflow:

```mermaid
graph TB
    PYPI["pypi.org"]
    DEBIAN["Debian package repository"]
    MICROMAMBA_CLI["Micromamba command-line tool"]
    CONDA_FORGE["conda-forge"]

    PYPI --> VENV["venv + pip"]
    DEBIAN --> VENV_PY["Python 3.x"]
    VENV_PY --> VENV
    VENV --> VENV_DEPS["Python packages / Pillow, mediapipe, pybind11"]
    DEBIAN --> HOST_DEPS["Host packages / CMake, C++ toolchain"]
    VENV_DEPS --> VENV_APP["IrisLab"]
    HOST_DEPS --> VENV_APP

    MICROMAMBA_CLI --> CONDA["Conda environment"]
    CONDA_FORGE --> CONDA
    CONDA --> CONDA_DEPS["One environment prefix / Python, Pillow, CMake"]
    CONDA_DEPS --> CONDA_APP["IrisLab"]
```

### When to Use Conda?

Conda is a strong fit for computer vision, numerical computing, geospatial processing, machine learning, and scientific workflows that need reproducible environments with compiled packages. It is particularly useful when Python bindings and native binaries must be installed and upgraded together.

### Tradeoffs

#### Pros

- ✅ Manages the Python version as part of the environment.
- ✅ Installs Python and non-Python packages together from Conda channels.
- ✅ Keeps Python bindings and native binaries in one environment prefix.
- ✅ Works well for scientific or compiled dependencies.

#### Cons

- ⚠️ Heavier than `venv` in tooling footprint and environment size.
- ⚠️ Uses a separate ecosystem alongside PyPI, so some projects need both `conda` and `pip`.
- ⚠️ Dependency solving can be slower than simpler PyPI-only workflows.
- ⚠️ Pure-Python projects are often simpler with `venv` plus `pip` or `uv`.

### Install Micromamba

The shared IrisLab Dev Container installs the Micromamba version maintained in the root [`versions.env`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/versions.env) catalog into `/usr/local/bin` using the architecture-aware download in its [`.devcontainer/Dockerfile`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.devcontainer/Dockerfile). Outside the Dev Container, use the instructions for your platform below. The Linux command uses the same catalog value; Windows uses WinGet, and macOS uses Homebrew.

=== "Linux"

    The IrisLab Dockerfile downloads the Linux AMD64 binary. Run the same installation steps on an AMD64 Linux host, using the `MICROMAMBA_VERSION` value in `versions.env`:

    ```bash
    mkdir -p "$HOME/.local/bin"
    curl -fsSL "https://micro.mamba.pm/api/micromamba/linux-64/$MICROMAMBA_VERSION" \
      | tar -xvj --strip-components=1 -C "$HOME/.local/bin" bin/micromamba
    export PATH="$HOME/.local/bin:$PATH"
    ```

    > For ARM64, use `linux-aarch64` instead of `linux-64` in the download URL.

=== "Windows"

    Install Micromamba with WinGet:

    ```powershell
    winget install --id Mamba.Micromamba --exact --source winget
    ```

=== "macOS"

    Install Micromamba using [Homebrew](https://brew.sh/):

    ```bash
    brew install micromamba
    ```

After installing, run this command to verify that Micromamba is available in your terminal:

```bash
micromamba --version
```

### Environment Layout

#### Environment Definition

The project's [`environment.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/environment.yml) defines the `irislab` Conda environment. It records the channels and dependencies needed by the project, including Python, scientific and machine-learning packages, native libraries, and development tools. From `libs/irislab-tools`, use `micromamba env create --file environment.yml` to create the environment from this definition.

```yaml
name: irislab

channels:
  - https://prefix.dev/valentintwin1206/irislab
  - conda-forge
  - nodefaults

dependencies:
  # Update alongside versions.env PYTHON_VERSION.
  - python=3.14
  - click
  - rich
  - pillow
  - numpy
  - glib
  - libgl
  - libegl
  - libgles
  - portaudio
  - pybind11
  - cmake
  - ninja
  - pytest
  - mypy
  - python-ruff
  - ruff
  - pip
  - pip:
      # Update alongside versions.env MEDIAPIPE_VERSION.
      - mediapipe==1.3.0
```

- `name`: Sets the Conda environment name to `irislab`.
- `channels`: Tells Micromamba where to resolve Conda packages.
    - `https://prefix.dev/valentintwin1206/irislab`: The project's channel for its published Conda packages.
    - `conda-forge`: The community channel explicitly selected here for the project's scientific, machine-learning, and native packages.
    - `nodefaults`: Prevents Micromamba from adding default package channels.
- `dependencies`: Lists the packages Micromamba should install. Version constraints can pin an exact version or define a range, using operators such as `=`, `==`, `<`, `<=`, `>`, and `>=`. For example, `python=3.14` requests Python 3.14, while leaving a package unpinned lets Micromamba resolve a compatible version from the selected channels.
    - `pip`: Installs `mediapipe` from PyPI because it is listed under the `pip` subsection rather than among the Conda channel packages. Its pinned version is synchronized from the root `versions.env` catalog.

#### Key Directories and Files

The examples below show a typical Conda root prefix after installing the published packages into a named environment. Creating the source-development environment from `environment.yml` installs dependencies and tools; it does not install the published `irislab` command or `libirislab`. In this project, Micromamba stores named environments under the root prefix and uses a separate package cache.

=== "Linux (Debian-based)"

    ```text
    <MAMBA_ROOT_PREFIX>/
    ├── envs/
    │   └── irislab/
    │       ├── bin/
    │       │   ├── python
    │       │   ├── python3.14
    │       │   └── irislab
    │       ├── conda-meta/
    │       ├── include/python3.14/
    │       ├── lib/python3.14/site-packages/
    │       └── lib/libirislab.so
    └── pkgs/
    ```

=== "Windows"

    ```text
    <MAMBA_ROOT_PREFIX>\
    ├── envs\
    │   └── irislab\
    │       ├── python.exe
    │       ├── Scripts\irislab.exe
    │       ├── Lib\site-packages\
    │       ├── Library\bin\
    │       └── conda-meta\
    └── pkgs\
    ```

=== "macOS"

    ```text
    <MAMBA_ROOT_PREFIX>/
    ├── envs/
    │   └── irislab/
    │       ├── bin/python
    │       ├── bin/irislab
    │       ├── conda-meta/
    │       ├── lib/python3.14/site-packages/
    │       └── lib/libirislab.dylib
    └── pkgs/
    ```

- **Micromamba executable:** is installed separately from the root prefix; in the shared Dev Container it lives at `/usr/local/bin/micromamba`.
- **`$MAMBA_ROOT_PREFIX/envs/<name>/`:** is the named Conda environment directory.
- **Environment-local executables:** Linux and macOS use `bin/`; Windows uses the environment root and `Scripts\`.
- **Python packages:** Linux and macOS use `lib/python3.14/site-packages/`; Windows uses `Lib\site-packages\`.
- **Native runtime files:** Conda environments contain shared libraries in `lib/` on Linux and macOS or `Library\bin\` on Windows.
- **`conda-meta/`:** stores package records and environment history.
- **Package cache:** Micromamba stores downloaded packages in its configured cache. The shared Dev Container uses `/home/vscode/.cache/conda/pkgs`.

## Development Workflow

### Create the Environment

The Dev Container is configured to start the IrisLab Stack directly. Its development-tool versions, including `uv`, Micromamba, etc., are defined in the root `versions.env` file and loaded into the container by `compose.yml`. To start the environment, use the Dev Containers CLI from a host terminal or open it in VS Code.

=== "Dev Containers CLI"

    From the repository root on the host, start the default Dev Container and open a shell:

    ```bash
    devcontainer up --workspace-folder .
    devcontainer exec --workspace-folder . bash
    ```

    !!! warning "Install the CLI"
        If the `devcontainer` command is unavailable, see [Install Dev Containers](section-04.md#install-dev-containers).

    In the container shell, move into the IrisLab Tools project:

    ```bash
    cd /workspace/libs/irislab-tools
    ```

=== "VS Code"

    Install the *Dev Containers extension* and open the `irislab-compose-project` root folder. In the Command Palette, run **Dev Containers: Reopen in Container**. When the workspace opens, start an integrated terminal and move into the IrisLab Tools project:

    ```bash
    cd /workspace/libs/irislab-tools
    ```

From that directory, choose one way to create the `irislab` environment: use `environment.yml` for the project setup, or enter the dependencies at the command line to see the individual steps. The Dev Container loads the Python and MediaPipe version variables from `versions.env` through `compose.yml`.

=== "Create from `environment.yml`"

    From `/workspace/libs/irislab-tools`, create the named Conda environment from the checked-in definition. The shared Dev Container stores it under `/home/vscode/.local/share/conda/envs`:

    ```bash
    micromamba env create --file environment.yml
    ```

=== "Create from scratch"

    Create the `irislab` Conda environment and install its packages directly from the configured channels:

    ```bash
    micromamba create --yes --name irislab --override-channels \
        --channel https://prefix.dev/valentintwin1206/irislab \
        --channel conda-forge \
        python=$PYTHON_VERSION click rich pillow numpy glib libgl libegl libgles \
        portaudio pybind11 cmake ninja pytest mypy python-ruff ruff pip
    ```

    Install MediaPipe from PyPI into the new environment:

    ```bash
    micromamba run --name irislab python -m pip install "mediapipe==$MEDIAPIPE_VERSION"
    ```

For either option, load Micromamba's Bash shell hook and activate the Conda environment in the current shell. Keep it active for the remaining commands:

```bash
eval "$(micromamba shell hook --shell bash)"
micromamba activate irislab
```

Download MediaPipe's Face Landmarker float16 model, `face_landmarker.task`, for IrisLab. It detects facial landmarks that the CLI uses to locate irises in images:

```bash
bash ../../scripts/download-models.sh irislab
```

### Add Additional Packages

If you add a package that is not declared in the project, use one of these workflows with Micromamba:

=== "Update from `environment.yml`"

    To add an additional package to the project, add it to the `dependencies` list, such as `- mypy`, in `environment.yml`. Then use Micromamba to update the active Conda environment from the file:

    ```bash
    micromamba env update --file environment.yml --prune
    ```

=== "Install an additional package"

    To add an additional package such as `mypy` directly to the `irislab` Conda environment, run this command. It installs the package from `conda-forge` without changing `environment.yml`:

    ```bash
    micromamba install --name irislab --override-channels --channel conda-forge mypy
    ```


### Run the Project

With `irislab` active, use CMake and Ninja to build the native extension:

```bash
cmake -S cpp -B build-dev -G Ninja -DIRISLAB_BUILD_BINDINGS=ON
cmake --build build-dev
```

Copy the compiled extension into the Python package:

```bash
cp build-dev/_native*.so src/irislab/
```

Point the CLI to the Face Landmarker model downloaded above. Run the module directly from `src/` so changes can be tried without reinstalling the package. Inference runs locally on the CPU by default:

```bash
export IRISLAB_MODEL_PATH=/workspace/.devcontainer/models/face_landmarker.task
PYTHONPATH=src LD_LIBRARY_PATH="$MAMBA_ROOT_PREFIX/envs/irislab/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
    python -m irislab.cli --image samples/blue-eyes.png
```

!!! info "Package Integration Testing"
    For package-level integration testing, build and install the `irislab-tools`
    Conda-format package from [`recipe/recipe.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/recipe/recipe.yml). Rattler Build automatically builds `libirislab`
    and the `_native` extension; manual CMake is only needed for the local
    development loop. Its generated console entry point then becomes available
    in the active environment (see [Conda Packages](../chapter-02/section-03.md)).

### Inspect the Environment

Inspect the available Conda environments and the packages installed in `irislab`:

```bash
micromamba env list
micromamba list --name irislab
which python
python -c "import sys; print(sys.prefix)"
```

### Quality Gates

Activate the `irislab` Conda environment with Micromamba, then build the native extension and run Ruff, mypy, and pytest. The [CI quality gates](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/scripts/quality-gates.sh) run these steps together.

=== "Via Terminal"

    From the component directory, load Micromamba's Bash hook and activate the `irislab` Conda environment:

    ```bash
    cd /workspace/libs/irislab-tools
    eval "$(micromamba shell hook --shell bash)"
    micromamba activate irislab
    ```

    Build the native extension and copy it into the Python package so the tests can import it:

    ```bash
    cmake -S cpp -B build-dev -G Ninja -DIRISLAB_BUILD_BINDINGS=ON
    cmake --build build-dev
    cp build-dev/_native*.so src/irislab/
    ```

    Lint the code with Ruff to catch common Python errors:

    ```bash
    ruff check .
    ```

    Check the Python types with mypy and add `src/` to the import path:

    ```bash
    PYTHONPATH="$PWD/src${PYTHONPATH:+:$PYTHONPATH}" mypy
    ```

    Run pytest with access to the Python source and the shared libraries in the Conda environment:

    ```bash
    PYTHONPATH="$PWD/src${PYTHONPATH:+:$PYTHONPATH}" \
      LD_LIBRARY_PATH="$MAMBA_ROOT_PREFIX/envs/irislab/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" pytest
    ```

=== "Via Poe"

    From the repository root, load Micromamba's Bash hook and activate the `irislab` Conda environment:

    ```bash
    cd /workspace
    eval "$(micromamba shell hook --shell bash)"
    micromamba activate irislab
    ```

    Run the task from the root `pyproject.toml` to build the extension, set the required paths, and run all three checks:

    ```bash
    uvx --from poethepoet==$POETHEPOET_VERSION poe -e simple gates-irislab-tools
    ```
