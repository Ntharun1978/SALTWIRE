#!/bin/sh
# The full check from section 35. Pass words to run only matching test files.
python3 tools/validate_data.py || exit 1
OUT=$(godot --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|^ERROR|Parse Error"); [ -z "$OUT" ] || { echo "$OUT"; exit 1; }
LOG=$(mktemp)
godot --headless --path . --fixed-fps 60 --script res://tests/run_all.gd -- "$@" >"$LOG" 2>&1; CODE=$?
grep -E "^FAIL|^SCRIPT ERROR|^ERROR|Parse Error|GDScript::reload" "$LOG" | sort | uniq -c | head -40
grep -E "tests, [0-9]+ failures" "$LOG" || echo "DID NOT FINISH"; # A script error stops a test half way, so it can never count as a pass.
grep -qE "^SCRIPT ERROR|Parse Error" "$LOG" && { echo "SCRIPT ERRORS: not a pass"; CODE=1; }
rm "$LOG"; exit $CODE
