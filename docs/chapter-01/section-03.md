# Python Conda Environments

This page covers Conda as both a package manager and an environment manager. Conda can replace the usual `pip` plus `venv` workflow when one tool needs to manage Python, Python packages, native libraries, and other non-Python dependencies.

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
    CONDA_INSTALLER["Miniconda / Miniforge installer"]
    CONDA_FORGE["conda-forge"]

    PYPI --> VENV["venv + pip"]
    DEBIAN --> VENV_PY["Python 3.x"]
    VENV_PY --> VENV
    VENV --> VENV_DEPS["Python packages / Pillow, mediapipe, pybind11"]
    DEBIAN --> HOST_DEPS["Host packages / CMake, C++ toolchain"]
    VENV_DEPS --> VENV_APP["IrisLab"]
    HOST_DEPS --> VENV_APP

    CONDA_INSTALLER --> CONDA["Conda"]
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

### Install Conda

Conda is available on Linux, Windows, and macOS. A common starting point is **Miniconda**, a minimal distribution 
containing Conda, Python, and the packages required to run them.

A user installation typically lives under `~/miniconda3` on Linux and macOS.

=== "Linux"

    Download the Miniconda installer for Linux x86-64:

    ```bash
    curl -LsSf \
      -o miniconda.sh \
      https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh
    ```

    Install Miniconda into your home directory:

    ```bash
    bash miniconda.sh -b -p "$HOME/miniconda3"
    ```

    Initialize Conda for Bash:

    ```bash
    "$HOME/miniconda3/bin/conda" init bash
    ```

    Restart the shell or load the updated configuration:

    ```bash
    source ~/.bashrc
    ```

    Verify the installation:

    ```bash
    conda --version
    ```

    !!! note "ARM64 / AArch64"
        On an ARM64 Linux system, use `Miniconda3-latest-Linux-aarch64.sh` instead.

=== "Windows"

    Install Miniconda with Windows Package Manager:

    ```powershell
    winget install Anaconda.Miniconda3
    ```

    Open a new terminal and verify the installation:

    ```powershell
    conda --version
    ```

=== "macOS"

    For an Apple Silicon Mac, download the ARM64 installer:

    ```bash
    curl -LsSf \
      -o miniconda.sh \
      https://repo.anaconda.com/miniconda/Miniconda3-latest-MacOSX-arm64.sh
    ```

    Install Miniconda:

    ```bash
    bash miniconda.sh -b -p "$HOME/miniconda3"
    ```

    Initialize Conda for the default Zsh shell:

    ```bash
    "$HOME/miniconda3/bin/conda" init zsh
    ```

    Restart the shell or load the updated configuration:

    ```bash
    source ~/.zshrc
    ```

    Verify the installation:

    ```bash
    conda --version
    ```

    !!! note "Intel Macs"
        On an Intel Mac, use `Miniconda3-latest-MacOSX-x86_64.sh` instead.

!!! warning
    Run `conda init bash`, `conda init powershell`, or `conda init zsh` only when you want Conda activation integrated into future shells. Initialization can leave the `base` environment active by default.

### Environment Layout

#### Environment Definition

The project's [`environment.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/environment.yml) defines the `irislab` Conda environment. It records the channels and dependencies needed by the project, including Python, scientific and machine-learning packages, native libraries, and development tools. From `libs/irislab-tools`, use `conda env create --file environment.yml` to create the environment from this definition.

```yaml
name: irislab

channels:
  - https://prefix.dev/valentintwin1206/irislab
  - conda-forge
  - nodefaults

dependencies:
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
      - mediapipe==1.3.0
```

- `name`: Sets the Conda environment name to `irislab`.
- `channels`: Tells Conda where to resolve Conda-managed packages.
    - `https://prefix.dev/valentintwin1206/irislab`: The project's channel for its published Conda packages.
    - `conda-forge`: The community channel explicitly selected here for the project's scientific, machine-learning, and native packages.
    - `nodefaults`: Prevents Conda from adding the Anaconda `defaults` channels.
- `dependencies`: Lists the packages that Conda should install. Version constraints can pin an exact version or define a range, using operators such as `=`, `==`, `<`, `<=`, `>`, and `>=`. For example, `python=3.14` requests Python 3.14, while leaving a package unpinned lets Conda resolve a compatible version from the selected channels.
    - `pip`: Installs `mediapipe` from PyPI, as it is not installed from Conda dependencies in this environment definition.

#### Key Directories and Files

The examples below show the common layout after installing the published packages into a named Conda environment. Creating the source-development environment from `environment.yml` installs the dependencies and tools; it does not install the published `irislab` command or `libirislab`. Conda can also keep named environments and package caches outside its installation prefix, as the shared Dev Container does.

=== "Linux (Debian-based)"

    ```text
    <conda-prefix>/
    ├── bin/conda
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
    <conda-prefix>\
    ├── condabin\conda.bat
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
    <conda-prefix>/
    ├── bin/conda
    ├── envs/
    │   └── irislab/
    │       ├── bin/python
    │       ├── bin/irislab
    │       ├── conda-meta/
    │       ├── lib/python3.14/site-packages/
    │       └── lib/libirislab.dylib
    └── pkgs/
    ```

- **Conda executable:** lives under the installation prefix, such as `~/miniconda3/bin/conda` or `%UserProfile%\miniconda3\condabin\conda.bat`.
- **`<conda-prefix>/envs/<name>/`:** is the named environment directory.
- **Environment-local executables:** Linux and macOS use `bin/`; Windows uses the environment root and `Scripts\`.
- **Python packages:** Linux and macOS use `lib/python3.14/site-packages/`; Windows uses `Lib\site-packages\`.
- **Native runtime files:** Conda installs shared libraries into `lib/` on Linux and macOS or `Library\bin\` on Windows.
- **`conda-meta/`:** stores Conda package records and environment history.
- **`pkgs/`:** stores the shared package cache for the Conda installation prefix.

## Development Workflow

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

From that directory, choose one way to create the `irislab` environment: use `environment.yml` for the project setup, or enter the dependencies at the command line to see the individual steps.

=== "Create from `environment.yml`"

    Create the named environment from the checked-in definition. The shared Dev Container places it under `$CONDA_ENVS_PATH` in the `vscode` user's home directory:

    ```bash
    conda env create --file environment.yml
    ```

=== "Create from scratch"

    Create the `irislab` environment and install its Conda dependencies directly from the Conda command line:

    ```bash
    conda create --yes --name irislab --override-channels \
        --channel https://prefix.dev/valentintwin1206/irislab \
        --channel conda-forge \
        python=3.14 click rich pillow numpy glib libgl libegl libgles \
        portaudio pybind11 cmake ninja pytest mypy python-ruff ruff pip
    ```

    Install MediaPipe from PyPI into the new environment:

    ```bash
    conda run --name irislab python -m pip install 'mediapipe==1.3.0'
    ```

For either option, load the Conda shell function and activate the environment in the current Bash shell. Keep it active for the remaining commands:

```bash
source /opt/conda/etc/profile.d/conda.sh
conda activate irislab
```

Download MediaPipe's Face Landmarker float16 model, `face_landmarker.task`, for IrisLab. It detects facial landmarks that the CLI uses to locate irises in images:

```bash
bash ../../scripts/download-models.sh irislab
```

### Add Additional Packages

In case you add a package that is not declared in the project, use one of these Conda workflows:

=== "Update from `environment.yml`"

    To add an additional package to the project, add it to the `dependencies` list such as `- mypy` in `environment.yml`. Then run this command from the project directory to update the active Conda environment from the file:

    ```bash
    conda env update --file environment.yml --prune
    ```

=== "Install an additional package"

    To add an additional package such as `mypy` directly to the active `irislab` environment, run this command. It installs the package from `conda-forge` without changing `environment.yml`:

    ```bash
    conda install --override-channels --channel conda-forge mypy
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
PYTHONPATH=src LD_LIBRARY_PATH="$CONDA_PREFIX/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
    python -m irislab.cli --image samples/blue-eyes.png
```

!!! info "Package Integration Testing"
    For package-level integration testing, build and install the `irislab-tools`
    Conda package from [`recipe/recipe.yml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/recipe/recipe.yml). Rattler Build automatically builds `libirislab`
    and the `_native` extension; manual CMake is only needed for the local
    development loop. Its generated console entry point then becomes available
    in the active environment (see [Conda Packages](../chapter-02/section-03.md)).

### Inspect the Environment

Inspect the active Conda environment and its installation prefix:

```bash
conda info --envs
conda list
which python
python -c "import sys; print(sys.prefix)"
```

### Quality Gates

Use the `irislab` Conda environment to build the native extension and run Ruff, mypy, and pytest. The [CI quality gates](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/scripts/quality-gates.sh) run these steps together.

=== "Via Terminal"

    Activate the `irislab` Conda environment from the component directory:

    ```bash
    cd /workspace/libs/irislab-tools
    source /opt/conda/etc/profile.d/conda.sh
    conda activate irislab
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

    Run pytest with access to the Python source and Conda's shared libraries:

    ```bash
    PYTHONPATH="$PWD/src${PYTHONPATH:+:$PYTHONPATH}" \
      LD_LIBRARY_PATH="$CONDA_PREFIX/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" pytest
    ```

=== "Via Poe"

    From the repository root, activate the `irislab` Conda environment:

    ```bash
    cd /workspace
    source /opt/conda/etc/profile.d/conda.sh
    conda activate irislab
    ```

    Run the task from the root `pyproject.toml` to build the extension, set the required paths, and run all three checks:

    ```bash
    uvx --from poethepoet==0.49.0 poe -e simple gates-irislab-tools
    ```
