# Python `venv` Environments

This page covers Python's standard-library `venv` module.

## Applied Project

The applied project is [pAIguard](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/README.md) *[pie guard]*, a Python library in `libs/paiguard` in the [IrisLab monorepo](https://github.com/ValentinTwin1206/irislab-compose-project/tree/main). It runs local image classifiers to screen uploaded images for NSFW ("*not safe for work*") content and violence; the IrisLab API uses these checks to moderate uploads before iris analysis. The library uses a `src` layout, keeping importable code separate from tests and project configuration. Its own code is pure Python, so the project's Python dependencies and development tools can be isolated in a project-local `venv`. With the optional `models` extra, PyTorch is installed from its CPU index and model weights are downloaded separately.

!!! info "Interactive Jupyter Notebook"
    For a hands-on introduction to the environment itself, see [The Isolation Awakens](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/notebooks/nb2_python_venv_lab/python_venv_lab.ipynb) and its [setup instructions](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/notebooks/nb2_python_venv_lab/README.md).

## `venv` Environment Model

`venv` has shipped with Python since Python 3.3 in 2012, when it was introduced to give Python a standard built-in tool for project-level isolation. It creates a project-local directory with a private interpreter, `pip`, a package directory, console scripts, and a `pyvenv.cfg` file, while activation is mostly a `PATH` change so the environment-local interpreter resolves first even though the standard library still comes from the base Python installation. Treat that `.venv/` directory as disposable rather than movable: virtual environments often record absolute paths, so rebuilding from dependency files is safer than relocating the environment directory byte-for-byte.

### When to Use `venv`?

Because it is built in, lightweight, and close to standard Python packaging, `venv` is a good default for small web services, command-line tools, tutorials, libraries, and scripts whose dependencies come cleanly from PyPI. It is also a good fit when you want to inspect Python's environment mechanics directly.

### Tradeoffs

#### Pros

- ✅ Bundled with Python 
- ✅ Familiar to most Python users.
- ✅ Lightweight folder-based environment that is easy to inspect and remove.
- ✅ Clear `PATH` and `sys.path` behavior once the environment is activated.

#### Cons

- ⚠️ Does not manage Python versions by itself.
- ⚠️ Cannot install non-Python system libraries (e.g. compiler toolchains, etc.)
- ⚠️ Does not manage dependencies or reproducible installs by itself
- ⚠️ Zero portability once created (paths are hardcoded)

### Install `venv`

`venv` is bundled with Python, so there is no separate PyPI package to install. If you do not have a Python interpreter yet, see [Install Python](section-01.md#install-python).

=== "Linux (Debian-based)"

    If `venv` support is absent, install the distribution-supported package with `apt`:

    ```bash
    sudo apt install python3-venv
    ```

=== "Windows"

    The standard Python installation includes `venv`.
    
=== "macOS"

    The standard Python installation includes `venv`.

### Environment Layout

#### Environment Definition

The project's [`pyproject.toml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/pyproject.toml) declares the package name, supported Python versions, build backend, and runtime and development dependencies. Creating `.venv/` provides an isolated interpreter; `pip` or `uv` reads the manifest when installing the project.

```toml
[build-system]
requires = ["uv_build>=0.13.3,<0.14"]
build-backend = "uv_build"

[project]
name = "paiguard"
version = "0.0.0"
description = "Lightweight local AI image content moderation for Python applications."
readme = "README.md"
requires-python = ">=3.11"
license = "Apache-2.0"
license-files = ["LICENSE"]
authors = [
    { name = "Julius Pravtchev" },
    { name = "Valentin Pravtchev" }
]
keywords = [
    "AI",
    "computer vision",
    "image moderation",
    "NSFW detection",
    "violence detection",
    "content moderation",
]
classifiers = [
    "Development Status :: 3 - Alpha",
    "Intended Audience :: Developers",
    "License :: OSI Approved :: Apache Software License",
    "Operating System :: OS Independent",
    "Programming Language :: Python :: 3",
    "Programming Language :: Python :: 3.11",
    "Programming Language :: Python :: 3.12",
    "Programming Language :: Python :: 3.13",
    "Programming Language :: Python :: 3.14",
    "Topic :: Multimedia :: Graphics",
    "Topic :: Security",
    "Topic :: Software Development :: Libraries :: Python Modules",
]
dependencies = [
    "pydantic>=2.0", 
    "pillow>=10.0"
]

[project.optional-dependencies]
models = [
    "numpy>=1.26", 
    "onnxruntime>=1.17", 
    "torch>=2.2", 
    "transformers>=4.49"
]


[project.urls]
Documentation = "https://valentintwin1206.github.io/modern-python-devops-egineering/"
Repository = "https://github.com/ValentinTwin1206/modern-python-devops-egineering"
Issues = "https://github.com/ValentinTwin1206/modern-python-devops-egineering/issues"

[dependency-groups]
dev = [
    "mypy>=1.13,<3",
    "pytest>=8",
    "ruff>=0.15.12",
]

[tool.mypy]
files = ["src"]
check_untyped_defs = true

# Install the CPU-only build of PyTorch. Only `torch` uses this index.
[tool.uv.sources]
torch = { index = "pytorch-cpu" }

[[tool.uv.index]]
name = "pytorch-cpu"
url = "https://download.pytorch.org/whl/cpu"
explicit = true

[tool.ruff]
line-length = 88
target-version = "py314"
output-format = "github"

[tool.ruff.lint]
select = ["E4", "E7", "E9", "F"]

[tool.uv.build-backend]
module-root = "src"

# Releases are cut by python-semantic-release from Conventional Commits that
# touch this directory. Run it from here; see CONTRIBUTING.md.
[tool.semantic_release]
commit_parser = "conventional-monorepo"
tag_format = "paiguard-v{version}"
commit_message = """chore(release): paiguard@{version}

Automatically generated by python-semantic-release"""
version_toml = ["pyproject.toml:project.version"]
allow_zero_version = true
major_on_zero = false
build_command = """
    set -e
    uv lock --upgrade-package "$PACKAGE_NAME"
    git add uv.lock
    uv build
"""

[tool.semantic_release.commit_parser_options]
path_filters = ["."]
```

- `requires-python`: Declares that PaiGuard supports Python 3.11 and newer. Since `venv` does not install or select Python, create the environment with a compatible interpreter.
- `dependencies`: Lists the packages PaiGuard needs at runtime; `uv sync` installs them into the project environment.
- `[project.optional-dependencies].models`: Lists optional runtime dependencies in the `models` extra; `uv sync --extra models` installs them into the project environment.
- `[dependency-groups].dev`: Separates mypy, pytest, and Ruff from runtime requirements.
- `[tool.*]`: Holds tool-specific settings in tables such as `[tool.uv]`, `[tool.ruff]`, etc. When a tool supports it, keeping its configuration here avoids separate tool-specific `.ini` or `.toml` files and helps make `pyproject.toml` the single source of truth for project and tool settings.

#### Key Directories and Files

The exact directory names vary by operating system, but each `venv` still contains an environment-local interpreter, console scripts, a package directory, headers, and `pyvenv.cfg`.

=== "Linux"

    ```text
    .venv/
    ├── bin/
    │   ├── activate
    │   ├── activate.csh
    │   ├── activate.fish
    │   ├── pip
    │   ├── pip3
    │   ├── pip3.x
    │   ├── python
    │   ├── python3
    │   └── python3.x
    ├── include/
    │   └── python3.x/
    ├── lib/
    │   └── python3.x/
    │       └── site-packages/
    │           ├── pip/
    │           └── pip-*.dist-info/
    ├── lib64/
    └── pyvenv.cfg
    ```

=== "Windows"

    ```text
    .venv\
    ├── Include\
    ├── Lib\
    │   └── site-packages\
    │       ├── pip\
    │       └── pip-*.dist-info\
    ├── Scripts\
    │   ├── Activate.ps1
    │   ├── activate.bat
    │   ├── pip.exe
    │   ├── python.exe
    │   └── pythonw.exe
    └── pyvenv.cfg
    ```

=== "macOS"

    ```text
    .venv/
    ├── bin/
    │   ├── activate
    │   ├── activate.csh
    │   ├── activate.fish
    │   ├── pip
    │   ├── pip3
    │   ├── pip3.x
    │   ├── python
    │   ├── python3
    │   └── python3.x
    ├── include/
    │   └── python3.x/
    ├── lib/
    │   └── python3.x/
    │       └── site-packages/
    │           ├── pip/
    │           └── pip-*.dist-info/
    └── pyvenv.cfg
    ```

- **Executable directory:** on Linux and macOS, `.venv/bin/` contains the virtual environment's Python executables, `pip`, and shell activation scripts. On Windows, the equivalent directory is `.venv\Scripts\`, which holds `python.exe`, `pip.exe`, and activation scripts such as `Activate.ps1` and `activate.bat`. On Linux, a fresh `venv` commonly uses symlinks for the Python executables, so the environment-local `python3` can still point back to the base interpreter while the surrounding environment changes where packages and scripts are installed.

    Inspect the executable directory:

    ```bash
    ls -lah .venv/bin/
    ```

    A shortened output focused on the executable entries looks like this:

    ```text
    -rwxr-xr-x 1 user user  253 May  9 05:46 pip
    -rwxr-xr-x 1 user user  253 May  9 05:46 pip3
    -rwxr-xr-x 1 user user  253 May  9 05:46 pip3.14
    lrwxrwxrwx 1 user user    7 May  9 05:46 python -> python3
    lrwxrwxrwx 1 user user   16 May  9 05:46 python3 -> /usr/bin/python3
    lrwxrwxrwx 1 user user    7 May  9 05:46 python3.14 -> python3
    ```

    The arrows show the redirect chain. `python` points to `python3`, `python3.14` points to `python3`, and `python3` points to the base interpreter at `/usr/bin/python3`.

- **Header directory:** Linux and macOS store headers under `.venv/include/python3.x/`, while Windows uses `.venv\Include\`. These headers are used when native extensions compile against the interpreter inside the virtual environment.

- **Package directory:** Linux and macOS store installed packages under `.venv/lib/python3.x/site-packages/`, while Windows uses `.venv\Lib\site-packages\`. A fresh Python 3.x `venv` typically contains `pip/` and its `.dist-info` metadata and no project dependencies yet.

- **`lib64/`:** is a platform-specific library alias that appears on some Linux systems.

- **`pyvenv.cfg`:** stores the base interpreter reference and flags such as whether system site-packages are visible. When you run the environment-local `python3`, CPython reads this file early during startup. The `home` key points back to the base Python installation that owns the standard library, while `sys.prefix` and `sys.exec_prefix` are redirected to the local `.venv/` directory. The `command` entry can also record the path used when the environment was created, which is one reason a copied or renamed `.venv/` can keep pointing at the original project location.

    A fresh `pyvenv.cfg` looks like this:

    ```ini
    home = /usr/bin
    include-system-site-packages = false
    version = 3.14.4
    executable = /usr/bin/python3.14
    command = /usr/bin/python3 -m venv /workspace/libs/paiguard/.venv
    ```

#### Activation and Import Path

- **Environment-local interpreter:** activation puts the virtual environment's executable directory at the front of `PATH`. On Linux and macOS that means `.venv/bin/`; on Windows it means `.venv\Scripts\`. It does not change Python itself; it changes which executable the shell finds first when you run `python`, `python3`, `py`, or `pip`.

    ```text
    Before activation:
    PATH=/usr/local/bin:/usr/bin:/bin:...
    python3 -> /usr/bin/python3

    After activation:
    PATH=/path/to/project/.venv/bin:/usr/local/bin:/usr/bin:/bin:...
    python3 -> /path/to/project/.venv/bin/python3
    ```

- **Environment-local packages:** installed packages land under the environment-local `site-packages` directory, such as `.venv/lib/python3.x/site-packages/` on Linux or macOS and `.venv\Lib\site-packages\` on Windows. This keeps project dependencies separate from the base interpreter. A virtual environment does not replace the base standard library; it uses the base Python's standard library and puts the environment-local package directory ahead of any inherited package directories.

- **System package visibility:** with the default `include-system-site-packages = false` setting in `pyvenv.cfg`, system-wide package directories are normally omitted. That is why a `venv` feels isolated even though it still relies on the base standard library.

- **Prefix inspection:** `sys.prefix` points at the virtual environment, while `sys.base_prefix` still points at the underlying system Python.

    ```python
    import sys
    print(sys.prefix)
    print(sys.base_prefix)
    ```

## Development Workflow

### Create the Environment

Before starting the Dev Container, open a host terminal at the root of your local checkout of the IrisLab Stack. On first setup, copy the [`.env.example`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.env.example) and [`secrets.toml.example`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/frontend/.streamlit/secrets.toml.example) to their local filenames. Keep any local configuration files you already have.

```bash
cp .env.example .env
cp services/frontend/.streamlit/secrets.toml.example services/frontend/.streamlit/secrets.toml
```

With the local configuration in place, the Dev Container is ready to start. Choose one of the following options: use the Dev Containers CLI from a host terminal or start it from VS Code.

=== "Dev Containers CLI"

    !!! info "Install the CLI"
        If the `devcontainer` command is unavailable, see [Install Dev Containers](section-04.md#install-dev-containers).

    From the repository root on the host, start the stack and open a shell:

    ```bash
    devcontainer up --workspace-folder .
    devcontainer exec --workspace-folder . bash
    ```

    In the container shell, move into the pAIguard project:

    ```bash
    cd /workspace/libs/paiguard
    ```

=== "VS Code"

    Install the *Dev Containers extension* and open the `irislab-compose-project` root folder. In the Command Palette, run **Dev Containers: Reopen in Container**. When the workspace opens, start an integrated terminal and move into the pAIguard project:

    ```bash
    cd /workspace/libs/paiguard
    ```

From that directory, choose one way to create `.venv`: use `uv` for a locked installation like CI, or use `venv` and `pip` to see the individual steps.

=== "uv"

    Create or synchronize the project-local `.venv` using the checked-in lockfile. This installs the project, the development group, and the optional model dependencies:

    ```bash
    uv sync --locked --all-extras
    ```

    Use `uv run --no-sync` to run a command in the synchronized environment without activating it.

=== "venv + pip"

    Create the project-local `.venv` environment:

    ```bash
    python3 -m venv .venv
    ```

    Activate the environment, upgrade `pip`, and install PyTorch from the CPU index before installing the project with its model extra and development group. Plain `pip` does not use uv's index mapping or lockfile:

    ```bash
    source .venv/bin/activate
    python -m pip install --upgrade pip
    python -m pip install --index-url https://download.pytorch.org/whl/cpu "torch>=2.2"
    python -m pip install --editable '.[models]' --group dev
    ```

From `/workspace/libs/paiguard`, download the Falconsai NSFW classifier and the SigLIP2 model with its violence-detection head. pAIguard uses these models to screen uploaded images for NSFW content and violence before iris analysis:

```bash
bash ../../.devcontainer/scripts/download-models.sh paiguard
```

### Add Additional Packages

The checked-in `dev` group already includes `mypy`. The commands below show how to add it to a project that does not declare it yet.

=== "uv"

    To add `mypy` to a uv project that does not already declare it, run the following in that project's directory. `--dev` records it as a development tool rather than a runtime dependency, and uv updates the lockfile and environment.

    ```bash
    uv add --dev mypy
    ```

=== "venv + pip"

    In an activated virtual environment, install `mypy` for that environment:

    ```bash
    python -m pip install mypy
    ```

    To make the installation repeatable for other developers, also add `"mypy>=1.13,<3"` to the `dev` list in `[dependency-groups]` so `pip install --group dev` picks it up next time.

### Run the Project

pAIguard is a library. After installation, verify that you can import it before trying the inference examples in the project README. This check does not need the model weights:

```bash
uv run --no-sync python -c 'import paiguard; print(paiguard.__file__)'
```

If you chose `venv + pip`, omit `uv run --no-sync` here and in the remaining commands, keeping `.venv` active in the current shell.

### Inspect the Environment

Show the active prefixes:

```bash
uv run --no-sync python -c 'import sys; print(sys.prefix); print(sys.base_prefix)'
```

Show the directories Python searches for imports:

```bash
uv run --no-sync python -c 'import sys; print(*sys.path, sep="\n")'
```

### Quality Gates

Run the pAIguard test suite from `/workspace/libs/paiguard` after syncing the environment. These commands use the same tools as the [CI quality gates](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/.github/workflows/scripts/quality-gates.sh):

```bash
uv run --no-sync python -m pytest
```

Lint the project with Ruff:

```bash
uv run --no-sync python -m ruff check .
```

Type-check the pAIguard source with mypy, using the source paths configured in `pyproject.toml`:

```bash
uv run --no-sync python -m mypy
```
