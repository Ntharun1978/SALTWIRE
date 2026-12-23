#!/bin/sh
# Photographs places as a player sees them, as build/shots/spot1.png and so on.
# Usage: tools/spots.sh "iri_e,iri_n,iri_up,eye_e,eye_n,eye_up" ...     The numbers come from a VIEW line of tests/view_watch.gd
SPOTS=$(printf '%s;' "$@"); export SPOTS
n=0; names=""
for _ in "$@"; do n=$((n + 1)); names="$names spot$n"; done
# shellcheck disable=SC2086
exec "$(dirname "$0")/shots.sh" $names
