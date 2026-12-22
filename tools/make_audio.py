"""Builds every sound in data/audio_r1.json and the extra_cues of every presentation_r*.json into assets/audio.

Usage: python3 tools/make_audio.py [id ...]      needs numpy and scipy, run from the project root
The output is the same on every run. Check it with tools/check_audio.py.
"""
import importlib
import json
import pathlib
import sys
import wave

import numpy as np

import audio_cues
import audio_music
from audio_dsp import SR, master, n_of, rng_for

# Each island may add a module of its own, such as audio_cues_deep.py.
for extra in sorted(pathlib.Path(__file__).parent.glob("audio_cues_*.py")):
    importlib.import_module(extra.stem)

OUT = pathlib.Path("assets/audio")
IMPORT = """[remap]

importer="wav"
type="AudioStreamWAV"

[deps]

source_file="res://assets/audio/{file}"

[params]

force/8_bit=false
force/mono=false
force/max_rate=false
force/max_rate_hz=44100
edit/trim=false
edit/normalize=false
edit/loop_mode=1
edit/loop_begin=0
edit/loop_end=-1
compress/mode={mode}
"""


def cue_list():
    cues = json.loads(pathlib.Path("data/audio_r1.json").read_text(encoding="utf-8"))
    for more in sorted(pathlib.Path("data").glob("presentation_r*.json")):
        cues += json.loads(more.read_text(encoding="utf-8")).get("extra_cues", [])
    return cues


def write(name, x, loop):
    """16-bit WAV. Loops are packed as QOA (about 3.2 bits a sample); short cues stay plain PCM.

    Godot plays the sample at loop_end before it jumps back, so a loop ends with one extra copy of its first
    sample. Without it the engine reads past the data and clicks once per pass. audio.gd sets the loop points.
    """
    if loop:
        x = np.concatenate([x, x[:, :1]], axis=1)
    path = OUT / (name + ".wav")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(x.shape[0])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(np.round(x.T * 32767).astype("<i2").tobytes())
    settings = path.with_name(path.name + ".import")
    if not settings.exists():
        settings.write_text(IMPORT.format(file=path.name, mode=2 if loop else 0))


def build(cue):
    name, n = cue["id"], n_of(cue["seconds"])
    if name in audio_music.LOOPS:
        fn, lufs, stereo = audio_music.LOOPS[name]
        x = fn(n, rng_for(name))
        write(name, master(x if stereo else x.mean(axis=0), lufs, loop=True), True)
        return
    fn, lufs, variants = audio_cues.CUES[name]
    for v in range(1, variants + 1):
        file = name if v == 1 else "%s_%d" % (name, v)
        write(file, master(fn(n, rng_for(file)), lufs), False)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = sys.argv[1:]
    for entry in cue_list():
        if not wanted or entry["id"] in wanted:
            build(entry)
            print(entry["id"], flush=True)
