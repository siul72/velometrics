param(
    [Parameter(Mandatory=$true)][string]$BuildDir,
    [string]$QtBinDir,
    [string]$Version = "",
    [string]$OutputDir = "dist",
    [string]$VcpkgBinDir = "C:\vcpkg\installed\x64-windows\bin"
)

$ErrorActionPreference = "Stop"
$Version = $Version.Trim()
if (-not $Version) {
    $changelog = Get-Content (Join-Path $PSScriptRoot "../../debian/changelog") -Raw
    $match = [regex]::Match($changelog, '(?m)^\w+\s+\(([^)]+)\)')
    if (-not $match.Success) { throw "Could not determine Debian package version" }
    $debianVersion = $match.Groups[1].Value
    $numeric = [regex]::Match($debianVersion, '(?:^|:)([0-9]+(?:\.[0-9]+){1,2})')
    if (-not $numeric.Success) { throw "Could not convert Debian version '$debianVersion' to Windows format" }
    $Version = $numeric.Groups[1].Value
}
$parts = $Version.Split('.')
while ($parts.Count -lt 3) { $parts += '0' }
$Version = $parts -join '.'
if ($Version -notmatch '^[0-9]+(?:\.[0-9]+){2}$') {
    throw "Invalid version '$Version'; expected numeric major.minor.patch format"
}
$root = Resolve-Path (Join-Path $PSScriptRoot "../..")
$deployDir = Join-Path $root "dist/windows/Velometrics"
$portableDir = Join-Path $root "dist/windows/Velometrics-$Version-win64"

Remove-Item -Recurse -Force (Join-Path $root "dist/windows") -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $deployDir | Out-Null
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

Copy-Item (Join-Path $BuildDir "velometrics.exe") $deployDir
Copy-Item (Join-Path $root "resources/velometrics-config.yaml") $deployDir
Copy-Item (Join-Path $root "resources/icons/velometrics.ico") $deployDir

$windeployqt = $null
$candidates = @()
if ($QtBinDir) { $candidates += $QtBinDir }
if ($env:QT_ROOT_DIR) { $candidates += (Join-Path $env:QT_ROOT_DIR "bin") }
if ($env:Qt6_DIR) { $candidates += $env:Qt6_DIR }

foreach ($candidate in $candidates) {
    $path = Join-Path $candidate "windeployqt.exe"
    if (Test-Path $path) { $windeployqt = $path; break }

    $path = Join-Path (Join-Path $candidate "bin") "windeployqt.exe"
    if (Test-Path $path) { $windeployqt = $path; break }

    $parent = $candidate
    for ($i = 0; $i -lt 6 -and $parent; $i++) {
        $path = Join-Path (Join-Path $parent "bin") "windeployqt.exe"
        if (Test-Path $path) { $windeployqt = $path; break }
        $parent = Split-Path -Parent $parent
    }
    if ($windeployqt) { break }
}

if (-not $windeployqt) {
    $command = Get-Command windeployqt.exe -ErrorAction SilentlyContinue
    if ($command) { $windeployqt = $command.Source }
}
if (-not $windeployqt) { throw "windeployqt.exe was not found (QtBinDir=$QtBinDir, Qt6_DIR=$env:Qt6_DIR, QT_ROOT_DIR=$env:QT_ROOT_DIR)" }

& $windeployqt --release --compiler-runtime --no-translations --no-opengl-sw $deployDir/velometrics.exe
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
if ($makensis) {
    $makensis = $makensis.Source
} else {
    foreach ($path in @(
        "C:\Program Files (x86)\NSIS\makensis.exe",
        "C:\Program Files\NSIS\makensis.exe",
        "C:\tools\nsis\makensis.exe",
        "C:\ProgramData\chocolatey\bin\makensis.exe"
    )) {
        if (Test-Path $path) { $makensis = $path; break }
    }
}
if (-not $makensis) { throw "makensis.exe was not found in PATH or standard NSIS install locations" }

$installer = Join-Path $root "dist/Velometrics-$Version-Setup.exe"
$nsi = Join-Path $root "packaging/windows/velometrics.nsi"
& $makensis `/DOUTFILE=$installer `/DAPP_VERSION=$Version `/DSOURCE_DIR=$root `/DDEPLOY_DIR=$deployDir $nsi
if ($LASTEXITCODE -ne 0) { throw "NSIS packaging failed" }

Write-Host "Portable ZIP: $(Join-Path $OutputDir "Velometrics-$Version-win64.zip")"
Write-Host "Installer: $installer"
