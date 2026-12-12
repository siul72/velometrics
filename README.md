# Velometrics

Velometrics is a Qt/C++ application for designing and rendering cycling telemetry overlays. It combines activity data (such as TCX and GPX tracks) with a visual editor so users can compose dashboards, charts, maps, and labels for video output.

## What it does

- Lets you build a telemetry layout on a canvas with draggable UI elements
- Imports cycling activity files such as TCX and GPX data
- Displays metrics like speed, heart rate, cadence, distance, and elapsed time
- Supports templates, themed visual styles, and project persistence
- Renders the final composition for video or export workflows using FFmpeg-backed rendering services

## Project goals

The project is structured around a designer/editor workflow and a reusable core library:

- `src/velometrics-designer` contains the Qt editor, menus, docks, toolbars, canvas, and template management
- `src/velometrics-core` handles telemetry parsing, rendering, metrics, and template/theme logic
- `resources` contains configuration and template assets
- `tests` contains sample activity files used during development and validation

## Features in progress

- Canvas-based composition editor
- Activity loading and playback controls
- Telemetry widget element definitions
- Template and theme management
- Video rendering pipeline based on FFmpeg

## Requirements

Velometrics is built with CMake and Qt 6.

Required system packages on Debian/Ubuntu-based systems:

```bash
sudo apt-get update
sudo apt-get install -y \
  build-essential \
  cmake \
  pkg-config \
  qt6-base-dev \
  qt6-tools-dev \
  qt6-svg-dev \
  libyaml-cpp-dev \
  libavcodec-dev \
  libavformat-dev \
  libavutil-dev \
  libswscale-dev
```

## Build

From the repository root:

```bash
cmake -S . -B build
cmake --build build
```

This generates the application target `velometrics` in the build directory.

### Build the Windows x64 installer remotely

The Windows build is designed to run on GitHub Actions using `windows-latest`. Trigger a workflow run from the repository Actions page or with:

```bash
gh workflow run build.yml
```

The workflow builds the x64 Release executable, deploys Qt and native dependencies, creates the NSIS installer, and uploads:

- `Velometrics-<version>-Setup.exe`
- `Velometrics-<version>-win64.zip`

### Build a portable Windows ZIP locally with cross-compilation

Linux hosts with Buildah can create an experimental MinGW-w64 x64 portable package:

```bash
./scripts/build-windows-x64-buildah.sh
```

The script creates `dist/Velometrics-<version>-win64.zip`. It includes the executable, Qt runtime DLLs and plugins, FFmpeg DLLs, yaml-cpp, and MinGW runtime DLLs. The ZIP can be extracted and `Velometrics.exe` run on an x64 Windows machine without installing the application.

Requirements:

- An amd64 Linux host
- Buildah
- Internet access for Qt, vcpkg, and package downloads

Prepare and cache the toolchain/dependencies once:

```bash
./scripts/build-windows-x64-buildah.sh prepare-image
```

Optional Zscaler setup (preferred):

```bash
ZSCALER_CA_CERT=/path/to/zscaler-root.crt ./scripts/build-windows-x64-buildah.sh prepare-image
```

Only when certificate installation is unavailable:

```bash
ALLOW_INSECURE_TLS=1 ./scripts/build-windows-x64-buildah.sh prepare-image
```

Subsequent source builds reuse the prepared image:

```bash
CROSS_BUILD_IMAGE=localhost/velometrics-windows-cross-build:qt-6.8.3 \
  ./scripts/build-windows-x64-buildah.sh
```

To push the prepared image, set `PUSH_IMAGE` to a registry destination, for example `registry.example.com/velometrics/windows-cross-build:qt-6.8.3`. Authenticate with `buildah login` first.

This local cross-build is intended for portable testing. The native `windows-latest` GitHub Actions build remains the release and installer build.

## Run

```bash
./build/velometrics
```

## Repository layout

```text
.
├── CMakeLists.txt
├── README.md
├── resources/
│   ├── velometrics-config.yaml
│   └── templates/
├── src/
│   ├── velometrics-core/
│   └── velometrics-designer/
├── tests/
│   ├── exercise_tcx_file.tcx
│   └── GX010225_ALTA-15809081757057240.gpx
└── debian/
```

## Notes

This project is still under active development. The design/editor application is the primary entry point, while the core library is being expanded to support more data sources, layouts, and output modes.

## License

See the project sources and Qt licensing notes in `CMakeLists.txt` for the current dependency and licensing context.
