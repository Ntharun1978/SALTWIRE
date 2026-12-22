"""Boss loops, the Registrar's waltz and the ending, on the grid and chord plan of audio_music.py.

The boss loops replace the danger layer. They are mono, percussive and written to sit over a quiet island loop.
"""
import numpy as np

from audio_cues import bell, brass, click, wood
from audio_dsp import SR, add_loop, band, hall_loop, hz, modal, n_of, ramp, tf_noise, times, tone
from audio_islands import (BELLWAKE_SECOND, BELLWAKE_TUNE, bed, bowed, bowl, brass_key, fiddle, near, play, rubbed, singer,
                           viola, windreed)
from audio_music import BAR, BEAT, CHORDS, FLUTE_TUNE, QUAY_TUNE, at, bamboo, cane, drum, echo, flute, harp, loop, shaker

S = 0.25  # one semiquaver in beats


def slat(f, vel, rng, seconds=0.75):
    """Tuned hardwood bar on two ropes, hit with a wrapped stick. The second partial is tuned two octaves up."""
    n = n_of(seconds)
    t60 = float(np.clip(0.55 * (294 / f) ** 0.5, 0.18, 0.8))
    x = modal(n, [(f, 1, t60), (f * 3.98, 0.42 * vel, t60 * 0.32), (f * 9.3, 0.20 * vel, 0.05)], 1.0 - 0.6 * vel)
    return vel * (x + 0.10 * click(n, rng, 1500, 3)) * (1 - ramp(times(n), seconds - 0.15, seconds))


def frame_drum(vel, rng, edge=0.0, f=104.0):
    """Goatskin on a hoop. edge 0 is the open middle, edge 1 a dry finger on the rim."""
    n = n_of(0.8)
    t = times(n)
    x = np.zeros(n)
    bend = 1 + 0.18 * vel * np.exp(-t / 0.03)
    for i, (ratio, mid, rim, t60) in enumerate([(1, 0.8, 0.12, 0.42), (1.59, 0.42, 0.35, 0.3), (2.14, 0.3, 0.5, 0.22), (2.92, 0.22, 0.6, 0.16), (3.6, 0.16, 0.55, 0.12), (5.1, 0.1, 0.5, 0.08), (7.4, 0.06, 0.4, 0.05)]):
        x += (mid * (1 - edge) + rim * edge) * np.sin(2 * np.pi * f * ratio * np.cumsum(bend) / SR + 1.7 * i) * np.exp(-6.908 * t / (t60 * (1 - 0.4 * edge)))
    slap = tf_noise(n, lambda t, fr: band(fr, 700 + 1500 * edge, 0.9) * np.exp(-np.maximum(t, 0) / (0.02 - 0.012 * edge)) * (t > -0.002), rng, 128)
    return vel * (x * ramp(t, 0, 0.002) + (0.9 + 0.7 * edge) * vel * slap) * (1 - ramp(t, 0.6, 0.8))


def bass_bow(f, vel, seconds, rng, attack=0.018):
    return bowed(f, vel, seconds, rng, attack, 0.09, 0.0, 0.42, -0.1)


def low_note(name):
    """Basses sit between F sharp 2 and E3, where a phone can still hear their upper partials."""
    return hz(name) * (2 if name == "E2" else 1)


@loop("boss_mid_loop", -20, False)
def boss_mid_loop(n, rng):
    """A chase on tuned slats. Twelve semiquavers in 3 3 2 2 2 against a drum that keeps the waltz."""
    buf = np.zeros((2, n))
    accents = [1, .34, .4, .9, .34, .4, .8, .36, .74, .36, .84, .44]
    line = [0, 2, 1, 3, 2, 1, 3, 1, 2, 0, 3, 2]
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar, phrase = i + 1, i // 4 + 1
        f0 = low_note(bass)
        for q in range(12):
            if phrase == 1 and q in (1, 4, 7, 9) or bar == 12 and q > 9:
                continue
            k = line[(q + (3 if i % 2 else 0)) % 12]
            k = 3 if bar in (4, 12) and k == 2 else k  # C sharp there, never the fourth
            add_loop(buf, slat(hz(inner[k]), 0.9 * accents[q] * rng.uniform(0.9, 1.06), rng), near(rng, at(bar, q * S), 0.003), 0.70)
            if accents[q] > 0.7 or phrase > 1:  # a second player an octave up, which is the one a phone can hear
                add_loop(buf, slat(hz(inner[k]) * 2, 0.8 * accents[q], rng, 0.5), near(rng, at(bar, q * S), 0.004), 0.46 if phrase < 3 else 0.58)
        beats = [(0, 1, 0), (.75, .4, 1), (1, .5, 1), (1.5, .8, 0), (2, .5, 1), (2.5, .6, 1)]
        if bar % 4 == 0:
            beats = [(0, 1, 0), (.75, .5, 1), (1.5, .8, 0), (2, .55, 1), (2.25, .5, 1), (2.5, .75, 0), (2.75, .6, 1)]
        for beat, vel, edge in beats:
            add_loop(buf, frame_drum(vel * rng.uniform(0.94, 1.04), rng, 0.85 * edge), near(rng, at(bar, beat), 0.003), 0.62)
        # short bows on the root and fifth, leaning on the 3 3 2 2 2
        for q, up, g in [(0, 1, 1), (3, 1, .7), (6, 1.5, .85), (8, 1, .6), (10, 1.5, .75)]:
            add_loop(buf, bass_bow(f0 * (up if bass != "D3" or up == 1 else 0.75), 0.8 * g, 0.15 if q else 0.26, rng), near(rng, at(bar, q * S), 0.004), 0.19)
    for bar, notes in [(1, ("D4", "A3", "E4")), (5, ("D4", "A3", "E4")), (9, ("D4", "F#4", "B4")), (10, ("A4", "E4", "B4"))]:  # the whistle, hidden in the slats
        for beat, name in zip((0, .5, 1), notes):
            for up in (1, 2):
                add_loop(buf, slat(hz(name) * up, 0.95, rng, 0.9), near(rng, at(bar, beat), 0.003), 0.42 / up ** 0.5)
    for i in range(12):
        for q in (2, 5, 8, 11):
            add_loop(buf, shaker(0.5, rng, 0.08, 5200), near(rng, at(i + 1, q * S), 0.003), 0.22)
    return hall_loop(buf, 0.18, rng, 0.9, 0.4)


@loop("boss_guardian_loop", -19.5, False)
def boss_guardian_loop(n, rng):
    """Heavier and wider: two strides across every bar of three, with a long bowed whistle underneath."""
    buf = np.zeros((2, n))
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar, phrase = i + 1, i // 4 + 1
        f0 = low_note(bass)
        strides = [(0, 1.0), (1.5, .86)] + ([(2.5, .5)] if bar % 2 else [(1, .42), (2.25, .5), (2.75, .55)])
        if bar % 4 == 0:
            strides = [(0, 1.0), (.75, .6), (1.5, .9), (2, .62), (2.25, .55), (2.5, .85), (2.75, .7)]
        for beat, vel in strides:
            add_loop(buf, drum(vel * rng.uniform(0.95, 1.03), rng, 65.4), near(rng, at(bar, beat), 0.003), 0.95)
        for q in range(12):  # hoop and rim keep the semiquavers moving
            g = [.0, .3, .42, .7, .3, .42, .0, .3, .42, .7, .34, .5][q]
            if g and not (phrase == 1 and q % 3 == 1):
                add_loop(buf, frame_drum(g * rng.uniform(0.9, 1.05), rng, 1.0, 130), near(rng, at(bar, q * S), 0.003), 0.36)
        # bass digs in on the stride, then answers in quavers
        for beat, length, up, g in [(0, .62, 1, 1), (.75, .3, 1, .55), (1.5, .62, 1.5, .9), (2.25, .22, 1, .5), (2.5, .3, 1, .65)]:
            add_loop(buf, bass_bow(f0 * (up if bass != "D3" or up == 1 else 0.75), 0.9 * g, length * BEAT, rng, 0.03), near(rng, at(bar, beat), 0.004), 0.25)
        for q, k in [(0, 0), (2, 1), (4, 3), (6, 0), (8, 3), (10, 1)] if phrase < 3 else [(0, 0), (1, 1), (3, 3), (4, 1), (6, 0), (7, 1), (9, 3), (10, 1)]:
            add_loop(buf, slat(hz(inner[k]), 0.62 if q % 6 else 0.9, rng), near(rng, at(bar, q * S), 0.003), 0.56)
            if phrase > 1:
                add_loop(buf, slat(2 * hz(inner[k]), 0.55 if q % 6 else 0.8, rng, 0.5), near(rng, at(bar, q * S), 0.004), 0.36)
    # D, A, E at a quarter of the ferry's speed, on a cello and its octave
    whistle = [(1, 0, 1.5, "D4", .8), (1, 1.5, 1.5, "A3", .75), (2, 0, 3, "D4", .7), (3, 0, 1.5, "D4", .75), (3, 1.5, 1.5, "F#4", .8), (4, 0, 3, "E4", .85),
               (5, 0, 1.5, "D4", .85), (5, 1.5, 1.5, "A3", .8), (6, 0, 3, "E4", .95), (7, 0, 1.5, "D4", .8), (7, 1.5, 1.5, "B3", .8), (8, 0, 3, "E4", .85),
               (9, 0, 1.5, "D4", .9), (9, 1.5, 1.5, "F#4", .9), (10, 0, 3, "B4", 1.0), (11, 0, 1.5, "A4", .9), (11, 1.5, 1.5, "F#4", .85), (12, 0, 3, "E4", .95)]
    play(buf, whistle, lambda f, v, s, r: bowed(f, v, s, r, 0.14, 0.2, 0.005, 0.5), rng, 0.20, held=0.98)
    play(buf, [q for q in whistle if q[0] > 4], lambda f, v, s, r: bowed(2 * f, v, s, r, 0.16, 0.2, 0.006, 0.8), rng, 0.09, held=0.98)
    return hall_loop(buf, 0.22, rng, 1.4, 0.5)


def pawl(vel, rng, heavy=False):
    """One tooth of the sorting wheel: a brass pawl dropping on oak."""
    n = n_of(0.16)
    x = 0.8 * brass(n, 1240 if not heavy else 830, 0.8, 0.022) + 0.7 * wood(n, 640 if not heavy else 410, rng, 0.03, 0.8) + 0.5 * click(n, rng, 3400, 1.3)
    return vel * x


def tine(f, vel, seconds, rng):
    """Musical-box comb, one tooth slightly bent."""
    n = n_of(seconds)
    t60 = float(np.clip(1.5 * (587 / f) ** 0.6, 0.5, 2.4))
    x = modal(n, [(f, 1, t60), (f * 1.0045, 0.45, t60 * 0.8), (f * 2.0, 0.10, t60 * 0.5), (f * 5.9, 0.22 * vel, 0.14), (f * 11.2, 0.10 * vel, 0.05)], 0.3)
    return vel * (x + 0.06 * click(n, rng, 5200, 1)) * (1 - ramp(times(n), seconds - 0.2, seconds))


# The whistle as the Registrar reads it: each long note is first tried a semitone low, then corrected.
REGISTRAR_TUNE = [
    (1, 0, .5, "D5", .80), (1, .5, .5, "A4", .70), (1, 1.25, 1.75, "E5", .86),
    (2, 1, 1, "D5", .60), (2, 2, 1, "B4", .60),
    (3, 0, .5, "D5", .76), (3, .5, .5, "A4", .66), (3, 1.25, 1.75, "F#5", .84),
    (4, 1, 1, "E5", .60), (4, 2, 1, "C#5", .62),
    (5, 0, .5, "D5", .80), (5, .5, .5, "A4", .70), (5, 1.25, 1.75, "E5", .86),
    (6, 0, 1, "C#5", .62), (6, 1, 1, "E5", .66), (6, 2, 1, "A4", .60),
    (7, 0, .5, "D5", .76), (7, .5, .5, "B4", .68), (7, 1.25, 1.75, "F#5", .84),
    (8, 1, 1, "D5", .60), (8, 2, 1, "B4", .60),
    (9, 0, .5, "D5", .78), (9, .5, .5, "F#5", .74), (9, 1.25, 1.75, "B5", .86),
    (10, 0, .5, "A5", .80), (10, .5, .5, "E5", .74), (10, 1.25, 1.75, "B5", .88),
    (11, 0, 1, "A5", .66), (11, 1, 1, "F#5", .64), (11, 2, 1, "D5", .60),
    (12, 0, 2, "E5", .66), (12, 2, 1, "C#5", .56),
]
ALMOST = [(1, "D#5"), (3, "F5"), (5, "D#5"), (7, "F5"), (9, "A#5"), (10, "A#5")]


@loop("registrar_loop", -20.5, True)
def registrar_loop(n, rng):
    """The sorting wheel is the drummer. Over it, a waltz that smiles too long."""
    wheel, box, low = np.zeros((2, n)), np.zeros((2, n)), np.zeros((2, n))
    play(box, REGISTRAR_TUNE, tine, rng, 0.80, 0.12, tail=1.0, spread=0.004)
    for bar, name in ALMOST:
        add_loop(box, tine(hz(name), 0.55, 0.5, rng) * np.exp(-times(n_of(0.5)) / 0.10), at(bar, 1), 0.72, 0.12)
    for i, (_, bass, inner) in enumerate(CHORDS):
        bar, phrase = i + 1, i // 4 + 1
        for q in range(12):
            g = [1, .30, .42, .34, .66, .30, .42, .34, .66, .30, .46, .40][q]
            add_loop(wheel, pawl(g * rng.uniform(0.9, 1.05), rng, q == 0), near(rng, at(bar, q * S), 0.0015), 0.40, -0.35 + 0.7 * (q % 12) / 11)
        if bar % 4 == 0:  # the wheel overruns and is caught
            for q in range(6):
                add_loop(wheel, pawl(0.5 - 0.05 * q, rng), at(bar, 2 + q / 6), 0.36, 0.4 - 0.15 * q)
        add_loop(low, bass_bow(low_note(bass), 0.8, 0.5, rng, 0.03), near(rng, at(bar, 0), 0.004), 0.26, -0.1)
        add_loop(low, frame_drum(0.7, rng, 0.0, 87), at(bar, 0), 0.40)
        for beat, g in ((1, .75), (2, .6)):
            for k in (1, 3) if bar in (4, 12) else (1, 2):
                add_loop(low, tine(hz(inner[k]), g, 0.7, rng) * np.exp(-times(n_of(0.7)) / 0.16), near(rng, at(bar, beat), 0.003), 0.40, -0.5 + 0.3 * k)
                add_loop(low, bowed(hz(inner[k]), g, 0.10, rng, 0.012, 0.09, 0.0, 0.75), near(rng, at(bar, beat), 0.004), 0.13, 0.5 - 0.3 * k)
        if phrase > 1 and bar % 2 == 0:  # one long string that leans on the next chord from a semitone away
            m = n_of(BAR + 0.4)
            t = times(m)
            f = hz(inner[1]) * 2 ** (-0.9 * ramp(t, 0.9, BAR) / 12)
            add_loop(low, tone(f * (1 + 0.004 * np.sin(2 * np.pi * 5 * t)), m, [1, .6, .45, .3, .2, .12]) * ramp(t, 0.2, 1.4) * (1 - ramp(t, BAR - 0.1, BAR + 0.4)), at(bar, 0), 0.032, 0.55)
    return hall_loop(2.0 * wheel + echo(box, 1.5 * BEAT, 0.12, 2) + low, 0.28, rng, 1.5, 0.7)


@loop("ending_loop", -20.5, True)
def ending_loop(n, rng):
    """24 bars. Every island brings its own instrument to the same tune, then they play it together."""
    lead, warm, low, far = (np.zeros((2, n)) for _ in range(4))
    some = lambda tune, bars, up=0: [(b + up, *rest) for b, *rest in tune if b in bars]
    # first twelve: Quay plucks, Rainroot answers on the flute, Bellwake's fiddle takes over
    play(lead, some(QUAY_TUNE, (1, 2, 3, 4)), cane, rng, 0.80, 0.0, tail=0.6)
    play(lead, some(FLUTE_TUNE, (3, 4)), flute, rng, 0.14, 0.35, 0.94)
    play(lead, some(QUAY_TUNE, (5, 6)), flute, rng, 0.32, 0.25, 0.94)
    play(lead, some(QUAY_TUNE, (7, 8)), flute, rng, 0.32, 0.25, 0.94)
    play(lead, some(BELLWAKE_TUNE, (9, 10, 11, 12)), fiddle, rng, 0.27, 0.05, 0.99, shift=-0.02)
    play(warm, some(BELLWAKE_SECOND, (9, 10, 11, 12)), viola, rng, 0.17, -0.35, 0.98, shift=-0.02)
    for bar, beat, name, vel in [(5, .5, "A4", .5), (5, 1, "E5", .6), (5, 2, "D5", .45), (6, 1.5, "E5", .5), (6, 2.5, "C#5", .45), (8, 1, "B4", .5), (8, 1.5, "D5", .5), (8, 2.5, "E5", .45)]:
        add_loop(low, bamboo(hz(name), vel, 1.4, rng), near(rng, at(bar, beat)), 0.55, -0.5)
    # second twelve: fiddle and plucked reed carry the tune, the others weave round it
    play(lead, some(BELLWAKE_TUNE, range(1, 13), 12), fiddle, rng, 0.31, 0.08, 0.99, shift=-0.02)
    play(lead, some(BELLWAKE_TUNE, (1, 3, 5, 9, 10), 12), cane, rng, 0.52, -0.05, tail=0.6)
    play(warm, some(BELLWAKE_SECOND, range(5, 13), 12), viola, rng, 0.20, -0.35, 0.98, shift=-0.02)
    play(warm, some(BELLWAKE_TUNE, (9, 10, 11, 12), 12), flute, rng, 0.17, 0.40, 0.96)
    voices = [(13, 0, .5, "D4", .8), (13, .5, .5, "A3", .7), (13, 1, 2, "E4", .85), (14, 0, 3, "D4", .7), (15, 0, 3, "F#4", .7), (16, 0, 2, "E4", .7), (16, 2, 1, "C#4", .6),
              (17, 0, .5, "D4", .8), (17, .5, .5, "A3", .7), (17, 1, 2, "E4", .85), (18, 0, 3, "C#4", .7), (19, 0, 3, "D4", .7), (20, 0, 3, "G4", .7),
              (21, 0, 1, "F#4", .8), (21, 1, 2, "D4", .8), (22, 0, .5, "A4", .9), (22, .5, .5, "E4", .8), (22, 1, 2, "B4", .95), (23, 0, 3, "G4", .8), (24, 0, 2, "E4", .75), (24, 2, 1, "C#4", .6)]
    play(warm, voices, lambda f, v, s, r: singer(f, v, s, r, 5), rng, 0.15, 0.25, 0.97, spread=0.012, shift=-0.03)
    for bar, beat, name in [(14, 1, "D5"), (14, 1.5, "A4"), (14, 2, "E5"), (18, 1, "C#5"), (18, 1.5, "A4"), (18, 2, "E5")]:  # the Fold calls back, whole at last
        add_loop(far, windreed(hz(name), 0.6, 1.0 if beat == 2 else 0.3, rng), near(rng, at(bar, beat), 0.01), 0.13, -0.8)
    for bar, beat, name, g in [(2, 1, "D6", .4), (4, 1, "A5", .4), (6, 2, "A5", .4), (10, 1, "E6", .4), (12, 1, "A5", .4), (16, 1, "A5", .5), (16, 2, "E6", .4), (20, 1.5, "D6", .5), (22, 1.5, "E6", .5), (22, 2, "A6", .35), (24, 1, "A5", .4)]:
        add_loop(far, bowl(hz(name), g, 2.2, rng), near(rng, at(bar, beat)), 0.34, 0.6)
    for bar in (17, 21):
        add_loop(far, rubbed(hz("A5"), 0.6, 2 * BAR, rng), at(bar, 0), 0.09, 0.7)
    for i in range(24):
        _, bass, inner = CHORDS[i % 12]
        bar, part = i + 1, i // 4 + 1
        soft = [0.46, 0.50, 0.55, 0.58, 0.62, 0.68][part - 1]
        add_loop(low, harp(hz(bass), soft * 1.2, 3.2, rng), near(rng, at(bar, 0)), 0.76, -0.08)
        ks = {3: (1, 3), 11: (1, 3), 6: (0, 1, 2), 10: (0, 1, 2)}.get(i % 12, (0, 1, 2, 3))
        if part < 3:
            for q, k in enumerate((ks * 2)[:4]):
                add_loop(low, harp(hz(inner[k]), soft * 0.72, 2.2, rng), near(rng, at(bar, 1 + q / 2), 0.008), 0.56, -0.45 + 0.15 * k)
        else:
            for beat, g in [(1, 1.0), (2, .82)] + ([(2.5, .5)] if part > 4 or bar % 4 == 0 else []):
                for k in ks:
                    add_loop(low, harp(hz(inner[k]), soft * g * rng.uniform(0.62, 0.76), 1.0, rng), near(rng, at(bar, beat) + 0.016 * k, 0.003), 0.38, -0.45 + 0.1 * k)
            add_loop(low, bowed(low_note(bass) * (2 if bass in ("F#2", "G2") else 1), 0.6, BAR - 0.1, rng, 0.2, 0.25, 0.004, 0.5, 0.3), at(bar, 0) - 0.04, 0.16, -0.18)
        if part > 3:
            add_loop(low, brass_key(hz(bass), 0.42, 3.0, rng), near(rng, at(bar, 0), 0.008), 0.34, 0.2)
            add_loop(low, frame_drum(0.42, rng, 0.0), near(rng, at(bar, 0), 0.004), 0.40, 0.1)
            for beat in (1, 2):
                add_loop(low, frame_drum(0.30, rng, 0.9), near(rng, at(bar, beat), 0.004), 0.30, 0.1)
    bed(warm, rng, [1, 0.40, 0.18, 0.08], lambda b: 0.018 if b < 13 else 0.013, bars=range(1, 25))
    for i, name in enumerate(["D6", "A5", "E6"]):  # three lamps going up before the last line
        add_loop(far, bell(hz(name), n_of(2.6), 0.4, 2.2) * (1 - ramp(times(n_of(2.6)), 2.1, 2.6)), at(20, 2) + i * BEAT / 2, 0.055, 0.5 - 0.3 * i)
    return hall_loop(lead + warm + 0.95 * low, 0.32, rng, 1.8, 0.8) + hall_loop(far, 0.9, rng, 2.8, 1.2)
