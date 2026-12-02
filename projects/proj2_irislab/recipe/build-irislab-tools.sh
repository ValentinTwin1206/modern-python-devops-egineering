#!/bin/bash
# Configure:
#   - Stop on errors
#   - Print commands as they run
#   - Reject unset variables
#   - Catch failures inside pipelines.
set -euxo pipefail

# Configure CMake to build the Python extension in 
# a separate build directory. Bindings mode makes 
# the _native extension and searches Conda's prefix for libirislab.
cmake -S "${SRC_DIR}/cpp" \
    -B build-tools \
    -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DIRISLAB_BUILD_BINDINGS=ON \
    -DCMAKE_PREFIX_PATH="${PREFIX}"

# Compile the pybind11 extension using the generated Ninja build files.
cmake --build build-tools

# TODO: Create the 'site-packages/irislab' directory defined as the 
#       "${SP_DIR}/irislab"

# TODO: Copy the python files (*.py) in the source directory defined as
#       "${SRC_DIR}"/src/irislab/*.py" into the 'site-packages/irislab' 
#       folder of the target Conda environment defined as "${SP_DIR}/irislab".

# Deploy the compiled native extension into the package directory.
cp build-tools/_native*.so "${SP_DIR}/irislab/"
