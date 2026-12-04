# Windows MSI Packages

Windows Installer packages distribute applications as `.msi` databases that Windows can install, upgrade, repair, and remove. This bonus section packages IrisLab CLI's Python source and dependencies with WiX, then makes the installer discoverable through WinGet.

## Applied Project

### Project Setup

The applied project is the Click-based `IrisLab CLI`, exposed on Windows as `irislab-cli.cmd`. WiX places the Python application and universal dependency wheels under `Program Files`, adds the command directory to the machine `PATH`, and creates a transactional MSI installer.

The MSI carries Python source files and dependency wheels. Windows needs Python 3.12 or newer; on first use, the launcher creates a per-user virtual environment and installs the included wheels without accessing PyPI.

### Run the Project

Application, test, lint, wheel-vendoring, and MSI commands are documented in the [project README](https://github.com/ValentinTwin1206/modern-python-devops-egineering/blob/main/projects/proj4_irislab_cli/README.md).

## Building Blocks

| Building Block | Role | IrisLab CLI Example |
|----------------|------|--------------------|
| Package Format | Stores installer tables and the compressed application payload. | `.msi` |
| Maintainer File | Defines product identity, version, install location, components, and upgrade behavior. | `msi/wix/Product.wxs` |
| Package Manager | Discovers the package and delegates installation to Windows Installer. | WinGet, `msiexec` |
| Remote Repository | Hosts the MSI and the manifest metadata that points to it. | GitHub Releases, WinGet source |

### Project Layout

```text
proj4_irislab_cli/
├── msi/
│   ├── scripts/
│   │   ├── build-msi.ps1
│   │   ├── irislab-cli-launcher.ps1
│   │   └── irislab-cli.cmd
│   └── wix/
│       └── Product.wxs
├── scripts/
│   └── vendor-wheels.ps1
├── src/irislab_cli/
├── .build_msi/wheels/              # generated wheels and requirements, ignored by Git
├── Dockerfile.windows
├── pyproject.toml
└── uv.lock
```

- `Dockerfile.windows`: Provides Python, `uv`, and WiX on Windows Server Core.
- `scripts/vendor-wheels.ps1`: Downloads the locked, universal runtime wheels for the MSI payload.
- `msi/wix/Product.wxs`: Defines the MSI product, application payload, install directory, upgrades, and `PATH` integration.
- `msi/scripts/build-msi.ps1`: Stages sources and wheels, harvests the payload with WiX Heat, and builds `.build_msi/irislab-cli-<version>.msi`.
- `msi/scripts/irislab-cli-launcher.ps1`: Creates a per-user venv on first launch and runs the CLI.

### Package Manifest

The WiX product definition identifies the package and includes its launcher and harvested application payload:

```xml
<Product Id="*"
         Name="IrisLab CLI"
         Language="1033"
         Version="$(var.ProductVersion)"
         Manufacturer="Modern Python Engineering"
         UpgradeCode="A3DF70A0-09AF-4170-830A-9998717F8211">
  <Package InstallerVersion="500"
           Compressed="yes"
           InstallScope="perMachine" />
  <MajorUpgrade DowngradeErrorMessage="A newer version of [ProductName] is already installed." />
  <MediaTemplate EmbedCab="yes" />
</Product>
```

The stable `UpgradeCode` associates releases of the same product, while the generated product ID identifies one specific MSI release. `MajorUpgrade` permits a newer release to replace an older one and prevents accidental downgrades.

### Package Layout

An MSI is a Windows Installer database in the Compound File Binary format. Its tables describe products, features, directories, files, components, and installation actions; an embedded cabinet carries the launcher, Python source, and dependency wheels.

```text
C:\Program Files\IrisLabCLI\
├── irislab-cli.cmd
├── irislab-cli.ps1
├── requirements.txt
├── src\irislab_cli\
└── wheels\
    ├── click-*.whl
    ├── requests-*.whl
    └── ...

%LOCALAPPDATA%\IrisLabCLI\venv\
└── Scripts\python.exe            # created on first launch
```

Windows Installer tracks the command launcher and application payload as components so it can upgrade, repair, and remove them consistently. The virtual environment remains in the user's profile and is recreated as needed by the launcher.

## Tradeoffs

### Pros

- ✅ Integrates with the Windows lifecycle
- ✅ Supports upgrades, repair, and removal
- ✅ Enables discovery through WinGet
- ✅ Installs without PyPI or other network access

### Cons

- ⚠️ Releases may become stale
- ⚠️ Requires a Windows build environment
- ⚠️ WiX configuration adds complexity
- ⚠️ MSI and WinGet publishing are separate workflows

## Packaging Workflow

### Create the Environment

This workflow requires Docker Desktop configured to run Windows containers. From Windows PowerShell, switch to the Windows engine and confirm its operating-system type:

```powershell
& "$Env:ProgramFiles\Docker\Docker\DockerCli.exe" -SwitchWindowsEngine
docker info --format "{{.OSType}}"
```

Move to `projects\proj4_irislab_cli` and build the image:

```powershell
docker build -f Dockerfile.windows -t irislab-cli-msi-builder .
```

Start the container with the project mounted. The scripts create the output directory in the mounted workspace:

```powershell
docker run --rm -it `
    -v "$($PWD.ProviderPath):C:\workspace" `
    irislab-cli-msi-builder
```

Inside the container, synchronize development dependencies and vendor the
locked runtime wheels. The Windows image provides WiX for the MSI build:

```powershell
uv sync --group dev
.\scripts\vendor-wheels.ps1
```

### Create the Package

Confirm that the command wrapper starts in the development environment:

```powershell
uv run irislab-cli --help
```

Package the Python sources and wheels in an MSI:

```powershell
powershell -ExecutionPolicy Bypass `
    -File .\msi\scripts\build-msi.ps1 `
    -Version 0.0.1
```

The output is `.build_msi\irislab-cli-0.0.1.msi`.

### Inspect the Package

Use WiX `dark.exe` to decompile the database and extract its cabinet:

```powershell
dark.exe `
    -x .build_msi\msi-inspect `
    -out .build_msi\msi-inspect\Product.wxs `
    .build_msi\irislab-cli-0.0.1.msi
```

Inspect the extracted files and decompiled tables:

```powershell
Get-ChildItem -Recurse .build_msi\msi-inspect
Get-Content .build_msi\msi-inspect\Product.wxs
```

### Publish the Package

WinGet separates installer storage from package discovery. Host the MSI at a stable HTTPS endpoint before creating or updating its WinGet manifest. For example, publish it as a release asset, then use that asset URL with `wingetcreate`.

Generate a WinGet manifest from the hosted installer URL:

```powershell
wingetcreate new `
    "https://github.com/<owner>/<repository>/releases/download/v0.0.1/irislab-cli-0.0.1.msi"
```

Use these package values when prompted:

```text
Package identifier: ModernPythonEngineering.IrisLabCLI
Package name: IrisLab CLI
Publisher: Modern Python Engineering
Command: irislab-cli
Installer type: wix
```

Validate the generated manifest directory:

```powershell
winget validate --manifest `
    .\manifests\m\ModernPythonEngineering\IrisLabCLI\0.0.1
```

The manifests can be submitted to `microsoft/winget-pkgs` or served by a private WinGet-compatible source such as Rewinged.

## Consumer Workflow

### Configure the Package Manager

For the public WinGet community source, no additional source configuration is required. A private Rewinged deployment can be registered as follows after its HTTPS certificate is trusted:

```powershell
winget source add `
    --name modern-python-engineering `
    --arg https://localhost:8443/api `
    --type Microsoft.Rest
winget source update
```

### Install the OS Package

Install IrisLab CLI from the public source:

```powershell
    winget install --id ModernPythonEngineering.IrisLabCLI --source winget
```

For the private source, select its configured name instead:

```powershell
winget install `
    --id ModernPythonEngineering.IrisLabCLI `
    --source modern-python-engineering
```

Open a new terminal so it receives the updated machine `PATH`, then run:

```powershell
irislab-cli --help
```

## Useful Links

- [WiX Toolset documentation](https://wixtoolset.org/docs/)
- [WinGet package repository](https://learn.microsoft.com/en-us/windows/package-manager/package/repository)
- [Python virtual environments](https://docs.python.org/3/library/venv.html)
