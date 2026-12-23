# Build and test

On a fresh Ubuntu machine, as root:

    tools/setup_env.sh        # Godot 4.8, export templates, signing tools

Then, from the repository root:

    tools/check_all.sh        # data validator, import and every test
    tools/check_pack.sh       # exports the data pack and plays it from an empty folder
    tools/build_apk.sh        # build/game-debug.apk with its SHA-256
    tools/shots.sh town arena # pictures in build/shots
    tools/ui_shots.sh 16x9 title chart gear

    tools/make_film.sh        # build/film.mp4, scenes of real play. Slow without a graphics card

One bot plays the whole game in one save, islands in any order: `VOYAGE=DCBA tools/check.sh test_full_voyage`

The endurance run takes thirty minutes. Add `--fixed-fps 60` to run it faster than real time:

    godot --headless --path . --script res://tests/loop_30min.gd -- 30

Sound and textures are in the repository. To make them again: `python3 tools/make_audio.py`, `python3 tools/check_audio.py`,
`python3 tools/make_textures.py`.

People are sculpted by a script as well. `python3 tools/make_people.py` makes every part, or name groups to make only those
(`head headmap hands iri folk hair grain`). It needs numpy, scipy and Pillow. Then pack and import:
`godot --headless --path . --script res://tools/pack_people.gd` and `godot --headless --path . --import`.

The APK is signed with a local debug key, which stays outside the repository. A store release needs the owner's own key and
an application id in place of `com.example.saltwire`.
