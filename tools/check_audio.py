"""Measures every file made by make_audio.py. It cannot say whether a sound is pleasant, only whether it is sound.

Usage: python3 tools/check_audio.py             table and pass or fail
       python3 tools/check_audio.py id ...      only these cues
       python3 tools/check_audio.py --sheet     also draws build/audio/*.png (needs matplotlib)
"""
import json
import pathlib
import sys
import wave

import numpy as np
from scipy import signal

from audio_cues import CUES
from audio_music import BEAT, FLUTE_TUNE, LOOPS, QUAY_TUNE, at
from audio_dsp import SR, hz, loudness, n_of, true_peak
from audio_islands import BELLWAKE_TUNE, DEEP_TUNE, FOLD_TUNE, KILN_TUNE, TITLE_TUNE
from audio_bosses import REGISTRAR_TUNE
from make_audio import OUT, cue_list

# Loudest 400 ms for one-shots, gated programme loudness for loops (LUFS)
RANGE = {"sfx": (-31, -17), "voice": (-25, -20), "ui": (-35, -31), "ambience": (-31, -27), "music": (-28, -19)}
RISING = {"thread_cast": 1, "tell_knot": 1, "tell_stitch": 1, "tell_ring": 1, "tell_stamp": 1, "tell_wing": -1,
          "hot_glass": 1, "bellows_in": 1, "wind_gust": 1, "light_sweep": 1, "eel_ripple": 1, "tide_rise": 1, "ray_dive": -1, "heat_lift": 1}
# notes a cue must hold: (from, to in seconds, note)
PITCH = {"thread_lock": [(0, 0.2, "A4")], "motif_1": [(0, 0.35, "D5")], "motif_2": [(0, 0.35, "A4")], "motif_3": [(0, 0.9, "E5")],
         "strike_1": [(0, 0.2, "D4")], "strike_2": [(0, 0.2, "A4")], "strike_3": [(0, 0.3, "E5")],
         "reed_1": [(0.05, 0.5, "D5")], "reed_2": [(0.05, 0.5, "A4")], "glass_hum": [(0.2, 1.6, "A4")], "mirror_ring": [(0.05, 1.1, "E5")],
         "boat_whistle": [(0.06, 0.32, "D5"), (0.41, 0.67, "A4"), (0.80, 1.55, "E5")], "knock": [(0, 0.3, "D4"), (0.33, 0.63, "A3"), (0.67, 1.1, "E4")],
         "palm_lamp": [(0.25, 0.9, "D5"), (0.25, 0.9, "A5")], "horn_blast": [(0.2, 0.7, "A4")],
         "quest_done": [(0.02, 0.32, "D5"), (0.35, 0.65, "A4"), (0.68, 1.3, "E5"), (1.36, 2.1, "D5")]}
TUNES = {"quay_loop": QUAY_TUNE, "rainroot_loop": FLUTE_TUNE, "kiln_loop": KILN_TUNE, "fold_loop": FOLD_TUNE, "deep_loop": DEEP_TUNE,
         "bellwake_loop": BELLWAKE_TUNE, "title_loop": TITLE_TUNE, "registrar_loop": REGISTRAR_TUNE,
         "ending_loop": [q for q in QUAY_TUNE if q[0] < 9] + [q for q in BELLWAKE_TUNE if q[0] > 8] + [(q[0] + 12, *q[1:]) for q in BELLWAKE_TUNE]}
BEDS = [r["music"] for r in json.loads(pathlib.Path("data/regions.json").read_text(encoding="utf-8"))["regions"].values()]
FIGHTS = json.loads(pathlib.Path("data/regions.json").read_text(encoding="utf-8"))["fight_music"]


def read(path):
    """Samples at 44.1 kHz whatever the file uses. Loops are resampled on a circle, without their spare sample."""
    with wave.open(str(path), "rb") as w:
        rate = w.getframerate()
        assert w.getsampwidth() == 2 and rate in (22050, 32000, SR), path
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()).T / 32767.0
    if path.stem in LOOPS:
        assert np.abs(x[:, 0] - x[:, -1]).max() == 0, "%s has no guard sample" % path
        x = x[:, :-1]
        return x if rate == SR else signal.resample(x, round(x.shape[1] * SR / rate), axis=1)
    return x if rate == SR else signal.resample_poly(x, SR // 50, rate // 50, axis=1)


def centroid(x):
    f, p = signal.welch(x, SR, nperseg=min(2048, len(x)))
    keep = f > 100
    return float(np.exp((np.log(f[keep]) * p[keep]).sum() / p[keep].sum()))


def main_pitch(x, near):
    """Strongest partial within a semitone and a half of the wanted note, in cents from it."""
    n = SR * 4
    p = np.abs(np.fft.rfft(x * np.hanning(2 * len(x))[len(x):], n))
    f = np.fft.rfftfreq(n, 1 / SR)
    m = (f > near * 0.92) & (f < near * 1.09)
    return 1200 * np.log2(f[m][p[m].argmax()] / near)


def onset_curve(x):
    _, _, s = signal.stft(x, SR, nperseg=1024, noverlap=1024 - 441, boundary=None)
    return np.maximum(np.diff(np.log1p(200 * np.abs(s)), axis=1), 0).sum(axis=0)  # 100 frames a second


def tempo(x):
    """Quaver rate from the onset curve, on a circle because the file loops."""
    o = onset_curve(np.concatenate([x, x[:2048]]))
    o = o - o.mean()
    n = 1 << 18
    p = np.abs(np.fft.rfft(o, n))
    f = np.fft.rfftfreq(n, 0.01)
    m = (f > 2.7) & (f < 3.4)
    return 30 * f[m][p[m].argmax()]


def tune_heard(x, tune):
    """Share of written notes whose own partial is within 6 dB of the strongest one in the tune's octaves."""
    low, high = min(hz(q[3]) for q in tune) * 0.955, max(hz(q[3]) for q in tune) * 1.063
    x, heard = np.concatenate([x, x]), 0
    f = np.fft.rfftfreq(1 << 17, 1 / SR)
    for bar, beat, length, name, _ in tune:
        i = n_of(at(bar, beat) + 0.05)
        part = x[i:i + n_of(max(0.28, length * BEAT * 0.8))]
        p = np.abs(np.fft.rfft(part * np.hanning(len(part)), 1 << 17))
        near = np.abs(np.log2(np.maximum(f, 1) / hz(name))) < 0.5 / 12
        heard += p[near].max() > 0.5 * p[(f > low) & (f < high)].max()
    return heard / len(tune)


def check(cue, path):
    x, bad, loop = read(path), [], cue["bus"] in ("music", "ambience")
    mono = x.mean(axis=0)
    lufs, peak, lo_hi = loudness(x, loop), true_peak(x), RANGE[cue["bus"]]
    phone = loudness(signal.sosfilt(signal.butter(4, 400, "high", fs=SR, output="sos"), x), loop) - lufs
    dc = float(np.abs(x.mean(axis=1)).max())
    if abs(x.shape[1] / SR - cue["seconds"]) > 0.0005: bad.append("length")
    if peak > -1.0: bad.append("peak")
    if not lo_hi[0] <= lufs <= lo_hi[1]: bad.append("loudness")
    if dc > 0.002: bad.append("dc")
    if phone < -9: bad.append("inaudible on a phone speaker")
    seam = 0.0
    if loop:
        d = np.abs(np.diff(x, axis=1))
        seam = float((np.abs(x[:, 0] - x[:, -1]) / np.percentile(d, 99, axis=1)).max())
        if seam > 1.0: bad.append("seam step")
        rolled = np.roll(mono, SR)  # the seam now sits at 1 s: is there a burst of treble a normal second lacks?
        hp = signal.sosfilt(signal.butter(4, 9000, "high", fs=SR, output="sos"), rolled) ** 2
        w = n_of(0.004)
        e = np.convolve(hp, np.ones(w) / w, "same")
        if e[SR - w:SR + w].max() > np.percentile(e, 99.9) * 1.5: bad.append("seam click")
    elif np.abs(x[:, [0, -1]]).max() > 0.002:
        bad.append("end not silent")
    f, p = signal.welch(mono, SR, nperseg=min(2048, len(mono)))
    if p[f > 17000].sum() > 0.02 * p.sum(): bad.append("too much air")
    name, note = path.stem, ""
    if name in RISING:
        third = len(mono) // 3
        a, b = centroid(mono[:third]), centroid(mono[int(1.8 * third):int(2.7 * third)])
        note = "centre %d to %d Hz" % (a, b)
        if (b / a - 1) * RISING[name] < 0.05: bad.append("does not rise or fall")
    if name in PITCH:
        found = [(want, main_pitch(mono[n_of(a):n_of(b)], hz(want))) for a, b, want in PITCH[name]]
        note = ", ".join("%s %+.0f cents" % q for q in found)
        if max(abs(cents) for _, cents in found) > 12: bad.append("out of tune")
    if cue["bus"] == "music":
        note = "%.2f bpm" % tempo(mono)
        if abs(tempo(mono) - 90) > 0.3: bad.append("tempo")
        if name in TUNES:
            share = tune_heard(mono, TUNES[name])
            note += ", %d%% of tune heard" % round(100 * share)
            if share < 0.95: bad.append("tune is buried")
    print("%-15s %-8s %6.2f s %d ch  %6.1f LUFS  %6.1f dBTP  rms %6.1f  dc %.5f  phone %5.1f  seam %.2f  %s%s" % (
        name, cue["bus"], x.shape[1] / SR, x.shape[0], lufs, peak, 20 * np.log10(np.sqrt((x ** 2).mean())), dc, phone, seam, note,
        "  FAIL " + ", ".join(bad) if bad else ""))
    return len(bad)


def whole(name, seconds=24):
    """A loop as stereo, cut or repeated to the wanted length."""
    x = read(OUT / (name + ".wav"))
    return np.take(x, np.arange(n_of(seconds)), axis=1, mode="wrap") * np.ones((2, 1))


def check_mix():
    """The loudest thing the game can ask for, at the levels in data/regions.json: bed, travel pulse, fight layer and sea."""
    bad, sea, travel = 0, 0.6 * whole("sea_loop"), 0.5 * whole("travel_layer")
    for bed in BEDS:
        for kind, spec in FIGHTS.items():
            mix = spec["bed"] * whole(bed) + spec["level"] * whole(spec["layer"]) + travel + sea
            peak, lufs = true_peak(mix), loudness(mix, True)
            print("mix %-14s + %-19s %6.1f LUFS  %6.1f dBTP%s" % (bed, spec["layer"], lufs, peak, "  FAIL" if peak > -1 else ""))
            bad += peak > -1.0
    return bad


def check_fades():
    """Two calm loops half way through a cross-fade, at equal power. The level must not sag or jump."""
    bad = 0
    for i, a in enumerate(BEDS):
        for b in BEDS[i + 1:]:
            x, y = whole(a), whole(b)
            step = loudness((x + y) * np.sqrt(0.5), True) - max(loudness(x, True), loudness(y, True))
            print("fade %-14s to %-14s %+.1f LU half way" % (a, b, step))
            bad += abs(step) > 1.5
    return bad


def sheet(wanted):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    files = [(c, OUT / (v + ".wav")) for c in cue_list() for v in names(c) if not wanted or c["id"] in wanted]
    groups = {"short": [f for f in files if f[0]["seconds"] < 10], "loops": [f for f in files if f[0]["seconds"] >= 10]}
    out = pathlib.Path("build/audio")
    out.mkdir(parents=True, exist_ok=True)
    (out / ".gdignore").touch()  # keeps Godot from importing the pictures
    for kind, items in groups.items():
        if not items:
            continue
        cols = 7 if kind == "short" else 1
        rows = -(-len(items) // cols)
        fig, axes = plt.subplots(rows, cols, figsize=(20, 2.6 * rows) if cols > 1 else (20, 3.4 * rows), constrained_layout=True, squeeze=False)
        for ax in axes.flat[len(items):]:
            ax.axis("off")
        for ax, (cue, path) in zip(axes.flat, items):
            x = read(path).mean(axis=0)
            win = 512 if cue["seconds"] < 0.5 else 1024 if cue["seconds"] < 10 else 4096
            f, t, s = signal.stft(x, SR, nperseg=win, noverlap=win * 7 // 8 if win < 4096 else win // 2, nfft=max(win, 2048))
            d = 20 * np.log10(np.abs(s) + 1e-7)
            ax.pcolormesh(t, f[1:], d[1:], vmin=d.max() - 75, vmax=d.max(), cmap="magma", shading="auto", rasterized=True)
            ax.set_yscale("log")
            ax.set_ylim(50, 18000)
            ax.set_title(path.stem, fontsize=9)
            ax.tick_params(labelsize=7)
            wave_ax = ax.twinx()
            wave_ax.plot(np.arange(len(x)) / SR, x, color="white", lw=0.3, alpha=0.55)
            wave_ax.set_ylim(-1, 5)
            wave_ax.axis("off")
        fig.savefig(out / (kind + ".png"), dpi=75)


def names(cue):
    count = CUES[cue["id"]][2] if cue["id"] in CUES else 1
    return [cue["id"]] + ["%s_%d" % (cue["id"], v) for v in range(2, count + 1)]


if __name__ == "__main__":
    wanted = [a for a in sys.argv[1:] if not a.startswith("--")]
    total = sum(check(c, OUT / (v + ".wav")) for c in cue_list() for v in names(c) if not wanted or c["id"] in wanted)
    total += 0 if wanted else check_mix() + check_fades()
    if "--sheet" in sys.argv:
        sheet(wanted)
    print("PASS" if total == 0 else "FAIL: %d problems" % total)
    sys.exit(total > 0)
