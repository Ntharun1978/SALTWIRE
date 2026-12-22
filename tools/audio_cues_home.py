"""One-shot cues for Lantern Deep, Bellwake and the sorting hall, and for the skills Iri brings there."""
import numpy as np

from audio_cues import bell, brass, click, cue, drop, reed, wood
from audio_cues_isles import cloth_snaps, hide, puff
from audio_dsp import (SR, add, band, filt, grains, hz, lerp_exp, modal, n_of, pluck, ramp, room, stick_slip, tf_noise,
                       times, tone)
from audio_islands import bowed, brass_key, door_knock, drift
from audio_music import loop


def bubbles(n, rng, moments, low=500, high=1500):
    """Rising water notes: (time, level)."""
    x = np.zeros(n)
    for at, g in moments:
        f = np.exp(rng.uniform(np.log(low), np.log(high)))
        add(x, drop(min(n_of(.12), n), f, f * rng.uniform(1.3, 1.9), .015, rng.uniform(.03, .08)), at, g)
    return x


# --- Lantern Deep ------------------------------------------------------------------------

@cue("knock", -20)
def knock(n, rng):
    """Somebody who grew up with the ferry, at a door."""
    x = np.zeros(n)
    for at, name, g in [(0.0, "D4", .9), (.34, "A3", .8), (.68, "E4", 1.0)]:
        f, ring = hz(name), .34 if name == "E4" else .26
        add(x, .7 * door_knock(g, rng, f) + g * modal(n_of(.35), [(f, .9, ring), (2 * f, .8, ring * .8), (3 * f, .35, ring * .4)], .8), at)
    return room(x, 0.09, rng, 0.6, 0.25)  # a wetter room bends the long note by 15 cents


def slats(n, rng, times_, pitch):
    x = np.zeros(n)
    for i, at in enumerate(times_):
        add(x, wood(n, pitch(i / len(times_)), rng, .03, .7) + .5 * click(n, rng, 2300, 2), at, .45 + .25 * rng.uniform())
    return x


@cue("shutter_open", -23)
def shutter_open(n, rng):
    x = slats(n, rng, .02 + .30 * np.linspace(0, 1, 9) ** .8, lambda u: lerp_exp(360, 820, u))
    add(x, wood(n, 560, rng, .08, .6) + .3 * brass(n, 1300, .5, .05), .35, .8)
    x += .25 * tf_noise(n, lambda t, f: band(f, lerp_exp(700, 2200, t / .32), .6) * ramp(t, 0, .05) * (1 - ramp(t, .28, .34)), rng, 256)
    return room(x, 0.2, rng, 0.45)


@cue("shutter_close", -22)
def shutter_close(n, rng):
    x = slats(n, rng, .01 + .17 * np.linspace(0, 1, 8) ** .7, lambda u: lerp_exp(780, 330, u))
    add(x, 1.2 * wood(n, 196, rng, .11, .5) + .7 * hide(n, 118, .16, .2) + .4 * puff(n, rng, 900, .9, .012), .195, 1.0)
    add(x, wood(n, 270, rng, .07, .8) + .5 * brass(n, 610, .8, .07), .315, .8)  # the bar
    return room(x, 0.2, rng, 0.45)


@cue("palm_lamp", -21)
def palm_lamp(n, rng):
    x = .10 * tf_noise(n, lambda t, f: band(f, 2700, .8) * ramp(t, 0, .03) * np.exp(-np.maximum(t - .03, 0) / .10), rng, 256)
    for name, at, g in [("D5", .04, .8), ("A5", .13, .55), ("D4", .04, .5)]:
        add(x, reed(hz(name), n, rng, .45), at, .55 * g)
    t = times(n)
    glow = sum(tone(hz(k) * d, n, [1, .22, .08]) for k in ("D4", "A4", "D5") for d in (.9985, 1.0015))
    return room(x + .11 * glow * ramp(t, .05, .30) * (1 - ramp(t, .5, .98)), 0.3, rng, 0.9, 0.4) * (1 - ramp(t, .85, 1.0))


@cue("eel_ripple", -20)
def eel_ripple(n, rng):
    moments, t = [], .03
    while t < 1.42:
        u = t / 1.5
        moments.append((t, (.25 + .75 * u) * rng.uniform(.4, 1)))
        t += rng.exponential(1 / (7 + 42 * u ** 1.3))
    x = np.zeros(n)
    for at, g in moments:  # the ripple gets wider and the notes get higher
        u = at / 1.5
        add(x, bubbles(min(n_of(.14), n), rng, [(0, 1)], 330 + 500 * u, 700 + 1400 * u), at, g)
    swell = tf_noise(n, lambda t, f: (.12 + .88 * ramp(t, 0, 1.4)) * ramp(t, 0, .1) * (1 - ramp(t, 1.43, 1.5)) * (band(f, lerp_exp(330, 1400, t / 1.45), .6) + .15 * band(f, 3600, .6)) * (.7 + .3 * np.sin(2 * np.pi * (3 * t + 2.2 * t * t))), rng, 512)
    key = tone(lerp_exp(147, 294, times(n) / 1.45), n, [.6, 1, .7, .5, .35, .25]) * ramp(times(n), .3, 1.4) * (1 - ramp(times(n), 1.42, 1.5))
    return room(.8 * x + .8 * swell + .10 * key, 0.18, rng, 0.6)


@cue("eel_breach", -18.5)
def eel_breach(n, rng):
    x = 1.1 * tf_noise(n, lambda t, f: (band(f, lerp_exp(2600, 900, t / .7), .95)) * ramp(t, -.002, .02) * np.exp(-np.maximum(t - .02, 0) / .17), rng, 256)
    x += .7 * hide(n, 92, .4, .5)
    for i, name in enumerate(["D3", "A3", "D4", "E4", "A4", "D5", "E5"]):  # its spine runs up the keyboard
        add(x, brass_key(hz(name), .85, .8, rng), .05 + .042 * i, .30)
    x += .45 * bubbles(n, rng, [(at, rng.uniform(.3, 1)) for at in rng.uniform(.30, .95, 26)], 700, 2400)
    return room(x, 0.25, rng, 0.8, 0.35) * (1 - ramp(times(n), .9, 1.1))


@cue("jaw_catch", -19)
def jaw_catch(n, rng):
    x = brass(n, 465, 1.0, .22) + .8 * modal(n, [(700, .8, .30), (1130, .6, .22), (1890, .5, .16), (3010, .35, .1)], .15) + .7 * puff(n, rng, 2200, 1.0, .008) + .5 * hide(n, 130, .15, .3)
    for i, at in enumerate([.13, .205, .27, .33, .385, .435]):  # pulls, and does not come free
        add(x, brass(n, 640 + 25 * (i % 2), .7, .05) + .3 * click(n, rng, 2800), at, .5 - .065 * i)
    return room(x, 0.2, rng, 0.45)


@cue("lift_glass", -25)
def lift_glass(n, rng):
    t = times(n)
    env = ramp(t, .05, .4) * (1 - ramp(t, 1.55, 1.9))
    winch = tone(lerp_exp(150, 196, ramp(t, 0, .7)) * (1 + .004 * drift(n, rng, 12)), n, [.5, 1, .7, .45, .3, .2, .12]) * env
    x = .16 * winch + .25 * tf_noise(n, lambda t, f: (band(f, 900, .3) + .5 * band(f, 2100, .3)) * ramp(t, .05, .4) * (1 - ramp(t, 1.5, 1.85)), rng, 512)
    for at in np.arange(.12, 1.7, .118):
        add(x, brass(n, 820, .4, .02) + .3 * wood(n, 420, rng, .03), at, .30)
    for at, f in [(.32, "A5"), (.71, "E6"), (1.18, "D6"), (1.55, "A5")]:  # panes shiver in their frame
        add(x, modal(n, [(hz(f), 1, .5), (hz(f) * 2.32, .25, .2)], .5), at, .10)
    add(x, wood(n, 240, rng, .08, .5) + .4 * brass(n, 560, .6, .08), 1.74, .6)
    return room(x, 0.2, rng, 0.6)


@cue("tide_rise", -20.5)
def tide_rise(n, rng):
    env = lambda t: (.10 + .90 * ramp(t, 0, 2.8) ** 1.2) * ramp(t, 0, .2) * (1 - ramp(t, 2.86, 3.0))
    lap = lambda t: .68 + .32 * np.sin(2 * np.pi * (1.1 * t + .33 * t * t))
    x = tf_noise(n, lambda t, f: env(t) * lap(t) * (band(f, lerp_exp(280, 1200, t / 2.9), .75) + .22 * band(f, lerp_exp(1200, 4200, t / 2.9), .6)), rng, 1024)
    moments = [(at, .3 + .7 * at / 3) for at in np.sort(3 * rng.beta(1.8, 1.0, 64)) if at < 2.8]
    for at, g in moments:
        add(x, bubbles(min(n_of(.14), n), rng, [(0, 1)], 350 + 220 * at, 700 + 520 * at), at, .40 * g)
    return room(x, 0.15, rng, 0.7)


@cue("light_sweep", -20.5)
def light_sweep(n, rng):
    """The lens closes: gears tick faster and a glassy fifth is squeezed upward."""
    x, t = np.zeros(n), .02
    while t < 1.68:
        u = t / 1.8
        add(x, brass(n, lerp_exp(900, 1500, u), .6, .025) + .4 * wood(n, 620, rng, .02), t, .25 + .35 * u)
        t += lerp_exp(.17, .045, u)
    s = times(n)
    u = s / 1.8
    env = ramp(s, 0, .4) * (.25 + .75 * u) * (1 - ramp(s, 1.70, 1.8))
    beam = sum(g * tone(lerp_exp(440, 1175, u ** 1.5) * k, n, [1, .25, .22, .06]) for k, g in [(1, 1), (1.5, .5), (1.004, .7)])
    glare = tf_noise(n, lambda t, f: band(f, lerp_exp(1400, 5000, t / 1.75), .35) * ramp(t, 0, 1.6) * (1 - ramp(t, 1.70, 1.8)), rng, 512)
    return room(x + .16 * beam * env + .30 * glare, 0.18, rng, 0.6)


@cue("claw_slam", -17.5)
def claw_slam(n, rng):
    x = .75 * hide(n, 66, .55, .5) + 1.3 * modal(n, [(182, 1, .2), (274, .9, .17), (431, 1.0, .15), (688, .9, .12), (1120, .7, .08), (1830, .4, .05)], .5)
    x += 1.6 * puff(n, rng, 1050, 1.1, .02)
    add(x, modal(n, [(182, 1, .15), (330, .8, .1), (760, .5, .06)], .5) + .6 * puff(n, rng, 1500, .9, .012), .055, .55)  # the smaller half of the claw
    ev = [(at, rng.uniform(.2, 1) * (1 - at), [(np.exp(rng.uniform(6.6, 8.1)), 1, .02)]) for at in rng.uniform(.12, .7, 22)]  # grit comes down
    return room(x + .30 * grains(n, ev, rng), 0.28, rng, 0.9, 0.35) * (1 - ramp(times(n), .7, .9))


@cue("scanner_trace", -20)
def scanner_trace(n, rng):
    x, t, i = np.zeros(n), .01, 0
    while t < 1.32:
        u = t / 1.4
        f = lerp_exp(1175, 1760, u)
        add(x, modal(n, [(f, 1, .05), (f * 2.32, .4, .025)], .15) + .35 * click(n, rng, 3600, 1.0), t, .40 + .45 * u)
        t += lerp_exp(.16, .04, u)
    s = times(n)
    ray = tone(hz("D5") * (1 + .0015 * drift(n, rng, 5)), n, [1, 0, .4, 0, .15]) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 18 * s)) * .5) * ramp(s, 0, 1.2) * (1 - ramp(s, 1.32, 1.4))
    return room(x + .10 * filt(ray, "low", 5000, 1), 0.12, rng, 0.35)


# --- The sorting hall --------------------------------------------------------------------

@cue("stamp_press", -17.5)
def stamp_press(n, rng):
    x = 1.0 * hide(n, 82, .35, .5) + 1.0 * modal(n, [(147, .8, .22), (311, .9, .2), (497, .8, .16), (823, .6, .12), (1390, .4, .08), (2280, .25, .05)], .35)
    x += 1.4 * puff(n, rng, 1200, 1.1, .015) + .5 * tf_noise(n, lambda t, f: band(f, 2300, .8) * ramp(t, .01, .03) * np.exp(-np.maximum(t - .03, 0) / .08), rng, 256)
    for i, at in enumerate([.27, .345, .415, .48]):  # the arm ratchets back up
        add(x, brass(n, 700 + 60 * i, .6, .035) + .4 * wood(n, 430, rng, .03), at, .30)
    return room(x, 0.25, rng, 0.6)


@cue("tray_click", -25)
def tray_click(n, rng):
    x = .5 * tf_noise(n, lambda t, f: band(f, 1500, .6) * ramp(t, 0, .03) * (1 - ramp(t, .055, .07)), rng, 256)
    add(x, wood(n, 430, rng, .05, .8) + .5 * brass(n, 1180, .7, .05) + .3 * click(n, rng, 2700), .07)
    return room(x, 0.12, rng, 0.2)


@cue("mirror_ring", -21)
def mirror_ring(n, rng):
    f = hz("E5")
    x = modal(n, [(f * .9985, .6, 1.5), (f * 1.0025, .55, 1.4), (f * 2.32, .28, .7), (f * 3.4, .16, .4), (f * 4.25, .12, .25), (f * 6.6, .06, .12)], .25)
    x += .06 * click(n, rng, 4500, 1.2)
    back = np.zeros(n)
    add(back, (x[::-1] * (1 - ramp(times(n), n / SR - .02, n / SR)))[-n_of(.45):], .25)  # the reflection arrives backwards
    return room(x * (1 - ramp(times(n), .8, 1.2)) + .12 * back, 0.3, rng, 1.0, 0.5) * (1 - ramp(times(n), 1.0, 1.2))


@cue("paper_wave", -19.5)
def paper_wave(n, rng):
    ev, t = [], .02
    while t < 1.9:
        u = t / 2.0
        f = lerp_exp(1000, 3200, u) * np.exp(rng.normal(0, .5))
        ev.append((t, min(rng.pareto(2.2) + .2, 2.5) * (.15 + .85 * u ** 1.2), [(f, 1, rng.uniform(.004, .016)), (f * 1.6, .5, .006)]))
        t += rng.exponential(1 / (30 + 210 * u))
    flap = lambda t: .6 + .4 * np.sin(2 * np.pi * (6 * t + 2.5 * t * t))
    sheet = tf_noise(n, lambda t, f: (band(f, lerp_exp(500, 1900, t / 2), .7) + .35 * band(f, lerp_exp(1800, 4800, t / 2), .5)) * (.08 + .92 * ramp(t, 0, 1.85)) * (1 - ramp(t, 1.9, 2.0)) * flap(t) * ramp(t, 0, .06), rng, 512)
    return room(.5 * grains(n, ev, rng) + .9 * sheet, 0.14, rng, 0.45)


@cue("copy_drum", -22)
def copy_drum(n, rng):
    """One pass of the duplicator, pasted four times without a hair of difference. That is the joke."""
    m = n_of(.29)
    once = wood(m, 330, rng, .05, .7) + .8 * hide(m, 140, .12, .2)
    once += .6 * tf_noise(m, lambda t, f: band(f, lerp_exp(1100, 2600, t / .2), .5) * ramp(t, .03, .06) * (1 - ramp(t, .16, .22)), rng, 256)
    add(once, brass(m, 980, .7, .035) + .3 * click(m, rng, 3000), .225, .7)
    x = np.zeros(n)
    for i in range(4):
        add(x, once * (1 - ramp(times(m), .27, .29)), .29 * i)
    return room(x, 0.12, rng, 0.25)


@cue("hold_lever", -21)
def hold_lever(n, rng):
    x = stick_slip(n, lambda u: 60, lambda u: 1.0 * (u < .22), [(520, 1, .03), (980, .7, .02), (1900, .4, .012)], rng, .2) * .5
    add(x, 1.0 * wood(n, 233, rng, .09, .6) + .8 * brass(n, 440, .8, .16) + .5 * puff(n, rng, 1500, .9, .008), .13)
    add(x, modal(n, [(hz("D5"), 1, .3), (hz("A5"), .5, .2)], .6), .135, .30)
    return room(x, 0.18, rng, 0.35)


# --- What Iri learned --------------------------------------------------------------------

@cue("glide_open", -23)
def glide_open(n, rng):
    fill = tf_noise(n, lambda t, f: band(f, lerp_exp(350, 1500, t / .2), .7) * ramp(t, 0, .14) * np.exp(-np.maximum(t - .16, 0) / .13), rng, 256)
    x = .7 * fill + .8 * cloth_snaps(n, rng, [(.135, 1), (.215, .35), (.28, .2)], 1000)
    add(x, pluck(hz("D4"), n, rng, .3, .4), .14, .30)  # the hem line takes the load
    return room(x, 0.1, rng, 0.3)


@loop("glide_wind", -28, False)
def glide_wind(n, rng):
    """Air over stretched cloth. Every movement in it has a period that divides four seconds."""
    w = 2 * np.pi / 4
    puffing = lambda t: .72 + .16 * np.sin(w * t) + .12 * np.sin(3 * w * t + 1.3)
    x = tf_noise(n, lambda t, f: puffing(t) * (band(f, 520 + 160 * np.sin(w * t + .6), .7) + .30 * band(f, 2100 + 500 * np.sin(2 * w * t), .6)), rng, 1008, True)
    hem = tf_noise(n, lambda t, f: band(f, 1300, .7) * np.maximum(np.sin(2 * np.pi * 11 * t), 0) ** 3 * (.5 + .5 * np.sin(2 * w * t + 2)), rng, 504, True)
    return np.stack([x + .5 * hem] * 2)


@cue("heat_lift", -22)
def heat_lift(n, rng):
    env = lambda t: ramp(t, 0, .10) * (1 - ramp(t, .5, .98))
    rush = tf_noise(n, lambda t, f: env(t) * (band(f, lerp_exp(360, 2100, t / .8), .6) + .2 * band(f, lerp_exp(1200, 5000, t / .8), .5)), rng, 512)
    x = .8 * rush
    for i, name in enumerate(["D4", "A4", "D5", "E5"]):
        s = times(n)
        x += .13 * tone(hz(name) * (1 + .002 * drift(n, rng, 6)), n, [1, .25, .1]) * ramp(s, .05 + .09 * i, .22 + .09 * i) * (1 - ramp(s, .5 + .05 * i, .95))
    return room(x, 0.18, rng, 0.5)


@cue("shade_open", -22)
def shade_open(n, rng):
    x = slats(n, rng, .02 + .42 * np.linspace(0, 1, 11), lambda u: lerp_exp(620, 280, u)) * .6
    s = times(n)
    x += .7 * tf_noise(n, lambda t, f: band(f, lerp_exp(3200, 330, t / .8), .6) * ramp(t, 0, .1) * (1 - ramp(t, .4, 1.05)), rng, 512)
    for name, g in [("D3", .8), ("A3", 1), ("D4", .7), ("E4", .5)]:
        x += .10 * g * tone(hz(name) * (1 + .0015 * drift(n, rng, 5)), n, [1, .5, .3, .12, .06]) * ramp(s, .15, .6) * (1 - ramp(s, .75, 1.18))
    return room(x, 0.2, rng, 0.8, 0.2)


# --- Bellwake ----------------------------------------------------------------------------

@cue("quest_done", -19.5)
def quest_done(n, rng):
    """The whistle, and then the step home that the whistle leaves out."""
    x = np.zeros(n)
    for name, at, g in [("D5", 0.0, .8), ("A4", 1 / 3, .7), ("E5", 2 / 3, .85), ("D5", 4 / 3, .9)]:
        add(x, reed(hz(name), n, rng, .7), at, g)
    for name, at, g in [("D3", 0, .6), ("A3", .01, .4), ("G3", 2 / 3, .5), ("B3", 2 / 3 + .015, .4), ("D4", 2 / 3 + .03, .35),
                        ("D3", 4 / 3, .7), ("A3", 4 / 3 + .016, .5), ("D4", 4 / 3 + .032, .45), ("F#4", 4 / 3 + .048, .45)]:
        add(x, pluck(hz(name), n, rng, 2.2, .4), at, 1.3 * g)
    add(x, bowed(hz("D4"), .5, .85, rng, .2, .25, .005, .75), 1.28, .16)
    add(x, bowed(hz("F#4"), .5, .85, rng, .2, .25, .005, .75), 1.28, .12)
    for i, name in enumerate(["A5", "D6"]):
        add(x, bell(hz(name), n, .3, 1.0), 4 / 3 + .16 * (i + 1), .07)
    return room(x, 0.32, rng, 1.0, 0.5) * (1 - ramp(times(n), 1.9, 2.4))


@cue("boat_whistle", -17.5)
def boat_whistle(n, rng):
    """A steam whistle with a brass lip: 0.35, 0.35 and 0.9 seconds, as Iri remembers it, over open water."""
    x = np.zeros(n)
    for at, length, name in [(0.0, .33, "D5"), (.35, .33, "A4"), (.70, .92, "E5")]:
        m = n_of(length + .10)
        t = times(m)
        steam = drift(m, rng, 26)
        f = hz(name) * (1 - .035 * np.exp(-t / .022) - .03 * ramp(t, length - .02, length + .1) + .0018 * steam)
        env = ramp(t, 0, .035) * (1 - ramp(t, length - .035, length + .09))
        body = tone(f, m, [1, .50, .38, .16, .12, .06, .04]) + .12 * tone(f * .5, m, [.6, 0, .5, 0, .2]) + .35 * tone(f * 1.0035, m, [1, .4, .3])
        jet = tf_noise(m, lambda t, fr: band(fr, hz(name) * 2, .5) + .5 * band(fr, 3300, .7), rng, 256)
        add(x, (body * (1 + .05 * steam) + .13 * jet) * env, at, {"D5": .85, "A4": .9, "E5": 1.0}[name])
    far = np.zeros(n)
    add(far, filt(x, "low", 1500, 2), .43, .16)  # the harbour wall gives it back
    return room(x + far, 0.35, rng, 1.6, 0.6) * (1 - ramp(times(n), 2.0, 2.6))


@cue("crowd_murmur", -25)
def crowd_murmur(n, rng):
    """Nine neighbours. Each speaks in syllables with a pitch line and vowels, but never a word."""
    vowels = [(700, 1200), (520, 1750), (330, 2100), (460, 850), (360, 800), (600, 1050)]
    x = np.zeros(n)
    for who in range(9):
        base = rng.choice([rng.uniform(105, 150), rng.uniform(180, 245)])
        size, dist, t = 1.0 if base < 160 else 1.16, rng.uniform(.25, 1.0), rng.uniform(-.4, .3)
        while t < n / SR:
            phrase = rng.integers(3, 8)
            for k in range(phrase):
                length = rng.uniform(.09, .21)
                if t >= 0:
                    m = n_of(length + .05)
                    s = times(m)
                    a, b = vowels[rng.integers(6)], vowels[rng.integers(6)]
                    glide = ramp(s, 0, length)
                    f0 = base * (1.12 - .22 * k / phrase + rng.normal(0, .05)) * (1 + .05 * np.sin(np.pi * s / length))
                    ph, voice = 2 * np.pi * np.cumsum(f0) / SR, np.zeros(m)
                    f1, f2 = size * (a[0] + (b[0] - a[0]) * glide), size * (a[1] + (b[1] - a[1]) * glide)
                    for h in range(1, int(3600 / base)):
                        voice += (band(h * f0, f1, .22) + .55 * band(h * f0, f2, .16) + .15 * band(h * f0, 2800 * size, .15) + .03) / h ** .5 * np.sin(h * ph + h * h)
                    env = ramp(s, 0, .03) * (1 - ramp(s, length - .02, length + .05)) * rng.uniform(.5, 1)
                    add(x, voice * env, t, dist)
                    if rng.uniform() < .35:
                        add(x, puff(n_of(.05), rng, rng.uniform(2600, 4600), .5, .02), t, .16 * dist)
                t += length + rng.uniform(.0, .05)
            t += rng.uniform(.15, .8)
    s = times(n)
    return room(filt(x, "low", 3800, 1), 0.55, rng, 0.7, 0.3) * ramp(s, 0, .35) * (1 - ramp(s, 2.45, 3.0))


@cue("lamp_light", -25)
def lamp_light(n, rng):
    x = .9 * tf_noise(n, lambda t, f: band(f, lerp_exp(5200, 2400, t / .12), .5) * ramp(t, 0, .02) * (1 - ramp(t, .07, .12)), rng, 128)
    x += .5 * tf_noise(n, lambda t, f: (band(f, 850, .8) + .3 * band(f, 2600, .6)) * ramp(t, .10, .15) * np.exp(-np.maximum(t - .16, 0) / .10), rng, 256)
    ev = [(at, rng.uniform(.2, .8), [(np.exp(rng.uniform(7.4, 8.6)), 1, .006)]) for at in rng.uniform(.18, .55, 9)]
    x += .35 * grains(n, ev, rng)
    s = times(n)
    for name in ("A4", "E5"):
        x += .085 * tone(hz(name), n, [1, .2, .06]) * ramp(s, .14, .32) * (1 - ramp(s, .4, .78))
    return room(x, 0.15, rng, 0.4)
