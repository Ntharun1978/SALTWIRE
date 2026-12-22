"""Calm loops for Kiln Sound, the Fold, Lantern Deep and Bellwake, plus the title.

They keep the grid and chord plan of audio_music.py. Each island plays the ferry whistle its own way:
Kiln Sound taps it and gets an exact copy back, the Fold leaves the third note silent, Lantern Deep knocks it
low, and Bellwake plays and sings the whole phrase.
"""
import numpy as np

from audio_cues import bell, click, drop, wood
from audio_dsp import SR, add_loop, band, filt, hall_loop, hz, modal, n_of, ramp, tf_noise, times, tone
from audio_music import BAR, BEAT, CHORDS, add_pad, at, cane, echo, harp, loop, pad, pad_notes


def near(rng, t, spread=0.006):
    """Off the grid by a few milliseconds. add_loop wraps, so a note may start before bar 1."""
    return t + float(np.clip(rng.normal(0, spread), -2 * spread, 2 * spread))


def play(buf, tune, voice, rng, gain, pan=0.0, held=1.0, tail=0.0, spread=0.006, shift=0.0):
    """Plays (bar, beat, length, note, touch) lines with any voice(f, touch, seconds, rng)."""
    for bar, beat, length, name, touch in tune:
        add_loop(buf, voice(hz(name), touch, length * BEAT * held + tail, rng), near(rng, at(bar, beat) + shift, spread), gain, pan)


def bed(buf, rng, harmonics, gain, bars=range(1, 13), attack=1.0, release=1.4, up=1.0):
    """Soft chords under the listed bars. gain may follow the bar number."""
    for bar in bars:
        x = pad(pad_notes((bar - 1) % 12 + 1), BAR - 0.5, rng, harmonics, attack, release)
        add_pad(buf, x, at(bar, 0) - 0.28, gain(bar) if callable(gain) else gain)


def drift(n, rng, rate):
    """Slow random wander between about -1 and 1, for breath and bow pressure."""
    knots = rng.uniform(-1, 1, int(n / SR * rate) + 4)
    return np.interp(np.arange(n) / SR * rate, np.arange(len(knots)), knots)


# --- Kiln Sound --------------------------------------------------------------------------

def bowl(f, vel, seconds, rng):
    """A blown bowl, tapped with a wooden stick. Its rim is not quite round, so the note beats slowly."""
    n = n_of(seconds)
    t60 = float(np.clip(2.3 * (587 / f) ** 0.5, 0.9, 3.4))
    x = modal(n, [(f * 0.9992, 0.62, t60), (f * 1.0016, 0.42, t60 * 0.8), (f * 2.32, 0.20 * vel, t60 * 0.42), (f * 4.25, 0.13 * vel, t60 * 0.18),
                  (f * 6.63, 0.07 * vel, 0.12)], 0.75 - 0.4 * vel)
    return vel * (x + 0.05 * click(n, rng, 2600, 1.6)) * (1 - ramp(times(n), seconds - 0.25, seconds))


def rubbed(f, vel, seconds, rng):
    """Glass harmonica: a wet finger on a turning rim. It speaks late and never quite holds still."""
    n = n_of(seconds + 0.55)
    t = times(n)
    env = ramp(t, 0, 0.26) * (1 - ramp(t, seconds - 0.05, seconds + 0.55))
    turn = 1 + 0.13 * np.sin(2 * np.pi * 4.3 * t + rng.uniform(0, 6)) * ramp(t, 0.15, 0.9) + 0.06 * drift(n, rng, 7)
    body = tone(f * (1 + 0.0012 * drift(n, rng, 3)), n, [1, 0.13, 0.09, 0.03, 0.02])
    skin = tf_noise(n, lambda t, fr: band(fr, f, 0.03) + 0.25 * band(fr, 2.32 * f, 0.03) + 0.018 * band(fr, 4200, 0.6), rng, 2048)
    return vel * (body * turn + 0.32 * skin) * env


# The bowls speak and the rubbed glass repeats them exactly, one bar late, until bar 10. There the copy finds
# its own way down, because the crack is the part worth keeping.
KILN_TUNE = [
    (1, 0, .5, "D5", .80), (1, .5, .5, "A4", .66), (1, 1, 2, "E5", .90),
    (3, 0, .5, "D5", .72), (3, .5, .5, "A4", .60), (3, 1, 2, "F#5", .84),
    (4, 2, 1, "C#5", .55),
    (5, 0, .5, "D5", .80), (5, .5, .5, "A4", .66), (5, 1, 2, "E5", .90),
    (7, 0, .5, "D5", .74), (7, .5, .5, "B4", .62), (7, 1, 2, "F#5", .86),
    (9, 0, .5, "D5", .72), (9, .5, .5, "F#5", .70), (9, 1, 2, "B5", .82),
    (11, 1, 1, "D5", .56), (11, 2, 1, "B4", .52),
]
KILN_COPY = [
    (2, 0, .5, "D5", .62), (2, .5, .5, "A4", .60), (2, 1, 2, "E5", .72),
    (4, 0, .5, "D5", .52), (4, .5, 1.4, "E5", .62),
    (6, 0, .5, "C#5", .60), (6, .5, .5, "A4", .60), (6, 1, 2, "E5", .72),
    (8, 0, .5, "D5", .58), (8, .5, .5, "B4", .58), (8, 1, 2, "G5", .70),
    (10, 0, 1, "A5", .72), (10, 1, 2, "E5", .70), (11, 0, 1, "F#5", .62), (12, 0, 2.2, "E5", .60),
]


@loop("kiln_loop", -21, True)
def kiln_loop(n, rng):
    taps, rim, low = np.zeros((2, n)), np.zeros((2, n)), np.zeros((2, n))
    play(taps, KILN_TUNE, bowl, rng, 0.95, -0.22, tail=1.1)
    play(rim, KILN_COPY, rubbed, rng, 0.40, 0.30, 0.95, spread=0.010, shift=-0.05)
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar, phrase = i + 1, i // 4 + 1
        # small bowls under the tune, struck in threes like cooling glass
        for beat, k in ([(1.5, 1), (2.5, 2)], [(.5, 1), (1.5, 2), (2.5, 1)], [(.5, 0), (1, 2), (1.5, 1), (2.5, 3)])[phrase - 1]:
            if bar != 12 or beat < 1.2:
                add_loop(taps, bowl(hz(inner[min(k, 3)]), rng.uniform(0.30, 0.42), 1.9, rng), near(rng, at(bar, beat), 0.009), 0.62, -0.6 + 0.4 * k)
        # bellows: a big low reed that fills for a bar and empties for a bar
        m = n_of(BAR + 0.5)
        t = times(m)
        full = ramp(t, 0, 1.3) * (1 - ramp(t, BAR - 0.35, BAR + 0.5)) if bar % 2 else ramp(t, 0, 0.45) * (1 - ramp(t, 0.7, BAR + 0.5))
        reed = tone(hz(bass) * (1 + 0.0015 * drift(m, rng, 2)), m, [0.8, 1, 0.75, 0.6, 0.42, 0.32, 0.22, 0.14, 0.1, 0.06])
        add_loop(low, filt(reed, "low", 1100, 1) * full, at(bar, 0) - 0.12, 0.085 if bar % 2 else 0.07, -0.05)
    breath = lambda t: 0.5 - 0.5 * np.cos(2 * np.pi * t / (2 * BAR))
    for c in range(2):
        low[c] += 0.16 * tf_noise(n, lambda t, f: breath(t - 0.1 * c) ** 1.6 * (band(f, 300 + 380 * breath(t), 0.7) + 0.10 * band(f, 2600, 0.7)), rng, 2016, True)
    bed(rim, rng, [1, 0.10, 0.05], lambda b: 0.026 if b > 8 else 0.019, attack=1.2)
    for bar, beat, name, g in [(2, 2.5, "A5", .4), (6, 2.5, "E6", .3), (8, 2, "D6", .35), (12, 2, "C#6", .30)]:
        add_loop(taps, bowl(hz(name), g, 1.6, rng), near(rng, at(bar, beat)), 0.55, 0.65)
    return hall_loop(echo(taps, 1.5 * BEAT, 0.16, 2) + rim + low, 0.42, rng, 2.3, 1.1)


# --- The Fold ----------------------------------------------------------------------------

def windreed(f, vel, seconds, rng):
    """A reed pipe with a cliff for a chest. The wind pushes it a little sharp and lets it sag."""
    n = n_of(seconds + 0.22)
    t = times(n)
    push = drift(n, rng, 5)
    env = ramp(t, 0, 0.055) * (1 - ramp(t, seconds - 0.04, seconds + 0.22)) * (0.88 + 0.12 * push)
    pitch = f * (1 + 0.0022 * push - 0.018 * np.exp(-t / 0.03) - 0.012 * ramp(t, seconds, seconds + 0.22))
    body = tone(pitch, n, [1, 0.52, 0.46 * vel, 0.30 * vel, 0.26 * vel, 0.14 * vel, 0.10 * vel, 0.05])
    air = tf_noise(n, lambda t, fr: band(fr, f, 0.12) + 0.4 * band(fr, 3 * f, 0.2) + 0.06 * band(fr, 3000, 0.8), rng, 1024)
    return vel * (0.62 * body + 0.34 * air) * env


# Two short notes and a held palm. The beat where E5 belongs stays empty every time.
FOLD_TUNE = [
    (1, 0, .5, "D5", .82), (1, .5, .5, "A4", .74),
    (3, 0, .5, "D5", .74), (3, .5, .5, "A4", .68), (3, 2, .5, "B4", .60), (3, 2.5, 1, "A4", .62),
    (5, 0, .5, "D5", .82), (5, .5, .5, "A4", .74),
    (7, 0, .5, "D5", .76), (7, .5, .5, "B4", .70), (7, 2, 1, "A4", .58), (8, 0, 2, "B4", .62),
    (9, 0, .5, "D5", .74), (9, .5, .5, "F#5", .76),
    (10, 2, .5, "D5", .60), (10, 2.5, .5, "B4", .58), (11, 0, 2, "D5", .66),
]
FAR_CALLS = [  # other sails, other cliffs: always after a gap, never on top of the caller
    (2, 1, .5, "D5", .7, -.8), (2, 1.5, .7, "A4", .7, -.8), (6, 0, .5, "C#5", .6, .8), (6, .5, .7, "A4", .6, .8),
    (9, 1.5, .5, "D5", .6, -.8), (9, 2, .8, "F#5", .6, -.8), (10, 0, .5, "D5", .40, .9), (10, .5, .7, "B4", .40, .9),
    (12, 0, .5, "D5", .26, -.9), (12, .5, .8, "A4", .26, -.9),
]


@loop("fold_loop", -22, True)
def fold_loop(n, rng):
    lead, far, low = np.zeros((2, n)), np.zeros((2, n)), np.zeros((2, n))
    play(lead, FOLD_TUNE, windreed, rng, 0.36, 0.06, 0.92, spread=0.008)
    for bar, beat, length, name, vel, side in FAR_CALLS:
        x = filt(windreed(hz(name) * (1 + rng.normal(0, 0.0012)), vel, length * BEAT, rng), "low", 1500, 2)
        add_loop(far, x, near(rng, at(bar, beat), 0.012), 0.26, side)
    # the organ's big pipes sound for one bar and then close, which leaves most of the loop open
    for bar in (1, 5, 9, 10):
        add_pad(low, pad(pad_notes(bar), BAR - 0.45, rng, [1, 0.34, 0.24, 0.10, 0.05], 0.8, 0.8), at(bar, 0) - 0.2, 0.024)
        add_loop(low, 0.05 * windreed(hz(CHORDS[bar - 1][1]) * 2, 0.8, BAR - 0.3, rng), at(bar, 0), 1.0, -0.1)
    # Venn taps two beats and holds up a palm
    for bar in range(1, 12):
        for beat, g in [(0, 1), (.5, .75)] + ([(2, .35), (2.5, .28)] if bar % 4 == 2 else []):
            add_loop(low, wood(n_of(0.2), 392 if beat % 1 else 440, rng, 0.06, 0.25), near(rng, at(bar, beat), 0.004), 0.10 * g, 0.2)
    gust = lambda t, p: (0.5 + 0.5 * np.sin(2 * np.pi * t / 12 + p)) ** 2 * (0.7 + 0.3 * np.sin(2 * np.pi * t / 4 + 2 * p))
    for c in range(2):
        low[c] += 0.036 * tf_noise(n, lambda t, f: gust(t, 1.1 * c) * (band(f, 420 + 500 * gust(t, 1.1 * c), 0.55) + 0.12 * band(f, 2500, 0.8)), rng, 2016, True)
    return hall_loop(lead + low, 0.28, rng, 1.5, 0.7) + hall_loop(far, 1.2, rng, 2.2, 0.9) - 0.65 * far


# --- Lantern Deep ------------------------------------------------------------------------

def brass_key(f, vel, seconds, rng):
    """The eel's keyboard: felt hammer on a thick brass bar over a pipe. Piano-like below, metal on top."""
    n = n_of(seconds)
    t60 = float(np.clip(4.4 * (147 / f) ** 0.5, 1.4, 5.5))
    modes = []
    for h in range(1, 13):
        g = 1 / h ** (1.3 - 0.6 * vel) * (1.0 if h % 7 else 0.2)
        fh = f * h * np.sqrt(1 + 0.0007 * h * h)
        modes += [(fh * 0.9996, 0.6 * g, t60 / (1 + 0.32 * (h - 1))), (fh * 1.0007, 0.4 * g, 0.6 * t60 / (1 + 0.32 * (h - 1)))]
    x = modal(n, modes, 2.0 - 1.2 * vel)
    x += 0.10 * vel * modal(n, [(f * 5.404, 1, 0.5), (f * 8.93, 0.6, 0.25)], 0.4)
    thunk = modal(n, [(172, 1, 0.07), (310, 0.7, 0.05), (640, 0.3, 0.03)], 1.6)
    return vel * (x + 0.10 * thunk) * (1 - ramp(times(n), seconds - 0.35, seconds))


def door_knock(vel, rng, f=220.0):
    n = n_of(0.35)
    x = modal(n, [(f, 1, 0.13), (f * 1.5, 0.7, 0.1), (f * 2.4, 0.6, 0.07), (f * 3.9, 0.4, 0.04), (f * 6.1, 0.2, 0.02)], 0.9)
    return vel * (x + 0.25 * click(n, rng, 1200, 4))


DEEP_TUNE = [
    (1, 0, .5, "D4", .78), (1, .5, .5, "A3", .66), (1, 1, 2, "E4", .88),
    (3, 0, 1, "D4", .66), (3, 1, 2, "F#4", .74), (4, 1, 1, "E4", .58), (4, 2, 1, "C#4", .54),
    (5, 0, .5, "D4", .78), (5, .5, .5, "A3", .66), (5, 1, 2, "E4", .88),
    (6, 2, 1, "C#4", .56), (7, 0, 1.5, "B3", .64), (7, 1.5, .5, "D4", .60), (7, 2, 1, "F#4", .68),
    (8, 0, 2, "E4", .66),
    (9, 0, .5, "D4", .72), (9, .5, .5, "F#4", .70), (9, 1, 2, "A4", .80),
    (10, 0, .5, "A4", .78), (10, .5, .5, "E4", .68), (10, 1, 2, "B4", .86),
    (11, 1, 1, "G4", .60), (11, 2, 1, "F#4", .56), (12, 0, 2, "E4", .60),
]


@loop("deep_loop", -22, True)
def deep_loop(n, rng):
    keys, cave, low = np.zeros((2, n)), np.zeros((2, n)), np.zeros((2, n))
    play(keys, DEEP_TUNE, brass_key, rng, 0.85, -0.08, tail=1.6, spread=0.010)
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar = i + 1
        add_loop(keys, brass_key(hz(bass), 0.62, 4.2, rng), near(rng, at(bar, 0), 0.010), 0.60, -0.25)
        if bar % 2 == 0:  # an answer in the left hand while the tune rests
            for beat, k in [(1.5, 0), (2, 1), (2.5, 2)][:2 if bar in (4, 12) else 3]:
                add_loop(keys, brass_key(hz(inner[k]), 0.34, 2.4, rng), near(rng, at(bar, beat), 0.012), 0.55, 0.28)
    for bar, g in [(4, 1.0), (8, .7), (12, 1.0)]:  # somebody far off knocks the same three notes on a door
        for beat, name in [(0, "D4"), (.5, "A3"), (1, "E4")]:
            add_loop(cave, door_knock(g, rng, hz(name)), near(rng, at(bar, beat), 0.005), 0.26, 0.55)
    for _ in range(30):  # water from the roof, in the notes of the whistle, each with a small echo of its own
        slot, side = rng.integers(0, 144) * BEAT / 4, rng.uniform(-0.9, 0.9)
        f, g = hz(rng.choice(["A5", "D6", "E6", "D5", "A6"])), rng.uniform(0.05, 0.17)
        x = drop(n_of(0.3), f * 0.86, f, 0.008, 0.22) + 0.35 * drop(n_of(0.3), f * 1.9, f * 2.4, 0.01, 0.05)
        for k, h in ((0, 1.0), (1, 0.4), (2, 0.16)):
            add_loop(cave, x * h * g, near(rng, slot + 0.41 * k, 0.012), 1.0, side * (-1) ** k)
    bed(low, rng, [1, 0.5, 0.3, 0.16, 0.08], lambda b: 0.024 if b % 4 != 0 else 0.015, attack=1.3)
    tide = lambda t, p: 0.5 + 0.5 * np.sin(2 * np.pi * t / 8 + p)
    for c in range(2):
        low[c] += 0.05 * tf_noise(n, lambda t, f: (0.25 + 0.75 * tide(t, 0.8 * c) ** 2) * (band(f, 480, 0.8) + 0.10 * band(f, 3400, 0.7)), rng, 2016, True)
    return hall_loop(keys, 0.34, rng, 2.6, 0.8) + hall_loop(cave, 1.1, rng, 3.6, 1.6) + low


# --- Bellwake ----------------------------------------------------------------------------

def bowed(f, vel, seconds, rng, attack=0.085, release=0.16, vib=0.0055, body=1.0, dark=0.0):
    """A bowed string in a wooden box. body moves the box resonances: 1 for a fiddle, 0.5 for a cello, 0.33 for a bass."""
    n = n_of(seconds + release)
    t = times(n)
    press = drift(n, rng, 6)
    pitch = f * (1 + vib * np.sin(2 * np.pi * (5.3 * t + 0.25 * np.sin(1.7 * t)) + rng.uniform(0, 6)) * ramp(t, 0.18, 0.6) + 0.0008 * press - 0.008 * np.exp(-t / 0.025))
    box = lambda fr: 1 / (1 + (fr / 4200) ** 4) * (0.30 + 0.9 * band(fr, 285 * body, 0.28) + 1.0 * band(fr, 500 * body, 0.32) + 0.55 * band(fr, 1150 * body, 0.5) + 0.60 * band(fr, 2700 * body ** 0.5, 0.42))
    x, ph = np.zeros(n), 2 * np.pi * np.cumsum(pitch) / SR
    for h in range(1, int(min(26, 9500 / f)) + 1):
        x += box(h * pitch) / h ** (1.0 + dark + 0.35 * (1 - vel)) * np.sin(h * ph + 0.9 * h * h)
    rosin = tf_noise(n, lambda t, fr: band(fr, 2.6 * f, 0.9) * (0.5 + 1.8 * np.exp(-np.maximum(t, 0) / 0.05)), rng, 512)
    env = ramp(t, 0, attack) * (1 - ramp(t, seconds - 0.03, seconds + release)) * (0.86 + 0.14 * np.sin(np.pi * np.clip(t / seconds, 0, 1)))
    return vel * (x * (1 + 0.05 * press) + 0.045 * rosin) * env


def singer(f, vel, seconds, rng, people=3):
    """A few neighbours on a soft oo. No words, slightly apart in pitch and time."""
    n = n_of(seconds + 0.5)
    t, out = times(n), np.zeros(n)
    for _ in range(people):
        late, cents = rng.uniform(0, 0.05), rng.normal(0, 7)
        pitch = f * 2 ** (cents / 1200) * (1 + 0.006 * np.sin(2 * np.pi * rng.uniform(4.6, 5.8) * t + rng.uniform(0, 6)) * ramp(t, 0.3, 0.8) + 0.002 * drift(n, rng, 4))
        k = rng.uniform(0.94, 1.07)
        oo = lambda fr: 0.06 + band(fr, 370 * k, 0.42) + 0.5 * band(fr, 850 * k, 0.25) + 0.12 * band(fr, 2600 * k, 0.2)
        ph = 2 * np.pi * np.cumsum(pitch) / SR
        for h in range(1, int(min(14, 6000 / f)) + 1):
            out += oo(h * pitch) / h ** 0.8 * np.sin(h * ph + rng.uniform(0, 6)) * ramp(t, late, late + 0.16)
    air = tf_noise(n, lambda t, fr: band(fr, 850, 0.4) + 0.15 * band(fr, 3000, 0.5), rng, 1024)
    return vel * (out / people ** 0.5 + 0.05 * air) * (1 - ramp(t, seconds - 0.08, seconds + 0.5))


BELLWAKE_TUNE = [
    (1, 0, .5, "D5", .78), (1, .5, .5, "A4", .68), (1, 1, 2, "E5", .92),
    (2, 0, 1, "F#5", .74), (2, 1, .5, "D5", .62), (2, 1.5, .5, "B4", .60), (2, 2, 1, "D5", .66),
    (3, 0, .5, "D5", .74), (3, .5, .5, "A4", .64), (3, 1, 1.5, "F#5", .86), (3, 2.5, .5, "E5", .62),
    (4, 0, 1, "E5", .72), (4, 1, 1, "A4", .64), (4, 2, 1, "C#5", .64),
    (5, 0, .5, "D5", .80), (5, .5, .5, "A4", .68), (5, 1, 1.5, "E5", .92), (5, 2.5, .5, "F#5", .68),
    (6, 0, 1, "A5", .82), (6, 1, 1, "E5", .72), (6, 2, 1, "C#5", .66),
    (7, 0, .5, "B4", .66), (7, .5, .5, "D5", .70), (7, 1, 1, "G5", .84), (7, 2, 1, "F#5", .76),
    (8, 0, 1.5, "E5", .76), (8, 1.5, .5, "D5", .60), (8, 2, 1, "B4", .62),
    (9, 0, .5, "D5", .78), (9, .5, .5, "F#5", .76), (9, 1, 2, "B5", .92),
    (10, 0, .5, "A5", .86), (10, .5, .5, "E5", .76), (10, 1, 2, "B5", .94),
    (11, 0, .5, "A5", .78), (11, .5, .5, "F#5", .70), (11, 1, 1, "G5", .76), (11, 2, 1, "F#5", .72),
    (12, 0, 1.5, "E5", .76), (12, 1.5, .5, "D5", .60), (12, 2, 1, "C#5", .66),
]
# second fiddle: moves when the tune holds, a sixth or a third below
BELLWAKE_SECOND = [
    (5, 0, 1, "F#4", .5), (5, 1, 1, "A4", .55), (5, 2, 1, "D5", .5), (6, 0, 1, "C#5", .55), (6, 1, 2, "A4", .55),
    (7, 0, 1, "G4", .5), (7, 1, 1, "B4", .55), (7, 2, 1, "D5", .5), (8, 0, 1.5, "G4", .55), (8, 1.5, 1.5, "F#4", .5),
    (9, 0, 1, "B4", .6), (9, 1, 1, "D5", .62), (9, 2, 1, "F#5", .55), (10, 0, 1, "E5", .6), (10, 1, 1, "D5", .62), (10, 2, 1, "G5", .55),
    (11, 0, 1, "F#5", .6), (11, 1, 1, "D5", .58), (11, 2, 1, "B4", .55), (12, 0, 2, "A4", .58), (12, 2, 1, "G4", .5),
]
BELLWAKE_VOICES = [
    (1, 0, .5, "D4", .7), (1, .5, .5, "A3", .7), (1, 1, 2, "E4", .8), (5, 0, .5, "D4", .7), (5, .5, .5, "A3", .7), (5, 1, 2, "E4", .8),
    (9, 0, 1, "F#4", .7), (9, 1, 2, "D4", .7), (10, 0, .5, "A4", .8), (10, .5, .5, "E4", .7), (10, 1, 2, "B4", .85), (11, 0, 3, "G4", .7), (12, 0, 2, "E4", .7), (12, 2, 1, "C#4", .6),
]


def fiddle(f, vel, seconds, rng):
    return bowed(f, vel, seconds, rng)


def viola(f, vel, seconds, rng):
    return bowed(f, vel, seconds, rng, 0.11, 0.2, 0.005, 0.75, 0.15)


@loop("bellwake_loop", -21, True)
def bellwake_loop(n, rng):
    lead, inner_, low, town = (np.zeros((2, n)) for _ in range(4))
    play(lead, BELLWAKE_TUNE, fiddle, rng, 0.30, 0.10, 0.99, spread=0.007, shift=-0.02)
    play(lead, [q for q in BELLWAKE_TUNE if q[0] in (1, 5, 10)], cane, rng, 0.42, 0.0, tail=0.6)  # the ferry phrase is also plucked
    play(inner_, BELLWAKE_SECOND, viola, rng, 0.20, -0.30, 0.98, spread=0.009, shift=-0.02)
    play(town, BELLWAKE_VOICES, singer, rng, 0.17, 0.35, 0.96, spread=0.012, shift=-0.03)
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar, phrase = i + 1, i // 4 + 1
        soft = [0.52, 0.58, 0.66][phrase - 1]
        add_loop(low, harp(hz(bass), soft * 1.2, 2.6, rng), near(rng, at(bar, 0)), 0.80, -0.08)
        # waltz strum: bass, chord, chord, with a turn into the next phrase
        for beat, g in [(1, 1.0), (2, .82)] + ([(2.5, .55)] if bar % 4 == 0 or phrase == 3 else []):
            chord = inner[:2] + inner[3:] if bar in (4, 12) else inner[:3] if bar in (7, 11) else inner  # no F sharp under a G
            for k, name in enumerate(chord):
                add_loop(low, harp(hz(name), soft * g * rng.uniform(0.66, 0.8), 0.95, rng), near(rng, at(bar, beat) + 0.016 * k, 0.003), 0.40, -0.45 + 0.1 * k)
        if phrase > 1:  # cello under the second and third phrases
            add_loop(low, bowed(hz(bass) * (2 if bass in ("E2", "F#2", "G2") else 1), 0.55, BAR - 0.12, rng, 0.2, 0.25, 0.004, 0.5, 0.3), at(bar, 0) - 0.04, 0.17, -0.18)
    for bar, beat, name, g in [(2, 2.5, "D6", .3), (4, 2.5, "A5", .3), (8, 2.5, "E6", .32), (10, 2.5, "A6", .24)]:
        add_loop(town, bell(hz(name), n_of(2.2), 0.3, 1.8) * (1 - ramp(times(n_of(2.2)), 1.8, 2.2)), near(rng, at(bar, beat)), 0.13 * g, 0.5)
    return hall_loop(lead + inner_ + 0.95 * low + town, 0.30, rng, 1.6, 0.7)


# --- Title -------------------------------------------------------------------------------

TITLE_TUNE = [
    (1, 0, .5, "D5", .72), (1, .5, .5, "A4", .60), (1, 1, 2, "E5", .84),
    (4, 1, 2, "C#5", .46),
    (5, 0, .5, "D5", .70), (5, .5, .5, "A4", .58), (5, 1, 2, "E5", .80),
    (7, 1, 2, "F#5", .60), (8, 2, 1, "B4", .46),
    (9, 0, .5, "D5", .64), (9, .5, .5, "F#5", .62), (9, 1, 2, "A5", .70),
    (11, 1, 1, "F#5", .50), (11, 2, 1, "D5", .46), (12, 0, 3, "E5", .52),
]


@loop("title_loop", -23, True)
def title_loop(n, rng):
    """The whistle on two strings, a bell for its long note, and room for the sea."""
    lead, low = np.zeros((2, n)), np.zeros((2, n))
    play(lead, TITLE_TUNE, cane, rng, 0.95, 0.05, tail=1.6, shift=0.014)  # clear of the seam
    for bar in (1, 5):
        add_loop(lead, bell(hz("E5"), n_of(3.4), 0.3, 3.0) * (1 - ramp(times(n_of(3.4)), 2.6, 3.4)), at(bar, 1), 0.16, 0.3)
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar = i + 1
        add_loop(low, harp(hz(bass), 0.52, 4.2, rng), near(rng, at(bar, 0)), 0.75, -0.1)
        for beat, k in {0: [(2, 1), (2.5, 2)], 1: [(1, 0), (1.5, 1), (2, 2)], 2: [(2, 1)], 3: [(2.5, 1)]}[i % 4]:
            add_loop(low, harp(hz(inner[k]), 0.34, 3.2, rng), near(rng, at(bar, beat), 0.012), 0.6, -0.4 + 0.25 * k)
    bed(low, rng, [1, 0.3, 0.14, 0.05], lambda b: 0.022 if b < 9 else 0.028, attack=1.3)
    return hall_loop(echo(lead, 1.5 * BEAT, 0.22) + low, 0.55, rng, 2.8, 1.0)
