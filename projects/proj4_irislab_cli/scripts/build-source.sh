#!/usr/bin/env bash

set -euo pipefail

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
ARTIFACT_DIR="${ARTIFACT_DIR:-${PROJECT_ROOT}/.build_deb}"
TARGET_DISTRIBUTION=""
SIGN_OPTIONS=()

while (($#)); do
    case "$1" in
        --unsigned)
            SIGN_OPTIONS=(--no-sign)
            shift
            ;;
        --distribution)
            if (($# < 2)); then
                printf 'error: --distribution requires noble or resolute\n' >&2
                exit 1
            fi
            TARGET_DISTRIBUTION="$2"
            shift 2
            ;;
        *)
            printf 'error: unknown option: %s\n' "$1" >&2
            exit 1
            ;;
    esac
done

if [[ "${TARGET_DISTRIBUTION}" != noble && "${TARGET_DISTRIBUTION}" != resolute ]]; then
    printf 'error: specify --distribution noble or --distribution resolute\n' >&2
    exit 1
fi

if ((${#SIGN_OPTIONS[@]} == 0)); then
    if [[ -n "${DEB_SIGNING_KEY:-}" ]]; then
        SIGN_OPTIONS=(--sign-backend=gpg --sign-key="${DEB_SIGNING_KEY}")
    else
        printf 'error: set DEB_SIGNING_KEY to the GPG key registered with Launchpad, or use --unsigned to sign later\n' >&2
        exit 1
    fi
fi

mkdir -p "${ARTIFACT_DIR}"
ARTIFACT_DIR="$(cd -- "${ARTIFACT_DIR}" && pwd -P)"
WORK_ROOT="$(mktemp -d "${ARTIFACT_DIR}/work.XXXXXX")"

cleanup() {
    rm -rf "${WORK_ROOT}"
}
trap cleanup EXIT

PACKAGING_ROOT="${WORK_ROOT}/debian-packaging"
cp -a "${PROJECT_ROOT}/debian" "${PACKAGING_ROOT}"
python3 - "${PROJECT_ROOT}/debian/changelog" "${TARGET_DISTRIBUTION}" "${PACKAGING_ROOT}/changelog" <<'PY'
import re
import sys
from pathlib import Path

source, distribution, destination = sys.argv[1:]
text = Path(source).read_text().strip()
entries = re.split(r"\n{2,}(?=\S)", text)
matching = []
for entry in entries:
    match = re.match(
        r"^irislab-cli \((?P<version>[^)]+)\) (?P<distribution>[^;]+); urgency=",
        entry,
    )
    if match and match.group("distribution") == distribution:
        matching.append(entry)
if not matching:
    raise SystemExit(f"No changelog entries found for {distribution}")
Path(destination).write_text("\n\n".join(matching) + "\n")
PY

PACKAGE_VERSION="$(dpkg-parsechangelog --show-field Version --file "${PACKAGING_ROOT}/changelog")"
UPSTREAM_VERSION="${PACKAGE_VERSION%-*}"
SOURCE_NAME="irislab-cli-${UPSTREAM_VERSION}"
SOURCE_ROOT="${WORK_ROOT}/${SOURCE_NAME}"
ORIG_TARBALL="${ARTIFACT_DIR}/irislab-cli_${UPSTREAM_VERSION}.orig.tar.xz"

if [[ ! -f "${ORIG_TARBALL}" ]]; then
    tar -cJf "${ORIG_TARBALL}" \
        --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
        --exclude='__pycache__' --exclude='*.pyc' \
        --transform="s,^,${SOURCE_NAME}/," \
        -C "${PROJECT_ROOT}" LICENSE pyproject.toml src tests uv.lock
fi
cp "${ORIG_TARBALL}" "${WORK_ROOT}/"
tar -xJf "${ORIG_TARBALL}" -C "${WORK_ROOT}"
cp -a "${PACKAGING_ROOT}" "${SOURCE_ROOT}/debian"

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
printf 'Keep %s unchanged for future Debian revisions of this upstream version.\n' "${ORIG_TARBALL}"
