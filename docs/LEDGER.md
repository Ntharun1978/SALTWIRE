# Ledger

Status words: Todo, Doing, Done, Blocked. The commit is the one whose message carries the task ID.

| Task | Build | Done when | Status | Proof | Remaining problem |
| --- | --- | --- | --- | --- | --- |
| T-001 | Project, folders, memory files, pinned versions | The project opens and imports with no errors. The five memory files and the brief copy exist. | Done | `godot --headless --import` gives no errors. Memory files and `docs/BRIEF.md` exist. |  |
| T-002 | Extractor, data files, validator, test runner | The validator passes and the test runner reports at least one passing test. | Done | `ALL CHECKS PASSED`; runner reports passing tests |  |
| T-003 | `Data`, `Events` and `Settings` | A test reads one value from every data file and preferences survive a restart. | Done | test_core: every_data_file_has_a_value, settings_survive_restart |  |
| T-004 | Input actions, touch controls, multi-touch capture | Tests cover a held finger, a drag across Strike, focus loss, mirroring and all five screen sizes. | Done | test_touch: 6 tests, five screen sizes at three button scales | Thumb comfort needs people |
| T-005 | App shell, screens, pause, System Back | Back closes one layer at a time. Losing focus pauses and shows Resume. | Done | test_shell: back_closes_one_layer_at_a_time; test_recovery: focus_loss_pauses_and_clears_input |  |
| T-006 | `SaveStore` with checksum, backups and migration | Tests load the example save, reject a damaged one, restore its backup and migrate a schema 0 file. | Done | test_save: 7 tests |  |
| T-007 | Android debug export | An APK exists with its size and checksum. Installation is proved, or recorded as not run. | Done | Signed APK, target API 36, min 24, 28 MB. Installation **not run**: no Android device or emulator here. | Install on a phone |
| T-008 | Iri’s walk, run, sprint, jump, mantle and swim | Tests confirm speeds within 3%, jump height, late-jump grace and slope limit. | Done | test_move | Feel needs people |
| T-009 | Camera arm, wall handling, lock framing | The camera never passes through a wall on a scripted lap. Lock keeps both figures in view. | Done | test_camera |  |
| T-010 | Thread bridges with all rules | Tests cover range, target order, cancel, one bridge at a time and an occupied bridge. | Done | test_thread |  |
| T-011 | Thread signals | A pulse follows its link once. A wrong pair costs nothing. A missed pulse returns. | Done | test_thread, test_play_quay |  |
| T-012 | Quay grey box and layout loader | Every Quay point is placed from data and reachable on foot. | Done | test_regions: every_layout_point_has_ground; test_play_quay |  |
| T-013 | `QuestBook`, `Dialogue`, captions and log | Completing a quest twice grants nothing extra. Skipping a scene still applies its events. | Done | test_quests, test_shell |  |
| T-014 | Strike, dodge, lock, heal, hurt and defeat | Tests confirm damage, timing, protection windows and charge recovery. | Done | test_weapons, test_fight_hem, test_recovery |  |
| T-015 | Shared creature logic and Nipper | The full tell always plays before harm. The creature returns home past its leash. | Done | test_encounter: full tell before harm, returns home past its leash |  |
| T-016 | Q00 from start to finish | An input playthrough completes it. At least three customers cross the bridge behind Iri. | Done | test_play_quay plays Q00 with real input |  |
| T-017 | Skiff and the sea between H and A | Board, sail, coast, dock, land on a beach and recall. No route leaves the player stranded. | Done | test_route_full sails there; test_travel: boat_is_never_lost |  |
| T-018 | Rainroot grey box from the dock to the arches | Both paths reach the drum sluice and the name puzzle can be solved. | Done | test_play_rainroot: both paths and the name puzzle |  |
| T-019 | Shared boss logic with opening limits | Tests confirm damage only while Exposed, the limit, the halfway lock and rank health. | Done | test_boss |  |
| T-020 | Hem, the sailcloth heron | A scripted perfect fight lasts at least 60 s. Both halves can be won without moving the camera. | Done | test_fight_hem: 68.9 s, 4 openings, no camera input |  |
| T-021 | Posts, travel, defeat, retry, permanent shortcut | Every row of the travel table in section 08 has a passing test. | Done | test_travel: 9 tests; test_play_rainroot shortcut |  |
| T-022 | M1 exit test and owner check 1 | The route in section 27 runs start to finish from a clean slot and after a relaunch. | Done | test_route_full: whole voyage from an empty slot with relaunches | Owner check 1 not held; the owner asked not to wait |
| T-023 | Orchard, baskets, rain lift and cistern | Baskets stay saved through a relaunch and a trip home. | Done | test_route_full relaunches between orchard and cistern |  |
| T-024 | Knot and the encounter director | No more than two attackers prepare at once. Nothing appears on screen or near a post. | Done | test_encounter: two at once, 1.2 s apart, never in view or near a post |  |
| T-025 | The Root Clerk | A scripted perfect fight lasts at least 120 s. The moving drain is announced before it changes. | Done | test_fight_clerk: 121.8 s, 6 openings, no camera input |  |
| T-026 | Restored world, Rootline, A3, first radio scene and ending card | Rain falls, signs settle and the ferry arrives. Killing the app after the win loses nothing. | Done | test_recovery: kill_after_a_win_keeps_every_reward; route plays A3 and RADIO_1; test_play_rainroot: the dock sign changes unseen and settles for good |  |
| T-027 | Side stories S-A1 and S-A2 | Each works before or after the guardian and gives one seal once. | Done | test_side: both stories before and after the guardian, one seal each |  |
| T-028 | Three discoveries, bench and first upgrade | Two seals buy one upgrade. Both of its fittings work and swap for free. | Done | test_side: three discoveries, two seals buy one upgrade, fittings swap for free |  |
| T-029 | Map, letters, gear, people and the return recap | Every open quest shows its `next_step`. The recap matches the last saved event. | Done | test_recovery: every_open_quest_has_a_next_step_and_a_place; test_ui_layout: 17 screens, 5 sizes, 3 text sizes | Chart not yet seen with all six islands |
| T-030 | First-pass art for the whole route | Every asset is at stage 1 and within budget. No scenery uses a reserved colour. | Done | Screenshots in build/shots; test_colours; triangle table in ASSETS.md | Every asset is at stage 1 or 2. Triangles per view are over the 150k target: a known issue that needs a phone to judge |
| T-031 | Sound, music layers and captions | Every cue in `audio_r1.json` plays. The route can be finished with sound off. | Done | test_audio: 9 tests; tools/check_audio.py PASS; test_full_voyage plays the whole game with every volume at 0 | Nobody has listened to it |
| T-032 | Difficulty, assists and accessibility | Tests cover each difficulty and assist, text size, mirroring and reduced motion. | Done | test_recovery: difficulty and assists; test_touch: mirroring, sizes and scales; test_comfort: reduced motion, captions; test_ui_layout: text size | |
| T-033 | Performance and recovery | A 30-minute loop is logged. Forced closes during travel, a reward and a boss recover correctly. | Done | test_recovery: forced closes; loop_30min: 3 runs at 15 times speed and 4 at normal speed, all steady. The last had all six islands loaded and walked, fought and sailed at the Quay and Rainroot: 20 laps, 6,219 nodes, 303 to 306 MB | The engine can crash in its sound mixer, see KNOWN_ISSUES.md. No phone here |
| T-034 | Release 1 package, then stop | The package below is complete and the owner has the report. | Done | Replaced by T-044: the owner asked for all phases without stopping |  |

## After Release 1

| Task | Build | Done when | Status | Proof | Remaining problem |
| --- | --- | --- | --- | --- | --- |
| T-035 | Region table, release data, techniques | Heatstep, Sailskin and Shade have tests, distant islands rest | Done | test_techniques: 4 tests |  |
| T-036 | Kiln Sound | Route with relaunches, two boss pilots, side stories and discoveries pass | Done | Kiln Sound tests: route, stepping stones, side stories; Cinder Twins 73.6 s, Glassmother 129.6 s | Up to 390 draw calls near the twins, see T-043 |
| T-037 | The Fold | Same as T-036 | Done | test_route_fold, test_play_fold, test_fold_side; Bellram 65.7 s, Chorus Ray 145.9 s | Up to 246 draw calls and 281k triangles, see T-043. |
| T-038 | Lantern Deep | Same as T-036 | Done | test_play_deep, test_deep_rules, test_deep_side; Locksmith Eel 76.0 s, Inward Light 142 to 184 s | Up to 307 draw calls, see T-043 |
| T-039 | Order-dependent lines, all 24 island orders | Every order plays its scenes and opens the channel after the fourth slip | Done | test_orders: 24 orders, conditional lines, Quay changes, a dropped island |  |
| T-040 | Bellwake, the repair and the climb | Q40 to Q43 pass with real input | Done | test_play_bellwake, test_bellwake_town, test_bellwake_climb | Up to 230 draw calls with the interface, see T-043 |
| T-041 | The Registrar | Three phases, retry at the phase, 120 s or more, no camera needed | Done | test_fight_registrar, perfect fight 165.6 s and five openings, 0 damage; forced close checks | |
| T-042 | Decision, three endings, credits, free roam | Endings with zero and four volunteers, leaving at the desk and coming back | Done | test_endings, test_play_ending, test_full_voyage: the whole game in one save, first scene to credits, and four island orders (ABCD, DCBA, BDAC, CADB) to the hall door | |
| T-043 | Art, animation and UI pass over the whole game | Every view looked at, budget per view measured | Done | Every island and boss looked at in pictures and in film; tests/view_watch.gd rides through test_full_voyage and fails if scenery hides Iri for over 1 s in a fight. Town 106 draw calls, 279k triangles; kiln yard 246 with the interface | Judged by an automated builder on a software renderer. Needs a person and a phone |
| T-044 | Release candidate package | APK, checksum, asset list, known issues, build steps | Done | APK 0.9.1 (code 10), 48,664,876 bytes, SHA-256 `d59f7db30ba2c5b23751af7ecbdd7c88510237e42fc7e8ddd431bdc2f0799868`, API 36, min 24; check_all 213 tests, 0 failures; check_pack OK; ASSETS.md, KNOWN_ISSUES.md, BUILD.md | Debug-signed and never installed on a phone. A store release needs the owner's key, application id and title |
| T-045 | Realistic movement for Iri and the townspeople | Feet do not slide or snap, joints follow published figures, speeds checked against real ones | Done | test_motion: 6 tests; test_move; every fight and the whole voyage pass at the new pace | Judged from pictures and measurements, not by a player |
| T-046 | Realistic movement for creatures, bosses and Tuck | Springs keep their speed, legs stand in turn | Done | test_creature_motion: 4 tests; perfect fights take 62 to 180 s | |
| T-047 | Story read from end to end | Lines follow on in every island order, objectives stay true | Done | `tools/print_story.py`, validator refuses doubled text keys, test_data, test_quests, test_full_voyage | A human editor has not read it |
| T-048 | Navigation: Where next bar, routes, corner map, trail of light | Every step of every letter leads to a place, and a bot that only follows the way arrives | Done | test_map_ways, test_map_goals, test_map_bar: 25 tests | Q_40 has no place, because it is a radio call. The trail is softer on bright water |
| T-049 | Realistic scenery, light, clouds and fog | Every island looked at before and after; draw calls at most 8 %, triangles at most 12 % over the first release candidate | Done | 32 stops measured: at most +7.0 % calls, +11.2 % triangles; test_air, test_colours, test_comfort | Tree crowns still read as leaf cards up close. Judged on a software renderer |
