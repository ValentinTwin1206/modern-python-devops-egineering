# Python Wheels

Python wheels are the standard built package format for Python projects. They let installers such as `pip` copy ready-to-install files instead of rebuilding the project every time.

## Applied Project

The applied project is [pAIguard](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/README.md) *[pie guard]*, a Python library in `libs/paiguard` in the [IrisLab monorepo](https://github.com/ValentinTwin1206/irislab-compose-project/tree/main). The IrisLab API uses it to moderate uploaded images before iris analysis. The library uses a `src` layout and ships through PyPI as a pure-Python wheel. Inference dependencies are installed through the optional `models` extra, and model weights are downloaded separately.

## Building Blocks

### Overview

Python wheels are built distributions defined by PEP 427. A wheel contains installable Python code and metadata in a ZIP-based `.whl` artifact, so an installer can copy files into an environment without rebuilding the project from source. Wheels are typically used for Python libraries, command-line applications, SDKs, and frameworks; pure-Python wheels can work across operating systems, while wheels containing native extensions target specific Python versions, ABIs, and platforms.

Wheel distribution depends on four connected building blocks: the wheel artifact carries the installable payload, project and embedded metadata describe the release, a Python package manager resolves and installs it, and a remote repository makes releases discoverable. Build frontends such as `uv build` or `python -m build` use the backend declared in `pyproject.toml` to create the artifact before publication.

| Building Block | Role | Common Examples |
|----------------|------|-----------------|
| Package Format | Stores the built Python package, compatibility tags, and embedded installation metadata. | `.whl` |
| Maintainer / Metadata File | Defines project metadata, dependencies, and the build backend; the wheel embeds generated metadata under `*.dist-info/`. | `pyproject.toml`, `METADATA`, `WHEEL`, `RECORD` |
| Package Manager | Resolves dependencies and installs wheels into a Python environment. | `pip`, `uv` |
| Remote Repository | Publishes package releases and exposes an index that package managers can query. | PyPI, Cloudsmith, Artifactory |

### Project Layout

A wheel is built from the project files, source code, and packaging metadata already in the repository.

```text
libs/paiguard/
├── src/
│   └── paiguard/
│       ├── __init__.py
│       ├── guard.py
│       ├── models/
│       ├── results.py
│       └── rules/
├── tests/
├── README.md
├── LICENSE
├── uv.lock
└── pyproject.toml
```

- `src/`: Contains the importable package code. This widely used `src` layout keeps the project root separate from Python modules, which helps prevent accidental local imports and makes development behavior match the installed package.
- `pyproject.toml`: The **central configuration file** for modern Python packaging. It stores the package metadata, dependency list, build backend settings, and CLI entry points in one place.
- `README.md`: Project description displayed on package repositories such as PyPI.
- `LICENSE`: Defines the legal terms under which the package can be used and distributed.

### Application Interfaces

A Python package exposes its functionality through a **public interface** (Python API), which defines the classes and functions that other projects can import and use. A well-defined public interface provides consumers with a stable entry point while keeping internal implementation details encapsulated. 
In pAIguard, [`__init__.py`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/src/paiguard/__init__.py) re-exports selected names so consumers can import them directly from `paiguard`. The `__all__` attribute lists the public interface.

```python
"""pAIguard: local image content moderation."""

from .guard import PaiGuard
from .models import PaiModel
from .results import InspectionResult, RuleResult
from .rules import PaiDetectionRule, PaiNsfwDetection, PaiRule, PaiViolenceDetection

__all__ = [
    "InspectionResult",
    "PaiDetectionRule",
    "PaiGuard",
    "PaiModel",
    "PaiNsfwDetection",
    "PaiRule",
    "PaiViolenceDetection",
    "RuleResult",
]
```

The central component of this interface is the `PaiGuard` class, which provides the main entry point for image moderation. Consumers instantiate it with a collection of detection rules and use its `inspect()` method to evaluate a decoded Pillow image. The shared `PaiDetectionRule` class provides common functionality for scoring and threshold evaluation; each specialized rule implements the abstract `category` property and provides its default model. Model adapters implement the `load()` and `score()` methods declared by the abstract `PaiModel` interface. Models are organized separately from rules:

```text
src/paiguard/
├── models/
│   ├── __init__.py
│   ├── base.py
│   ├── nsfw_models.py
│   └── violence_models.py
└── rules/
    ├── __init__.py
    ├── base.py
    ├── nsfw_rules.py
    └── violence_rules.py
```

The following tabs show the implementation behind this public API. The module [`guard.py`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/src/paiguard/guard.py) contains the main inspection logic. The [`nsfw_rules.py`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/src/paiguard/rules/nsfw_rules.py) and [`violence_rules.py`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/src/paiguard/rules/violence_rules.py) modules define rules that can be passed to `PaiGuard`.

=== "guard.py"

    ```python
    """The ``PaiGuard`` class runs pAIguard's configured rules and decides the outcome."""

    import logging

    from PIL import Image

    from .results import InspectionResult, RuleResult
    from .rules.base import PaiRule

    logger = logging.getLogger("paiguard")


    class PaiGuard:
        def __init__(self, rules: list[PaiRule] | None = None):
            self.rules = rules or []

        @staticmethod
        def _decide(results: list[RuleResult]) -> str:
            """Turn rule results into one decision: block, review, or allow."""
            for result in results:
                if result.detected:
                    return "block"

            for result in results:
                if result.needs_review:
                    return "review"

            return "allow"

        def inspect(self, image: Image.Image) -> InspectionResult:
            """
            Inspect the given image with all configured rules.

            The image must already be decoded. Validating and decoding uploads is
            the job of the calling application.

            :param image (Image.Image): The decoded image
            :return (InspectionResult): The decision and the result of each rule
            """
            if not isinstance(image, Image.Image):
                raise TypeError("PaiGuard.inspect() expects a PIL.Image.Image")

            # The models expect three color channels.
            if image.mode != "RGB":
                image = image.convert("RGB")

            results = []
            for rule in self.rules:
                result = rule.inspect(image)
                results.append(result)

            decision = self._decide(results)

            if decision != "allow":
                scores = {result.category: round(result.score, 3) for result in results}
                logger.warning("Image decision is '%s' with scores %s", decision, scores)

            return InspectionResult(decision=decision, results=results)
    ```

=== "nsfw_rules.py"

    ```python
    """NSFW moderation rules."""

    from ..models import FalconsaiNsfwModel
    from .base import PaiDetectionRule


    class PaiNsfwDetection(PaiDetectionRule):
        """Detect NSFW and explicit content in images."""

        @property
        def category(self) -> str:
            return "nsfw"

        def __init__(self, threshold: float = 0.80, review_threshold=None, model=None):
            super().__init__(threshold, review_threshold, model)

        def create_default_model(self):
            return FalconsaiNsfwModel()
    ```

=== "violence_rules.py"

    ```python
    """Violence moderation rules."""

    from ..models import SiglipViolenceModel
    from .base import PaiDetectionRule


    class PaiViolenceDetection(PaiDetectionRule):
        """Rule to detect violent content."""

        @property
        def category(self) -> str:
            return "violence"

        def __init__(self, threshold: float = 0.85, review_threshold=None, model=None):
            super().__init__(threshold, review_threshold, model)

        def create_default_model(self):
            return SiglipViolenceModel()
    ```

### Package Manifest
    
The project's [`pyproject.toml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/pyproject.toml) defines the project metadata, Python requirements, dependencies, and build backend used to create the wheel.

```toml
[build-system]
requires = ["uv_build>=0.13.3,<0.14"]
build-backend = "uv_build"

[project]
name = "paiguard"
version = "0.1.1"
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

# Install the CPU-only build of PyTorch. Only `torch` uses this index.
[tool.uv.sources]
torch = { index = "pytorch-cpu" }

[[tool.uv.index]]
name = "pytorch-cpu"
url = "https://download.pytorch.org/whl/cpu"
explicit = true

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

- `[build-system]`: Selects the build backend and the packages needed to run it.
- `[project.name]`: Defines the distribution name used in package indexes and wheel filenames.
- `[project].version`: Sets the version recorded in both the wheel and source distribution.
- `[project.requires-python]`: Declares compatible Python versions.
- `[project.dependencies]`: Lists packages required when the wheel is installed. pAIguard's heavier inference libraries are available through the optional `models` extra.
- `[project.urls]`, `keywords`, and `classifiers`: Add useful links and searchable metadata to the package page on PyPI.
- `[tool.uv.build-backend]`: Tells `uv_build` that importable modules live under `src/`.

### Package Layout

A Python wheel is a ZIP archive with a `.whl` extension. It bundles the importable package, distribution metadata, and an installation record that lets Python package managers place and track the files in an environment.

```text
{name}-{version}-{python-tag}-{abi-tag}-{platform-tag}.whl
├── {import-package}/
│   ├── __init__.py
│   └── ...
└── {name}-{version}.dist-info/
    ├── METADATA
    ├── RECORD
    └── WHEEL
```

- `{import-package}/`: Contains the Python modules and package data installed into the environment.
- `METADATA`: Records package identity, Python requirements, dependencies, and descriptive metadata.
- `WHEEL`: Records the wheel format and compatibility tags.
- `RECORD`: Lists installed files and their hashes so the installer can track and uninstall them.

The filename tags tell the package manager which Python interpreter, ABI, and platform can use the wheel. A pure-Python wheel commonly ends in `py3-none-any.whl`, while a wheel with compiled extensions uses more specific tags.

## Tradeoffs

### Pros

- ✅ Standard Python package format
- ✅ Fast, build-free installation
- ✅ Portable for pure-Python projects
- ✅ Integrates with Python dependency solvers

### Cons

- ⚠️ Requires a compatible Python environment
- ⚠️ Native code needs platform-specific wheels
- ⚠️ System libraries remain unmanaged
- ⚠️ Applications still need environment management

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

    In the container shell, move into the pAIguard project:

    ```bash
    cd /workspace/libs/paiguard
    ```

=== "VS Code"

    Install the *Dev Containers extension* and open the `irislab-compose-project` root folder. In the Command Palette, run **Dev Containers: Reopen in Container**. When the workspace opens, start an integrated terminal and move into the pAIguard project:

    ```bash
    cd /workspace/libs/paiguard
    ```

The shared Dev Container provides `uv` and the archive inspection tools. Run the package build from `/workspace/libs/paiguard`; `uv build` prepares its own isolated build environment.

### Create the Package

#### Update Package Version

!!! warning "Version updates in CI"
    In larger software projects, CI often updates versions automatically. IrisLab uses [`python-semantic-release`](https://github.com/python-semantic-release/python-semantic-release) to version each component separately. For pAIguard, the tool uses the latest `paiguard-v*` tag as a starting point. It checks commit messages for changes in `libs/paiguard`: a `fix:` typically bumps the patch version and a `feat:` bumps the minor version. It writes the new version to `pyproject.toml`.
    
Assume pAIguard `1.0.0` is already on PyPI. Set `[project].version` in `libs/paiguard/pyproject.toml` to `1.1.0` so you can distinguish your local build from the published release. The build uses this value in the filenames and metadata of both the wheel and the source distribution.

#### Run the Build

Modern Python builds split responsibilities between a **build frontend** and a **build backend**. The frontend is the command-line tool you run, while the backend is the project-specific implementation that produces the wheel (`.whl`) and source distribution (`.tar.gz`). PEP 517 defines the interface between both sides, and PEP 518 defines the `[build-system]` table in `pyproject.toml` where the backend and its requirements are declared.

In this project, the build backend is `uv_build`. It is declared in `pyproject.toml`, which tells the build frontend which backend to load and which packages must be installed before the build starts. Popular build backends include `uv_build`, `hatchling`, `setuptools.build_meta`, `poetry.core.masonry.api`, etc.

```toml
[build-system]
requires = ["uv_build>=0.13.3,<0.14"]
build-backend = "uv_build"
```

In this project, the build frontend is `uv build`. It creates the isolated build environment, installs the backend requirements, and invokes `uv_build` to create the final artifacts. The command accepts a source directory, so the `pyproject.toml` file is discovered from that project path. Popular build frontends include `uv build`, `python -m build`, `pip wheel`, `pip install`, `hatch build`, `poetry build`, etc.

```bash
uv build --no-sources
```

List the generated distribution files in `dist/`. The repository is mounted at `/workspace`, so the files also appear in `libs/paiguard/dist/` in your host checkout.

```bash
ls dist/
```

### Inspect the Package

A wheel (`.whl`) is a **ZIP archive** with Python modules and a `*.dist-info/` metadata directory. The source distribution created next to it is a gzip-compressed TAR archive (`.tar.gz`) that stores the source tree used to rebuild the package.

List the files inside the wheel archive without extracting it.

```bash
zipinfo -1 dist/paiguard-1.1.0-py3-none-any.whl
```

Read the wheel metadata that describes the wheel format version, generator, root layout, and compatibility tags.

```bash
unzip -p dist/paiguard-1.1.0-py3-none-any.whl paiguard-1.1.0.dist-info/WHEEL
```

Read the package metadata that installers and package indexes use for the project name, version, description, and dependency declarations.

```bash
unzip -p dist/paiguard-1.1.0-py3-none-any.whl paiguard-1.1.0.dist-info/METADATA
```

List the files inside the source distribution TAR archive.

```bash
tar -tzf dist/paiguard-1.1.0.tar.gz
```

### Publish the Package (Do not Reproduce)

!!! warning "Do not reproduce this upload"
    Uploading the wheel is shown to demonstrate a complete packaging workflow; students should not reproduce the upload. In practice, CI pipelines typically automate package publishing and run extensive quality gates before release, including tests, linting, and integration checks.

For a manual release, PyPI requires permission to publish the project and a PyPI API token. Enter the token in the development container; it is hidden while you type:

```bash
read -rsp "PyPI API token: " UV_PUBLISH_TOKEN
printf '\n'
export UV_PUBLISH_TOKEN
```

Upload the inspected wheel and source distribution to PyPI with `uv`:

```bash
uv publish dist/paiguard-1.1.0-py3-none-any.whl dist/paiguard-1.1.0.tar.gz
```

Verify that PyPI serves the uploaded release:

```bash
curl -fsSL https://pypi.org/pypi/paiguard/1.1.0/json
```

## Consumer Workflow

### Install the Package

In the Dev Container, create a separate example consumer project in your home directory:

```bash
mkdir -p "$HOME/paiguard-consumer"
```

Move into the project directory:

```bash
cd "$HOME/paiguard-consumer"
```

=== "`pyproject.toml`"

    Create this consumer `pyproject.toml` with the published pAIguard release and the server dependencies. Route PyTorch to its CPU index:

    ```toml
    [project]
    name = "paiguard-consumer"
    version = "0.1.0"
    requires-python = ">=3.14"
    dependencies = [
        "paiguard[models]==1.0.0",
        "fastapi",
        "uvicorn",
        "python-multipart",
    ]

    [tool.uv.sources]
    torch = { index = "pytorch-cpu" }

    [[tool.uv.index]]
    name = "pytorch-cpu"
    url = "https://download.pytorch.org/whl/cpu"
    explicit = true
    ```

=== "`server.py`"

    Create `server.py` to moderate uploaded images before the endpoint handles them:

    ```python
    from io import BytesIO

    from fastapi import FastAPI, Request, UploadFile
    from fastapi.responses import JSONResponse
    from PIL import Image
    from starlette.datastructures import UploadFile as StarletteUploadFile

    from paiguard import (
        PaiGuard,
        PaiNsfwDetection,
        PaiViolenceDetection,
    )

    app = FastAPI()
    app.state.moderation_guard = PaiGuard(
        rules=[
            PaiNsfwDetection(threshold=0.80),
            PaiViolenceDetection(threshold=0.85, review_threshold=0.50),
        ]
    )


    @app.middleware("http")
    async def moderate_upload(request: Request, call_next):
        if request.method == "POST" and request.url.path == "/moderations":
            # Cache the body so FastAPI can parse the upload again in the endpoint.
            await request.body()
            form = await request.form()
            result = None
            try:
                upload = form.get("image")
                if isinstance(upload, StarletteUploadFile):
                    with Image.open(BytesIO(await upload.read())) as image:
                        result = request.app.state.moderation_guard.inspect(
                            image.convert("RGB")
                        )
            except FileNotFoundError:
                return JSONResponse(
                    status_code=503,
                    content={"detail": "pAIguard models are unavailable"},
                )
            except OSError:
                return JSONResponse(
                    status_code=415,
                    content={"detail": "Upload must be a readable image"},
                )
            finally:
                await form.close()

            if result is not None and not result.is_safe:
                return JSONResponse(
                    status_code=422,
                    content={
                        "detail": (
                            f"Image rejected ({result.decision}): "
                            f"{', '.join(result.violations)}"
                        )
                    },
                )

        return await call_next(request)


    @app.post("/moderations")
    async def moderate(image: UploadFile):
        return {"filename": image.filename, "decision": "allow"}
    ```

To install the published release, synchronize the consumer environment:

```bash
uv sync
```

To try the wheel built in the packaging exercise instead, replace the published dependency with the local wheel, keeping the `models` extra:

```bash
uv add '/workspace/libs/paiguard/dist/paiguard-1.1.0-py3-none-any.whl[models]'
```

Set the directory where pAIguard will read its local models:

```bash
export PAIGUARD_MODEL_DIR="${PAIGUARD_MODEL_DIR:-$PWD/models}"
```

Download the violence and NSFW models into the configured model directory:

=== "SigLIP2 base"

    ```bash
    mkdir -p "$PAIGUARD_MODEL_DIR/siglip2-base" && \
      curl -fsSL "https://huggingface.co/google/siglip2-base-patch16-256/resolve/3f9f96cb90da5dbc758b01813f2f6f1aee24c1ab/config.json" -o "$PAIGUARD_MODEL_DIR/siglip2-base/config.json" && \
      curl -fsSL "https://huggingface.co/google/siglip2-base-patch16-256/resolve/3f9f96cb90da5dbc758b01813f2f6f1aee24c1ab/preprocessor_config.json" -o "$PAIGUARD_MODEL_DIR/siglip2-base/preprocessor_config.json" && \
      curl -fsSL "https://huggingface.co/google/siglip2-base-patch16-256/resolve/3f9f96cb90da5dbc758b01813f2f6f1aee24c1ab/model.safetensors" -o "$PAIGUARD_MODEL_DIR/siglip2-base/model.safetensors"
    ```

=== "SigLIP2 violence head"

    ```bash
    mkdir -p "$PAIGUARD_MODEL_DIR/siglip2-heads" && \
      curl -fsSL "https://huggingface.co/khasinski/siglip2-moderation-heads/resolve/b88fe03369e3dc6aa9887cd3b4cd3e9b7cf76ee5/violence_head.onnx" -o "$PAIGUARD_MODEL_DIR/siglip2-heads/violence_head.onnx" && \
      curl -fsSL "https://huggingface.co/khasinski/siglip2-moderation-heads/resolve/b88fe03369e3dc6aa9887cd3b4cd3e9b7cf76ee5/violence_head.onnx.data" -o "$PAIGUARD_MODEL_DIR/siglip2-heads/violence_head.onnx.data"
    ```

=== "Falconsai NSFW"

    ```bash
    mkdir -p "$PAIGUARD_MODEL_DIR/falconsai-nsfw" && \
      curl -fsSL "https://huggingface.co/Falconsai/nsfw_image_detection/resolve/96cb0d0342c7afb80cab76ecc58b265fa44da256/config.json" -o "$PAIGUARD_MODEL_DIR/falconsai-nsfw/config.json" && \
      curl -fsSL "https://huggingface.co/Falconsai/nsfw_image_detection/resolve/96cb0d0342c7afb80cab76ecc58b265fa44da256/preprocessor_config.json" -o "$PAIGUARD_MODEL_DIR/falconsai-nsfw/preprocessor_config.json" && \
      curl -fsSL "https://huggingface.co/Falconsai/nsfw_image_detection/resolve/96cb0d0342c7afb80cab76ecc58b265fa44da256/model.safetensors" -o "$PAIGUARD_MODEL_DIR/falconsai-nsfw/model.safetensors"
    ```

### Use the Package

Start the moderation server:

```bash
.venv/bin/uvicorn server:app
```

From a second terminal in the same Dev Container, submit an image, replacing `portrait.png` with its path:

```bash
curl -F 'image=@portrait.png' http://127.0.0.1:8000/moderations
```

## Useful Links

- [PEP 517 - A build-system independent format for source trees](https://peps.python.org/pep-0517/)
- [PEP 518 - Specifying Minimum Build System Requirements for Python Projects](https://peps.python.org/pep-0518/)
