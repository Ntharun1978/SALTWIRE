#!/usr/bin/env python3
"""Sculpts every piece of Iri and the townspeople and paints the textures they share.

python3 tools/make_people.py            everything, about ten minutes
python3 tools/make_people.py head hair  only the pieces from these groups, for trying things out
Then run: godot --headless --path . --script res://tools/pack_people.gd
Writes build/people (pieces), assets/people/atlas.png and grain.png. Needs numpy, scipy and Pillow. Nothing is downloaded."""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / 'people'))
import build_all

build_all.main(sys.argv[1:])
