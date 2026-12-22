"""Builds every sound in data/audio_r*.json and presentation_r1.json extra_cues into assets/audio.

Usage: python3 tools/make_audio.py [id ...]      needs numpy and scipy, run from the project root
The output is the same on every run. Check it with tools/check_audio.py.
"""
import json
import pathlib
import sys
import wave

import numpy as np
from scipy import signal

import audio_bosses  # noqa: F401  these modules add their sounds to CUES and LOOPS
import audio_cues
import audio_cues_home  # noqa: F401
import audio_cues_isles  # noqa: F401
import audio_islands  # noqa: F401
import audio_music
from audio_dsp import SR, k_weight, master, n_of, rng_for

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


def late_cues():
    """Everything after Release 1. These files may use a lower sample rate."""
    return [c for f in sorted(pathlib.Path("data").glob("audio_r[2-9].json")) for c in json.loads(f.read_text(encoding="utf-8"))]


def cue_list():
    cues = json.loads(pathlib.Path("data/audio_r1.json").read_text(encoding="utf-8"))
    return cues + late_cues() + json.loads(pathlib.Path("data/presentation_r1.json").read_text(encoding="utf-8"))["extra_cues"]


def fit_rate(x, loop):
    """The lowest sample rate that loses nothing a listener could miss, and x at that rate.

    What 32 kHz throws away, above 14.7 kHz, must be 37 dB under the sound, ear-weighted (45 in music). 22 kHz has to
    lose less than -45, and as Godot's interpolation blurs the top third of the band, less than -30 may lie there.
    """
    e = np.abs(np.fft.rfft(k_weight(x), axis=1)) ** 2
    f = np.fft.rfftfreq(x.shape[1], 1 / SR)
    over = lambda hz: 10 * np.log10(max(e[:, f > hz].sum() / e.sum(), 1e-12))
    for rate in (32000,) if loop else (22050, 32000):  # QOA adds noise, and 32 kHz keeps it thin
        if over(0.46 * rate) < (-37 if rate == 32000 and not loop else -45) and (rate == 32000 or over(0.33 * rate) < -30):
            m = round(x.shape[1] * rate / SR)
            if loop:
                return signal.resample(x, m, axis=1), rate
            return signal.resample_poly(x, rate // 50, SR // 50, axis=1)[:, :m], rate
    return x, SR


def write(name, x, loop, rate=SR):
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
        w.setframerate(rate)
        w.writeframes(np.round(x.T * 32767).astype("<i2").tobytes())
    settings = path.with_name(path.name + ".import")
    if not settings.exists():
        settings.write_text(IMPORT.format(file=path.name, mode=2 if loop else 0))


def build(cue, late):
    name, n = cue["id"], n_of(cue["seconds"])
    if name in audio_music.LOOPS:
        fn, lufs, stereo = audio_music.LOOPS[name]
        x = fn(n, rng_for(name))
        takes = [(name, master(x if stereo else x.mean(axis=0), lufs, loop=True), True)]
    else:
        fn, lufs, variants = audio_cues.CUES[name]
        files = [name if v == 1 else "%s_%d" % (name, v) for v in range(1, variants + 1)]
        takes = [(file, master(fn(n, rng_for(file)), lufs), False) for file in files]
    for file, x, loop in takes:
        x, rate = fit_rate(x, loop) if late else (x, SR)
        write(file, x, loop, rate)
        print("%-20s %5d Hz %s" % (file, rate, "loop" if loop else ""), flush=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    wanted, late_ids = sys.argv[1:], {c["id"] for c in late_cues()}
    for entry in cue_list():
        if not wanted or entry["id"] in wanted:
            build(entry, entry["id"] in late_ids)
