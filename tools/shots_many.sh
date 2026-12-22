#!/bin/sh
# Usage: tools/shots_many.sh out.txt "view view" "view view" ...   Several runs of tools/shots.sh, one after another.
out=$1; shift
: > "$out"
for b in "$@"; do timeout 170 tools/shots.sh $b 2>&1 | grep -E "^shot|SCRIPT" >> "$out"; done
echo done >> "$out"
