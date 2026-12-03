#!/usr/bin/env bash

set -euo pipefail

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
ARTIFACT_DIR="${ARTIFACT_DIR:-${PROJECT_ROOT}/.build_deb}"

if [[ $# -eq 1 && "$1" = --unsigned ]]; then
    SIGN_OPTIONS=(--no-sign)
elif [[ $# -eq 0 && -n "${DEB_SIGNING_KEY:-}" ]]; then
    SIGN_OPTIONS=(--sign-backend=gpg --sign-key="${DEB_SIGNING_KEY}")
else
    printf 'error: set DEB_SIGNING_KEY to the GPG key registered with Launchpad, or use --unsigned to sign later\n' >&2
    exit 1
fi

mkdir -p "${ARTIFACT_DIR}"
ARTIFACT_DIR="$(cd -- "${ARTIFACT_DIR}" && pwd -P)"
PACKAGE_VERSION="$(dpkg-parsechangelog --show-field Version --file "${PROJECT_ROOT}/debian/changelog")"
UPSTREAM_VERSION="${PACKAGE_VERSION%-*}"
SOURCE_NAME="irislab-cli-${UPSTREAM_VERSION}"
WORK_ROOT="$(mktemp -d "${ARTIFACT_DIR}/work.XXXXXX")"
SOURCE_ROOT="${WORK_ROOT}/${SOURCE_NAME}"
ORIG_TARBALL="${WORK_ROOT}/irislab-cli_${UPSTREAM_VERSION}.orig.tar.xz"
ARTIFACT_TARBALL="${ARTIFACT_DIR}/$(basename "${ORIG_TARBALL}")"

cleanup() {
    rm -rf "${WORK_ROOT}"
}
trap cleanup EXIT

tar -cJf "${ORIG_TARBALL}" \
    --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
    --exclude='__pycache__' --exclude='*.pyc' \
    --transform="s,^,${SOURCE_NAME}/," \
    -C "${PROJECT_ROOT}" LICENSE pyproject.toml src tests uv.lock
if [[ -f "${ARTIFACT_TARBALL}" ]] && ! cmp -s "${ARTIFACT_TARBALL}" "${ORIG_TARBALL}"; then
    printf 'error: upstream sources differ from %s; use a new upstream version\n' "${ARTIFACT_TARBALL}" >&2
    exit 1
fi
tar -xJf "${ORIG_TARBALL}" -C "${WORK_ROOT}"
cp -a "${PROJECT_ROOT}/debian" "${SOURCE_ROOT}/debian"

cd "${SOURCE_ROOT}"
dpkg-buildpackage --build=source "${SIGN_OPTIONS[@]}" --changes-option=-sa
find "${WORK_ROOT}" -maxdepth 1 -type f \
    \( -name 'irislab-cli_*_source.changes' -o -name 'irislab-cli_*_source.buildinfo' \
       -o -name 'irislab-cli_*.dsc' \
       -o -name 'irislab-cli_*.tar.*' \) \
    -exec cp -f {} "${ARTIFACT_DIR}/" \;
printf 'Built Debian source package files in %s\n' "${ARTIFACT_DIR}"
if [[ "${SIGN_OPTIONS[0]}" = --no-sign ]]; then
    printf 'Sign the .changes file with debsign before uploading it with dput.\n'
else
    printf 'Upload the .changes file from that directory with dput.\n'
fi
printf 'Keep %s for future builds of this upstream version.\n' "${ARTIFACT_TARBALL}"
