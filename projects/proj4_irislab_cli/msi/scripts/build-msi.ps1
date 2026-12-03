param(
    [string]$OutDir = ".build_msi",
    [string]$Version = "0.0.1"
)

$ErrorActionPreference = "Stop"
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if (-not [System.IO.Path]::IsPathRooted($OutDir)) {
    $OutDir = Join-Path $projectRoot $OutDir
}
$wheelDir = Join-Path $projectRoot ".build_msi\wheels"
if (-not (Test-Path (Join-Path $wheelDir "requirements.txt"))) {
    throw "Vendored runtime wheels are missing. Run scripts\vendor-wheels.ps1 first."
}

$payloadDir = Join-Path $OutDir "msi-payload"
if (Test-Path $payloadDir) {
    Remove-Item $payloadDir -Recurse -Force
}
New-Item -ItemType Directory -Path $payloadDir -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $payloadDir "src") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $payloadDir "wheels") -Force | Out-Null

Copy-Item (Join-Path $projectRoot "src\irislab_cli") (Join-Path $payloadDir "src") -Recurse
$wheels = @(Get-ChildItem (Join-Path $wheelDir "*.whl"))
if ($wheels.Count -eq 0) { throw "No runtime wheels found under $wheelDir." }
$wheels | Copy-Item -Destination (Join-Path $payloadDir "wheels")
Copy-Item (Join-Path $wheelDir "requirements.txt") $payloadDir
Copy-Item (Join-Path $projectRoot "msi\scripts\irislab-cli-launcher.ps1") $payloadDir
Copy-Item (Join-Path $projectRoot "msi\scripts\irislab-cli.cmd") $payloadDir
Set-Content -Path (Join-Path $payloadDir "version.txt") -Value $Version -NoNewline

$objDir = Join-Path $OutDir "msi-obj"
New-Item -ItemType Directory -Path $objDir -Force | Out-Null
$productObject = Join-Path $objDir "Product.wixobj"
$payloadWxs = Join-Path $objDir "Payload.wxs"
$payloadObject = Join-Path $objDir "Payload.wixobj"
$installer = Join-Path $OutDir "irislab-cli-$Version.msi"

Push-Location $projectRoot
try {
    & heat.exe dir $payloadDir `
        -nologo `
        -cg IrisLabPayload `
        -dr INSTALLFOLDER `
        -ag `
        -srd `
        -sfrag `
        -var var.PayloadDir `
        -out $payloadWxs
    if ($LASTEXITCODE -ne 0) { throw "heat.exe failed with exit code $LASTEXITCODE" }

    & candle.exe `
        -nologo `
        -arch x64 `
        -dPayloadDir="$payloadDir" `
        -out $payloadObject `
        $payloadWxs
    if ($LASTEXITCODE -ne 0) { throw "candle.exe failed with exit code $LASTEXITCODE" }

    & candle.exe `
        -nologo `
        -arch x64 `
        -dProductVersion="$Version" `
        -dPayloadDir="$payloadDir" `
        -ext WixUtilExtension `
        -out $productObject `
        "msi\wix\Product.wxs"
    if ($LASTEXITCODE -ne 0) { throw "candle.exe failed with exit code $LASTEXITCODE" }

    & light.exe `
        -nologo `
        -ext WixUtilExtension `
        -sval `
        -out $installer `
        $productObject $payloadObject
    if ($LASTEXITCODE -ne 0) { throw "light.exe failed with exit code $LASTEXITCODE" }
}
finally {
    Pop-Location
}

Write-Host "Built $installer"
