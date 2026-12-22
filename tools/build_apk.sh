#!/bin/sh
# Builds the signed debug APK and prints its size and checksum.
set -e
mkdir -p build
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . --export-debug "Android Debug" build/game-debug.apk
apksigner verify --print-certs build/game-debug.apk | head -1
aapt dump badging build/game-debug.apk | grep -E "^package|sdkVersion|targetSdk|native-code|uses-permission"
cd build && sha256sum game-debug.apk | tee game-debug.apk.sha256 && ls -l game-debug.apk
