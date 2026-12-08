# DEVELOPMENT IMAGE:
#   - uses the Ubuntu Dev Containers base image
#   - installs uv and Python 3 virtual-environment tooling
#   - installs Debian tools for building and inspecting packages
#   - runs editor terminals and lifecycle commands as alice
# # # # # # # # # # #
FROM mcr.microsoft.com/devcontainers/base:ubuntu-26.04

# Avoid interactive APT prompts during image build.
ENV DEBIAN_FRONTEND=noninteractive

# Put user-level tools installed by uv on PATH.
ENV PATH="/home/alice/.local/bin:${PATH}"

COPY --from=ghcr.io/astral-sh/uv:0.13.3 /uv /uvx /usr/local/bin/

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

# Keep the base image's host-mapped UID/GID while using the project's alice name.
USER root
ARG HOST_UID=1000
ARG HOST_GID=1000
RUN existing_user="$(getent passwd "${HOST_UID}" | cut -d: -f1)" \
    && if [ -n "${existing_user}" ] && [ "${existing_user}" != alice ]; then \
        userdel --remove "${existing_user}"; \
    fi \
    && group_name="$(getent group "${HOST_GID}" | cut -d: -f1)" \
    && if [ -z "${group_name}" ]; then \
        groupadd --gid "${HOST_GID}" alice; \
        group_name=alice; \
    fi \
    && useradd --uid "${HOST_UID}" --gid "${group_name}" \
        --create-home --shell /bin/bash --groups sudo alice \
    && printf 'alice ALL=(root) NOPASSWD:ALL\n' > /etc/sudoers.d/alice \
    && chmod 0440 /etc/sudoers.d/alice \
    && chown -R alice:"${group_name}" /home/alice

# Keep the final image user aligned with devcontainer.json.
USER alice
