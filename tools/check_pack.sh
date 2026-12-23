#!/bin/sh
# Exports the data pack and plays it from an empty folder. Finds files the export left out.
set -e
D=$(mktemp -d); HERE=$(pwd)
godot --headless --path . --export-pack "Android Debug" "$D/game.pck" >/dev/null 2>&1
cp tests/pack_smoke.gd "$D/smoke.gd"; cd "$D"
HOME="$D" timeout 200 godot --headless --main-pack game.pck --fixed-fps 60 --script "$D/smoke.gd" > log.txt 2>&1 || true
grep -E "^PACK|ERROR" log.txt; cd "$HERE"
grep -q "PACK done" "$D/log.txt" && ! grep -v "at exit" "$D/log.txt" | grep -q "ERROR" && echo "PACK OK"; R=$?
rm -r "$D"; exit $R
