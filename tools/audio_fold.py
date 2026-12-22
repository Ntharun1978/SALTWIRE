"""Builds the sounds of The Fold, listed in data/presentation_r3.json extra_cues, into assets/audio.

Usage: python3 tools/audio_fold.py [id ...]      needs numpy and scipy, run from the project root
Shares its instruments and its file writer with make_audio.py. The output is the same on every run.
"""
import json
import pathlib
import sys

import numpy as np

from audio_cues import bell, brass, click, drop, reed, wood
from audio_dsp import (add, add_loop, band, grains, hall_loop, hz, lerp_exp, master, modal, n_of, pluck, ramp, rng_for, room,
                       stick_slip, tf_noise, times, tone)
from audio_music import BEAT, CHORDS, at, human
from make_audio import write

CUES = {}


def cue(name, lufs):
    def wrap(fn):
        CUES[name] = (fn, lufs)
        return fn
    return wrap


def voice(f, n, vowel=(620, 1150, 2500), level=1.0):
    """A horn that half remembers a voice: a buzzing tone through three soft formants."""
    fr = np.broadcast_to(f, n)
    x = np.zeros(n)
    ph = 2 * np.pi * np.cumsum(fr) / 44100
    mean = float(fr.mean())
    for h in range(1, 22):
        near = sum(np.exp(-0.5 * ((h * mean - v) / (90 + 0.09 * v)) ** 2) * g for v, g in zip(vowel, (1.0, 0.6, 0.3)))
        x += (near + 0.10 / h) * np.sin(h * ph)
    return level * x


@cue("tell_hoof", -19)
def tell_hoof(n, rng):
    """Two taps, then the breath before the run. The taps match the hooves in bellram.gd."""
    x = np.zeros(n)
    for i, t in enumerate((0.11, 0.588)):
        add(x, wood(n, 205 + 26 * i, rng, 0.16, 0.9) + 0.6 * drop(n, 170, 78, 0.02, 0.2) + 0.3 * brass(n, 900, 0.4, 0.05), t, 1.0 + 0.15 * i)
    t = times(n)
    snort = tf_noise(n, lambda t, f: band(f, 900 + 700 * t, 0.8) * ramp(t, 0.75, 1.3) * (1 - ramp(t, 1.33, 1.4)), rng, 512)
    horn = voice(lerp_exp(98, 147, np.clip((t - 0.7) / 0.7, 0, 1)), n, (420, 900, 2100)) * ramp(t, 0.72, 1.3) * (1 - ramp(t, 1.34, 1.4))
    return room(x + 0.35 * snort + 0.10 * horn, 0.16, rng, 0.35)


@cue("tell_hoof_one", -21)
def tell_hoof_one(n, rng):
    x = np.zeros(n)
    add(x, wood(n, 205, rng, 0.16, 0.9) + 0.6 * drop(n, 170, 78, 0.02, 0.2), 0.06)
    puff = tf_noise(n, lambda t, f: band(f, 1500 - 900 * t, 0.7) * ramp(t, 0.3, 0.36) * np.exp(-np.maximum(t - 0.36, 0) / 0.12), rng, 512)
    return room(x + 0.45 * puff, 0.14, rng, 0.3)


@cue("tell_shake", -19)
def tell_shake(n, rng):
    ev = []
    for i in range(26):
        t = 0.03 + i * 0.053 + rng.normal(0, 0.006)
        f = 520 * np.exp(rng.normal(0, 0.35))
        ev.append((max(t, 0.0), 0.5 + 0.5 * (i / 26), [(f, 1, 0.05), (f * 2.7, 0.6, 0.03), (f * 5.2, 0.3, 0.015)]))
    x = 0.8 * grains(n, ev, rng)
    for t in (0.33, 0.99):
        add(x, wood(n, 215, rng, 0.16, 0.9) + 0.6 * drop(n, 170, 78, 0.02, 0.2), t, 1.1)
    t = times(n)
    x += 0.12 * voice(lerp_exp(92, 156, np.clip((t - 1.1) / 0.85, 0, 1)), n, (420, 900, 2100)) * ramp(t, 1.1, 1.85) * (1 - ramp(t, 1.93, 2.0))
    return room(x, 0.14, rng, 0.3)


@cue("tell_blare", -19)
def tell_blare(n, rng):
    t = times(n)
    u = t / t[-1]
    x = sum(voice(hz(k) * (1 + 0.004 * np.sin(2 * np.pi * (5 + i) * t)), n, (500 + 300 * i, 1200, 2600)) for i, k in enumerate(("D3", "G#3", "D4")))
    beat = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(3 + 9 * u) / 44100)
    air = tf_noise(n, lambda t, f: band(f, lerp_exp(500, 2600, t / 1.4), 0.6) * ramp(t, 0, 1.3), rng, 512)
    return room((0.2 * x * beat + 0.25 * air) * ramp(t, 0, 1.25) * (1 - ramp(t, 1.34, 1.4)), 0.15, rng, 0.3)


@cue("ram_bounce", -20)
def ram_bounce(n, rng):
    t = times(n)
    f = 92 * (1 + 0.55 * np.exp(-t / 0.12)) * (1 + 0.12 * np.sin(2 * np.pi * 11 * t) * np.exp(-t / 0.3))
    x = tone(f, n, [1, 0.6, 0.35, 0.2]) * np.exp(-t / 0.22) * ramp(t, 0, 0.006)
    slap = tf_noise(n, lambda t, f: band(f, 700, 1.0) * np.exp(-np.maximum(t, 0) / 0.05) * (t > -0.003), rng, 256)
    creak = stick_slip(n, lambda u: 30 + 60 * u, lambda u: 0.5 * np.sin(np.pi * min(u, 1.0)), [(420, 1, 0.03), (930, 0.6, 0.02)], rng)
    return room(x + 0.7 * slap + 0.3 * creak, 0.14, rng, 0.3)


@cue("wool_hush", -20)
def wool_hush(n, rng):
    """A loud call runs into wool. The top goes first, then all of it."""
    t = times(n)
    cut = np.exp(-np.maximum(t - 0.08, 0) / 0.07)
    call = voice(hz("A3"), n, (760, 1300, 2600)) * cut + 0.5 * voice(hz("A3"), n, (300, 420, 600)) * np.exp(-np.maximum(t - 0.08, 0) / 0.2)
    puff = tf_noise(n, lambda t, f: band(f, 380, 0.9) * np.exp(-np.abs(t - 0.1) / 0.06), rng, 512)
    return 0.22 * call * ramp(t, 0, 0.02) * (1 - ramp(t, 0.55, 0.7)) + 0.9 * puff + 0.6 * np.roll(drop(n, 150, 70, 0.03, 0.25), n_of(0.09)) * ramp(t, 0.08, 0.1)


@cue("tell_dive", -19)
def tell_dive(n, rng):
    t = times(n)
    u = t / t[-1]
    x = np.zeros(n)
    for i, k in enumerate(("A5", "F5", "D5", "A4")):
        f = hz(k) * lerp_exp(1.0, 0.42, np.clip(u * 1.05 - 0.04 * i, 0, 1) ** 1.6) * (1 + 0.006 * np.sin(2 * np.pi * (5.5 + 0.4 * i) * t + i))
        x += voice(f, n, (640, 1150, 2700), 0.9 - 0.15 * i)
    cloth = tf_noise(n, lambda t, f: band(f, lerp_exp(3800, 700, t / 1.8), 0.6) * ramp(t, 0.2, 1.7) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t)), rng, 512)
    return room((0.16 * x + 0.3 * cloth) * ramp(t, 0, 0.12) * (1 - ramp(t, 1.72, 1.8)), 0.25, rng, 0.5)


@cue("tell_wave", -20)
def tell_wave(n, rng):
    fold = lambda t: 0.5 + 0.5 * np.abs(np.sin(2 * np.pi * (1.5 * t + 1.6 * t * t)))
    cloth = tf_noise(n, lambda t, f: (band(f, lerp_exp(260, 1500, t / 1.4), 0.8) + 0.2 * band(f, 4200, 0.6)) * ramp(t, 0, 1.2) * (1 - ramp(t, 1.33, 1.4)) * fold(t), rng, 512)
    t = times(n)
    low = tone(lerp_exp(70, 130, t / t[-1]), n, [1, 0.5, 0.3]) * ramp(t, 0.1, 1.2) * (1 - ramp(t, 1.33, 1.4))
    return room(cloth + 0.25 * low, 0.15, rng, 0.35)


@cue("tell_kite", -21)
def tell_kite(n, rng):
    t = times(n)
    flap = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(14 + 16 * t) / 44100)
    paper = tf_noise(n, lambda t, f: band(f, lerp_exp(3600, 1200, t / 1.4), 0.5) * ramp(t, 0, 0.15) * (0.4 + 0.6 * t), rng, 256)
    whistle = tone(lerp_exp(1900, 760, t / t[-1]), n, [1, 0.12]) * (0.3 + 0.7 * t)
    return room((0.7 * paper * flap + 0.16 * whistle) * (1 - ramp(t, 1.32, 1.4)), 0.12, rng, 0.25)


@cue("tell_echo", -20)
def tell_echo(n, rng):
    """The same pluck four times, closer and closer, each a little more in a parrot's voice."""
    x = np.zeros(n)
    for i, t in enumerate((0.02, 0.5, 0.9, 1.22)):
        add(x, reed(hz("F#5"), n, rng, 0.6) * (0.7 - 0.12 * i) + 0.1 * (i + 1) * voice(hz("F#5") * (1 + 0.03 * np.sin(2 * np.pi * 18 * times(n))), n, (1500, 2300, 3300)) * np.exp(-times(n) / 0.12), t, 0.8 + 0.1 * i)
    return room(x, 0.2, rng, 0.35) * (1 - ramp(times(n), 1.5, 1.6))


@cue("gust_warn", -23)
def gust_warn(n, rng):
    return tf_noise(n, lambda t, f: band(f, lerp_exp(320, 1250, np.clip(t / 1.9, 0, 1)), 0.55) * ramp(t, 0, 1.8) * (1 - ramp(t, 1.85, 2.0)) * (0.75 + 0.25 * np.sin(2 * np.pi * 3.1 * t)), rng, 1024)


@cue("horn_call", -20)
def horn_call(n, rng):
    """A cry with no room at the end: high, then falling, cut off before it can breathe."""
    t = times(n)
    f = np.where(t < 0.42, hz("E4"), hz("C#4")) * (1 + 0.008 * np.sin(2 * np.pi * 5.5 * t))
    morph = [voice(f, n, v) for v in ((560, 1700, 2500), (420, 800, 2300))]
    k = ramp(t, 0.35, 0.8)
    crackle = tf_noise(n, lambda t, f: band(f, 2400, 0.7) * 0.4, rng, 256)
    x = 0.25 * (morph[0] * (1 - k) + morph[1] * k) + 0.05 * crackle
    return room(x * ramp(t, 0.01, 0.06) * (1 - ramp(t, 1.0, 1.08)), 0.3, rng, 0.45)


@cue("organ_short", -20)
def organ_short(n, rng):
    t = times(n)
    f = hz("A3")
    x = tone(f, n, [1, 0.55, 0.45, 0.2, 0.25, 0.1, 0.12]) + 0.5 * tone(f * 2.003, n, [1, 0.3, 0.2])
    chiff = tf_noise(n, lambda t, f_: band(f_, 1800, 0.6) * np.exp(-np.maximum(t, 0) / 0.03), rng, 256)
    return room((0.3 * x * ramp(t, 0.005, 0.035) * (1 - ramp(t, 0.24, 0.32)) + 0.3 * chiff), 0.3, rng, 0.4, 0.2)


@cue("organ_shut", -24)
def organ_shut(n, rng):
    x = wood(n, 330, rng, 0.07, 0.5)
    breath = tf_noise(n, lambda t, f: band(f, 520, 0.7) * ramp(t, 0.05, 0.12) * (1 - ramp(t, 0.18, 0.4)), rng, 512)
    return room(x + 0.35 * breath, 0.2, rng, 0.35)


@cue("far_reply", -26)
def far_reply(n, rng):
    """The ferry call from very far away. This time it leaves its third place open."""
    x = np.zeros(n)
    for t, k in ((0.15, "D5"), (0.5, "A4")):
        add(x, modal(n, [(hz(k), 1, 1.0), (hz(k) * 2, 0.2, 0.5)], 6.0), t)
    air = tf_noise(n, lambda t, f: band(f, 700, 0.8) * 0.05 * np.sin(np.pi * np.clip(t / 2.0, 0, 1)), rng, 1024)
    return room(x + air, 1.2, rng, 1.6, 0.7) * (1 - ramp(times(n), 1.7, 2.0))


# --- Music -------------------------------------------------------------------------------

def harmonium(f, seconds, vel, rng):
    """A small pumped reed organ, slow to speak and a little breathy."""
    n = n_of(seconds)
    t = times(n)
    swell = ramp(t, 0, min(0.12, seconds / 3)) * (1 - ramp(t, seconds - min(0.18, seconds / 3), seconds))
    x = tone(f * (1 + 0.0022 * np.sin(2 * np.pi * 4.6 * t)), n, [1, 0.5, 0.42, 0.18, 0.2, 0.08]) + 0.4 * tone(f * 1.0035, n, [1, 0.4, 0.3])
    return vel * 0.16 * x * swell


# Bar, beat, length in beats, note. Each phrase calls with two short notes and leaves the third place empty.
FOLD_TUNE = [
    (1, 0, .5, "D5"), (1, .5, .5, "A4"), (2, 1, .5, "F#4"), (2, 1.5, 1.5, "A4"),
    (3, 0, .5, "D5"), (3, .5, .5, "A4"), (4, 1, 1, "G4"), (4, 2, 1, "E4"),
    (5, 0, .5, "D5"), (5, .5, .5, "A4"), (6, 1, .5, "C#5"), (6, 1.5, .5, "B4"), (6, 2, 1, "A4"),
    (7, 0, .5, "B4"), (7, .5, .5, "G4"), (8, 1, 2, "B4"),
    (9, 0, .5, "D5"), (9, .5, .5, "A4"), (10, 1, .5, "B4"), (10, 1.5, 1.5, "D5"),
    (11, 0, .5, "B4"), (11, .5, .5, "G4"), (12, 1, 1, "A4"), (12, 2, 1, "G4"),
]


def fold_loop(n, rng):
    buf = np.zeros((2, n))
    for bar in range(1, 13):
        _, bass, inner = CHORDS[bar - 1]
        # The bellows breathe in on the first beat and stop before the third, so there is room to answer.
        for i, k in enumerate([bass] + inner[:3]):
            add_loop(buf, harmonium(hz(k), 1.55, 0.55 if i else 0.8, rng), at(bar, 0) + 0.01 * i, 1.0, -0.35 + 0.25 * i)
        for j, beat in enumerate((0, 0.5)):
            add_loop(buf, pluck(hz(inner[j]), n_of(1.6), rng, 1.2, 0.3) * 0.22, human(rng, at(bar, beat)), 1.0, 0.4 - 0.8 * j)
    for bar, beat, length, note in FOLD_TUNE:
        add_loop(buf, harmonium(hz(note), length * BEAT * 0.96, 1.5, rng), at(bar, beat), 1.0, 0.12)
    for bar in (2, 6, 10):
        # Wind in the rigging, once a phrase.
        gust = tf_noise(n_of(3.0), lambda t, f: band(f, 500 + 500 * np.sin(np.pi * np.clip(t / 3, 0, 1)), 0.5) * np.sin(np.pi * np.clip(t / 3, 0, 1)), rng, 1024)
        add_loop(buf, 0.05 * gust, at(bar, 1), 1.0, -0.4)
    return hall_loop(buf, 0.35, rng, 1.8, 0.7)


def build(entry):
    name, n = entry["id"], n_of(entry["seconds"])
    if name == "fold_loop":
        write(name, master(fold_loop(n, rng_for(name)), -23, loop=True), True)
        return
    fn, lufs = CUES[name]
    write(name, master(fn(n, rng_for(name)), lufs), False)


if __name__ == "__main__":
    for item in json.loads(pathlib.Path("data/presentation_r3.json").read_text(encoding="utf-8"))["extra_cues"]:
        if not sys.argv[1:] or item["id"] in sys.argv[1:]:
            build(item)
            print(item["id"], flush=True)
