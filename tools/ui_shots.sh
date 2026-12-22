#!/bin/sh
# Usage: tools/ui_shots.sh size [text=1.5] [contrast] [left] [keys] view...   Interface views, see tests/ui_shots.gd.
exec xvfb-run -a -s "-screen 0 1280x960x24" godot --path . --rendering-method mobile --audio-driver Dummy --fixed-fps 30 --script res://tests/ui_shots.gd -- "$@"
