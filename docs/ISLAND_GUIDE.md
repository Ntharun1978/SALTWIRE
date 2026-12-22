# How to build an island

Rainroot is the worked example. Copy its shape. Read `docs/BRIEF.md` for your island, `scripts/world/region_rainroot.gd`,
`rainroot_story.gd`, `rainroot_side.gd`, `scripts/actors/boss.gd`, `hem.gd`, `clerk.gd`, `creature.gd`, `nipper.gd`,
`tests/bot.gd`, `tests/route.gd`, `tests/clerk_pilot.gd` and `tests/test_play_rainroot.gd` first.

## Files you own

N is the release of your island: Kiln Sound 2, The Fold 3, Lantern Deep 4, Bellwake 5.

| What | Where |
| --- | --- |
| Points, thread pairs, route | `data/layout_rN.json` with your area name as key, plus `thread_pairs` (a list that is appended). Origins are already in `layout_r1.json` |
| Ground | `data/terrain_rN.json` (`region`, `centre`, `half`, `cell`, `seed`, `base`, `features`, `sites`) |
| Creatures, camps, boss tuning | `data/fights_rN.json` (`scripts`, `camps`, one block per creature and boss) |
| Posts, barks, people | `data/presentation_rN.json` (`posts`, `barks`, `region_fallback`, `people`) |
| Words | `data/strings_rN.json`, scenes in `data/dialogue_rN.json` (`{"scenes": [...]}`) |
| Colours | `data/colours_rN.json` (`{"scenery": {...}}`, new names only) |
| Island | `scripts/world/region_<area>.gd` (class RegionX extends Region) and helper files |
| Story | `scripts/world/<area>_story.gd` (extends Chapter) and `<area>_side.gd` |
| Bosses, creatures | `scripts/actors/*.gd`, their models in `scripts/art/*_model.gd` |
| Checks | `tests/test_play_<area>.gd`, `tests/test_fight_<boss>.gd`, `<boss>_pilot.gd`, `<area>_route.gd`, `shots_<area>.gd` views |

`_rN` files are folded into the `_r1` or plain file with the same stem (lists append, tables merge). `data/regions.json` already
names your scripts, pads and lanes. An island appears as soon as its region script exists. Do not edit shared files unless you
must. If you must, keep the change small and list it in your report.

## Rules that tests and the owner will check

- Coordinates are (east, north, up) relative to the island centre. Only `Geo.to_world`, `pt()`, `enu()`, `on_ground()` convert.
- Every prop and person goes under the region node (`region.add_child`), so it rests with the island. Only bridges, links and
  things that sail go under `world`.
- Numbers live in data. Quests, bosses, enemies and rewards are already in `quests.json`, `bosses.json`, `enemies.json`. Use them unchanged.
- Quest progress goes through `QuestBook.set_puzzle/complete/add_post/add_bridge/add_discovery`. Everything must survive a relaunch at any moment.
- Outer islands open in any order. The player may have none or all of the techniques: Rootline (A), Heatstep (B), Sailskin (C), Shade (D).
  Your main route may only need the base spool. A later technique may open optional things and shortcuts.
- The town of Bellwake chose to disappear. Never hint at that before slip four. Fact tags are in `dialogue.json` and the validator checks them.
- Boss warnings are at least the time in `bosses.json`, carry two visual reads (body plus floor mark) and a sound cue. Damage lands only while Exposed.
  Two complete halves with the strategies in the brief, each boss with its own movement and personality. A perfect mid-boss fight takes 60 to 120 s,
  a perfect guardian 120 to 210 s. Retry restores the state in the brief. Nobody needs the camera to win.
- Give bosses attack variety: the listed attacks in varied order and rhythm, a different second half, feints that are readable, a punishable recovery.
  Add at most two extra attacks per boss, in your fights data, with a warning of at least 1.2 s.
- `Updraft.make("heat" | "wind")`, `ShadeCorridor`, ring kinds "bridge", "signal", "rope", "shade", `PulseSource`, `Interactable`, `Npc`, `Ladder`, `FloorMark` exist. Use them.
- Vermilion #E23B24 is only for Iri's cape and the RETURNED stamp. Signal yellow #FFD400 is only for links, rings and pulses.
- Typed GDScript, tabs, files under 400 lines, no dead code, plain words. All player text in strings or dialogue data.
- Never weaken a test. Pilots and route bots use real inputs only, never teleport on the main route.

## Look

An island more than 560 m away rests: everything under the region node is hidden. Hand the landmark that must be seen across the sea to
`region.keep_far(node)` instead of `add_child`. `Dressing.forest` already does this.

The owner wants the level of a professional 2026 game. Work from big shapes to small: one landmark readable from 800 m, a strong ground
silhouette with height differences, a clear path framed by props, then clusters of detail, then motion (cloth, water, steam, birds, light).
Budget per typical view: 150 draw calls and 150,000 triangles on a phone. MultiMesh for anything repeated, shared materials, vertex colours.
Colours, ground and shared shaders are being repainted by the art pass, so keep dressing in its own file and gameplay collision in another.

## Loop

`godot --headless --path . --import` once. `tools/check.sh <test name>` runs matching tests, `tools/check_all.sh` runs everything.
`tools/shots.sh <view>` renders views to `build/shots/*.png`. Look at them with the Read tool and improve what looks weak.
Keep single commands to about a minute, run independent ones side by side. The machine has four cores and others are working on it.
Commit in your own worktree in small steps. Do not push.

## Scene lines that depend on earlier choices

A dialogue line may carry a third entry, a quest id that must be done, or `!Q_D3` for one that must not be done yet:
`["Sela", "So you saw the copies.", "Q_B3"]`.
