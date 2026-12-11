#!/usr/bin/env bash

set -euo pipefail

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
ARTIFACT_DIR="${ARTIFACT_DIR:-${PROJECT_ROOT}/.build_deb}"
PPA_TARGET="${PPA_TARGET:-ppa:valentintwin1206/ppa}"
TARGET_DISTRIBUTION=""
SIGN_OPTIONS=()

# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------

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

# ---------------------------------------------------------------------------
# STEP 1: PREPARE SOURCE
# ---------------------------------------------------------------------------

echo
echo "============================================================"
echo " STEP 1/3 - Prepare Source"
echo "============================================================"
echo "Target distribution : ${TARGET_DISTRIBUTION}"
echo "Project root        : ${PROJECT_ROOT}"
echo "Artifact directory  : ${ARTIFACT_DIR}"
echo

# Copy Debian packaging metadata into an isolated build directory.
echo "[1/4] Preparing Debian packaging metadata..."

PACKAGING_ROOT="${WORK_ROOT}/debian-packaging"
cp -a "${PROJECT_ROOT}/debian" "${PACKAGING_ROOT}"

# Select the changelog entry matching the requested Ubuntu distribution.
echo "[2/4] Selecting changelog entry for ${TARGET_DISTRIBUTION}..."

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

echo "Package version     : ${PACKAGE_VERSION}"
echo "Upstream version    : ${UPSTREAM_VERSION}"

# Create the upstream source archive if it does not already exist.
# Keep this archive unchanged across Debian revisions of the same upstream version.
if [[ ! -f "${ORIG_TARBALL}" ]]; then
    echo "[3/4] Creating upstream source archive..."

    tar -cJf "${ORIG_TARBALL}" \
        --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
        --exclude='__pycache__' --exclude='*.pyc' \
        --transform="s,^,${SOURCE_NAME}/," \
        -C "${PROJECT_ROOT}" LICENSE pyproject.toml src tests uv.lock
else
    echo "[3/4] Reusing existing upstream source archive..."
fi

# Assemble the source tree with the Debian packaging instructions.
echo "[4/4] Assembling source tree..."

cp "${ORIG_TARBALL}" "${WORK_ROOT}/"
tar -xJf "${ORIG_TARBALL}" -C "${WORK_ROOT}"
cp -a "${PACKAGING_ROOT}" "${SOURCE_ROOT}/debian"

echo "Source tree prepared successfully."
echo

# ---------------------------------------------------------------------------
# STEP 2: BUILD SOURCE PACKAGE
# ---------------------------------------------------------------------------

echo "============================================================"
echo " STEP 2/3 - Build Source Package"
echo "============================================================"
echo "Building Debian Source Distribution with dpkg-buildpackage..."
echo

cd "${SOURCE_ROOT}"

dpkg-buildpackage --build=source "${SIGN_OPTIONS[@]}" --changes-option=-sa

# Collect the generated source package artifacts.
echo
echo "Collecting generated source package artifacts..."

find "${WORK_ROOT}" -maxdepth 1 -type f \
    \( -name 'irislab-cli_*_source.changes' -o -name 'irislab-cli_*_source.buildinfo' \
       -o -name 'irislab-cli_*.dsc' \
       -o -name 'irislab-cli_*.tar.*' \) \
    -exec cp -f {} "${ARTIFACT_DIR}/" \;

CHANGES_FILE="$(find "${WORK_ROOT}" -maxdepth 1 -type f \
    -name 'irislab-cli_*_source.changes' -print -quit)"

if [[ -z "${CHANGES_FILE}" ]]; then
    echo "error: source package .changes file was not generated" >&2
    exit 1
fi

CHANGES_PATH="${ARTIFACT_DIR}/$(basename "${CHANGES_FILE}")"

echo
echo "Source package created successfully."
echo "Generated artifacts:"
find "${ARTIFACT_DIR}" -maxdepth 1 -type f \
    \( -name 'irislab-cli_*.dsc' \
       -o -name 'irislab-cli_*.orig.tar.*' \
       -o -name 'irislab-cli_*.debian.tar.*' \
       -o -name 'irislab-cli_*_source.changes' \
       -o -name 'irislab-cli_*_source.buildinfo' \) \
    -printf '  %f\n'

# ---------------------------------------------------------------------------
# STEP 3: SIGN & UPLOAD
# ---------------------------------------------------------------------------

echo
echo "============================================================"
echo " STEP 3/3 - Sign & Upload"
echo "============================================================"
echo "Target PPA: ${PPA_TARGET}"
echo

if [[ "${SIGN_OPTIONS[0]}" == "--no-sign" ]]; then
    echo "The source package was built without a signature."
    echo
    echo "Sign the source package using your Launchpad-registered GPG key:"
    echo "  debsign \"${CHANGES_PATH}\""
    echo
else
    echo "The source package was signed during the build."
    echo
fi

echo "Upload the signed source package to Launchpad:"
echo "  dput \"${PPA_TARGET}\" \"${CHANGES_PATH}\""
