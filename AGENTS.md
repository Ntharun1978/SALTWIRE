# Working rules for Saltwire

Read `docs/BRIEF.md` sections 01 and 30–36 once. Then use this file, the ledger and the section a task points to.

**Resume:** open `docs/LEDGER.md`, take the first task that is not Done or Blocked, continue. The owner said on 2026-12-22 not to stop after T-034: go on through M3, M4 and M5, and treat graphics and UI quality as a top priority.

## Pinned versions
Godot `4.8.stable.official.6b1d9928d` · GDScript · Mobile renderer · Jolt · OpenJDK 21 on this machine · target API 36, min API 24.
A fresh cloud machine is prepared with `sh tools/setup_env.sh` (root).

## Commands
```bash
python3 tools/validate_data.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/run_all.gd                      # all tests, faster than real time
godot --headless --path . --fixed-fps 60 --script res://tests/run_all.gd -- test_save         # only files whose name contains a word
tools/shots.sh title settings       # screenshots to build/shots, methods in tests/shot_views.gd
tools/build_apk.sh                  # signed debug APK with checksum
```
Run `tools/check.sh` before every commit. It is the validator, the import and all tests; `tools/check.sh test_save` filters.

## Rules
- One task at a time. Status words: Todo, Doing, Done (with proof), Blocked (with reason). A check that did not run is "not run".
- Never weaken a test to pass it. Explain a wrong test in `docs/DECISIONS.md` first.
- Numbers, quests, dialogue and UI text live in `data/`. No gameplay numbers from the brief in scripts.
- Convert coordinates only through `Geo.to_world` (east, north, up → +X, −Z, +Y).
- Autoload order: Data, Events, Settings, SaveStore, QuestBook, Dialogue, Audio, Travel, App. Use only the ones above.
- `QuestBook.complete()` is the only thing that grants rewards.
- Scripts stay under about 400 lines (a test enforces 420). `snake_case` files, `PascalCase` classes, typed GDScript.
- No plugins, paid assets, network, analytics, adverts, shop. No feature the brief does not ask for.
- Vermilion #E23B24 only on Iri's cape and the RETURNED stamp. Signal yellow #FFD400 only on links, rings and pulses.
- Work on branch `claude/focused-meitner-n6jqor`. Push small commits with the task ID.

## Map of the code
`scripts/core` autoloads and helpers · `scripts/player` Iri, camera, combat, thread tool · `scripts/actors` creatures, bosses, people, Tuck ·
`scripts/world` regions, terrain, posts, skiff, quest directors · `scripts/art` mesh builders and shaders · `scripts/ui` HUD, touch, screens · `tests` one file per area.
Regions are built by script from `data/regions.json`, `layout_r1.json` and `terrain_r1.json`, so there are few `.tscn` files. `docs/ISLAND_GUIDE.md` is the contract for new islands.
