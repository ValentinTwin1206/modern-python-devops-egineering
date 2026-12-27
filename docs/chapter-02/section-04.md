# Python Containers

Python containers package an application with its code, dependencies, and the operating-system components it needs, creating a portable unit that can run across development machines, CI pipelines, and production platforms. Most containers use a Linux-based image, though Windows containers are also available. Once an application is containerized, running it generally requires an OCI-compliant container manager rather than a separately installed Python environment and application dependencies.

## Applied Project

The applied project is the [IrisLab API](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/api/README.md), a FastAPI service in `services/api` in the [IrisLab monorepo](https://github.com/ValentinTwin1206/irislab-compose-project/tree/main). It moderates uploaded images with [pAIguard](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/paiguard/README.md) before passing them to [IrisLab Tools](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/libs/irislab-tools/README.md) for color analysis. The OCI image packages the API with Python, the scientific libraries, the native extension, and the local model files.

## Building Blocks

### Overview

Unlike Python wheels, operating-system packages, or Conda packages, OCI container images package an application with the environment it needs to run, including operating-system components, language runtimes, libraries, and configuration. Container managers such as *Docker*, *Podman*, *Kubernetes*, etc. are sophisticated tools that simplify working with images and containers through streamlined command-line interfaces. Beyond building and installing images, they can pull, push, store, inspect, create, and run containers, and manage their lifecycle on the host.

The [Open Container Initiative (OCI)](https://github.com/opencontainers) defines open standards that make container images portable across different tools and environments. The three core specifications cover different parts of the container lifecycle:

- **OCI Image Format Specification**: Defines the structure of a container image, including its manifest, image configuration, and immutable filesystem layers.
- **OCI Distribution Specification**: Defines how container images are stored and exchanged through registries, including operations such as pushing and pulling manifests and layers.
- **OCI Runtime Specification**: Defines how a container is configured and executed, including the runtime bundle and settings such as the process, environment, mounts, and isolation.

At a high level, container distribution is built around the following **building blocks**, outlined in the table below. Based on OCI standards, these components enable different tools to work together seamlessly, ensuring interoperability across development, CI/CD, and production environments.

| Building Block | Role | Common Examples |
|----------------|------|-----------------|
| Container Format | Packages an application as immutable filesystem layers together with OCI image metadata. | OCI image, Docker image |
| Build Recipe | Describes how the image is assembled. | `Dockerfile`, `Containerfile` |
| Maintainer / Metadata File | OCI metadata generated during the image build. Package maintainers typically do **not** edit these files directly. | OCI image manifest, OCI image configuration (`config.json`), image index |
| Container Manager | Builds, stores, pulls, pushes, inspects, and runs OCI images on a host. | Docker, Podman |
| Remote Repository | Stores and distributes OCI images using repositories and tags. | Docker Hub, GitHub Container Registry, Amazon ECR, Cloudsmith, Quay.io |

### Project Layout

The API layout separates HTTP routes, response schemas, application services, and container configuration:

```text
services/api/
├── Dockerfile
├── Dockerfile.local
├── pyproject.toml
├── uv.lock
├── src/irislab_api/
│   ├── main.py
│   ├── api/routes/
│   ├── schemas/
│   └── services/
├── tests/
└── README.md
```

- `src/irislab_api/`: The FastAPI application, routes, response schemas, and an adapter to the IrisLab analysis function.
- `Dockerfile`: The **central build recipe** that defines how the container image is constructed. It describes the full build and deployment pipeline inside the image itself, including dependencies, build steps, and runtime configuration. It can also implement multi-stage builds, where the application is first built (for example as a Python wheel) and then packaged into a minimal runtime image that contains only the installed artifact and its runtime dependencies.
- `pyproject.toml` and `uv.lock`: The API's Python dependency metadata and lockfile for FastAPI and Uvicorn. IrisLab is installed separately from a Conda channel.
- `tests/`: API contract tests for the routes and their error responses.

### Application Interfaces

A web API exposes an application's functionality over HTTP. FastAPI route decorators map Python functions to endpoints. This excerpt from [`analysis.py`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/api/src/irislab_api/api/routes/analysis.py) shows the route that returns the library's reference colors:

```python
@router.get("/reference-colors", response_model=list[ReferenceColor])
def reference_colors() -> tuple:
    return REFERENCE_COLORS
```

After the API is running, check its health endpoint; this request does not require a token:

```bash
curl -f http://127.0.0.1:8080/health/live
```

To list the reference colors, use following command:

```bash
curl -f \
  -H "Authorization: Bearer <access-token>" \
  http://127.0.0.1:8080/api/v1/reference-colors
```

> Replace `<access-token>` with your token

To analyze an image (`portrait.png`) in the current directory, use following command:

```bash
curl -f \
  -H "Authorization: Bearer <access-token>" \
  -F 'image=@portrait.png' \
  http://127.0.0.1:8080/api/v1/analyses
```

> Replace `<access-token>` with your token

### Build Recipe

An OCI image is assembled from a build recipe, commonly called a `Dockerfile` or `Containerfile`, whose instructions the container manager uses to create filesystem layers and image configuration. 

The API's [`Dockerfile`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/api/Dockerfile) builds a **multi-stage image** using Micromamba and the official uv image. The build arguments are listed in the root [`versions.env`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/versions.env) catalog; Compose supplies fallback values, and direct builds pass them explicitly. It installs the published IrisLab Tools Conda package and uses `uv` to install the API's locked Python dependencies. The virtual environment uses Conda's Python and can import its packages. Compose uses this recipe by default; [`Dockerfile.local`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/api/Dockerfile.local) builds the libraries from the checkout when testing unreleased changes.

```dockerfile
# VERSION HANDLING:
#   Versions are maintained in 'versions.env' catalog. Direct builds of this
#   Dockerfile builds must pass:
#       --build-arg UV_VERSION=<version>
#       --build-arg MICROMAMBA_VERSION=<version>
# # # # # # # # # # #
ARG UV_VERSION
ARG MICROMAMBA_VERSION

#
# UV BUILD STAGE
# # # # # #
FROM ghcr.io/astral-sh/uv:${UV_VERSION} AS uv-bin

#
# BUILD STAGE
# # # # # #
FROM ghcr.io/mamba-org/micromamba:${MICROMAMBA_VERSION} AS build

USER root

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

ARG IRISLAB_TOOLS_VERSION
RUN : "${IRISLAB_TOOLS_VERSION:?IRISLAB_TOOLS_VERSION build argument is required}"

# uv installs the API; pip supplies MediaPipe, which is not in the recipe.
COPY --from=uv-bin /uv /usr/local/bin/uv

# Configure channel priority just as in the Chapter 02 consumer workflow.
# The channel URL is public and must not contain credentials.
ARG IRISLAB_CHANNEL=https://prefix.dev/valentintwin1206/irislab
RUN micromamba config prepend channels conda-forge \
    && micromamba config prepend channels "${IRISLAB_CHANNEL}" \
    && micromamba config set channel_priority strict

# Install IrisLab and MediaPipe:
#   - creates a Conda environment for IrisLab and MediaPipe
#   - installs irislab-tools and its native C++ dependency
#   - includes libglib for MediaPipe's PyPI OpenCV wheel
#   - installs MediaPipe and resolves its Python dependencies with pip
ARG PYTHON_VERSION
ARG MEDIAPIPE_VERSION
RUN micromamba create \
    --yes \
    --prefix /opt/conda/envs/irislab \
        python=${PYTHON_VERSION} \
        "irislab-tools==${IRISLAB_TOOLS_VERSION}" \
        libglib \
        pip \
    && /opt/conda/envs/irislab/bin/python -m pip install \
        mediapipe==${MEDIAPIPE_VERSION} \
        && micromamba clean --all --yes

# Install curl via conda:
#   - adds curl to the build stage's base Conda environment
#   - downloads and verifies the Face Landmarker model for the runtime image
RUN micromamba install \
    --yes \
    --name base \
    --channel conda-forge curl \
    && micromamba clean --all --yes

#
# Download the MediaPipe Face Landmarker model used by iris.py.
#
ARG MEDIAPIPE_FACE_LANDMARKER_URL=https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task
RUN mkdir -p /opt/irislab \
  && /opt/conda/bin/curl -fsSL "${MEDIAPIPE_FACE_LANDMARKER_URL}" \
    -o /opt/irislab/face_landmarker.task \
  && echo '64184e229b263107bc2b804c6625db1341ff2bb731874b0bcc2fe6544e0bc9ff  /opt/irislab/face_landmarker.task' | sha256sum -c -

#
# Download the Falconsai NSFW classifier used by pAIguard.
#
# The model is stored outside the Python source tree and inference runs
# locally inside the container.
#
RUN mkdir -p /opt/irislab/paiguard/falconsai-nsfw \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/Falconsai/nsfw_image_detection/resolve/96cb0d0342c7afb80cab76ecc58b265fa44da256/config.json \
    -o /opt/irislab/paiguard/falconsai-nsfw/config.json \
  && echo 'cd8c0a19566f199b5c64da402f1d6a9daf80d094fe6536befb060a2cc59449c2  /opt/irislab/paiguard/falconsai-nsfw/config.json' | sha256sum -c - \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/Falconsai/nsfw_image_detection/resolve/96cb0d0342c7afb80cab76ecc58b265fa44da256/preprocessor_config.json \
    -o /opt/irislab/paiguard/falconsai-nsfw/preprocessor_config.json \
  && echo 'a34861a24e781942424ad790b82bc99348404a2e64ea882de88c40905851698d  /opt/irislab/paiguard/falconsai-nsfw/preprocessor_config.json' | sha256sum -c - \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/Falconsai/nsfw_image_detection/resolve/96cb0d0342c7afb80cab76ecc58b265fa44da256/model.safetensors \
    -o /opt/irislab/paiguard/falconsai-nsfw/model.safetensors \
  && echo '97b2ce64ec146884b37f98ee7944ca4891aa72f6827dc0cb10684a1cbecd5830  /opt/irislab/paiguard/falconsai-nsfw/model.safetensors' | sha256sum -c -

#
# Download the SigLIP2 image encoder used by pAIguard.
#
# The model is stored outside the Python source tree and inference runs
# locally inside the container.
#
RUN mkdir -p /opt/irislab/paiguard/siglip2-base \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/google/siglip2-base-patch16-256/resolve/3f9f96cb90da5dbc758b01813f2f6f1aee24c1ab/config.json \
    -o /opt/irislab/paiguard/siglip2-base/config.json \
  && echo '7b5aedcb8893e31376e129c1ffd7a5392f1a806dbc793ce53eda220c2ec59edf  /opt/irislab/paiguard/siglip2-base/config.json' | sha256sum -c - \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/google/siglip2-base-patch16-256/resolve/3f9f96cb90da5dbc758b01813f2f6f1aee24c1ab/preprocessor_config.json \
    -o /opt/irislab/paiguard/siglip2-base/preprocessor_config.json \
  && echo 'd14ba2ee3fd816f3de8abaddc31953565128eaf37c73ad4bed32101a98465aff  /opt/irislab/paiguard/siglip2-base/preprocessor_config.json' | sha256sum -c - \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/google/siglip2-base-patch16-256/resolve/3f9f96cb90da5dbc758b01813f2f6f1aee24c1ab/model.safetensors \
    -o /opt/irislab/paiguard/siglip2-base/model.safetensors \
  && echo '6125cacc01fa93bdc98a0c5101cefcd69b2ed1f8ab4f38d86f4ad5984f5dc863  /opt/irislab/paiguard/siglip2-base/model.safetensors' | sha256sum -c -

#
# Download the SigLIP2 violence head used by pAIguard.
#
# The model is stored outside the Python source tree and inference runs
# locally inside the container.
#
RUN mkdir -p /opt/irislab/paiguard/siglip2-heads \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/khasinski/siglip2-moderation-heads/resolve/b88fe03369e3dc6aa9887cd3b4cd3e9b7cf76ee5/violence_head.onnx \
    -o /opt/irislab/paiguard/siglip2-heads/violence_head.onnx \
  && echo '268b8702e8e373ab0fea4de55250f506650ff87be532d1809ba70513bd5fa5b4  /opt/irislab/paiguard/siglip2-heads/violence_head.onnx' | sha256sum -c - \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/khasinski/siglip2-moderation-heads/resolve/b88fe03369e3dc6aa9887cd3b4cd3e9b7cf76ee5/violence_head.onnx.data \
    -o /opt/irislab/paiguard/siglip2-heads/violence_head.onnx.data \
  && echo '433df42d2b884d598a65f41d1cb16e2c44b60000f0f46da6b7c380f3851ce2ef  /opt/irislab/paiguard/siglip2-heads/violence_head.onnx.data' | sha256sum -c -

# Use /app as the project directory so later relative paths, such as src, resolve
# from this location.
WORKDIR /app

# Configure uv:
#   - keeps uv-managed packages separate from Conda
#   - uses Conda's Python instead of downloading another interpreter
#   - copies packages into the environment
ENV UV_PROJECT_ENVIRONMENT=/opt/irislab-api-venv \
    UV_PYTHON_DOWNLOADS=never \
    UV_LINK_MODE=copy

COPY pyproject.toml uv.lock ./
COPY src ./src

RUN uv venv "${UV_PROJECT_ENVIRONMENT}" \
    --python /opt/conda/envs/irislab/bin/python \
    --system-site-packages

# Install 'irislab-api':
#   - installs the production dependencies recorded in uv.lock
#   - leaves the lockfile unchanged and skips development dependencies
#   - checks that installed package requirements are compatible
RUN uv sync \
    --locked \
    --no-dev \
    --no-editable \
    && /opt/irislab-api-venv/bin/python -m pip check

#
# RUNTIME STAGE
# # # # # #
FROM ghcr.io/mamba-org/micromamba:${MICROMAMBA_VERSION} AS runtime

# Root is needed to copy the environment and model into system-owned paths.
USER root

# Use the prepared Conda environment and configure the application runtime.
ENV PATH="/opt/irislab-api-venv/bin:/opt/conda/envs/irislab/bin:${PATH}" \
    LD_LIBRARY_PATH=/opt/conda/envs/irislab/lib \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    IRISLAB_MODEL_PATH=/opt/irislab/face_landmarker.task \
    PAIGUARD_MODEL_DIR=/opt/irislab/paiguard

# Copy the runtime components from the build stage:
#   - the Conda environment
#   - the uv environment containing the installed API
#   - the project metadata used for the API version
#   - the Face Landmarker model
#   - the PaiGuard moderation models
COPY --from=build /opt/conda/envs/irislab /opt/conda/envs/irislab
COPY --from=build /opt/irislab-api-venv /opt/irislab-api-venv
COPY --from=build /app/pyproject.toml /app/pyproject.toml
COPY --from=build /opt/irislab/face_landmarker.task /opt/irislab/face_landmarker.task
COPY --from=build /opt/irislab/paiguard /opt/irislab/paiguard

# Run the API as the unprivileged user provided by the base image.
USER $MAMBA_USER
WORKDIR /app
EXPOSE 8080
ENTRYPOINT []
CMD ["uvicorn", "irislab_api.main:app", "--host", "0.0.0.0", "--port", "8080"]
```

- `RUN micromamba config prepend channels ...`: Adds the public IrisLab channel on prefix.dev and conda-forge, then enables strict channel priority.
- `ARG UV_VERSION` and `ARG MICROMAMBA_VERSION`: Receive image-tool versions from the tracked root `versions.env` catalog; direct Docker builds must pass them explicitly.
- `RUN micromamba create ...`: Installs the pinned IrisLab Tools `0.2.0` and its matching `libirislab` build in the Python 3.14 Conda environment. MediaPipe's pip version is synchronized from `versions.env`.
- `RUN ... curl ... sha256sum -c -`: Adds the pinned Face Landmarker model to the image and verifies its checksum before it is copied into the runtime stage.
- `RUN uv venv ...`: Uses Conda's Python and `--system-site-packages` so the API can import IrisLab and MediaPipe.
- `RUN uv sync --locked --no-dev --no-editable ...`: Installs the API and its locked production dependencies, including `paiguard[models]==0.1.0` from PyPI.
- `RUN ... curl ... sha256sum -c -`: Downloads pAIguard's pinned moderation models, verifies their SHA-256 checksums, and makes them available to the runtime image.
- `COPY --from=build /app/pyproject.toml ...`: Supplies the package metadata FastAPI uses to report the API version.
- `CMD ["uvicorn", ...]`: Starts the IrisLab API with Uvicorn, listening on `0.0.0.0:8080` inside the container.

To test unreleased library changes, load the version catalog into the host shell with `set -a; . versions.env; set +a`, then build `Dockerfile.local` from the repository root. The named `libs` build context supplies the sources. The Dockerfile uses Rattler Build and `rattler-index` to create a local Conda channel, and `uv build` to create the pAIguard wheel:

```bash
docker buildx build \
  --load \
  --build-arg UV_VERSION="$UV_VERSION" \
  --build-arg MICROMAMBA_VERSION="$MICROMAMBA_VERSION" \
  --build-arg PYTHON_VERSION="$PYTHON_VERSION" \
  --build-arg MEDIAPIPE_VERSION="$MEDIAPIPE_VERSION" \
  --build-arg RATTLER_BUILD_VERSION="$RATTLER_BUILD_VERSION" \
  --file services/api/Dockerfile.local \
  --build-context libs=libs \
  --tag irislab-api:local \
  services/api
```

### Package Layout

OCI container images follow the [OCI Image Format Specification](https://github.com/opencontainers/image-spec/blob/main/spec.md), which defines how image manifests, metadata, configuration, and filesystem layers are structured and exchanged. Because they follow an open standard, OCI images can be created, stored, and consumed by different container tools such as *Docker*, *Podman*, etc.

On a host machine, Docker stores images as metadata and shared filesystem layers. To inspect or move an image as a file, use an [OCI image-layout TAR archive](#inspect-the-package) or a Docker image TAR archive. A flat filesystem archive from `docker export` contains a container's files, not its image metadata.

## Tradeoffs

### Pros

- ✅ Bundles the application and runtime
- ✅ Isolates dependencies from the host
- ✅ Runs consistently across container platforms
- ✅ Supports reliable rollbacks

### Cons

- ⚠️ Requires container infrastructure
- ⚠️ Images can be large
- ⚠️ Base images require regular patching
- ⚠️ Data and secrets need separate management

## Packaging Workflow

### Create the Environment

The Dev Container is configured to start the IrisLab Stack directly. Its development-tool versions, including `uv`, Micromamba, etc., are defined in the root `versions.env` file and loaded into the container by `compose.yml`. To start the environment, use the Dev Containers CLI from a host terminal or open it in VS Code.

=== "Dev Containers CLI"

    From the repository root on the host, start the default Dev Container and open a shell:

    ```bash
    devcontainer up --workspace-folder .
    devcontainer exec --workspace-folder . bash
    ```

    !!! warning "Install the CLI"
        If the `devcontainer` command is unavailable, see [Install Dev Containers](../chapter-01/section-04.md#install-dev-containers).

    In the container shell, move into the IrisLab API project:

    ```bash
    cd /workspace/services/api
    ```

=== "VS Code"

    Install the *Dev Containers extension* and open the `irislab-compose-project` root folder. In the Command Palette, run **Dev Containers: Reopen in Container**. When the workspace opens, start an integrated terminal and move into the IrisLab API project:

    ```bash
    cd /workspace/services/api
    ```

Use the Dev Container to inspect or edit the API sources. For the image build, use a separate terminal at the repository root on the host and verify Docker access there:

```bash
docker version
```

### Create the Package

#### Update Package Version

!!! warning "Version updates in CI"
    In larger software projects, CI often updates versions automatically. IrisLab uses [`python-semantic-release`](https://github.com/python-semantic-release/python-semantic-release) to version each component separately. For the API, the tool starts from the latest `api-v*` tag and checks the commit messages for changes in `services/api`. The release step updates `pyproject.toml` and refreshes `uv.lock`. CI then tags the image with the new version.

Assume API image `1.0.0` is already published. In `services/api`, set `[project].version` in [`pyproject.toml`](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/api/pyproject.toml) to `1.1.0`. FastAPI uses this value in the OpenAPI metadata. Use the same version in the image tag so users can identify the API version before running the container.

Refresh `uv.lock` so it matches the updated project metadata. The Dockerfile installs from this lockfile, and the dependency pins stay as shown above:

```bash
uv lock
```

#### Run the Build

From the repository root on the host, load the version catalog with `set -a; . versions.env; set +a`, then build the image with a `1.1.0` tag that includes its architecture:

=== "Classical container image"

    Build the API image from the `Dockerfile` and store it in Docker's local image store.

    === "amd64"

        The AMD64 build uses the `irislab-api:1.1.0-amd64` tag.

        ```bash
        docker buildx build \
          --build-arg UV_VERSION="$UV_VERSION" \
          --build-arg MICROMAMBA_VERSION="$MICROMAMBA_VERSION" \
          --build-arg PYTHON_VERSION="$PYTHON_VERSION" \
          --build-arg MEDIAPIPE_VERSION="$MEDIAPIPE_VERSION" \
          --platform linux/amd64 --load -t irislab-api:1.1.0-amd64 services/api
        ```

    === "arm64"

        The ARM64 build uses the `irislab-api:1.1.0-arm64` tag.

        ```bash
        docker buildx build \
          --build-arg UV_VERSION="$UV_VERSION" \
          --build-arg MICROMAMBA_VERSION="$MICROMAMBA_VERSION" \
          --build-arg PYTHON_VERSION="$PYTHON_VERSION" \
          --build-arg MEDIAPIPE_VERSION="$MEDIAPIPE_VERSION" \
          --platform linux/arm64 --load -t irislab-api:1.1.0-arm64 services/api
        ```

    List local container images to confirm that the build produced the tagged image:

    ```bash
    docker image ls
    ```

=== "OCI image archive"

    Use BuildKit through `docker buildx` to write an OCI image-layout archive. Use a Buildx builder that supports the OCI exporter (for example, one using the `docker-container` driver). The output filename identifies the target platform.

    === "amd64"

        ```bash
        docker buildx build \
          --build-arg UV_VERSION="$UV_VERSION" \
          --build-arg MICROMAMBA_VERSION="$MICROMAMBA_VERSION" \
          --build-arg PYTHON_VERSION="$PYTHON_VERSION" \
          --build-arg MEDIAPIPE_VERSION="$MEDIAPIPE_VERSION" \
          --platform linux/amd64 \
          --output type=oci,dest=irislab-api-1.1.0-amd64.tar \
          services/api
        ```

    === "arm64"

        ```bash
        docker buildx build \
          --build-arg UV_VERSION="$UV_VERSION" \
          --build-arg MICROMAMBA_VERSION="$MICROMAMBA_VERSION" \
          --build-arg PYTHON_VERSION="$PYTHON_VERSION" \
          --build-arg MEDIAPIPE_VERSION="$MEDIAPIPE_VERSION" \
          --platform linux/arm64 \
          --output type=oci,dest=irislab-api-1.1.0-arm64.tar \
          services/api
        ```

### Inspect the Package

The inspection command depends on the output format created in the previous step. A local Docker image is inspected through the container manager's image store, while an OCI image archive is inspected as files inside the TAR archive.

=== "Classical container image"

    Inspect the metadata that Docker stores for the local image tag:

    === "amd64"

        ```bash
        docker inspect irislab-api:1.1.0-amd64
        ```

    === "arm64"

        ```bash
        docker inspect irislab-api:1.1.0-arm64
        ```

    The output includes the image ID, content digests, environment variables, entry point, exposed ports, platform, and layer metadata that Docker uses to create containers from the image.

    Additionally, you can show the image layer history and the Dockerfile instruction associated with each layer:

    === "amd64"

        ```bash
        docker history irislab-api:1.1.0-amd64
        ```

    === "arm64"

        ```bash
        docker history irislab-api:1.1.0-arm64
        ```

=== "OCI image archive"

    Inspect the archive created by `docker buildx build --output type=oci` by listing the files inside the TAR archive:

    === "amd64"

        ```bash
        tar -tf irislab-api-1.1.0-amd64.tar
        ```

    === "arm64"

        ```bash
        tar -tf irislab-api-1.1.0-arm64.tar
        ```

    Either OCI archive has a structure similar to this:

    ```text
    irislab-api-1.1.0-<platform>.tar
    ├── blobs/
    │   └── sha256/
    │       ├── <digest> (manifest JSON)
    │       ├── <digest> (configuration JSON)
    │       ├── <digest> (filesystem layer)
    │       └── ...
    ├── index.json
    └── oci-layout
    ```

    - `oci-layout`: Identifies the archive as an OCI image layout and records the layout version.
    - `index.json`: Acts as the archive entry point. It points to the image manifest stored under `blobs/sha256/` and can associate that manifest with a tag.
    - `blobs/sha256/<digest>`: Stores all content-addressed image objects. Some blobs are JSON documents, such as the image manifest and image configuration, while other blobs are compressed filesystem layers.

### Publish the Package (Do not Reproduce)

!!! warning "Do not reproduce this upload"
    Uploading the image is shown to demonstrate a complete packaging workflow; students should not reproduce the upload. In practice, CI pipelines typically automate package publishing and run extensive quality gates before release, including tests, linting, and integration checks.

The following example demonstrates publishing to the public Docker Hub repository [`pravilicious89/irislab-api`](https://hub.docker.com/r/pravilicious89/irislab-api). On the host, verify that the local Docker image is present before uploading:

```bash
docker image ls irislab-api
```

Authenticate to Docker Hub with an access token. The token is hidden while you type:

```bash
read -rsp "Docker Hub access token: " DOCKERHUB_TOKEN
printf '\n'
printf '%s' "$DOCKERHUB_TOKEN" | docker login docker.io \
    --username "<your_username>" \
    --password-stdin
```

Published images are addressed by a repository and tag, such as `python:3.12-slim`, while registries resolve that tag to an immutable digest such as `sha256:<digest>`. Tags are readable and convenient, but they can be reassigned; pulling by digest, for example `docker pull python@sha256:<digest>`, guarantees the same image content across environments.

Tag and push each platform image to the Docker Hub repository:

=== "amd64"

    ```bash
    docker tag irislab-api:1.1.0-amd64 docker.io/pravilicious89/irislab-api:1.1.0-amd64
    docker push --platform linux/amd64 docker.io/pravilicious89/irislab-api:1.1.0-amd64
    ```

=== "arm64"

    ```bash
    docker tag irislab-api:1.1.0-arm64 docker.io/pravilicious89/irislab-api:1.1.0-arm64
    docker push --platform linux/arm64 docker.io/pravilicious89/irislab-api:1.1.0-arm64
    ```

After both pushes, publish and inspect a single `1.1.0` tag that points to both platforms:

```bash
IMAGE=docker.io/pravilicious89/irislab-api
docker buildx imagetools create --tag "$IMAGE:1.1.0" "$IMAGE:1.1.0-amd64" "$IMAGE:1.1.0-arm64"
docker buildx imagetools inspect "$IMAGE:1.1.0"
```

## Consumer Workflow

### Install the Container

From a host terminal, pull the assumed published API image `1.0.0`. The same tag serves both platforms:

=== "amd64"

    ```bash
    API_IMAGE=docker.io/pravilicious89/irislab-api:1.0.0
    docker pull --platform linux/amd64 "$API_IMAGE"
    ```

=== "arm64"

    ```bash
    API_IMAGE=docker.io/pravilicious89/irislab-api:1.0.0
    docker pull --platform linux/arm64 "$API_IMAGE"
    ```

To try a locally built image instead, set `API_IMAGE` to `irislab-api:1.1.0-amd64` or `irislab-api:1.1.0-arm64` and skip the pull. Use a MongoDB server and OIDC provider reachable from the container. Replace the example connection settings below with your deployment's values.

Set the MongoDB connection:

```bash
export MONGODB_URI="mongodb://..." MONGODB_DATABASE="irislab"
```

Set the OIDC issuer and JWKS URL:

```bash
export OIDC_ISSUER_URL="https://login.example.org/realms/iris-analysis"
export OIDC_JWKS_URL="https://login.example.org/realms/iris-analysis/protocol/openid-connect/certs"
```

Set audience and role when required by your identity provider:

```bash
export OIDC_AUDIENCE="..." OIDC_REQUIRED_ROLE="..."
```

Set custom moderation thresholds before starting the container:

```bash
export IRISLAB_API_NSFW_THRESHOLD="0.70" IRISLAB_API_VIOLENCE_THRESHOLD="0.75"
```

### Run the Container

Start the API with the configured environment. This example uses host port `8082` so it can run alongside the Compose API on `8080`. Choose the same platform as the image selected above:

=== "amd64"

    ```bash
    docker run --rm --platform linux/amd64 -p 127.0.0.1:8082:8080 \
      -e MONGODB_URI -e MONGODB_DATABASE \
      -e OIDC_ISSUER_URL -e OIDC_JWKS_URL \
      -e OIDC_AUDIENCE -e OIDC_REQUIRED_ROLE \
      -e IRISLAB_API_NSFW_THRESHOLD -e IRISLAB_API_VIOLENCE_THRESHOLD \
      "$API_IMAGE"
    ```

=== "arm64"

    ```bash
    docker run --rm --platform linux/arm64 -p 127.0.0.1:8082:8080 \
      -e MONGODB_URI -e MONGODB_DATABASE \
      -e OIDC_ISSUER_URL -e OIDC_JWKS_URL \
      -e OIDC_AUDIENCE -e OIDC_REQUIRED_ROLE \
      -e IRISLAB_API_NSFW_THRESHOLD -e IRISLAB_API_VIOLENCE_THRESHOLD \
      "$API_IMAGE"
    ```

Check API liveness:

```bash
curl -f http://127.0.0.1:8082/health/live
```

Check API readiness:

```bash
curl -f http://127.0.0.1:8082/health/ready
```

List reference colors with a valid access token:

```bash
curl -f -H "Authorization: Bearer <access-token>" \
  http://127.0.0.1:8082/api/v1/reference-colors
```

Analyze a PNG or JPEG with an access token:

```bash
curl -f \
  -H "Authorization: Bearer <access-token>" \
  -F 'image=@portrait.png' \
  http://127.0.0.1:8082/api/v1/analyses
```

List the authenticated user's analyses:

```bash
curl -f -H "Authorization: Bearer <access-token>" \
  http://127.0.0.1:8082/api/v1/analyses
```

Retrieve an analysis by its ID, replacing `<analysis-id>` with the returned ID:

```bash
curl -f -H "Authorization: Bearer <access-token>" \
  'http://127.0.0.1:8082/api/v1/analyses/<analysis-id>'
```

Delete an analysis and its stored image:

```bash
curl -f -X DELETE -H "Authorization: Bearer <access-token>" \
  'http://127.0.0.1:8082/api/v1/analyses/<analysis-id>'
```

Open the interactive API documentation at [http://127.0.0.1:8082/docs](http://127.0.0.1:8082/docs). The image includes the moderation models and sets `PAIGUARD_MODEL_DIR` to their location inside the container.
