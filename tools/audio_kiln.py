"""Sounds of Kiln Sound: steam, hot glass, the hares, the furnace and the two creatures.

Usage: python3 tools/audio_kiln.py [id ...]      run from the project root, like make_audio.py
The list with lengths is extra_cues in data/presentation_r2.json.
"""
import json
import pathlib
import sys

import numpy as np

from audio_cues import CUES, brass, click, cue, drop, wood
from audio_dsp import (SR, add, band, filt, grains, hz, lerp_exp, master, modal, n_of, ramp, rng_for, room, stick_slip, tf_noise,
                       times, tone)
from make_audio import fit_rate, write


def glass(f, n, ring=1.4, bright=1.0):
    """Struck drinking glass: bright, uneven partials and a short clean front."""
    return modal(n, [(f, 1, ring), (f * 2.32, 0.55 * bright, ring * 0.6), (f * 4.25, 0.4 * bright, ring * 0.35), (f * 6.63, 0.25 * bright, ring * 0.18), (f * 9.38, 0.14 * bright, ring * 0.1)], 0.15)


def hiss(n, rng, rise, centre=(2600, 6200), out=0.96):
    end = n / SR
    return tf_noise(n, lambda t, f: band(f, lerp_exp(centre[0], centre[1], t / end), 0.75) * rise(np.clip(t / end, 0, 1)) * ramp(t, 0, 0.05) * (1 - ramp(t, end * out, end)), rng, 512)


def boom(n, f, t60=0.6, bend=0.5):
    t = times(n)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + bend * np.exp(-t / 0.04))) / SR) * np.exp(-6.908 * t / t60) * ramp(t, 0, 0.002)


@cue("kiln_gate", -21)
def kiln_gate(n, rng):
    x = stick_slip(n, lambda u: 16 + 26 * np.sin(np.pi * u), lambda u: 0.5 + 0.5 * np.sin(np.pi * u), [(410, 1, 0.05), (930, 0.7, 0.04), (1710, 0.5, 0.025), (2900, 0.3, 0.012)], rng, 0.12)
    add(x, brass(n, 210, 1.4, 0.3) + 0.8 * wood(n, 130, rng, 0.2), 1.32)
    return room(x, 0.25, rng, 0.5)


@cue("bowl_break", -19)
def bowl_break(n, rng):
    x = glass(1240, n, 0.18) + 0.8 * click(n, rng, 3800, 3)
    ev = [(0.02 + rng.exponential(0.11), rng.uniform(0.15, 0.8), [(rng.uniform(1500, 6200), 1, rng.uniform(0.02, 0.14)), (rng.uniform(4000, 9000), 0.5, 0.03)]) for _ in range(46)]
    x += 0.7 * grains(n, [e for e in ev if e[0] < 0.95], rng)
    # Then somebody laughs, twice, and does not mind at all.
    for i, (start, f) in enumerate([(1.0, 330), (1.16, 372), (1.31, 340), (1.45, 300), (1.68, 352), (1.82, 318)]):
        m = n_of(0.12)
        t = times(m)
        voice = tone(f * (1.12 - 1.4 * t), m, [1, 0.7, 0.42, 0.5, 0.2, 0.1]) * np.sin(np.pi * t / 0.12) ** 1.4
        breath = tf_noise(m, lambda t, fr: band(fr, 1500, 0.8), rng, 256) * np.sin(np.pi * t / 0.12)
        add(x, filt(voice, "low", 1900) * 0.42 + 0.12 * breath, start, 0.9 - 0.06 * i)
    return room(x, 0.25, rng, 0.5)


@cue("bowl_tap", -22)
def bowl_tap(n, rng):
    return room(glass(hz("A5"), n, 0.7, 0.6) + 0.5 * glass(hz("A5") * 1.012, n, 0.5, 0.4), 0.2, rng)


@cue("cart_roll", -24)
def cart_roll(n, rng):
    env = lambda u: np.sin(np.pi * np.clip(u, 0, 1)) ** 0.5
    x = 0.8 * tf_noise(n, lambda t, f: band(f, 230, 0.7) * env(t / (n / SR)), rng, 1024)
    for k in range(int(n / SR / 0.36)):
        start = k * 0.36
        for d in (0.0, 0.09):
            add(x, 0.9 * brass(n_of(0.3), 480, 0.7, 0.06) + 0.7 * wood(n_of(0.3), 170, rng, 0.07), start + d, float(env((start + d) / (n / SR))))
    return x


@cue("sand_song", -21)
def sand_song(n, rng):
    """A dune that hums: one low note rubbed out of thousands of grains."""
    t = times(n)
    env = ramp(t, 0, 0.8) * (1 - ramp(t, n / SR - 1.2, n / SR))
    f = 110 * (1 + 0.012 * np.sin(2 * np.pi * 0.7 * t))
    x = tone(f, n, [0.7, 1, 0.8, 0.5, 0.3, 0.2, 0.1]) * (1 + 0.35 * np.sin(2 * np.pi * 5.5 * t))
    x += 0.5 * tone(hz("A3") * 1.004, n, [1, 0.4, 0.2]) + 0.35 * tone(hz("E4"), n, [1, 0.2])
    return 0.4 * x * env + 0.5 * tf_noise(n, lambda t, fr: band(fr, 1700, 0.8) * ramp(t, 0, 0.9) * (1 - ramp(t, n / SR - 1.1, n / SR)), rng, 1024)


# --- The Cinder Twins ----------------------------------------------------------------------

@cue("tell_hare", -19)
def tell_hare(n, rng):
    """Two bellows fill, a little out of step, and ceramic tightens."""
    x = np.zeros(n)
    for start, c in ((0.0, 900), (0.09, 1250)):
        m = n - n_of(start)
        add(x, tf_noise(m, lambda t, f: band(f, lerp_exp(c * 0.5, c * 2.1, t / 1.0), 0.45) * ramp(t, 0, 0.95) ** 1.4 * (1 - ramp(t, 0.96, 1.0)), rng, 512), start)
    t = times(n)
    x += 0.2 * tone(lerp_exp(300, 760, (t / t[-1]) ** 1.5), n, [1, 0.3, 0.35, 0.1]) * ramp(t, 0.2, 1.0) * (1 - ramp(t, 1.05, 1.1))
    ev = [(0.15 + 0.13 * i, 0.4 + 0.08 * i, [(2100 + 190 * i, 1, 0.05), (4900 + 160 * i, 0.5, 0.03)]) for i in range(7)]
    return room(x + 0.5 * grains(n, ev, rng), 0.12, rng, 0.3)


@cue("hare_puff", -24)
def hare_puff(n, rng):
    x = drop(n, 900, 1900, 0.05, 0.25) * 0.4
    return x + hiss(n, rng, lambda u: np.exp(-6 * u), (1400, 3400))


@cue("tell_paper", -20)
def tell_paper(n, rng):
    """A wet sheet peels off stone, faster and faster."""
    ev, t = [], 0.02
    while t < 0.95:
        ev.append((t, rng.uniform(0.3, 0.9) * (0.4 + 0.6 * t), [(lerp_exp(600, 2600, t) * rng.uniform(0.8, 1.3), 1, 0.012), (4200 * rng.uniform(0.8, 1.2), 0.4, 0.006)]))
        t += (0.05 - 0.036 * t) * rng.uniform(0.6, 1.4)
    peel = tf_noise(n, lambda t, f: band(f, lerp_exp(500, 3000, t), 0.6) * (0.2 + 0.8 * ramp(t, 0, 0.95)) * (1 - ramp(t, 0.95, 1.0)), rng, 512)
    return room(0.8 * grains(n, ev, rng) + 0.7 * peel, 0.1, rng, 0.2)


@cue("paper_pounce", -20)
def paper_pounce(n, rng):
    x = hiss(n, rng, lambda u: np.sin(np.pi * u ** 0.6) ** 2, (900, 3200))
    add(x, tf_noise(n, lambda t, f: band(f, 1100, 0.9) * np.exp(-np.maximum(t, 0) / 0.05) * (t > -0.003), rng, 256) + 0.7 * boom(n, 130, 0.15), 0.3, 1.2)
    return x


# --- Glassmother -----------------------------------------------------------------------------

@cue("tell_finger", -19)
def tell_finger(n, rng):
    x = stick_slip(n, lambda u: 12 + 40 * u, lambda u: 0.4 + 0.6 * u, [(520, 1, 0.08), (1190, 0.8, 0.06), (2260, 0.6, 0.04), (3900, 0.3, 0.02)], rng, 0.1, lambda u: 0.7 + 0.6 * u)
    t = times(n)
    return room(x + 0.22 * tone(lerp_exp(150, 330, t / t[-1]), n, [0.4, 1, 0.5, 0.5, 0.2]) * ramp(t, 0.1, 1.1) * (1 - ramp(t, 1.24, 1.3)), 0.2, rng, 0.4)


@cue("glass_slam", -17.5)
def glass_slam(n, rng):
    x = 1.3 * boom(n, 66, 0.7) + 0.7 * glass(420, n, 0.5) + 0.5 * glass(633, n, 0.35)
    x += 0.8 * tf_noise(n, lambda t, f: band(f, 900, 1.1) * np.exp(-np.maximum(t, 0) / 0.09) * (t > -0.003), rng, 256)
    return room(x, 0.3, rng, 0.6)


@cue("gob_drop", -20)
def gob_drop(n, rng):
    x = drop(n, 420, 150, 0.05, 0.3) + 0.6 * boom(n, 100, 0.25)
    return x + 0.7 * hiss(n, rng, lambda u: np.exp(-5 * u), (3400, 5200))


@cue("cold_shock", -18)
def cold_shock(n, rng):
    """Cold water on hot glass: a crack, a cloud, and a bright chord as the door gives way."""
    x = 0.9 * click(n, rng, 3200, 4) + glass(880, n, 0.6) + 0.5 * glass(1318, n, 0.5)
    x += 0.9 * hiss(n, rng, lambda u: np.exp(-3.2 * u), (5600, 2200))
    ev = [(0.02 + rng.exponential(0.09), rng.uniform(0.2, 0.8), [(rng.uniform(1800, 7000), 1, 0.03)]) for _ in range(30)]
    return room(x + 0.6 * grains(n, [e for e in ev if e[0] < 0.8], rng), 0.25, rng, 0.6)


if __name__ == "__main__":
    for entry in json.loads(pathlib.Path("data/presentation_r2.json").read_text(encoding="utf-8"))["extra_cues"]:
        name, size = entry["id"], n_of(entry["seconds"])
        if sys.argv[1:] and name not in sys.argv[1:]:
            continue
        fn, lufs, _ = CUES[name]
        x, rate = fit_rate(master(fn(size, rng_for(name)), lufs), False)
        write(name, x, False, rate)
        print(name, flush=True)
