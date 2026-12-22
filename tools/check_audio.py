"""Measures every file made by make_audio.py. It cannot say whether a sound is pleasant, only whether it is sound.

Usage: python3 tools/check_audio.py             table and pass or fail
       python3 tools/check_audio.py --sheet     also draws build/audio/*.png (needs matplotlib)
"""
import pathlib
import sys
import wave

import numpy as np
from scipy import signal

from audio_cues import CUES
from audio_music import BEAT, FLUTE_TUNE, QUAY_TUNE, at
from audio_dsp import SR, hz, loudness, n_of, true_peak
from make_audio import OUT, cue_list

# Loudest 400 ms for one-shots, gated programme loudness for loops (LUFS)
RANGE = {"sfx": (-31, -17), "voice": (-25, -20), "ui": (-35, -31), "ambience": (-31, -27), "music": (-28, -19)}
RISING = {"thread_cast": 1, "tell_knot": 1, "tell_stitch": 1, "tell_ring": 1, "tell_stamp": 1, "tell_wing": -1}
PITCH = {"thread_lock": "A4", "motif_1": "D5", "motif_2": "A4", "motif_3": "E5", "strike_1": "D4", "strike_2": "A4", "strike_3": "E5"}
TUNES = {"quay_loop": QUAY_TUNE, "rainroot_loop": FLUTE_TUNE}
LAYER_GAIN = {"quay_loop": 0.7, "rainroot_loop": 0.7, "travel_layer": 0.5, "danger_layer": 0.8}  # from scripts/world/world.gd


def read(path):
    with wave.open(str(path), "rb") as w:
        assert (w.getsampwidth(), w.getframerate()) == (2, SR), path
        data = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels())
    return data.T / 32767.0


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
    x, heard = np.concatenate([x, x]), 0
    f = np.fft.rfftfreq(1 << 17, 1 / SR)
    for bar, beat, length, name, _ in tune:
        i = n_of(at(bar, beat) + 0.05)
        part = x[i:i + n_of(max(0.28, length * BEAT * 0.8))]
        p = np.abs(np.fft.rfft(part * np.hanning(len(part)), 1 << 17))
        near = np.abs(np.log2(np.maximum(f, 1) / hz(name))) < 0.5 / 12
        heard += p[near].max() > 0.5 * p[(f > 420) & (f < 1050)].max()
    return heard / len(tune)


def check(cue, path):
    x, bad, loop = read(path), [], cue["bus"] in ("music", "ambience")
    if loop:
        if np.abs(x[:, 0] - x[:, -1]).max() > 0: bad.append("no guard sample")
        x = x[:, :-1]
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
        cents = main_pitch(mono, hz(PITCH[name]))
        note = "%s %+.0f cents" % (PITCH[name], cents)
        if abs(cents) > 12: bad.append("out of tune")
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


def check_mix():
    """The loudest thing the game can ask for: calm layer, travel pulse, drums and sea at world.gd's levels."""
    bad = 0
    for calm in ("quay_loop", "rainroot_loop"):
        n = n_of(24)
        mix = sum(LAYER_GAIN[k] * read(OUT / (k + ".wav"))[:, :n] for k in (calm, "travel_layer", "danger_layer"))
        mix = mix + 0.6 * np.take(read(OUT / "sea_loop.wav")[:, :-1], np.arange(n), axis=1, mode="wrap")
        peak, lufs = true_peak(mix), loudness(mix, True)
        print("mix of all layers over %-14s %6.1f LUFS  %6.1f dBTP" % (calm, lufs, peak))
        bad += peak > -1.0
    return bad


def sheet():
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    files = [(c, OUT / (v + ".wav")) for c in cue_list() for v in names(c)]
    groups = {"short": [f for f in files if f[0]["seconds"] < 10], "loops": [f for f in files if f[0]["seconds"] >= 10]}
    out = pathlib.Path("build/audio")
    out.mkdir(parents=True, exist_ok=True)
    (out / ".gdignore").touch()  # keeps Godot from importing the pictures
    for kind, items in groups.items():
        cols = 7 if kind == "short" else 1
        rows = -(-len(items) // cols)
        fig, axes = plt.subplots(rows, cols, figsize=(20, 2.6 * rows) if cols > 1 else (20, 3.4 * rows), constrained_layout=True)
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
    total = sum(check(c, OUT / (v + ".wav")) for c in cue_list() for v in names(c)) + check_mix()
    if "--sheet" in sys.argv:
        sheet()
    print("PASS" if total == 0 else "FAIL: %d problems" % total)
    sys.exit(total > 0)
