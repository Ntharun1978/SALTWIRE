# Ledger

Status words: Todo, Doing, Done, Blocked. The commit is the one whose message carries the task ID.

| Task | Build | Done when | Status | Proof | Remaining problem |
| --- | --- | --- | --- | --- | --- |
| T-001 | Project, folders, memory files, pinned versions | The project opens and imports with no errors. The five memory files and the brief copy exist. | Done | `godot --headless --import` gives no errors. Memory files and `docs/BRIEF.md` exist. |  |
| T-002 | Extractor, data files, validator, test runner | The validator passes and the test runner reports at least one passing test. | Done | `ALL CHECKS PASSED`; runner reports passing tests |  |
| T-003 | `Data`, `Events` and `Settings` | A test reads one value from every data file and preferences survive a restart. | Done | test_core: every_data_file_has_a_value, settings_survive_restart |  |
| T-004 | Input actions, touch controls, multi-touch capture | Tests cover a held finger, a drag across Strike, focus loss, mirroring and all five screen sizes. | Done | test_touch: 6 tests, five screen sizes at three button scales | Thumb comfort needs people |
| T-005 | App shell, screens, pause, System Back | Back closes one layer at a time. Losing focus pauses and shows Resume. | Doing | test_shell: back_closes_one_layer_at_a_time | Focus-loss test needs the world |
| T-006 | `SaveStore` with checksum, backups and migration | Tests load the example save, reject a damaged one, restore its backup and migrate a schema 0 file. | Done | test_save: 7 tests |  |
| T-007 | Android debug export | An APK exists with its size and checksum. Installation is proved, or recorded as not run. | Done | Signed APK, target API 36, min 24, 28 MB. Installation **not run**: no Android device or emulator here. | Install on a phone |
| T-008 | Iri’s walk, run, sprint, jump, mantle and swim | Tests confirm speeds within 3%, jump height, late-jump grace and slope limit. | Todo |  |  |
| T-009 | Camera arm, wall handling, lock framing | The camera never passes through a wall on a scripted lap. Lock keeps both figures in view. | Todo |  |  |
| T-010 | Thread bridges with all rules | Tests cover range, target order, cancel, one bridge at a time and an occupied bridge. | Todo |  |  |
| T-011 | Thread signals | A pulse follows its link once. A wrong pair costs nothing. A missed pulse returns. | Todo |  |  |
| T-012 | Quay grey box and layout loader | Every Quay point is placed from data and reachable on foot. | Todo |  |  |
| T-013 | `QuestBook`, `Dialogue`, captions and log | Completing a quest twice grants nothing extra. Skipping a scene still applies its events. | Todo |  |  |
| T-014 | Strike, dodge, lock, heal, hurt and defeat | Tests confirm damage, timing, protection windows and charge recovery. | Todo |  |  |
| T-015 | Shared creature logic and Nipper | The full tell always plays before harm. The creature returns home past its leash. | Todo |  |  |
| T-016 | Q00 from start to finish | An input playthrough completes it. At least three customers cross the bridge behind Iri. | Todo |  |  |
| T-017 | Skiff and the sea between H and A | Board, sail, coast, dock, land on a beach and recall. No route leaves the player stranded. | Todo |  |  |
| T-018 | Rainroot grey box from the dock to the arches | Both paths reach the drum sluice and the name puzzle can be solved. | Todo |  |  |
| T-019 | Shared boss logic with opening limits | Tests confirm damage only while Exposed, the limit, the halfway lock and rank health. | Todo |  |  |
| T-020 | Hem, the sailcloth heron | A scripted perfect fight lasts at least 60 s. Both halves can be won without moving the camera. | Todo |  |  |
| T-021 | Posts, travel, defeat, retry, permanent shortcut | Every row of the travel table in section 08 has a passing test. | Todo |  |  |
| T-022 | M1 exit test and owner check 1 | The route in section 27 runs start to finish from a clean slot and after a relaunch. | Todo |  |  |
| T-023 | Orchard, baskets, rain lift and cistern | Baskets stay saved through a relaunch and a trip home. | Todo |  |  |
| T-024 | Knot and the encounter director | No more than two attackers prepare at once. Nothing appears on screen or near a post. | Todo |  |  |
| T-025 | The Root Clerk | A scripted perfect fight lasts at least 120 s. The moving drain is announced before it changes. | Todo |  |  |
| T-026 | Restored world, Rootline, A3, first radio scene and ending card | Rain falls, signs settle and the ferry arrives. Killing the app after the win loses nothing. | Todo |  |  |
| T-027 | Side stories S-A1 and S-A2 | Each works before or after the guardian and gives one seal once. | Todo |  |  |
| T-028 | Three discoveries, bench and first upgrade | Two seals buy one upgrade. Both of its fittings work and swap for free. | Todo |  |  |
| T-029 | Map, letters, gear, people and the return recap | Every open quest shows its `next_step`. The recap matches the last saved event. | Todo |  |  |
| T-030 | First-pass art for the whole route | Every asset is at stage 1 and within budget. No scenery uses a reserved colour. | Todo |  |  |
| T-031 | Sound, music layers and captions | Every cue in `audio_r1.json` plays. The route can be finished with sound off. | Todo |  |  |
| T-032 | Difficulty, assists and accessibility | Tests cover each difficulty and assist, text size, mirroring and reduced motion. | Todo |  |  |
| T-033 | Performance and recovery | A 30-minute loop is logged. Forced closes during travel, a reward and a boss recover correctly. | Todo |  |  |
| T-034 | Release 1 package, then stop | The package below is complete and the owner has the report. | Todo |  |  |
