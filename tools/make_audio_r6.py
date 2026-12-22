"""Builds the sounds of the sorting hall and the festival, listed in data/presentation_r6.json.

Usage: python3 tools/make_audio_r6.py [id ...]      needs numpy and scipy, run from the project root
Same materials and the same mastering as tools/make_audio.py.
"""
import json
import pathlib
import sys

import numpy as np

from audio_cues import bell, brass, click, drop, reed, wood
from audio_dsp import (SR, add, add_loop, band, hz, lerp_exp, master, modal, n_of, pluck, ramp, rng_for,
                       room, stick_slip, tf_noise, times, tone)
from make_audio import write

CUES = {}


def cue(name, lufs):
    def wrap(fn):
        CUES[name] = (fn, lufs)
        return fn
    return wrap


def paper(n, rng, centre, curve, width=0.8):
    """Loose sheets: bright noise whose loudness follows curve(t)."""
    rough = lambda t: 0.6 + 0.4 * np.sin(2 * np.pi * (11 * t + 3 * np.sin(5 * t)))
    return tf_noise(n, lambda t, f: band(f, centre, width) * curve(t) * rough(t), rng, 512)


@cue("sort_wheel", -21)
def sort_wheel(n, rng):
    x, at, gap = np.zeros(n), 0.01, 0.062
    while at < 2.2:
        add(x, brass(n, 1250 * rng.uniform(0.97, 1.03), 0.5, 0.05) + 0.7 * wood(n, 620, rng, 0.04, 0.9), at, 0.7 + 0.3 * rng.random())
        at += gap
        gap *= 1.115
    return room(x, 0.2, rng, 0.5)


@cue("tell_press", -19)
def tell_press(n, rng):
    x = np.zeros(n)
    for i in range(7):
        add(x, brass(n, 520 * 1.07 ** i, 0.8, 0.09) + 0.8 * wood(n, 240 * 1.06 ** i, rng, 0.07, 0.8), 0.01 + i * 0.112, 0.5 + 0.08 * i)
    return room(x, 0.2, rng, 0.5)


@cue("press_land", -17)
def press_land(n, rng):
    x = 1.2 * drop(n, 150, 46, 0.05, 0.5) + 0.8 * wood(n, 92, rng, 0.2, 0.7) + 0.4 * brass(n, 310, 1.0, 0.3)
    add(x, paper(n, rng, 2600, lambda t: np.exp(-np.maximum(t, 0) / 0.09) * (t > 0)), 0.01, 0.8)
    return room(x, 0.26, rng, 0.7)


@cue("press_stuck", -19)
def press_stuck(n, rng):
    x = stick_slip(n, lambda u: 34 - 18 * u, lambda u: 0.9 * (1 - ramp(np.array(u), 0.3, 0.6)), [(410, 1, 0.05), (980, 0.8, 0.03), (2300, 0.5, 0.012)], rng, 0.2)
    t = times(n)
    add(x, tone(240 + 90 * np.exp(-t / 0.12) * np.sin(2 * np.pi * 13 * t), n, [1, 0.3, 0.5]) * np.exp(-t / 0.18), 0.4, 0.5)
    return room(x, 0.18, rng, 0.4)


@cue("wrong_stamp", -19)
def wrong_stamp(n, rng):
    x = wood(n, 120, rng, 0.12, 0.6)
    add(x, wood(n, 101, rng, 0.16, 0.6), 0.16)
    t = times(n)
    add(x, tone(lerp_exp(330, 208, t / 0.45), n, [1, 0.6, 0.45, 0.3]) * np.exp(-t / 0.2) * ramp(t, 0, 0.02), 0.18, 0.35)
    return room(x, 0.18, rng, 0.4)


@cue("mask_break", -18)
def mask_break(n, rng):
    x = np.zeros(n)
    for at, level in [(0.0, 0.5), (0.13, 0.4), (0.3, 1.2)]:
        add(x, modal(n, [(2150, 1, 0.12), (3480, 0.8, 0.09), (5210, 0.6, 0.06), (7900, 0.4, 0.03)], 0.05) + click(n, rng, 5000, 3), at, level)
    t = 0.36
    while t < 1.35:
        f = rng.uniform(2200, 6800)
        add(x, modal(n_of(0.2), [(f, 1, 0.09), (f * 1.7, 0.6, 0.05)], 0.05), t, rng.uniform(0.1, 0.5) * (1.45 - t))
        t += rng.exponential(0.035)
    return room(x, 0.3, rng, 0.9, 0.5)


@cue("tell_boat", -20)
def tell_boat(n, rng):
    t = times(n)
    beat = lambda t: np.clip(np.sin(2 * np.pi * (9 * t + 5 * t * t)), 0, 1) ** 2 * (0.4 + 0.7 * t)
    x = paper(n, rng, 2100, beat) + 0.2 * tone(lerp_exp(1500, 700, t / t[-1]), n, [1, 0.1]) * ramp(t, 0, 0.3) * (1 - ramp(t, 0.8, 0.9))
    return room(x, 0.14, rng, 0.3)


@cue("boat_land", -21)
def boat_land(n, rng):
    x = paper(n, rng, 1500, lambda t: np.exp(-np.maximum(t, 0) / 0.06) * (t > 0)) + 0.5 * wood(n, 210, rng, 0.05, 0.4)
    return room(x, 0.12, rng, 0.3)


@cue("tell_paper", -19)
def tell_paper(n, rng):
    t = times(n)
    x = paper(n, rng, 1300, lambda t: ramp(t, 0.0, 1.6) ** 1.6 * (1 - ramp(t, 1.7, 1.78)))
    low = tone(lerp_exp(70, 150, t / t[-1]), n, [1, 0.5, 0.3]) * ramp(t, 0.1, 1.5) * (1 - ramp(t, 1.7, 1.78))
    return room(x + 0.35 * low, 0.2, rng, 0.5)


@cue("paper_wave", -18)
def paper_wave(n, rng):
    t = times(n)
    x = tf_noise(n, lambda t, f: band(f, lerp_exp(900, 3000, np.clip(t / 1.0, 0, 1)), 0.9) * ramp(t, 0, 0.08) * np.exp(-np.maximum(t - 0.5, 0) / 0.5)
                 * (0.65 + 0.35 * np.sin(2 * np.pi * 17 * t)), rng, 512)
    return room(x + 0.4 * drop(n, 120, 50, 0.1, 0.5), 0.22, rng, 0.6)


@cue("mirror_step", -21)
def mirror_step(n, rng):
    x = np.zeros(n)
    for i, f in enumerate(["D5", "E5", "A5"]):
        add(x, bell(hz(f) * (1.0 if i == 1 else 1.012), n, 0.6, 1.0), 0.02 + i * 0.3, 0.5)
        add(x, wood(n, 300, rng, 0.03, 0.4), 0.02 + i * 0.3, 0.4)
    add(x, tf_noise(n, lambda t, f: band(f, 1500, 0.5) * np.exp(-np.maximum(t, 0) / 0.05) * (t > 0), rng, 256), 0.62, 0.8)
    return room(x, 0.3, rng, 0.8)


@cue("mirror_true", -20)
def mirror_true(n, rng):
    x = bell(hz("D5"), n, 0.7, 1.2)
    add(x, bell(hz("A5"), n, 0.5, 1.0), 0.12, 0.6)
    return room(x, 0.3, rng, 0.7)


@cue("mirror_false", -21)
def mirror_false(n, rng):
    x = paper(n, rng, 1800, lambda t: (0.5 + 0.5 * np.sin(2 * np.pi * 14 * t)) * np.exp(-np.maximum(t, 0) / 0.18))
    add(x, modal(n, [(610, 1, 0.2), (930, 0.6, 0.12)], 0.6), 0.05, 0.5)
    return room(x, 0.2, rng, 0.4)


@cue("net_spring", -21)
def net_spring(n, rng):
    t = times(n)
    x = stick_slip(n, lambda u: 60 - 30 * u, lambda u: 0.7 * (1 - u), [(520, 1, 0.03), (1260, 0.8, 0.02)], rng, 0.3)
    x += 0.4 * np.sin(2 * np.pi * np.cumsum(230 + 140 * np.sin(2 * np.pi * 6 * t) * np.exp(-t / 0.2)) / SR) * np.exp(-t / 0.2) * ramp(t, 0, 0.01)
    return room(x, 0.15, rng, 0.3)


@cue("drum_break", -18)
def drum_break(n, rng):
    x = 0.9 * wood(n, 140, rng, 0.16, 0.9) + click(n, rng, 2200, 6)
    for i, at in enumerate([0.16, 0.33, 0.47, 0.72, 0.9]):
        add(x, wood(n, [230, 180, 310, 150, 120][i], rng, 0.1, 0.6) + 0.4 * brass(n, 700 + 130 * i, 0.6, 0.12), at, 0.8 - 0.1 * i)
    return room(x, 0.24, rng, 0.7)


@cue("scan_hum", -23)
def scan_hum(n, rng):
    t = times(n)
    x = tone(98 + 3 * np.sin(2 * np.pi * 0.9 * t), n, [0.5, 0.6, 0.3, 0.6, 0.5, 0.45, 0.3, 0.3]) * ramp(t, 0, 0.7) * (1 - ramp(t, 1.5, 2.2))
    for at in [0.5, 1.05, 1.6]:
        add(x, brass(n, 1500, 0.8, 0.05), at, 0.6)
    return room(x, 0.2, rng, 0.5)


@cue("scan_hit", -20)
def scan_hit(n, rng):
    x = brass(n, 1900, 1.0, 0.08) + 0.6 * click(n, rng, 4500, 4)
    add(x, brass(n, 1300, 1.0, 0.1), 0.07)
    return room(x, 0.12, rng, 0.25)


@cue("knock", -20)
def knock(n, rng):
    x = np.zeros(n)
    for at, level in [(0.01, 0.8), (0.2, 0.7), (0.46, 1.0)]:
        add(x, wood(n, 330, rng, 0.07, 0.5) + 0.5 * wood(n, 190, rng, 0.08, 0.4), at, level)
    return room(x, 0.22, rng, 0.45)


@cue("palm_open", -20)
def palm_open(n, rng):
    x = stick_slip(n, lambda u: 30 + 20 * u, lambda u: 0.35 * (1 - ramp(np.array(u), 0.2, 0.4)), [(520, 1, 0.03), (1200, 0.5, 0.015)], rng, 0.3)
    add(x, reed(hz("D5"), n, rng, 0.5), 0.2, 0.7)
    add(x, reed(hz("F#5"), n, rng, 0.5), 0.32, 0.6)
    return room(x, 0.25, rng, 0.5)


@cue("bar_drop", -19)
def bar_drop(n, rng):
    x = wood(n, 170, rng, 0.12, 0.8)
    add(x, wood(n, 205, rng, 0.1, 0.8), 0.09, 0.7)
    add(x, brass(n, 640, 0.8, 0.12), 0.1, 0.5)
    return room(x, 0.2, rng, 0.4)


@cue("lever", -20)
def lever(n, rng):
    x = brass(n, 780, 0.8, 0.08)
    add(x, wood(n, 260, rng, 0.06, 0.8) + brass(n, 520, 1.0, 0.16), 0.2)
    return room(x, 0.18, rng, 0.35)


@cue("pen_write", -26)
def pen_write(n, rng):
    strokes = lambda t: np.clip(np.sin(2 * np.pi * 4.6 * t) + 0.35 * np.sin(2 * np.pi * 11 * t), 0, 1) * (t > 0) * (1 - ramp(t, 1.15, 1.25))
    return room(tf_noise(n, lambda t, f: band(f, 3600, 0.5) * strokes(t), rng, 256), 0.12, rng, 0.25)


@cue("ship_horn", -20)
def ship_horn(n, rng):
    t = times(n)
    env = ramp(t, 0, 0.16) * (1 - ramp(t, 1.5, 2.0))
    x = sum(tone(f * (1 - 0.02 * np.exp(-t / 0.12)), n, [1, 0.75, 0.55, 0.4, 0.25, 0.14, 0.08]) for f in (hz("D3"), hz("A3") * 1.002))
    return room(x * env + 0.08 * tf_noise(n, lambda t, f: band(f, 900, 1.0), rng) * env, 0.35, rng, 1.0)


@cue("lamp_on", -23)
def lamp_on(n, rng):
    x = tf_noise(n, lambda t, f: band(f, 3000, 0.8) * np.exp(-np.maximum(t, 0) / 0.08) * (t > 0), rng, 256) * 0.5
    add(x, bell(hz("A5"), n, 0.5, 0.8), 0.1, 0.7)
    return room(x, 0.25, rng, 0.5)


def festival_tune(n, rng):
    """A slow round dance in D. The call D A E answers itself every eighth bar."""
    x = np.zeros((2, n))
    beat = n / SR / 48.0
    t = lambda b: b * beat
    chords = [("D3", "A3", "F#4"), ("G3", "B3", "D4"), ("D3", "A3", "F#4"), ("A2", "E3", "C#4"),
              ("B2", "F#3", "D4"), ("G3", "B3", "D4"), ("A2", "E3", "C#4"), ("D3", "A3", "F#4")]
    tune = [(0, "D5", 1), (1, "A4", 1), (2, "E5", 2), (5, "F#5", 1), (6, "G5", 1.5), (7.5, "F#5", .5), (8, "E5", 1), (9, "D5", 2), (11, "A4", 1),
            (12, "D5", 1), (13, "F#5", 1), (14, "A5", 1.5), (15.5, "G5", .5), (16, "F#5", 1), (17, "E5", 1), (18, "C#5", 1), (19, "E5", 1), (20, "D5", 1), (21, "D5", 2)]
    m = n_of(2.2)
    for rep in range(2):
        for i, chord in enumerate(chords):
            start = rep * 24 + i * 3
            low = tone(hz(chord[0]), n_of(beat * 3.2), [1, 0.5, 0.35, 0.2, 0.1])
            u = times(len(low)) / (beat * 3.2)
            add_loop(x, low * ramp(u, 0, 0.12) * (1 - ramp(u, 0.8, 1.0)), t(start), 0.10, -0.2)
            for k in (1, 2):
                for j, note in enumerate(chord[1:]):
                    add_loop(x, pluck(hz(note), m, rng, 0.9, 0.35), t(start + k) + 0.012 * j, 0.32, 0.35)
        for at, note, length in tune:
            if rep == 0:
                v = reed(hz(note), m, rng, 0.6)
                add_loop(x, v, t(at), 0.34, -0.1)
            else:
                k = n_of(beat * length * 1.05)
                u = times(k) / (beat * length * 1.05)
                v = tone(hz(note) * (1 + 0.004 * np.sin(2 * np.pi * 5.2 * times(k))), k, [1, 0.6, 0.5, 0.28, 0.16, 0.08])
                add_loop(x, v * ramp(u, 0, 0.1) * (1 - ramp(u, 0.82, 1.0)), t(24 + at), 0.13, -0.1)
                add_loop(x, bell(hz(note), m, 0.6, 0.9), t(24 + at), 0.10, 0.4)
        for at, note in [(21, "D6"), (21.5, "A5"), (22, "E6")]:
            add_loop(x, bell(hz(note), m, 0.7, 1.2), t(rep * 24 + at + 0.5), 0.12, 0.5)
    wet = np.roll(x, n_of(0.043), axis=1)[::-1] * 0.22 + np.roll(x, n_of(0.081), axis=1) * 0.16
    return x + wet


if __name__ == "__main__":
    wanted = json.loads(pathlib.Path("data/presentation_r6.json").read_text(encoding="utf-8"))["extra_cues"]
    for entry in wanted:
        name, n = entry["id"], n_of(entry["seconds"])
        if sys.argv[1:] and name not in sys.argv[1:]:
            continue
        if name == "festival_tune":
            write(name, master(festival_tune(n, rng_for(name)), -22, loop=True), True)
        else:
            fn, lufs = CUES[name]
            write(name, master(fn(n, rng_for(name)), lufs), False)
        print("made", name)
