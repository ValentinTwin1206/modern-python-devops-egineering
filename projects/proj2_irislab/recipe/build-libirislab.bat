@echo off
REM Keep temporary directory changes and variables local to this build script.
setlocal EnableDelayedExpansion

REM Create and enter the directory where CMake will place its generated build files.
mkdir build-libirislab
cd build-libirislab

REM Configure a release build using Ninja. SRC_DIR is the staged source tree;
REM LIBRARY_PREFIX is Conda's Windows package staging area.
cmake "%SRC_DIR%\cpp" ^
    -G Ninja ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%"
REM Stop immediately if CMake could not configure the project.
if errorlevel 1 exit 1

REM Compile the C++ shared-library target named "irislab".
cmake --build . --target irislab --config Release
REM Stop if compilation failed so Conda does not package an incomplete output.
if errorlevel 1 exit 1

REM Install the compiled library and public header into the package staging folders.
cmake --install .
REM Report installation failure to Conda-build.
if errorlevel 1 exit 1
