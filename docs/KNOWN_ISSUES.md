# Known issues

| Issue | Seen | What is known | Next step |
| --- | --- | --- | --- |
| Engine crash (signal 11) on the audio mixing thread | Three times, with the same trace: once in `tests/loop_30min.gd` at 15 times normal speed and twice in full test runs on a busy machine. Never in three 30-minute loops at normal speed | A fault in Godot 4.8 itself. The mixer copies a sound's bus settings (`audio_server.cpp`, line 231) without protection, and the main thread frees replaced settings about two frames later (lines 1456 to 1468). If the mixer is held up for two frames in the middle of that copy, it reads freed memory. Tests run frames as fast as they can, so two frames pass quickly there. At 60 frames a second the mixer would have to stall for about 17 to 33 ms at exactly that point, so it should be far rarer, but it is **not impossible** | We avoid needless volume writes, and ordinary tests no longer mix sound. Report it to the engine project, take the fix when there is one, and run 30 real minutes on a phone |
| No phone has run the game | Always | Frame rate, heat, memory, touch comfort and installation are unknown | Install the APK on the baseline phone |
| Nobody has listened to the sound | Always | It was measured for loudness, tuning, seams and tempo only | A person listens to every loop and warning |
