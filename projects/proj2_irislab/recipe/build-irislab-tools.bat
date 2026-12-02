@echo off
REM Keep temporary directory changes and variables local to this build script.
setlocal EnableDelayedExpansion

REM Configure CMake to build the Python extension in a separate directory.
REM Bindings mode searches Conda's Windows prefix for the installed libirislab.
REM SRC_DIR is the staged source tree; LIBRARY_PREFIX is the Conda package prefix.
cmake -S "%SRC_DIR%\cpp" ^
    -B build-tools ^
    -G Ninja ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DIRISLAB_BUILD_BINDINGS=ON ^
    -DCMAKE_PREFIX_PATH="%LIBRARY_PREFIX%"
REM Stop if CMake could not configure the project.
if errorlevel 1 exit 1

REM Compile the pybind11 extension using the generated Ninja build files.
cmake --build build-tools
REM Do not continue if compilation failed.
if errorlevel 1 exit 1

REM SP_DIR is this Python version's site-packages directory in the package staging area.
if not exist "%SP_DIR%\irislab" mkdir "%SP_DIR%\irislab"
REM Copy the Python source modules into Conda's site-packages directory.
copy "%SRC_DIR%\src\irislab\*.py" "%SP_DIR%\irislab\"
REM Stop if copying the Python modules failed.
if errorlevel 1 exit 1
REM Copy the compiled Windows Python extension (.pyd) into the same package directory.
copy "build-tools\_native*.pyd" "%SP_DIR%\irislab\"
REM Report copy failures to Conda-build.
if errorlevel 1 exit 1
