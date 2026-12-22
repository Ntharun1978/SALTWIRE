"""One-shot cues for Lantern Deep: shutters, the tide, the Eel's piano and the Inward Light's iris."""
import numpy as np

from audio_cues import bell, brass, click, cue, drop, wood
from audio_dsp import add, band, grains, hz, lerp_exp, modal, n_of, pluck, ramp, room, stick_slip, tf_noise, times, tone


def piano(f, n, bright=0.5, ring=1.2):
    """A damp upright: a hammer, two close strings and a dull body."""
    modes = []
    for k in range(1, 9):
        g = bright ** (k - 1) / (1 + 0.15 * k)
        stretch = f * k * (1 + 0.0004 * k * k)
        modes += [(stretch, g, ring / k ** 0.6), (stretch * 1.0012, g * 0.6, ring * 0.8 / k ** 0.6)]
    return modal(n, modes, 1.2)


@cue("knock", -20)
def knock(n, rng):
    x = np.zeros(n)
    for at, f, g in [(0.0, 420, 0.9), (0.13, 432, 0.7), (0.29, 405, 1.0)]:
        add(x, wood(n, f, rng, 0.07, 0.7) + 0.5 * drop(n, 190, 120, 0.01, 0.08), at, g)
    return room(x, 0.3, rng, 0.5)


@cue("shutter_bar", -20)
def shutter_bar(n, rng):
    x = 0.5 * wood(n, 610, rng, 0.05, 0.6)
    add(x, wood(n, 250, rng, 0.12, 0.8) + 0.4 * brass(n, 520, 0.6, 0.05), 0.09, 1.1)
    return room(x, 0.25, rng, 0.4)


@cue("shutter_palm", -20)
def shutter_palm(n, rng):
    x = np.zeros(n)
    for i in range(5):
        add(x, wood(n, 700 + 60 * i, rng, 0.03, 0.6), 0.03 + 0.045 * i, 0.4)
    for name, at, g in [("A5", 0.2, 0.5), ("D6", 0.27, 0.6), ("F#6", 0.33, 0.35)]:
        add(x, bell(hz(name), n, 0.5, 1.0), at, g)
    return room(x, 0.35, rng, 0.7)


@cue("tell_tide", -21)
def tell_tide(n, rng):
    t = times(n)
    u = t / t[-1]
    wash = tf_noise(n, lambda t, f: band(f, lerp_exp(260, 900, np.clip(t / 3.0, 0, 1)), 0.9) * ramp(t, 0.0, 2.6) * (1 - ramp(t, 2.85, 3.0)), rng, 1024)
    ev, at = [], 0.05
    while at < 2.85:
        f = rng.uniform(900, 2600)
        ev.append((at, 0.3 + 0.7 * at / 3.0, [(f, 1, 0.02), (f * 1.7, 0.5, 0.01)]))
        at += rng.exponential(1 / (5 + 14 * at / 3.0))
    low = tone(lerp_exp(70, 140, u), n, [1, 0.6, 0.3]) * ramp(t, 0.3, 2.8) * (1 - ramp(t, 2.85, 3.0))
    return room(0.8 * wash + 0.6 * grains(n, ev, rng) + 0.12 * low, 0.35, rng, 0.9)


@cue("tell_ripple", -19)
def tell_ripple(n, rng):
    x = np.zeros(n)
    names = ["D4", "E4", "F#4", "A4", "B4", "D5", "E5", "F#5", "A5", "B5", "D6"]
    for i, name in enumerate(names):
        at = 1.28 * (i / len(names)) ** 0.8
        add(x, piano(hz(name), n, 0.45, 0.5), at, 0.5 + 0.05 * i)
        add(x, drop(n, 300 + 40 * i, 620 + 70 * i, 0.03, 0.09), at + 0.03, 0.35)
    add(x, wood(n, 300, rng, 0.08, 0.9), 1.36, 0.9)
    return room(x, 0.3, rng, 0.5)


@cue("tell_key", -21)
def tell_key(n, rng):
    x = piano(hz("B3"), n, 0.6, 1.1) + 0.6 * piano(hz("F5"), n, 0.4, 0.6) + 0.2 * click(n, rng, 1600)
    return room(x, 0.3, rng, 0.5)


@cue("tell_beam", -19)
def tell_beam(n, rng):
    t = times(n)
    u = t / t[-1]
    f = lerp_exp(330, 1320, u ** 1.4)
    glass = tone(f * (1 + 0.004 * np.sin(2 * np.pi * 7 * t)), n, [1, 0.12, 0.3, 0.05, 0.12]) * ramp(t, 0.05, 1.5) * (1 - ramp(t, 1.72, 1.79))
    blades = stick_slip(n, lambda u: 9 + 30 * u, lambda u: 0.4 + 0.6 * u, [(1900, 1, 0.012), (3300, 0.6, 0.008), (720, 0.5, 0.02)], rng, 0.12)
    x = 0.4 * glass + 0.6 * blades
    add(x, brass(n, 900, 1.0, 0.1) + click(n, rng, 4200), 1.7, 0.9)
    return room(x, 0.25, rng, 0.6)


@cue("tell_claw", -19)
def tell_claw(n, rng):
    t = times(n)
    x = stick_slip(n, lambda u: 11 + 34 * u, lambda u: (0.5 + 0.5 * u) * (1 - ramp(np.array(u), 0.93, 1.0)), [(140, 1, 0.08), (330, 0.8, 0.05), (870, 0.6, 0.02), (1700, 0.3, 0.01)], rng, 0.2)
    x += 0.12 * tone(lerp_exp(60, 120, t / t[-1]), n, [0.6, 1, 0.7, 0.4]) * ramp(t, 0.1, 1.1) * (1 - ramp(t, 1.28, 1.38))
    add(x, wood(n, 190, rng, 0.1, 0.9), 1.28, 0.9)
    return room(x, 0.25, rng, 0.5)


@cue("tell_scan", -20)
def tell_scan(n, rng):
    t = times(n)
    u = t / t[-1]
    a = tone(lerp_exp(880, 1175, u), n, [1, 0.08, 0.2])
    b = tone(lerp_exp(1760, 1200, u), n, [1, 0.08, 0.1])
    wet = 1 + 0.35 * np.sin(2 * np.pi * np.cumsum(5 + 14 * u) / 44100)
    x = (a + 0.8 * b) * wet * ramp(t, 0, 0.25) * (1 - ramp(t, 1.32, 1.39))
    add(x, bell(hz("D6"), n, 0.6, 0.3), 1.3, 0.8)
    return room(x, 0.3, rng, 0.6)
