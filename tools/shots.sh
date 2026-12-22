#!/bin/sh
# Usage: tools/shots.sh view [view...]   Writes build/shots/<view>.png through a virtual display.
exec xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile --audio-driver Dummy --script res://tests/shots.gd -- "$@"
