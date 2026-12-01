# Developer Guide

## Setup

``` bash
./build.sh build --path proj1_paiguard/Dockerfile.devEnv
```

``` bash
uv sync --all-groups --all-extras
source .venv/bin/activate
```

## Lint

``` bash
ruff check .
```

## Test

``` bash
pytest
```

## Build

``` bash
uv build --out-dir /build
```

## Publish

Set `UV_PUBLISH_TOKEN` to a PyPI API token with permission to publish the project. Keep the token out of source control and shell history. Build both distributions before publishing; PyPI does not allow replacing files for an existing version.

``` bash
uv publish /build/*.whl /build/*.tar.gz
```

pAIguard is distributed as a pure-Python wheel and a source distribution and can be installed directly from PyPI.
