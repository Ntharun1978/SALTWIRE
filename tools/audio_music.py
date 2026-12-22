"""The looping layers. Twelve bars of 3/4 at 90 bpm are exactly 24 s, so every layer shares one bar grid.

All four layers use the same chord on the same bar. Any of them can fade in over any other, and Quay can
cross-fade into Rainroot in the middle of a phrase. Notes that ring past bar 12 wrap into bar 1.
"""
import numpy as np

from audio_cues import bell, wood
from audio_dsp import (SR, add_loop, band, contact, filt, filt_loop, hall_loop, hz, in_step, modal, n_of, pluck, ramp,
                       tf_noise, times, tone)

BEAT = 60 / 90
BAR = 3 * BEAT
LOOPS = {}


def loop(name, lufs, stereo):
    def wrap(fn):
        LOOPS[name] = (fn, lufs, stereo)
        return fn
    return wrap


# chord name, bass, then the inner voices an accompaniment may use, low to high
CHORDS = [
    ("Dadd9", "D3", ["A3", "D4", "E4", "F#4"]), ("Gmaj7", "G2", ["D3", "B3", "D4", "F#4"]),
    ("Bm7", "B2", ["F#3", "A3", "D4", "F#4"]), ("Asus4", "A2", ["E3", "A3", "D4", "C#4"]),
    ("Dadd9", "D3", ["A3", "D4", "E4", "F#4"]), ("F#m7", "F#2", ["C#3", "A3", "C#4", "E4"]),
    ("Gmaj7", "G2", ["D3", "B3", "D4", "F#4"]), ("Em7", "E2", ["B2", "G3", "B3", "D4"]),
    ("Bm7", "B2", ["F#3", "A3", "D4", "E4"]), ("G69", "G2", ["D3", "B3", "D4", "E4"]),
    ("Em9", "E2", ["B2", "G3", "B3", "F#4"]), ("A7sus4", "A2", ["E3", "G3", "D4", "E4"]),
]

# bar, beat, length in beats, note, touch. D5 A4 E5 is one beat of quavers and a held minim, as the ferry blows it.
QUAY_TUNE = [
    (1, 0, .5, "D5", .80), (1, .5, .5, "A4", .66), (1, 1, 2, "E5", .92),
    (2, 1, .5, "D5", .52), (2, 1.5, .5, "B4", .50), (2, 2, 1, "A4", .58),
    (3, 0, .5, "D5", .72), (3, .5, .5, "A4", .60), (3, 1, 2, "F#5", .88),
    (4, 0, 1.5, "E5", .70), (4, 1.5, .5, "D5", .52), (4, 2, 1, "C#5", .56),
    (5, 0, .5, "D5", .80), (5, .5, .5, "A4", .64), (5, 1, 1.5, "E5", .90), (5, 2.5, .5, "D5", .50),
    (6, 0, 1, "C#5", .68), (6, 1, .5, "A4", .52), (6, 1.5, .5, "C#5", .56), (6, 2, 1, "E5", .66),
    (7, 0, .5, "D5", .74), (7, .5, .5, "B4", .62), (7, 1, 2, "F#5", .90),
    (8, .5, .5, "G5", .60), (8, 1, .5, "F#5", .60), (8, 1.5, .5, "D5", .54), (8, 2, 1, "B4", .60),
    (9, 0, .5, "D5", .66), (9, .5, .5, "F#5", .70), (9, 1, 1, "B5", .80), (9, 2, .5, "A5", .68), (9, 2.5, .5, "F#5", .62),
    (10, 0, .5, "A5", .86), (10, .5, .5, "E5", .70), (10, 1, 2, "B5", .96),
    (11, 0, .5, "A5", .66), (11, .5, .5, "G5", .60), (11, 1, 1, "F#5", .64), (11, 2, 1, "D5", .56),
    (12, 0, 2, "E5", .62), (12, 2.5, .5, "C#5", .44),
]


def pad_notes(bar):
    """Held notes. Bars 4 and 12 leave out the fourth, because the tune settles on C sharp there."""
    _, bass, inner = CHORDS[bar - 1]
    return [bass.replace("2", "3")] + (inner[:2] if bar in (4, 12) else inner[1:3])


def at(bar, beat):
    return (bar - 1) * BAR + beat * BEAT


def human(rng, t, spread=0.006):
    """Players are never exactly on the grid. Wraps so bar 1 can start a hair early."""
    return (t + np.clip(rng.normal(0, spread), -2 * spread, 2 * spread)) % (12 * BAR)


def harp(f, vel, seconds, rng):
    """Two strings a hair apart, brighter when plucked harder, in a small pear-wood box."""
    n = n_of(seconds)
    t60 = float(np.clip(3.6 * (220 / f) ** 0.55, 1.2, 4.6))
    bright = 0.18 + 0.5 * vel
    x = pluck(f * 0.9995, n, rng, t60, bright, 0.23, 0.22) + 0.7 * pluck(f * 1.0008, n, rng, t60 * 0.72, bright * 0.8, 0.31, 0.22)
    x = x / np.abs(x).max()
    x += 0.10 * modal(n, [(196, 1, 0.12), (331, 0.8, 0.09), (587, 0.5, 0.06)], 1.2) * vel
    return x * vel * (1 - ramp(times(n), seconds - 0.3, seconds))


def cane(f, vel, seconds, rng):
    """The Quay's lead voice: harp string and plucked reed tongue together."""
    n = n_of(seconds)
    tongue = modal(n, [(f, 1, 1.5), (f * 2.003, 0.20, 0.8), (f * 3.01, 0.10 * vel, 0.4), (f * 6.27, 0.10 * vel, 0.07)], 0.9 - 0.4 * vel)
    string = harp(f, vel, seconds, rng)
    return string + 0.42 * vel * in_step(string, tongue, f) * (1 - ramp(times(n), seconds - 0.3, seconds))


def pad(notes, seconds, rng, harmonics, attack=0.9, release=1.3):
    """Soft reed-organ chord. Each voice is a slightly spread pair, returned as left and right."""
    n = n_of(seconds + release)
    t = times(n)
    env = ramp(t, 0, attack) * (1 - ramp(t, seconds, seconds + release))
    out = np.zeros((2, n))
    for name in notes:
        for c, cents in ((0, -4.5), (1, 4.5), (0, 1.5), (1, -1.5)):
            drift = 1 + 0.0006 * np.sin(2 * np.pi * rng.uniform(0.15, 0.4) * t + rng.uniform(0, 6.28))
            out[c] += tone(hz(name) * 2 ** (cents / 1200) * drift, n, harmonics, rng.uniform(0, 6.28))
    return out * env


def add_pad(buf, chord, start, gain):
    m = (n_of(start) + np.arange(chord.shape[1])) % buf.shape[1]
    np.add.at(buf[0], m, gain * chord[0])
    np.add.at(buf[1], m, gain * chord[1])


def echo(buf, seconds, gain, repeats=3):
    """Ping-pong echo on a circle."""
    out, tap = buf.copy(), buf
    for i in range(repeats):
        tap = np.roll(tap[::-1], n_of(seconds), axis=1) * gain
        tap = filt_loop(tap, lambda f: 1 / (1 + (f / 3200) ** 2) * (f / 250) ** 2 / (1 + (f / 250) ** 2))
        out += tap
    return out


@loop("quay_loop", -21, True)
def quay_loop(n, rng):
    lead, low, high = np.zeros((2, n)), np.zeros((2, n)), np.zeros((2, n))
    for bar, beat, length, name, touch in QUAY_TUNE:
        f = hz(name)  # damped by the next note, and high strings are played a little firmer so the tune stays on top
        add_loop(lead, cane(f, touch, length * BEAT + 0.55, rng), human(rng, at(bar, beat)), 0.95 * (f / 587) ** 0.6, 0.12)
    # left hand: sparse, then fuller, then rolling, then it thins out to hand back to bar 1
    shapes = {1: [(1, 0), (1.5, 1), (2, 2)], 2: [(.5, 0), (1, 1), (1.5, 2), (2, 3), (2.5, 1)], 3: [(.5, 0), (1, 1), (1.5, 2), (2, 3), (2.5, 2)]}
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar, phrase = i + 1, i // 4 + 1
        soft = [0.50, 0.55, 0.62][phrase - 1]
        add_loop(low, harp(hz(bass), soft * 1.15, 3.6, rng), human(rng, at(bar, 0)), 0.85, -0.10)
        if phrase == 3:
            add_loop(low, harp(hz(bass) * 2, soft * 0.6, 2.4, rng), human(rng, at(bar, 0) + 0.02), 0.6, -0.05)
        # bars 4 and 12 let the fourth fall to the third, or keep out of its way
        for beat, k in {4: [(1, 2), (1.5, 1), (2, 3)], 12: [(1, 0), (1.5, 1), (2, 3)]}.get(bar, shapes[phrase]):
            touch = soft * rng.uniform(0.62, 0.82)
            add_loop(low, harp(hz(inner[k]), touch, 2.6, rng), human(rng, at(bar, beat), 0.009), 0.62, -0.42 + 0.14 * k)
        add_pad(high, pad(pad_notes(bar), BAR - 0.5, rng, [1, 0.42, 0.20, 0.10, 0.05]), at(bar, 0) - 0.25 + (n / SR if bar == 1 else 0),
                0.018 * [0.8, 1.0, 1.25][phrase - 1])
    for bar, beat, name, g in [(4, 2, "A5", .5), (6, 2.5, "E6", .34), (8, 2.5, "D6", .4), (10, 2, "E6", .5), (10, 2.5, "A6", .32), (12, 1, "A5", .42), (12, 1.5, "D6", .34)]:
        add_loop(high, bell(hz(name), n_of(2.6), 0.25, 2.2) * (1 - ramp(times(n_of(2.6)), 2.2, 2.6)), human(rng, at(bar, beat)), g * 0.11, 0.45)
    return hall_loop(echo(lead, 1.5 * BEAT, 0.20) + 0.85 * low + 1.5 * high, 0.34, rng, 1.9, 0.8)


def flute(f, vel, seconds, rng):
    """Bamboo flute: a chiff, a small scoop up to the note, late vibrato and plenty of air."""
    n = n_of(seconds + 0.18)
    t = times(n)
    vib = 1 + 0.0065 * np.sin(2 * np.pi * (4.7 * t + 0.3 * np.sin(2.1 * t)) + rng.uniform(0, 6)) * ramp(t, 0.35, 0.95)
    pitch = f * vib * (1 - 0.022 * np.exp(-t / 0.035))
    env = ramp(t, 0, 0.075) * (1 - ramp(t, seconds - 0.05, seconds + 0.18)) * (0.8 + 0.2 * np.exp(-t / 0.5))
    body = tone(pitch, n, [1, 0.26 * vel, 0.17 * vel, 0.05, 0.03])
    air = tf_noise(n, lambda t, fr: band(fr, f, 0.10) + 0.55 * band(fr, 2 * f, 0.09) + 0.10 * band(fr, 3200, 0.9), rng, 1024)
    chiff = tf_noise(n, lambda t, fr: (band(fr, 2.6 * f, 0.35)) * np.exp(-np.maximum(t - 0.012, 0) / 0.022) * ramp(t, -0.004, 0.012), rng, 256)
    return vel * (0.8 * body * env + 0.42 * air * env + 0.30 * chiff)


def bamboo(f, vel, seconds, rng):
    """Bamboo bar over a tube: quick hollow knock, short warm ring."""
    n = n_of(seconds)
    t60 = float(np.clip(0.95 * (220 / f) ** 0.5, 0.25, 1.3))
    x = modal(n, [(f, 1, t60), (f * 1.004, 0.4, t60 * 0.7), (f * 2.02, 0.16, t60 * 0.4), (f * 3.93, 0.34 * vel, t60 * 0.22), (f * 9.4, 0.16 * vel, 0.03)], 1.3 - 0.7 * vel)
    knock = tf_noise(n, lambda t, fr: band(fr, 950, 0.7) * np.exp(-np.maximum(t, 0) / 0.008) * (t > -0.002), rng, 128)
    return vel * (x + 0.16 * knock)


FLUTE_TUNE = [
    (1, 0, .5, "D5", .72), (1, .5, .5, "A4", .64), (1, 1, 2, "E5", .84),
    (3, 0, .5, "D5", .66), (3, .5, .5, "A4", .60), (3, 1, 1.5, "F#5", .80), (3, 2.5, .5, "E5", .56),
    (4, 0, 2, "E5", .62),
    (6, 1, .5, "A4", .56), (6, 1.5, .5, "C#5", .60), (6, 2, 1, "E5", .66), (7, 0, 1.5, "F#5", .74), (7, 1.5, .5, "E5", .58), (7, 2, 1, "D5", .62),
    (8, 0, 2, "B4", .60),
    (9, 1, .5, "D5", .64), (9, 1.5, .5, "F#5", .70), (9, 2, 1, "A5", .76),
    (10, 0, .5, "A5", .78), (10, .5, .5, "E5", .68), (10, 1, 2, "B5", .82),
    (11, 0, 1, "A5", .62), (11, 1, .5, "F#5", .58), (11, 1.5, 1.5, "D5", .60), (12, 0, 1.6, "E5", .54),
]
# bamboo answers where the flute breathes
ANSWERS = [
    (2, .5, "D4", .6), (2, 1, "A3", .5), (2, 1.5, "E4", .72), (2, 2.5, "D4", .42), (4, 2, "D4", .5), (4, 2.5, "C#4", .5),
    (5, 0, "D5", .62), (5, .5, "A4", .52), (5, 1, "E5", .74), (5, 2, "F#5", .5), (5, 2.5, "E5", .46), (6, 0, "C#5", .56),
    (8, 1.5, "D5", .44), (8, 2, "E5", .5), (8, 2.5, "D5", .42), (12, 1.5, "D5", .44), (12, 2, "A4", .42), (12, 2.5, "C#5", .4),
]


@loop("rainroot_loop", -21, True)
def rainroot_loop(n, rng):
    lead, bars, drops = np.zeros((2, n)), np.zeros((2, n)), np.zeros((2, n))
    for bar, beat, length, name, vel in FLUTE_TUNE:
        add_loop(lead, flute(hz(name), vel, length * BEAT * 0.94, rng), human(rng, at(bar, beat), 0.008), 0.36, 0.10)
    for bar, beat, name, vel in ANSWERS:
        add_loop(bars, bamboo(hz(name), vel, 1.6, rng), human(rng, at(bar, beat)), 0.75, 0.34)
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar, phrase = i + 1, i // 4 + 1
        add_loop(bars, bamboo(hz(bass), 0.74, 2.4, rng), human(rng, at(bar, 0)), 0.95, -0.12)
        pattern = [(1, 0), (1.5, 1), (2.5, 2)] if phrase == 1 else [(.5, 1), (1, 0), (1.5, 2), (2, 1), (2.5, 3)] if phrase == 2 else [(.5, 0), (1, 2), (1.5, 1), (2, 3), (2.5, 2)]
        for beat, k in pattern[:{4: 2, 12: 3}.get(bar, 9)]:
            add_loop(bars, bamboo(hz(inner[k]), rng.uniform(0.34, 0.5), 1.6, rng), human(rng, at(bar, beat), 0.009), 0.72, -0.5 + 0.22 * k)
        add_pad(drops, pad(pad_notes(bar), BAR - 0.5, rng, [1, 0.18, 0.12, 0.03], 1.1, 1.5), at(bar, 0) - 0.3 + (n / SR if bar == 1 else 0), 0.030)
    # rain: tiny high plinks that only use notes of D, A and E, off the beat and far away
    for _ in range(46):
        slot = rng.integers(0, 144) * BEAT / 4
        f = hz(rng.choice(["A5", "D6", "E6", "A6", "B5", "E7"]))
        m = n_of(0.35)
        plink = modal(m, [(f, 1, 0.16), (f * 2.7, 0.25, 0.04)], 0.25)
        add_loop(drops, plink * (1 - ramp(times(m), 0.28, 0.35)), human(rng, slot, 0.02), rng.uniform(0.02, 0.075), rng.uniform(-0.9, 0.9))
    return hall_loop(echo(lead, 1.5 * BEAT, 0.24) + 0.6 * echo(bars, 0.75 * BEAT, 0.14, 2) + drops, 0.62, rng, 2.7, 0.9)


def shaker(vel, rng, seconds=0.11, centre=6200):
    return vel * tf_noise(n_of(seconds), lambda t, f: band(f, centre, 0.5) * ramp(t, 0, 0.022) * np.exp(-np.maximum(t - 0.02, 0) / 0.02), rng, 256)


@loop("travel_layer", -27, False)
def travel_layer(n, rng):
    """Light pulse: brushed shaker, muted strings and a soft hull knock. Room for the tune above it."""
    buf = np.zeros((2, n))
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar = i + 1
        for q, accent in enumerate([1, .42, .7, .5, .82, .55]):
            add_loop(buf, shaker(accent * rng.uniform(0.85, 1.1), rng), human(rng, at(bar, q / 2), 0.004), 0.36)
        if i % 2:
            add_loop(buf, shaker(0.4, rng, 0.07, 7500), human(rng, at(bar, 2.75), 0.004), 0.36)
        for q, k in enumerate([2, 1, 2, 3, 1, 3] if bar in (4, 12) else [2, 1, 3, 2, 1, 3] if i % 4 < 2 else [1, 2, 3, 1, 3, 2]):
            m = n_of(0.42)
            damp = np.exp(-times(m) / 0.11) * (1 - ramp(times(m), 0.36, 0.42))
            add_loop(buf, contact(pluck(hz(inner[k]), m, rng, 1.0, 0.34, 0.12, 0.15), 0.45) * damp, human(rng, at(bar, q / 2), 0.005), [0.9, .5, .66, .55, .72, .5][q])
        m = n_of(0.3)
        for beat, g in [(0, .9), (2, .5)] if i % 4 != 3 else [(0, .9), (1.5, .4), (2.5, .55)]:
            add_loop(buf, modal(m, [(98, 0.55, 0.2), (196, 0.7, 0.14), (322, 0.5, 0.09), (540, 0.25, 0.05)], 1.6), human(rng, at(bar, beat), 0.004), g * 0.38)
        add_loop(buf, wood(n_of(0.2), hz("D6"), rng, 0.05, 0.3), human(rng, at(bar, 1.5 if i % 2 else 2.5), 0.004), 0.11)
    return hall_loop(buf, 0.16, rng, 0.8, 0.35)


def drum(vel, rng, f=73.4, seconds=1.1):
    """Low hide drum. The skin's upper modes and the stick carry it on a phone speaker."""
    n = n_of(seconds)
    t = times(n)
    bend = 1 + 0.32 * np.exp(-t / 0.035) * vel
    x = np.zeros(n)
    for i, (ratio, level, t60) in enumerate([(1, 0.4, 0.6), (1.59, 0.42, 0.42), (2.14, 0.42, 0.34), (2.65, 0.4, 0.28), (3.16, 0.4, 0.24), (4.06, 0.42, 0.2), (5.4, 0.42, 0.17), (7.3, 0.4, 0.13), (9.8, 0.3, 0.09), (13.1, 0.2, 0.06)]):
        x += level * np.sin(2 * np.pi * f * ratio * np.cumsum(bend) / SR + 2.4 * i) * np.exp(-6.908 * t / t60)
    x = contact(x * ramp(t, 0, 0.003), 1.1 - 0.7 * vel)
    stick = tf_noise(n, lambda t, fr: band(fr, 850, 0.9) * np.exp(-np.maximum(t, 0) / 0.016) * (t > -0.002), rng, 128)
    return vel * (x + 2.2 * vel * stick) * (1 - ramp(t, seconds - 0.2, seconds))


@loop("danger_layer", -21.5, False)
def danger_layer(n, rng):
    """Low drum on the shared grid. Two-bar pattern, a fill into each phrase, and a D pedal under every chord."""
    buf = np.zeros((2, n))
    for bar in range(1, 13):
        beats = [(0, 1.0), (1, .42), (1.5, .62), (2.5, .5)] if bar % 2 else [(0, .92), (.75, .36), (1.5, .7), (2, .5), (2.5, .66)]
        if bar % 4 == 0:
            beats = [(0, .95), (1, .5), (1.5, .6), (2, .7), (2.25, .55), (2.5, .8), (2.75, .7)]
        for beat, vel in beats:
            add_loop(buf, drum(vel * rng.uniform(0.94, 1.04), rng), human(rng, at(bar, beat), 0.003), 0.9)
        for q in range(12):  # sorting-wheel ticks
            g = [.5, .16, .3, .2, .42, .16, .34, .2, .42, .16, .3, .26][q]
            add_loop(buf, wood(n_of(0.09), 1180 if q % 3 else 1560, rng, 0.03, 0.75), human(rng, at(bar, q / 4), 0.003), g * 0.20)
    for bar in (1, 5, 9):  # bowed low D and A that lean into the end of each phrase
        for part, (length, g) in enumerate([(2 * BAR, 0.7), (2 * BAR, 1.0)]):
            m = n_of(length + 0.8)
            t = times(m)
            bow = tone(hz("D3") * (1 + 0.003 * np.sin(2 * np.pi * 5.1 * t)), m, [1, .8, .6, .45, .32, .24, .16, .1])
            bow += 0.7 * tone(hz("A3") * (1 + 0.003 * np.sin(2 * np.pi * 4.6 * t)), m, [1, .6, .4, .28, .18, .1])
            bow += (0.4 * tone(hz("A#3"), m, [1, .5, .3, .2]) * ramp(t, length * 0.55, length)) if part else 0
            env = ramp(t, 0, 0.7) * (0.55 + 0.45 * ramp(t, 0, length)) * (1 - ramp(t, length, length + 0.8))
            grit = 1 + 0.25 * np.sin(2 * np.pi * 6 * t / BAR * 3)
            add_loop(buf, filt(bow, "low", 1500, 1) * env * grit, at(bar + 2 * part, 0), g * 0.030)
    return hall_loop(buf, 0.20, rng, 1.2, 0.45)


@loop("sea_loop", -29, True)
def sea_loop(n, rng):
    """Slow water against piles. Every swell has a period that divides 16 s, so the loop has no seam."""
    w = 2 * np.pi / 16.0
    wave = lambda t, k, p: 0.5 + 0.5 * np.sin(w * k * t + p)
    swell = lambda t, p: 0.55 * wave(t, 2, p) ** 2 + 0.3 * wave(t, 3, 1.3 + p) ** 2 + 0.15 * wave(t, 5, 4.0 + p)
    out = np.zeros((2, n))
    shared = None
    for c in range(2):
        p = 0.55 * c
        body = tf_noise(n, lambda t, f: (0.35 + 0.65 * swell(t, p)) / (1 + (f / (260 + 520 * swell(t, p))) ** 1.7) * ramp(f, 40, 160), rng, 2016, True)
        foam = tf_noise(n, lambda t, f: swell(t, p - 0.7) ** 2.2 * band(f, 3300, 1.0), rng, 1008, True)
        shared = body if shared is None else shared
        out[c] = 0.8 * body + 0.35 * shared + 0.55 * foam
    out /= out.std()
    for _ in range(34):  # laps: short runs of bubbles against the posts, thickest behind each swell
        start = rng.uniform(0, 16)
        if rng.uniform() > 0.25 + swell(np.array(start - 1.2), 0.3):
            continue
        pan, f = rng.uniform(-0.8, 0.8), rng.uniform(330, 760)
        for i in range(rng.integers(2, 6)):
            m = n_of(0.16)
            t = times(m)
            g = f * rng.uniform(0.8, 1.35) * (1 + 0.55 * t / 0.16)
            lap = np.sin(2 * np.pi * np.cumsum(g) / SR) * ramp(t, 0, 0.006) * np.exp(-t / rng.uniform(0.014, 0.035)) * (1 - ramp(t, 0.13, 0.16))
            add_loop(out, lap, (start + i * rng.uniform(0.045, 0.13)) % 16, rng.uniform(0.25, 0.8), pan)
    return hall_loop(out, 0.12, rng, 1.4, 0.5)
