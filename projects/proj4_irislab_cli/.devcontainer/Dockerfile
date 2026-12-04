# DEVELOPMENT IMAGE:
#   - uses the Ubuntu 24.04 Dev Containers base image
#   - installs uv and Python virtual-environment tooling
#   - installs Debian tools for building and inspecting packages
#   - runs editor terminals and lifecycle commands as bob
# # # # # # # # # # #
FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

# Avoid interactive APT prompts during image build.
ENV DEBIAN_FRONTEND=noninteractive

# Put user-level tools installed by uv on PATH.
ENV PATH="/home/bob/.local/bin:${PATH}"

COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/

# Install Python, pip, venv, and Debian source/binary packaging tools.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        coreutils \
        curl \
        debhelper \
        devscripts \
        dpkg-dev \
        git \
        gpg \
        gpg-agent \
        dput \
        python3-pip \
        python3 \
        python3-venv \
        sudo \
    && rm -rf /var/lib/apt/lists/*

# Keep the base image's host-mapped UID/GID while using the project's bob name.
USER root
RUN usermod --login bob --home /home/bob --move-home vscode \
    && groupmod --new-name bob vscode \
    && usermod --append --groups sudo bob \
    && echo 'bob:c3po' | chpasswd

# Keep the final image user aligned with devcontainer.json.
USER bob
