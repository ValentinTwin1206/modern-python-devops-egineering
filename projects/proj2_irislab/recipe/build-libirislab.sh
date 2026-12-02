#!/bin/bash

# Configure:
#   - Stop on errors
#   - Print commands as they run
#   - Reject unset variables
#   - Catch failures inside pipelines.
set -euxo pipefail

# Create a separate directory for generated CMake build files.
mkdir -p build-libirislab

# Run the following CMake commands from that build directory.
cd build-libirislab

# Configure a release build with Ninja. SRC_DIR is the staged source tree;
# PREFIX is Conda's package staging area, with the library installed in lib/.
cmake "${SRC_DIR}/cpp" \
    -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DCMAKE_INSTALL_LIBDIR=lib

# Compile the shared-library target named "irislab".
cmake --build . --target irislab --config Release

# Copy the built library and public header into Conda's package staging area.
cmake --install . --component Unspecified
