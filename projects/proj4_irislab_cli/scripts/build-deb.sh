#!/usr/bin/env bash

set -euo pipefail

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
ARTIFACT_DIR="${ARTIFACT_DIR:-${PROJECT_ROOT}/.build_deb}"
TARGET_DISTRIBUTION=""

while (($#)); do
    case "$1" in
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

PACKAGE_VERSION="$(
    python3 - "${PROJECT_ROOT}/debian/changelog" "${TARGET_DISTRIBUTION}" <<'PY'
import re
import sys
from pathlib import Path

changelog, distribution = sys.argv[1:]
text = Path(changelog).read_text().strip()
for entry in re.split(r"\n{2,}(?=\S)", text):
    match = re.match(
        r"^irislab-cli \((?P<version>[^)]+)\) (?P<distribution>[^;]+); urgency=",
        entry,
    )
    if match and match.group("distribution") == distribution:
        print(match.group("version"))
        break
else:
    raise SystemExit(f"No changelog entries found for {distribution}")
PY
)"

mkdir -p "${ARTIFACT_DIR}"
ARTIFACT_DIR="$(cd -- "${ARTIFACT_DIR}" && pwd -P)"
SOURCE_PACKAGE="${ARTIFACT_DIR}/irislab-cli_${PACKAGE_VERSION}.dsc"
if [[ ! -f "${SOURCE_PACKAGE}" ]]; then
    printf 'error: source package not found: %s\n' "${SOURCE_PACKAGE}" >&2
    printf 'Build it first with ./scripts/build-source.sh --unsigned --distribution %s\n' \
        "${TARGET_DISTRIBUTION}" >&2
    exit 1
fi

WORK_ROOT="$(mktemp -d "${ARTIFACT_DIR}/local.XXXXXX")"
cleanup() {
    rm -rf -- "${WORK_ROOT}"
}
trap cleanup EXIT

SOURCE_ROOT="${WORK_ROOT}/source"
dpkg-source -x "${SOURCE_PACKAGE}" "${SOURCE_ROOT}"
(
    cd "${SOURCE_ROOT}"
    dpkg-buildpackage --build=binary --no-sign
)

BINARY_PACKAGE="${WORK_ROOT}/irislab-cli_${PACKAGE_VERSION}_all.deb"
if [[ ! -f "${BINARY_PACKAGE}" ]]; then
    printf 'error: expected binary package was not created: %s\n' "${BINARY_PACKAGE}" >&2
    exit 1
fi

cp -- "${BINARY_PACKAGE}" "${ARTIFACT_DIR}/"
printf 'Built binary package: %s/irislab-cli_%s_all.deb\n' \
    "${ARTIFACT_DIR}" "${PACKAGE_VERSION}"
