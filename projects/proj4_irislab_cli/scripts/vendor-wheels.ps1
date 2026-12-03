$ErrorActionPreference = "Stop"

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$wheelDir = Join-Path $projectRoot ".build_msi\wheels"
$python = Get-Command python.exe -ErrorAction SilentlyContinue
if (-not $python) {
    throw "Python 3.12 or newer is required to download universal wheels."
}
$pythonVersion = & $python.Source -c "import sys; print(sys.version_info >= (3, 12))"
if ($LASTEXITCODE -ne 0 -or $pythonVersion.Trim() -ne "True") {
    throw "Python 3.12 or newer is required to download universal wheels."
}
$pipSupportedTags = & $python.Source -m pip debug --verbose 2>$null
if ($LASTEXITCODE -ne 0 -or -not ($pipSupportedTags -match "py3-none-any")) {
    throw "The selected Python pip must support universal py3-none-any wheels."
}
if (Test-Path $wheelDir) {
    Remove-Item $wheelDir -Recurse -Force
}
New-Item -ItemType Directory -Path $wheelDir -Force | Out-Null

Push-Location $projectRoot
try {
    uv --no-config export `
        --default-index https://pypi.org/simple `
        --locked `
        --no-dev `
        --format requirements-txt `
        --no-emit-project `
        --output-file (Join-Path $wheelDir "requirements.txt")
    if ($LASTEXITCODE -ne 0) { throw "uv export failed with exit code $LASTEXITCODE" }
    & $python.Source -m pip download `
        --quiet `
        --require-hashes `
        --only-binary=:all: `
        --platform any `
        --implementation py `
        --python-version 3.12 `
        --abi none `
        --requirement (Join-Path $wheelDir "requirements.txt") `
        --dest $wheelDir
    if ($LASTEXITCODE -ne 0) { throw "pip download failed with exit code $LASTEXITCODE" }
}
finally {
    Pop-Location
}

Write-Host "Downloaded universal runtime wheels to $wheelDir"
