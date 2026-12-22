"""One-shot cues for Kiln Sound and the Fold: paper, drums, glass, steam, bellows, wind, hooves and horns.

A warning rises (or falls, when something dives) for exactly as long as the attack it announces in data/enemies.json
and data/bosses.json, and it ends quietly so the hit has room.
"""
import numpy as np

from audio_cues import brass, click, cue, wood
from audio_dsp import (SR, add, band, filt, grains, hz, lerp_exp, modal, n_of, ramp, room, stick_slip, tf_noise, times, tone)
from audio_islands import bowl, drift, rubbed, windreed


def puff(n, rng, centre, width, tau, at=0.0, win=128):
    """Noise that starts at once and dies away."""
    return tf_noise(n, lambda t, f: band(f, centre, width) * np.exp(-np.maximum(t - at, 0) / tau) * (t > at - 0.002), rng, win)


def hide(n, f, ring=0.5, thump=0.25):
    """Struck skin whose upper modes carry it on a phone."""
    t = times(n)
    bend = 1 + thump * np.exp(-t / 0.035)
    x = np.zeros(n)
    for i, (ratio, level, t60) in enumerate([(1, .6, 1), (1.59, .55, .7), (2.14, .5, .58), (2.65, .45, .48), (3.16, .42, .4), (4.06, .4, .34), (5.4, .36, .28), (7.3, .3, .2)]):
        x += level * np.sin(2 * np.pi * f * ratio * np.cumsum(bend) / SR + 2.1 * i) * np.exp(-6.908 * t / (t60 * ring))
    return x * ramp(t, 0, 0.002)


# --- Misprints and drummers --------------------------------------------------------------

@cue("paper_fold", -26)
def paper_fold(n, rng):
    x = np.zeros(n)
    for at, f, g in [(0.0, 2400, 0.8), (0.15, 3300, 1.0)]:
        crease = tf_noise(n, lambda t, fr: band(fr, lerp_exp(f * 0.6, f * 1.6, t / 0.09), 0.5) * ramp(t, 0, 0.05) * (1 - ramp(t, 0.075, 0.1)), rng, 256)
        add(x, crease, at, g)
        add(x, click(n, rng, f * 1.1, 2.0) + 0.5 * modal(n, [(f * 0.28, 1, 0.03), (f * 0.5, .6, 0.02)], 0.4), at + 0.088, 0.9 * g)
    add(x, modal(n, [(210, 1, 0.07), (430, .8, 0.05), (900, .4, 0.03)], 1.2) + 0.5 * puff(n, rng, 1300, 0.9, 0.018), 0.315, 0.8)
    return room(x, 0.08, rng, 0.2)


@cue("drum_mallet", -20)
def drum_mallet(n, rng):
    x = np.zeros(n)
    for at in (0.0, 0.16):  # sticks knocked together overhead
        add(x, wood(n, 690, rng, 0.07, 0.8) + 0.6 * wood(n, 1040, rng, 0.05, 0.8), at, 0.75)
    t = 0.34
    while t < 1.12:  # then a roll that closes up and climbs
        u = (t - 0.34) / 0.8
        m = n_of(0.3)
        add(x, hide(m, lerp_exp(92, 168, u), 0.22, 0.1) + 0.7 * puff(m, rng, 900 + 900 * u, 0.8, 0.010), t, 0.16 + 0.62 * u ** 1.3)
        t += rng.uniform(0.95, 1.05) * lerp_exp(0.105, 0.045, u)
    return room(x, 0.16, rng, 0.35) * (1 - ramp(times(n), 1.15, 1.2))


@cue("drum_ring", -17.5)
def drum_ring(n, rng):
    x = 1.0 * hide(n, 74, 0.75, 0.45) + 1.6 * puff(n, rng, 850, 1.1, 0.018)
    # the ring leaves as a hoop of gravel running away from the drum
    hoop = tf_noise(n, lambda t, f: band(f, lerp_exp(2600, 700, t / 0.8), 0.55) * ramp(t, 0.03, 0.12) * np.exp(-np.maximum(t - 0.1, 0) / 0.28) * (0.65 + 0.35 * np.sin(2 * np.pi * 17 * t)), rng, 256)
    return room(x + 0.55 * hoop, 0.22, rng, 0.6)


# --- Glass and heat ----------------------------------------------------------------------

@cue("glass_hum", -23)
def glass_hum(n, rng):
    x = np.zeros(n)
    for name, length, at, g in [("A4", 1.25, 0.0, .9), ("E5", .95, .3, .3), ("A5", .7, .5, .16)]:
        add(x, rubbed(hz(name), 1.0, length, rng), at, g)
    return room(x, 0.3, rng, 0.9, 0.5) * (1 - ramp(times(n), 1.55, 1.8))


@cue("glass_break", -19.5)
def glass_break(n, rng):
    x = 0.7 * bowl(hz("B4"), 0.9, n / SR, rng) * np.exp(-times(n) / 0.05)  # rings once, then cannot
    x += 0.7 * puff(n, rng, 4200, 0.9, 0.022)
    ev = []
    for t in np.sort(rng.beta(1.0, 3.2, 64)) * 0.72:
        f = np.exp(rng.uniform(np.log(1500), np.log(6800)))
        q = rng.uniform(0.03, 0.14) * (3000 / f) ** 0.4
        ev.append((0.004 + t, rng.uniform(0.15, 1.0) * (1 - t) ** 1.8, [(f, 1, q), (f * 2.32, .4, q * 0.5), (f * 4.25, .15, q * 0.3)]))
    for i, at in enumerate([0.50, 0.62, 0.70, 0.755]):  # one shard spins to rest
        ev.append((at, 0.35 - 0.06 * i, [(2210, 1, 0.09), (5130, .5, 0.05)]))
    return room(x + 0.55 * grains(n, ev, rng), 0.14, rng, 0.4, 0.25)


@cue("steam_hiss", -22)
def steam_hiss(n, rng):
    env = lambda t: ramp(t, 0, 0.05) * (0.35 + 0.65 * np.exp(-np.maximum(t - 0.08, 0) / 0.30)) * (1 - ramp(t, 0.75, 1.18))
    jet = tf_noise(n, lambda t, f: env(t) * (band(f, lerp_exp(4600, 2900, t / 1.1), 0.55) + 0.5 * band(f, 1300, 0.6)), rng, 512)
    whistle = tone(lerp_exp(1650, 1240, times(n) / 1.1) * (1 + 0.01 * drift(n, rng, 20)), n, [1, .2]) * env(times(n))
    x = jet + 0.05 * whistle
    add(x, brass(n, 730, 0.8, 0.07) + 0.5 * wood(n, 390, rng, 0.05), 0.0, 0.5)
    return room(x, 0.12, rng, 0.35)


@cue("hot_glass", -20.5)
def hot_glass(n, rng):
    u = times(n) / 2.0
    hiss = tf_noise(n, lambda t, f: band(f, lerp_exp(1500, 5200, t / 2.0), 0.6) * (0.10 + 0.90 * ramp(t, 0, 1.9) ** 1.4) * ramp(t, 0, 0.08) * (1 - ramp(t, 1.94, 2.0)), rng, 512)
    ev, t = [], 0.05
    while t < 1.92:
        k = t / 2.0
        f = lerp_exp(1500, 3900, k) * np.exp(rng.normal(0, 0.25))
        ev.append((t, (0.3 + 0.7 * k) * rng.uniform(0.4, 1), [(f, 1, 0.03), (f * 2.32, .5, 0.015)]))
        t += rng.exponential(1 / (5 + 34 * k ** 1.5))
    sing = tone(lerp_exp(620, 1180, u ** 1.4) * (1 + 0.003 * drift(n, rng, 9)), n, [1, 0, .3]) * u ** 1.6 * (1 - ramp(times(n), 1.9, 2.0))
    return room(0.55 * hiss + 0.6 * grains(n, ev, rng) + 0.12 * sing, 0.1, rng, 0.3)


@cue("bellows_in", -20)
def bellows_in(n, rng):
    breath = tf_noise(n, lambda t, f: (band(f, lerp_exp(330, 1500, t / 1.5), 0.55) + 0.3 * band(f, lerp_exp(900, 3600, t / 1.5), 0.5)) * (0.15 + 0.85 * ramp(t, 0, 1.45)) * ramp(t, 0, 0.12) * (1 - ramp(t, 1.50, 1.58)), rng, 512)
    leather = stick_slip(n, lambda u: 14 + 26 * u, lambda u: (0.35 + 0.65 * u) * (u < 0.93), [(210, 1, .05), (430, .9, .04), (760, .7, .028), (1350, .4, .016)], rng, 0.3, lambda u: 0.8 + 0.6 * u)
    t = times(n)
    throat = tone(lerp_exp(98, 196, (t / 1.55) ** 1.2) * (1 + 0.01 * drift(n, rng, 8)), n, [.5, 1, .9, .7, .5, .4, .3, .2, .12]) * ramp(t, 0.1, 1.45) * (1 - ramp(t, 1.5, 1.58))
    x = 0.8 * breath + 0.35 * leather + 0.13 * throat
    add(x, wood(n, 470, rng, 0.05, 0.8), 1.5, 0.5)  # the valve shuts
    return room(x, 0.14, rng, 0.4)


@cue("flame_fan", -18)
def flame_fan(n, rng):
    lick = 0.72 + 0.28 * drift(n, rng, 23)
    sweep = lambda t: ramp(t, 0, 0.10) * (0.22 + 0.78 * np.exp(-0.5 * ((t - 0.55) / 0.26) ** 2)) * (1 - ramp(t, 0.95, 1.36))
    roar = tf_noise(n, lambda t, f: sweep(t) * (band(f, 420 + 700 * np.exp(-0.5 * ((t - 0.55) / 0.25) ** 2), 0.85) + 0.22 * band(f, 3000, 0.8)), rng, 512)
    low = filt(rng.standard_normal(n), "low", 24) * 14
    rumble = tone(118 * (1 + 0.05 * np.clip(low, -2, 2)), n, [.6, 1, .8, .6, .4, .3, .2]) * sweep(times(n))
    ev = [(t, rng.uniform(.3, 1), [(np.exp(rng.uniform(6.6, 8.2)), 1, .012)]) for t in rng.uniform(0.08, 1.15, 34)]
    return room(roar * lick + 0.16 * rumble + 0.35 * grains(n, ev, rng), 0.14, rng, 0.5)


@cue("hare_thump", -19.5)
def hare_thump(n, rng):
    x = 0.8 * hide(n, 88, 0.3, 0.5) + 1.3 * tf_noise(n, lambda t, f: band(f, 900 - 900 * np.clip(t, 0, 0.4), 0.9) * np.exp(-np.maximum(t, 0) / 0.06) * (t > -0.002), rng, 128)
    add(x, modal(n, [(1190, .6, .16), (1905, .5, .12), (2790, .4, .08), (4100, .2, .05)], 0.4), 0.004, 0.45)  # glazed clay
    add(x, tf_noise(n, lambda t, f: band(f, 3300, 0.8) * ramp(t, 0, 0.03) * np.exp(-np.maximum(t - 0.03, 0) / 0.09), rng, 256), 0.05, 0.3)
    return room(x, 0.12, rng, 0.3)


@cue("crank_rail", -25)
def crank_rail(n, rng):
    x = np.zeros(n)
    for i, at in enumerate(np.cumsum([0.0, .13, .125, .12, .115, .115, .115, .115, .12, .13])):
        g = np.sin(np.pi * (i + 1.5) / 12)
        add(x, brass(n, 900 + 35 * (i % 3), .7, .03) + 0.5 * wood(n, 480, rng, .035, .7) + 0.3 * click(n, rng, 3000), at, 0.8 * g)
    rail = tf_noise(n, lambda t, f: (band(f, 620, .3) + .6 * band(f, 1450, .2) + .3 * band(f, 2900, .4)) * ramp(t, 0.02, 0.3) * (1 - ramp(t, 0.9, 1.18)) * (.7 + .3 * np.sin(2 * np.pi * 8.5 * t)), rng, 512)
    return room(x + 0.45 * rail, 0.14, rng, 0.35)


# --- The Fold ----------------------------------------------------------------------------

@cue("wind_gust", -20.5)
def wind_gust(n, rng):
    env = lambda t: (0.12 + 0.88 * ramp(t, 0, 1.8) ** 1.3) * ramp(t, 0, 0.15) * (1 - ramp(t, 1.88, 2.0))
    body = tf_noise(n, lambda t, f: env(t) * (band(f, lerp_exp(260, 1050, t / 1.9), 0.6) + 0.22 * band(f, lerp_exp(900, 3800, t / 1.9), 0.5)), rng, 1024)
    t = times(n)
    howl = tone(lerp_exp(330, 690, (t / 1.9) ** 1.5) * (1 + 0.012 * drift(n, rng, 6)), n, [1, .2, .08]) * env(t)
    halo = tf_noise(n, lambda t, f: env(t) * band(f, lerp_exp(330, 690, (np.clip(t, 0, 2) / 1.9) ** 1.5), 0.07), rng, 2048)
    return body * (0.85 + 0.15 * drift(n, rng, 8)) + 0.12 * howl + 0.35 * halo


def cloth_snaps(n, rng, beats, centre=1200):
    """Canvas that cracks at each beat: (time, level)."""
    x = np.zeros(n)
    for at, g in beats:
        m = min(n_of(0.16), n)
        add(x, 0.55 * tf_noise(m, lambda t, f: band(f, centre * .55, .7) * ramp(t, 0, .02) * (1 - ramp(t, .025, .032)), rng, 128), max(at - 0.028, 0), g)
        add(x, puff(m, rng, centre * rng.uniform(.9, 1.15), 1.0, .014) + .35 * puff(m, rng, centre * .45, .6, .035), at, g)
    return x


@cue("sock_flap", -25)
def sock_flap(n, rng):
    x = cloth_snaps(n, rng, [(.03, .7), (.13, 1), (.215, .75), (.30, .9), (.375, .5), (.45, .35)])
    add(x, brass(n, 1050, .4, .05), .13, .3)  # the ring on its pole
    return room(x, 0.08, rng, 0.25)


@cue("hoof_tap", -20)
def hoof_tap(n, rng):
    x = wood(n, 262, rng, .09, .8) + .7 * wood(n, 415, rng, .06, .9) + .8 * puff(n, rng, 1300, .8, .008)
    add(x, wood(n, 300, rng, .05, .7), .021, .4)  # the second edge of a square hoof
    return room(x, 0.18, rng, 0.3)


@cue("ram_charge", -19)
def ram_charge(n, rng):
    x, t, step = np.zeros(n), 0.0, 0
    while t < 1.1:
        u = t / 1.1
        m = min(n_of(.25), n)
        hoof = wood(m, 215 + 40 * (step % 2), rng, .07, .8) + .8 * hide(m, 98, .18, .3) + .8 * puff(m, rng, 1000, .9, .010)
        add(x, hoof, t, .22 + .78 * u ** 1.2)
        t += lerp_exp(.125, .066, u) * (.72 if step % 3 else 1.5)  # a gallop limps in threes
        step += 1
    rattle = tf_noise(n, lambda t, f: (band(f, 1700, .25) + .7 * band(f, 2900, .3)) * ramp(t, 0, 1.0) ** 1.5 * (1 - ramp(t, 1.08, 1.17)) * (.6 + .4 * np.sin(2 * np.pi * (9 * t + 4 * t * t))), rng, 256)
    return room(x + 0.40 * rattle, 0.14, rng, 0.35)


def horns(n, rng, seconds):
    """Three speaker horns, a fifth and an octave, with a hard paper cone behind them."""
    t, x = times(n), np.zeros(n)
    env = ramp(t, 0, .045) * (1 - ramp(t, seconds - .1, seconds))
    for name, g, late in [("D4", .8, .0), ("A4", 1.0, .012), ("D5", .55, .02)]:
        f = hz(name) * (1 - .045 * np.exp(-np.maximum(t - late, 0) / .035) + .002 * drift(n, rng, 7))
        x += g * tone(f, n, [.45, .8, 1, .85, .7, .5, .42, .3, .22, .16, .1])
    return np.tanh(.45 * x * env) * (1 + .08 * drift(n, rng, 30))


@cue("horn_blast", -17.5)
def horn_blast(n, rng):
    x = filt(filt(horns(n, rng, .78), "high", 330, 2), "low", 4200, 1)
    return room(x + .10 * puff(n, rng, 1800, .8, .03), 0.30, rng, 0.8, 0.4) * (1 - ramp(times(n), .85, 1.0))


@cue("horn_muffled", -22)
def horn_muffled(n, rng):
    x = filt(filt(horns(n, rng, .62), "high", 200, 1), "low", 620, 3) * (1 - .5 * ramp(times(n), .05, .5))
    x += .35 * tf_noise(n, lambda t, f: band(f, 700, .8) * np.exp(-np.maximum(t, 0) / .05) * (t > -.002), rng, 256)  # wool takes the push
    return x * (1 - ramp(times(n), .55, .7))


@cue("kite_flutter", -27)
def kite_flutter(n, rng):
    beats, t = [], .02
    while t < .92:
        beats.append((t, (.35 + .65 * np.sin(np.pi * t / .95)) * rng.uniform(.6, 1)))
        t += rng.uniform(.042, .066)
    line = tone(hz("A4") * (1 + .006 * drift(n, rng, 9)), n, [0, .6, 1, .5, .4]) * np.sin(np.pi * np.clip(times(n) / 1.0, 0, 1))
    return cloth_snaps(n, rng, beats, 2100) + .02 * line


@cue("ray_dive", -20)
def ray_dive(n, rng):
    t = times(n)
    u = t / 1.8
    env = lambda t: ramp(t, 0, .25) * (.35 + .65 * np.clip(t / 1.7, 0, 1)) * (1 - ramp(t, 1.68, 1.8))
    fall = lambda t: lerp_exp(2500, 430, np.clip(t / 1.75, 0, 1) ** 1.2)
    rush = tf_noise(n, lambda t, f: env(t) * (band(f, fall(t), .42) + .35 * band(f, fall(t) * 2.1, .3)) * (.75 + .25 * np.sin(2 * np.pi * (14 * t + 3 * t * t))), rng, 512)
    x = .8 * rush
    for k, g in [(1.0, 1), (1.5, .6), (2.25, .35)]:  # tail lines singing in fifths
        x += .10 * g * tone(lerp_exp(980, 300, u ** 1.2) * k * (1 + .008 * drift(n, rng, 11)), n, [1, .3, .15]) * env(t)
    beats = [(b, .25 + .35 * b / 1.8) for b in np.cumsum(rng.uniform(.05, .085, 26)) if b < 1.62]
    return room(x + .30 * cloth_snaps(n, rng, beats, 1500), 0.15, rng, 0.5)


def organ_note(n, rng, name):
    x = np.zeros(n)
    add(x, windreed(hz(name), .9, .40, rng), 0.006)
    add(x, wood(n, 520, rng, .03, .4), 0.0, .18)  # the pallet lifts
    return room(x, 0.25, rng, 0.6, 0.3)


@cue("reed_1", -20)
def reed_1(n, rng):
    return organ_note(n, rng, "D5")


@cue("reed_2", -20)
def reed_2(n, rng):
    return organ_note(n, rng, "A4")


@cue("reed_closed", -25)
def reed_closed(n, rng):
    """The same pipe with its shutter down: the wood speaks, then only breath."""
    x = .9 * wood(n, 205, rng, .10, .5) + .6 * wood(n, 330, rng, .07, .5)
    x += .5 * tf_noise(n, lambda t, f: (band(f, 700, .8) + .25 * band(f, 2300, .6)) * ramp(t, .05, .12) * (1 - ramp(t, .28, .52)), rng, 512)
    return room(x, 0.2, rng, 0.4)
