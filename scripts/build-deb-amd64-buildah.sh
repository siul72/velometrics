#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUTPUT_DIR=${OUTPUT_DIR:-"$ROOT_DIR/dist"}
BASE_IMAGE=${BASE_IMAGE:-"docker.io/library/ubuntu:24.04"}
CONTAINER_NAME=${CONTAINER_NAME:-"velometrics-deb-build"}

command -v buildah >/dev/null || { echo "buildah is required" >&2; exit 1; }

HOST_ARCH=$(dpkg --print-architecture 2>/dev/null || uname -m)
if [[ "$HOST_ARCH" != "amd64" && "$HOST_ARCH" != "x86_64" ]]; then
    echo "This script must run on an amd64 host (detected: $HOST_ARCH)" >&2
    exit 1
fi

mkdir -p "$OUTPUT_DIR"
buildah rm "$CONTAINER_NAME" >/dev/null 2>&1 || true
CONTAINER_ID=$(buildah from --name "$CONTAINER_NAME" "$BASE_IMAGE")

cleanup() {
    buildah rm "$CONTAINER_NAME" >/dev/null 2>&1 || true
}
trap cleanup EXIT

buildah run "$CONTAINER_ID" -- env DEBIAN_FRONTEND=noninteractive bash -lc '
    apt-get update && apt-get install -y --no-install-recommends \
      build-essential cmake debhelper devscripts dpkg-dev pkg-config \
      qt6-base-dev qt6-tools-dev qt6-svg-dev libyaml-cpp-dev \
      libavcodec-dev libavformat-dev libavutil-dev libswscale-dev
'

SOURCE_TAR=$(mktemp)
(
    cd "$ROOT_DIR"
    tar --exclude=.git --exclude=build --exclude=dist --exclude='*.deb' \
        -cf - .
) > "$SOURCE_TAR"
buildah copy "$CONTAINER_ID" "$SOURCE_TAR" /tmp/velometrics-source.tar
rm -f "$SOURCE_TAR"

buildah run "$CONTAINER_ID" -- bash -lc '
    mkdir -p /src /artifacts
    tar -xf /tmp/velometrics-source.tar -C /src
    cd /src
    dpkg-buildpackage -b -us -uc
    find / -maxdepth 1 -type f \( -name "*.deb" -o -name "*.buildinfo" -o -name "*.changes" \) -exec cp -t /artifacts {} +
'

buildah run "$CONTAINER_ID" -- tar -cf - -C /artifacts . | tar -xf - -C "$OUTPUT_DIR"

printf '\nBuilt amd64 package:\n'
find "$OUTPUT_DIR" -maxdepth 1 -type f -name 'velometrics_*_amd64.deb' -printf '  %p\n'
