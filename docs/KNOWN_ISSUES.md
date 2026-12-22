# Known issues

| Issue | Seen | What is known | Next step |
| --- | --- | --- | --- |
| Engine crash (signal 11) on the audio mixing thread | Once, about 18 game minutes into `tests/loop_30min.gd` at 15 times normal speed on a busy machine | The trace ends in `AudioServer` mixing, copying a name that was already freed. Three later 30-minute loops finished, and 13 minutes of hammering every audio call did not bring it back. Needless volume writes every frame were removed on 2026-12-22. That lowers the exposure. It is **not proven** to be the cause | Run the loop again on every release build, and for 30 real minutes on a phone |
| No phone has run the game | Always | Frame rate, heat, memory, touch comfort and installation are unknown | Install the APK on the baseline phone |
| Nobody has listened to the sound | Always | It was measured for loudness, tuning, seams and tempo only | A person listens to every loop and warning |
