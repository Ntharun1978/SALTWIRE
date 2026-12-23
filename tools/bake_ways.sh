#!/bin/sh
# Samples every island and the sea into data/ways_*.res for the route finder. Run it after ground, buildings or gates move.
# Usage: tools/bake_ways.sh [area...]
exec godot --headless --path . --fixed-fps 60 --script res://tools/bake_ways.gd -- "$@"
