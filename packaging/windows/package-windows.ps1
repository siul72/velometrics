param(
    [Parameter(Mandatory=$true)][string]$BuildDir,
    [Parameter(Mandatory=$true)][string]$QtBinDir,
    [string]$Version = "1.0.0",
    [string]$OutputDir = "dist",
    [string]$VcpkgBinDir = "C:\vcpkg\installed\x64-windows\bin"
)

$ErrorActionPreference = "Stop"
$root = Resolve-Path (Join-Path $PSScriptRoot "../..")
$deployDir = Join-Path $root "dist/windows/Velometrics"
$portableDir = Join-Path $root "dist/windows/Velometrics-$Version-win64"

Remove-Item -Recurse -Force (Join-Path $root "dist/windows") -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $deployDir | Out-Null
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

Copy-Item (Join-Path $BuildDir "velometrics.exe") $deployDir
Copy-Item (Join-Path $root "resources/velometrics-config.yaml") $deployDir
Copy-Item (Join-Path $root "resources/icons/velometrics.ico") $deployDir

& (Join-Path $QtBinDir "windeployqt.exe") --release --compiler-runtime --no-translations --no-opengl-sw $deployDir/velometrics.exe
if ($LASTEXITCODE -ne 0) { throw "windeployqt failed" }

if (Test-Path $VcpkgBinDir) {
    Get-ChildItem $VcpkgBinDir -Filter "*.dll" -File | ForEach-Object {
        if ($_.Name -match '^(av(codec|device|filter|format|util)|sw(resample|scale)|yaml-cpp)') {
            Copy-Item $_.FullName $deployDir
        }
    }
}

New-Item -ItemType Directory -Force -Path $portableDir | Out-Null
Copy-Item -Recurse (Join-Path $deployDir "*") $portableDir
Compress-Archive -Path (Join-Path $portableDir "*") -DestinationPath (Join-Path $OutputDir "Velometrics-$Version-win64.zip") -Force

$makensis = Get-Command makensis.exe -ErrorAction SilentlyContinue
if (-not $makensis) { throw "makensis.exe was not found" }

$installer = Join-Path $root "dist/Velometrics-$Version-Setup.exe"
$nsi = Join-Path $root "packaging/windows/velometrics.nsi"
& $makensis.Source `/DOUTFILE=$installer `/DAPP_VERSION=$Version `/DSOURCE_DIR=$root `/DDEPLOY_DIR=$deployDir $nsi
if ($LASTEXITCODE -ne 0) { throw "NSIS packaging failed" }

Write-Host "Portable ZIP: $(Join-Path $OutputDir "Velometrics-$Version-win64.zip")"
Write-Host "Installer: $installer"
