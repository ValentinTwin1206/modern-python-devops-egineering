$ErrorActionPreference = "Stop"

$installDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$venvDir = Join-Path $env:LOCALAPPDATA "IrisLabCLI\venv"
$python = Join-Path $venvDir "Scripts\python.exe"
$readyFile = Join-Path $venvDir ".ready"
$installedVersion = Get-Content (Join-Path $installDir "version.txt") -Raw

if (-not (Test-Path $readyFile) -or (Get-Content $readyFile -Raw) -ne $installedVersion) {
    $basePython = Get-Command python.exe -ErrorAction SilentlyContinue
    if (-not $basePython) {
        throw "Python 3.12 or newer is required. Install Python and run irislab-cli again."
    }
    $pythonVersion = & $basePython.Source -c "import sys; print(sys.version_info >= (3, 12))"
    if ($LASTEXITCODE -ne 0 -or $pythonVersion.Trim() -ne "True") {
        throw "Python 3.12 or newer is required. Install Python and run irislab-cli again."
    }

    New-Item -ItemType Directory -Path (Split-Path -Parent $venvDir) -Force | Out-Null
    if (Test-Path $venvDir) {
        Remove-Item $venvDir -Recurse -Force
    }
    & $basePython.Source -m venv $venvDir
    if ($LASTEXITCODE -ne 0) { throw "Could not create IrisLab CLI virtual environment." }

    & $python -m pip install `
        --no-index `
        --require-hashes `
        --no-warn-script-location `
        --find-links (Join-Path $installDir "wheels") `
        -r (Join-Path $installDir "requirements.txt")
    if ($LASTEXITCODE -ne 0) { throw "Could not install IrisLab CLI dependencies." }
    Set-Content -Path $readyFile -Value $installedVersion -NoNewline
}

$env:PYTHONPATH = Join-Path $installDir "src"
& $python -m irislab_cli.cli @args
exit $LASTEXITCODE
