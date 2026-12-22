#!/bin/sh
# Validator and import, then every test file, four at a time. Prints failures and one total.
cd "$(dirname "$0")/.." || exit 1
python3 tools/validate_data.py | tail -1
godot --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error" | sort -u
out=$(mktemp -d)
ls tests/test_*.gd | xargs -n1 basename | sed 's/\.gd$//' | xargs -P 4 -I{} sh -c \
	'timeout 1500 godot --headless --path . --fixed-fps 60 --script res://tests/run_all.gd -- {} > '"$out"'/{}.txt 2>&1'
grep -h -E "FAIL|SCRIPT ERROR|Hem:|Clerk:" "$out"/*.txt | sort | uniq -c
late=$(grep -L -E "tests, " "$out"/*.txt)
for f in $late; do echo "DID NOT FINISH $f"; grep -h -m3 -E "signal|crash" "$f"; done
[ -z "$late" ] || { echo "UNFINISHED FILES: not a pass"; exit 1; }
grep -q "^SCRIPT ERROR" "$out"/*.txt && { echo "SCRIPT ERRORS: not a pass"; exit 1; }
grep -h -E "tests, [0-9]+ failures" "$out"/*.txt | awk '{t+=$1; f+=$3} END {print "TOTAL " t " tests, " f " failures"; exit f>0}'
