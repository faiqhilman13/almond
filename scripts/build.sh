#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build"
APP_DIR="$BUILD_DIR/AlmondClone.app"
MACOS_DIR="$APP_DIR/Contents/MacOS"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"
cp "$ROOT/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"

swiftc \
  -swift-version 5 \
  -O \
  -framework AppKit \
  -framework ApplicationServices \
  -framework AVFoundation \
  -framework Carbon \
  -framework Speech \
  "$ROOT"/Sources/AlmondClone/*.swift \
  -o "$MACOS_DIR/AlmondClone"

codesign --force --deep --sign - "$APP_DIR" >/dev/null

echo "$APP_DIR"
