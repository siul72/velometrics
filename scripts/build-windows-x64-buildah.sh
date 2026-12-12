#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUTPUT_DIR=${OUTPUT_DIR:-"$ROOT_DIR/dist"}
BASE_IMAGE=${BASE_IMAGE:-"docker.io/library/ubuntu:24.04"}
CONTAINER_NAME=${CONTAINER_NAME:-"velometrics-windows-cross-build"}
QT_VERSION=${QT_VERSION:-"6.8.3"}
MODE=${1:-build}
BUILD_IMAGE=${BUILD_IMAGE:-"localhost/velometrics-windows-cross-build:qt-$QT_VERSION"}
CROSS_BUILD_IMAGE=${CROSS_BUILD_IMAGE:-""}
ZSCALER_CA_CERT=${ZSCALER_CA_CERT:-""}
ALLOW_INSECURE_TLS=${ALLOW_INSECURE_TLS:-0}
PUSH_IMAGE=${PUSH_IMAGE:-""}

command -v buildah >/dev/null || { echo "buildah is required" >&2; exit 1; }

HOST_ARCH=$(dpkg --print-architecture 2>/dev/null || uname -m)
if [[ "$HOST_ARCH" != "amd64" && "$HOST_ARCH" != "x86_64" ]]; then
    echo "This script must run on an amd64 host (detected: $HOST_ARCH)" >&2
    exit 1
fi

if [[ "$MODE" != "build" && "$MODE" != "prepare-image" ]]; then
    echo "Usage: $0 [build|prepare-image]" >&2
    exit 2
fi

mkdir -p "$OUTPUT_DIR"
buildah rm "$CONTAINER_NAME" >/dev/null 2>&1 || true
SOURCE_IMAGE=${CROSS_BUILD_IMAGE:-$BASE_IMAGE}
CONTAINER_ID=$(buildah from --name "$CONTAINER_NAME" "$SOURCE_IMAGE")

HOST_CA_BUNDLE="$(test -f /etc/ssl/certs/ca-certificates.crt && printf '%s' /etc/ssl/certs/ca-certificates.crt || true)"
if [[ -n "$HOST_CA_BUNDLE" ]]; then
    buildah copy "$CONTAINER_ID" "$HOST_CA_BUNDLE" /etc/ssl/certs/ca-certificates.crt
fi
if [[ -n "$ZSCALER_CA_CERT" ]]; then
    [[ -f "$ZSCALER_CA_CERT" ]] || { echo "ZSCALER_CA_CERT not found: $ZSCALER_CA_CERT" >&2; exit 1; }
    buildah copy "$CONTAINER_ID" "$ZSCALER_CA_CERT" /usr/local/share/ca-certificates/zscaler-root.crt
fi

cleanup() {
    buildah rm "$CONTAINER_NAME" >/dev/null 2>&1 || true
}
trap cleanup EXIT

buildah run "$CONTAINER_ID" -- env DEBIAN_FRONTEND=noninteractive bash -lc '
    apt-get update && apt-get install -y --no-install-recommends \
      build-essential cmake ninja-build pkg-config git curl unzip zip ca-certificates \
      mingw-w64 mingw-w64-tools python3 python3-venv python3-pip \
      autoconf automake libtool nasm pkg-config
    update-ca-certificates
' 

SOURCE_TAR=$(mktemp)
(
    cd "$ROOT_DIR"
    tar --exclude=.git --exclude=build --exclude=dist --exclude='*.zip' -cf - .
) > "$SOURCE_TAR"
buildah copy "$CONTAINER_ID" "$SOURCE_TAR" /tmp/velometrics-source.tar
rm -f "$SOURCE_TAR"

buildah run "$CONTAINER_ID" -- env QT_VERSION="$QT_VERSION" MODE="$MODE" ALLOW_INSECURE_TLS="$ALLOW_INSECURE_TLS" bash -lc '
    set -euo pipefail
    mkdir -p /src /artifacts /opt/cross
    tar -xf /tmp/velometrics-source.tar -C /src

    if [ ! -d /opt/cross/Qt ]; then
      python3 -m venv /opt/cross/venv
      /opt/cross/venv/bin/pip install --disable-pip-version-check --no-input aqtinstall
      if [ "$ALLOW_INSECURE_TLS" = "1" ]; then
        mkdir -p /opt/cross/insecure-python
        cat > /opt/cross/insecure-python/sitecustomize.py <<'PY'
import requests
_original_request = requests.Session.request
def _insecure_request(self, *args, **kwargs):
    kwargs["verify"] = False
    return _original_request(self, *args, **kwargs)
requests.Session.request = _insecure_request
PY
        PYTHONPATH=/opt/cross/insecure-python \
          PYTHONWARNINGS=ignore \
          /opt/cross/venv/bin/aqt install-qt --base https://download.qt.io/ windows desktop "$QT_VERSION" win64_mingw -m qtsvg -O /opt/cross/Qt
      else
        REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
          /opt/cross/venv/bin/aqt install-qt --base https://download.qt.io/ windows desktop "$QT_VERSION" win64_mingw -m qtsvg -O /opt/cross/Qt
      fi
    fi
    QT_ROOT=/opt/cross/Qt/"$QT_VERSION"/mingw_64

    if [ ! -d /opt/cross/vcpkg ]; then
      git clone --depth 1 https://github.com/microsoft/vcpkg.git /opt/cross/vcpkg
      /opt/cross/vcpkg/bootstrap-vcpkg.sh -disableMetrics
    fi
    /opt/cross/vcpkg/vcpkg install ffmpeg yaml-cpp --triplet=x64-mingw-dynamic

    if [ "$MODE" = "prepare-image" ]; then
      exit 0
    fi

    cd /src
    mkdir -p build-windows
    cmake -S . -B build-windows -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_TOOLCHAIN_FILE=/opt/cross/vcpkg/scripts/buildsystems/vcpkg.cmake \
      -DVCPKG_TARGET_TRIPLET=x64-mingw-dynamic \
      -DVCPKG_CHAINLOAD_TOOLCHAIN_FILE=/src/cmake/toolchains/mingw-w64-x64.cmake \
      -DCMAKE_PREFIX_PATH="$QT_ROOT"
    cmake --build build-windows --parallel

    VERSION=$(sed -n "s/^project(velometrics VERSION \([^)]*\).*/\1/p" CMakeLists.txt)
    DEPLOY_DIR=/artifacts/Velometrics-"$VERSION"-win64
    rm -rf "$DEPLOY_DIR"
    mkdir -p "$DEPLOY_DIR"

    cp build-windows/velometrics.exe "$DEPLOY_DIR/"
    cp resources/velometrics-config.yaml "$DEPLOY_DIR/"
    cp resources/icons/velometrics.ico "$DEPLOY_DIR/" 2>/dev/null || true

    cp "$QT_ROOT/bin/Qt6"*.dll "$DEPLOY_DIR/"
    if [[ -d "$QT_ROOT/plugins" ]]; then
      cp -a "$QT_ROOT/plugins" "$DEPLOY_DIR/"
    fi

    for dll in libgcc_s_seh-1.dll libstdc++-6.dll libwinpthread-1.dll; do
      src_dll=$(find /usr/lib/gcc /usr/x86_64-w64-mingw32/lib -name "$dll" -print -quit 2>/dev/null || true)
      [[ -n "$src_dll" ]] && cp "$src_dll" "$DEPLOY_DIR/"
    done

    find /opt/cross/vcpkg/installed/x64-mingw-dynamic/bin -maxdepth 1 -type f -name "*.dll" | \
      while read -r dll; do
        base=$(basename "$dll")
        if [[ "$base" =~ ^(av(codec|device|filter|format|util)|sw(resample|scale)|yaml-cpp) ]]; then
          cp "$dll" "$DEPLOY_DIR/"
        fi
      done

    cd /artifacts
    zip -r -q "Velometrics-$VERSION-win64.zip" "Velometrics-$VERSION-win64"
'

if [[ "$MODE" == "prepare-image" ]]; then
    buildah commit "$CONTAINER_ID" "$BUILD_IMAGE"
    if [[ -n "$PUSH_IMAGE" ]]; then
        buildah push "$BUILD_IMAGE" "$PUSH_IMAGE"
        printf '\nPushed prepared cross-build image: %s\n' "$PUSH_IMAGE"
    else
        printf '\nPrepared local cross-build image: %s\n' "$BUILD_IMAGE"
    fi
    exit 0
fi

buildah run "$CONTAINER_ID" -- tar -cf - -C /artifacts . | tar -xf - -C "$OUTPUT_DIR"

printf '\nBuilt portable Windows ZIP:\n'
find "$OUTPUT_DIR" -maxdepth 1 -type f -name 'Velometrics-*-win64.zip' -printf '  %p\n'
