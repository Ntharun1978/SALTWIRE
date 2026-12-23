#!/bin/sh
# Twelve moments of one movement in one picture. See tests/strip.gd
# Usage: tools/strip.sh hem "ACT hop" 6 side --next bellram "ACT trot" 3
exec xvfb-run -a -s "-screen 0 960x640x24" godot --path . --resolution 960x640 --rendering-method mobile --audio-driver Dummy --fixed-fps 60 --script res://tests/strip.gd -- "$@"
