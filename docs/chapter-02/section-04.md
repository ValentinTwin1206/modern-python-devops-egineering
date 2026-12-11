# Python Containers

Python containers package an application with its code, dependencies, and the operating-system components it needs, creating a portable unit that can run across development machines, CI pipelines, and production platforms. Most containers use a Linux-based image, though Windows containers are also available. Once an application is containerized, running it generally requires an OCI-compliant container manager rather than a separately installed Python environment and application dependencies.

## Applied Project

The applied project is the `IrisLab API`, a FastAPI service that integrates [`irislab`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj2_irislab/README.md) iris-color analysis with [`paiguard`](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj1_paiguard/README.md) image moderation and exposes the combined workflow over HTTP. It screens each uploaded image with `paiguard` before passing it to `irislab`, making the functionality available as a web service rather than a command-line-only workflow. Since it serves HTTP requests and depends on a consistent runtime, the API is a good fit for OCI-container deployment. Its container image packages the API with Python, the scientific libraries, the native extension, and the local model files used by `irislab` and `paiguard`.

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
proj3_irislab_api/
├── Dockerfile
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

A web API exposes an application's functionality over HTTP so other programs can call it across a network. It defines endpoints, HTTP methods, request data, and responses. In this project, FastAPI route decorators map Python functions to endpoints; for example, `@router.get` defines a read operation and `@router.post` defines an image-analysis operation. This network-facing interface complements a Python package API.

```python
from fastapi import APIRouter

router = APIRouter()


@router.get("/reference-colors")
def reference_colors():
    return [{"name": "blue", "lab": [32.3, 10.1, -45.2]}]
```

After the API is running, consumers can call its endpoints from a terminal. The health endpoint checks that the service responds, while the analysis endpoint accepts an image as multipart form data and requires an access token:

```bash
curl -f http://127.0.0.1:8080/health/live
curl -f http://127.0.0.1:8080/api/v1/reference-colors
curl -f \
  -H "Authorization: Bearer <access-token>" \
  -F 'image=@portrait.png' \
  http://127.0.0.1:8080/api/v1/analyses
```

### Build Recipe

An OCI image is assembled from a build recipe, commonly called a `Dockerfile` or `Containerfile`, whose instructions the container manager uses to create filesystem layers and image configuration. 

The IrisLab API `Dockerfile` builds a **multi-stage image** around a Conda `irislab` environment and a uv-managed `irislab-api` environment. Both stages use `mambaorg/micromamba:2.10.0`; the build stage also uses uv 0.13.3. The current dependencies are Python 3.14, `irislab-tools=0.0.2` (which brings in `libirislab=0.0.2`), and MediaPipe 1.3.0. The API virtual environment shares Conda's Python and system packages. The separate Dev Container uses `mcr.microsoft.com/devcontainers/base:ubuntu-26.04`, runs as `alice`, and uses Docker-outside-of-Docker to forward the host Docker socket. The listing below shows the completed package installation, model verification, and uv environment setup.

```dockerfile
# 
# BUILD STAGE
# # # # # #
FROM mambaorg/micromamba:2.10.0 AS build

USER root

# uv installs the API; pip supplies MediaPipe, which is not in the recipe.
COPY --from=ghcr.io/astral-sh/uv:0.13.3 /uv /usr/local/bin/uv

# Configure channel priority just as in the Chapter 02 consumer workflow.
# The channel URL is public and must not contain credentials.
ARG IRISLAB_CHANNEL=https://prefix.dev/valentintwin1206/irislab
RUN micromamba config prepend channels conda-forge \
    && micromamba config prepend channels "${IRISLAB_CHANNEL}" \
    && micromamba config set channel_priority strict

# Install IrisLab and MediaPipe:
#   - installs IrisLab 0.0.2 from the configured prefix.dev channel
#   - creates a Conda environment for IrisLab and MediaPipe
#   - includes libglib for MediaPipe's PyPI OpenCV wheel
#   - installs MediaPipe and resolves its Python dependencies with pip
RUN micromamba create \
    --yes \
    --prefix /opt/conda/envs/irislab \
        python=3.14 \
        irislab-tools=0.0.2 \
        libglib \
        pip \
    && /opt/conda/envs/irislab/bin/python -m pip install \
        mediapipe==1.3.0 \
    && micromamba clean --all --yes

# Install curl via conda to download the runtime models.
RUN micromamba install \
    --yes \
    --name base \
    --channel conda-forge curl \
    && micromamba clean --all --yes

# Download and verify the MediaPipe Face Landmarker model.
ARG MEDIAPIPE_FACE_LANDMARKER_URL=https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task
RUN mkdir -p /opt/irislab \
    && /opt/conda/bin/curl -fsSL "${MEDIAPIPE_FACE_LANDMARKER_URL}" \
        -o /opt/irislab/face_landmarker.task \
    && echo '64184e229b263107bc2b804c6625db1341ff2bb731874b0bcc2fe6544e0bc9ff  /opt/irislab/face_landmarker.task' \
        | sha256sum -c -

# Download and verify pAIguard's pinned model files.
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

RUN mkdir -p /opt/irislab/paiguard/siglip2-heads \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/khasinski/siglip2-moderation-heads/resolve/b88fe03369e3dc6aa9887cd3b4cd3e9b7cf76ee5/violence_head.onnx \
    -o /opt/irislab/paiguard/siglip2-heads/violence_head.onnx \
  && echo '268b8702e8e373ab0fea4de55250f506650ff87be532d1809ba70513bd5fa5b4  /opt/irislab/paiguard/siglip2-heads/violence_head.onnx' | sha256sum -c - \
  && /opt/conda/bin/curl -fsSL \
    https://huggingface.co/khasinski/siglip2-moderation-heads/resolve/b88fe03369e3dc6aa9887cd3b4cd3e9b7cf76ee5/violence_head.onnx.data \
    -o /opt/irislab/paiguard/siglip2-heads/violence_head.onnx.data \
  && echo '433df42d2b884d598a65f41d1cb16e2c44b60000f0f46da6b7c380f3851ce2ef  /opt/irislab/paiguard/siglip2-heads/violence_head.onnx.data' | sha256sum -c -

WORKDIR /app

ENV UV_PROJECT_ENVIRONMENT=/opt/irislab-api-venv \
    UV_PYTHON_DOWNLOADS=never \
    UV_LINK_MODE=copy

COPY pyproject.toml uv.lock ./
COPY src ./src

# Use Conda's Python and expose IrisLab and MediaPipe to the API environment.
RUN uv venv "${UV_PROJECT_ENVIRONMENT}" \
    --python /opt/conda/envs/irislab/bin/python \
    --system-site-packages

# Install the API and locked production dependencies, including pAIguard from PyPI.
RUN uv sync \
    --locked \
    --no-dev \
    --no-editable \
    && /opt/irislab-api-venv/bin/python -m pip check

#
# RUNTIME STAGE
# # # # # #
FROM mambaorg/micromamba:2.10.0 AS runtime

USER root

ENV PATH="/opt/irislab-api-venv/bin:/opt/conda/envs/irislab/bin:${PATH}" \
    LD_LIBRARY_PATH=/opt/conda/envs/irislab/lib \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    IRISLAB_MODEL_PATH=/opt/irislab/face_landmarker.task \
    PAIGUARD_MODEL_DIR=/opt/irislab/paiguard

COPY --from=build /opt/conda/envs/irislab /opt/conda/envs/irislab
COPY --from=build /opt/irislab-api-venv /opt/irislab-api-venv
COPY --from=build /opt/irislab/face_landmarker.task /opt/irislab/face_landmarker.task
COPY --from=build /opt/irislab/paiguard /opt/irislab/paiguard

USER $MAMBA_USER
WORKDIR /app
EXPOSE 8080
ENTRYPOINT []
CMD ["uvicorn", "irislab_api.main:app", "--host", "0.0.0.0", "--port", "8080"]
```

- `RUN micromamba config prepend channels ...`: Adds the public IrisLab channel on prefix.dev and conda-forge, then enables strict channel priority.
- `RUN micromamba create ...`: Adds IrisLab Tools 0.0.2 and its matching `libirislab=0.0.2` dependency to the Python 3.14 Conda environment. MediaPipe 1.3.0 is installed with pip.
- `RUN ... curl ... sha256sum -c -`: Adds the pinned Face Landmarker model to the image and verifies its checksum before it is copied into the runtime stage.
- `RUN uv venv ...`: Uses Conda's Python and `--system-site-packages` so the API can import IrisLab and MediaPipe.
- `RUN uv sync --locked --no-dev --no-editable ...`: Installs the API and its locked production dependencies, including `paiguard[models]==0.0.2` from PyPI, without modifying the lockfile or installing development dependencies.
- `RUN ... curl ... sha256sum -c -`: Downloads pAIguard's pinned moderation models, verifies their SHA-256 checksums, and makes them available to the runtime image.
- `CMD ["uvicorn", ...]`: Starts the IrisLab API with Uvicorn, listening on `0.0.0.0:8080` inside the container.

### Package Layout

OCI container images follow the [OCI Image Format Specification](https://github.com/opencontainers/image-spec/blob/main/spec.md), which defines how image manifests, metadata, configuration, and filesystem layers are structured and exchanged. Because they follow an open standard, OCI images can be created, stored, and consumed by different container tools such as *Docker*, *Podman*, etc.

On a host machine, an OCI image is not stored as one ordinary project file. It is persisted through the container manager's internal storage logic, which manages image metadata, shared filesystem layers, and writable container layers. To inspect or move that content as a file, use a dedicated export format such as the [**OCI image-layout TAR archive**](#inspect-the-package), [**Docker image TAR archive**](#inspect-the-package) or as a flat filesystem archive from a container (`docker export`).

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

!!! info "Development Environment"
    The development environment is provided inside a fully-equipped *Dev Container*. The `devcontainer` command is required on the Linux host to create and manage the development environment. Check whether the command is available, otherwise follow the [installation guide](./../chapter-01/section-04.md#install-dev-containers).

From the repository's `projects/` directory, start the project Dev Container:

```bash
devcontainer up --workspace-folder proj3_irislab_api
```

Open a shell in the container:

```bash
devcontainer exec --workspace-folder proj3_irislab_api bash
```

The Dev Container runs as `alice`. Its *Docker-outside-of-Docker (DooD)* feature mounts the host Docker socket and provides the Docker CLI, so builds run on the host daemon and do not require a nested daemon or `--privileged`. Verify Docker access:

```bash
docker version
```

### Create the Package

Build the API image with tag `0.0.3`, then publish that same image as both `0.0.3` and `latest`. The API package version and dependency versions are independent: pAIguard is pinned to `0.0.2`, and the IrisLab Conda packages are pinned to `0.0.2`.

| File | Version change |
|------|----------------|
| [`pyproject.toml`](../../projects/proj3_irislab_api/pyproject.toml) | API package version is `0.0.2`. |
| [`src/irislab_api/main.py`](../../projects/proj3_irislab_api/src/irislab_api/main.py) | Set FastAPI application version to `0.0.3`. |
| [`uv.lock`](../../projects/proj3_irislab_api/uv.lock) | Lock dependencies; pAIguard `0.0.2` resolves through PyPI. |

The same `Dockerfile` can produce different output formats depending on the build command. The first workflow creates a normal local image managed by Docker, while the second creates a portable OCI image archive as a file on disk.

=== "Classical container image"

    This command builds the image from the API `Dockerfile`, stores the resulting image layers and metadata in Docker's local image store, and assigns the tag `irislab-api:0.0.3`.

    ```bash
    docker build -t irislab-api:0.0.3 .
    docker tag irislab-api:0.0.3 irislab-api:latest
    ```
    
    List local container images to confirm that the build produced the tagged image:

    ```bash
    docker image ls
    ```

=== "OCI image archive"

    This command uses BuildKit through `docker buildx` to write the image as an OCI image layout archive. The archive contains OCI metadata and content-addressed blobs, but it is not loaded into Docker's local image store unless you import it later.

    ```bash
    docker buildx build \
      --output type=oci,dest=irislab-api-0.0.3.tar \
      .
    ```

### Inspect the Package

The inspection command depends on the output format created in the previous step. A local Docker image is inspected through the container manager's image store, while an OCI image archive is inspected as files inside the TAR archive.

=== "Classical container image"

    Inspect the metadata that Docker stores for the local image tag:

    ```bash
    docker inspect irislab-api:0.0.3
    ```

    The output includes the image ID, content digests, environment variables, entry point, exposed ports, platform, and layer metadata that Docker uses to create containers from the image.

    Show the image layer history and the Dockerfile instruction associated with each layer:

    ```bash
    docker history irislab-api:0.0.3
    ```

=== "OCI image archive"

    Inspect the archive created by `docker buildx build --output type=oci` by listing the files inside the TAR archive:

    ```bash
    tar -tf irislab-api-0.0.3.tar
    ```

    The exported OCI archive has a structure similar to this:

    ```text
    irislab-api-0.0.3.tar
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
    Uploading the image is shown to demonstrate a complete packaging workflow; students should not reproduce the upload. Typically, a CI pipeline with comprehensive quality gates, version bumps, and release checks is responsible for uploading a package or image to its target registry. You can build and inspect the artifacts locally.

The `irislab-api` OCI image is published to the public Docker Hub repository [`pravilicious89/irislab-api`](https://hub.docker.com/r/pravilicious89/irislab-api) with the tags `0.0.3` and `latest`. Inside the development container, verify that the local image and both tags are present before uploading:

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

Tag the local image with the Docker Hub repository path:

```bash
docker tag irislab-api:0.0.3 docker.io/pravilicious89/irislab-api:0.0.3
docker tag irislab-api:0.0.3 docker.io/pravilicious89/irislab-api:latest
```

Then upload the tagged image:

```bash
docker push docker.io/pravilicious89/irislab-api:0.0.3
```

## Consumer Workflow

### Install the Container

Once published, the image can be downloaded from Docker Hub:

```bash
docker pull docker.io/pravilicious89/irislab-api:0.0.2
```

Configure the external MongoDB database and OIDC issuer before starting the service. Set `OIDC_AUDIENCE` and `OIDC_REQUIRED_ROLE` when required by the identity provider:

```bash
export MONGODB_URI="mongodb://..."
export MONGODB_DATABASE="irislab"
export OIDC_ISSUER_URL="https://..."
export OIDC_JWKS_URL="https://.../.well-known/jwks.json"
export OIDC_AUDIENCE="..."
export OIDC_REQUIRED_ROLE="..."
```

### Run the Container

Pass the configured environment to the container when starting the API:

```bash
docker run --rm -p 8080:8080 \
  -e MONGODB_URI -e MONGODB_DATABASE \
  -e OIDC_ISSUER_URL -e OIDC_JWKS_URL \
  -e OIDC_AUDIENCE -e OIDC_REQUIRED_ROLE \
  docker.io/pravilicious89/irislab-api:0.0.2
```

Check liveness and readiness, then list reference colors:

```bash
curl -f http://127.0.0.1:8080/health/live
curl -f http://127.0.0.1:8080/health/ready
curl -f http://127.0.0.1:8080/api/v1/reference-colors
```

Analyze a PNG or JPEG with an access token:

```bash
curl -f \
  -H "Authorization: Bearer <access-token>" \
  -F 'image=@portrait.png' \
  http://127.0.0.1:8080/api/v1/analyses
```

List analyses for the authenticated user, retrieve one by its MongoDB ID, or
delete it and its stored image:

```bash
curl -f -H "Authorization: Bearer <access-token>" \
  http://127.0.0.1:8080/api/v1/analyses
curl -f -H "Authorization: Bearer <access-token>" \
  http://127.0.0.1:8080/api/v1/analyses/<analysis-id>
curl -f -X DELETE -H "Authorization: Bearer <access-token>" \
  http://127.0.0.1:8080/api/v1/analyses/<analysis-id>
```

The interactive API documentation is available at
[http://127.0.0.1:8080/docs](http://127.0.0.1:8080/docs). Uploads classified as NSFW or violent are rejected with HTTP `422`; moderation thresholds can be configured with `IRISLAB_API_NSFW_THRESHOLD` (default `0.80`) and `IRISLAB_API_VIOLENCE_THRESHOLD` (default `0.85`). Missing pAIguard models produce HTTP `503`; set `PAIGUARD_MODEL_DIR` to the model directory if it is not the container default `/opt/irislab/paiguard`.
