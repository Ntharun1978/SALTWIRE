"""One-shot cues for Release 1. Each function returns mono samples of the length it is asked for."""
import numpy as np

from audio_dsp import (SR, add, band, contact, filt, grains, hz, in_step, lerp_exp, modal, n_of, pluck, ramp, room,
                       stick_slip, tf_noise, times, tone)

CUES = {}


def cue(name, lufs, variants=1):
    """lufs is the loudest 400 ms. Warnings sit on top, footsteps and menus underneath."""
    def wrap(fn):
        CUES[name] = (fn, lufs, variants)
        return fn
    return wrap


# --- Materials ---------------------------------------------------------------------------

def reed(f, n, rng, vel=0.8):
    """Plucked cane reed: a string body, a springy tongue and a trace of buzz."""
    x = pluck(f, n, rng, t60=1.1, bright=0.35 + 0.3 * vel, pos=0.17)
    x = x / np.abs(x).max()
    x += 0.55 * in_step(x, modal(n, [(f, 1, 0.9), (f * 2.003, 0.22, 0.5), (f * 6.27, 0.16, 0.09), (f * 3.01, 0.1, 0.3)], 0.5), f)
    t = times(n)
    buzz = tone(f, n, [0, 0, 1, 0.7, 0.8, 0.5, 0.4, 0.3]) * np.exp(-t / 0.05) * 0.05 * vel
    tick = tf_noise(n, lambda t, f_: band(f_, 3200, 0.8) * np.exp(-np.abs(t - 0.002) / 0.003), rng, 128) * 0.12
    return x + buzz + tick


def bell(f, n, bright=1.0, ring=2.6):
    """Small bronze bell. Close pairs of partials give the slow shimmer of a real casting."""
    modes = []
    for ratio, level, t60 in [(0.5, 0.16, 1.2), (1.0, 1.0, 1.0), (1.19, 0.10, 0.6), (2.0, 0.42, 0.62), (2.51, 0.16 * bright, 0.4),
                              (3.01, 0.22 * bright, 0.36), (4.17, 0.14 * bright, 0.24), (5.43, 0.10 * bright, 0.16), (8.2, 0.05 * bright, 0.07)]:
        modes += [(f * ratio * 0.9994, level * 0.55, ring * t60), (f * ratio * 1.0011, level * 0.45, ring * t60 * 0.93)]
    return modal(n, modes, 0.25)


def brass(n, f, level=1.0, ring=0.12):
    """Small latch or plate: inharmonic and quick."""
    return level * modal(n, [(f, 0.5, ring * 1.5), (f * 2.76, 0.6, ring), (f * 5.40, 0.5, ring * 0.7),
                             (f * 8.93, 0.35, ring * 0.45), (f * 13.3, 0.2, ring * 0.25)], 0.09)


def click(n, rng, centre=3500, ms=2.0, width=0.9):
    return tf_noise(n, lambda t, f: band(f, centre, width) * np.exp(-np.maximum(t, 0) / (ms / 1000)) * (t > -0.002), rng, 128)


def wood(n, f, rng, ring=0.09, hard=0.5):
    """Dense wooden bar with a little knuckle noise on the front."""
    x = modal(n, [(f, 1.0, ring * 1.6), (f * 2.71, 0.55, ring), (f * 5.15, 0.32 * hard, ring * 0.6),
                  (f * 8.4, 0.2 * hard, ring * 0.35)], 0.9 - 0.7 * hard)
    return x + (0.1 + 0.25 * hard) * click(n, rng, 1800 + 1800 * hard, 1.5)


def drop(n, f0, f1, tau, t60):
    """A bubble or a skin: a sine that slides from f0 to f1 and dies away."""
    t = times(n)
    return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t / tau)) / SR) * np.exp(-6.908 * t / t60) * ramp(t, 0, 0.0015)


# --- Motif and thread --------------------------------------------------------------------

@cue("motif_1", -19)
def motif_1(n, rng):
    return room(reed(hz("D5"), n, rng), 0.22, rng)


@cue("motif_2", -19)
def motif_2(n, rng):
    return room(reed(hz("A4"), n, rng), 0.22, rng)


@cue("motif_3", -18)
def motif_3(n, rng):
    return room(bell(hz("E5"), n) + 0.05 * click(n, rng, 4200), 0.25, rng, 0.8, 0.4)


@cue("salt_crackle", -24)
def salt_crackle(n, rng):
    ev = []
    for t in np.sort(rng.beta(1.15, 3.4, 260)) * 0.76:
        f = np.exp(rng.uniform(np.log(1900), np.log(9500)))
        ev.append((t, min(rng.pareto(1.8) + 0.15, 4) * (1 - t) ** 1.5, [(f, 1, rng.uniform(0.002, 0.014)), (f * 1.7, 0.4, 0.003)]))
    bed = tf_noise(n, lambda t, f: band(f, 5200 - 2400 * t, 0.7) * ramp(t, 0, 0.02) * np.exp(-np.maximum(t, 0) / 0.16), rng, 256)
    return grains(n, ev, rng) + 0.3 * bed


@cue("thread_cast", -23)
def thread_cast(n, rng):
    t = times(n)
    u = t / t[-1]
    f = lerp_exp(170, 610, u ** 0.8)
    slots = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(lerp_exp(34, 92, u)) / SR)
    env = ramp(t, 0, 0.03) * (1 - 0.75 * ramp(t, 0.2, 0.4))
    whirr = tone(f, n, [1, 0.6, 0.45, 0.3, 0.2, 0.14, 0.1]) * slots * env
    line = tf_noise(n, lambda t, f: band(f, lerp_exp(1300, 5600, t / 0.34), 0.45) * ramp(t, 0, 0.09) * (1 - ramp(t, 0.24, 0.4)), rng, 512)
    x = 0.32 * whirr + 0.75 * line
    add(x, wood(n, 520, rng, 0.05), 0.0, 0.7)
    return x


@cue("thread_lock", -21)
def thread_lock(n, rng):
    a = hz("A4")
    x = np.zeros(n)
    add(x, brass(n, a * 2, 0.5, 0.05), 0.0)
    add(x, click(n, rng, 4200, 1.2), 0.0, 0.25)
    add(x, brass(n, a, 0.8, 0.13) + modal(n, [(a, 1.1, 0.34), (2 * a, 0.35, 0.2)], 0.3) + 0.3 * click(n, rng, 2600), 0.022)
    return room(x, 0.12, rng, 0.2)


@cue("thread_fail", -26)
def thread_fail(n, rng):
    t = times(n)
    f = 185 * (1 + 0.32 * np.exp(-t / 0.045)) * (1 + 0.035 * np.sin(2 * np.pi * 13 * t) * ramp(t, 0.03, 0.12))
    x = sum(a * np.sin(2 * np.pi * h * np.cumsum(f) / SR) * np.exp(-t * (9 + 5.5 * h)) for h, a in
            enumerate([1, 0.8, 0.62, 0.42, 0.3, 0.2, 0.12], 1))
    slack = tf_noise(n, lambda t, f: band(f, 1500, 0.8) * np.exp(-np.maximum(t, 0) / 0.05) * (t > -0.003), rng, 256)
    return x * ramp(t, 0, 0.002) + 0.12 * slack


ROPE = [(390, 1, 0.03), (880, 0.8, 0.022), (1650, 0.6, 0.014), (2700, 0.35, 0.009)]


@cue("bridge_cross", -28)
def bridge_cross(n, rng):
    x = stick_slip(n, lambda u: 46 + 75 * u, lambda u: np.sin(np.pi * min(u * 1.1, 1)) ** 0.7, ROPE, rng, 0.35, lambda u: 0.9 + 0.3 * u)
    return x + 0.1 * tf_noise(n, lambda t, f: band(f, 2300, 0.8) * np.sin(np.pi * np.clip(t / 0.25, 0, 1)), rng, 512)


# --- Movement ----------------------------------------------------------------------------

@cue("step_wood", -30, 4)
def step_wood(n, rng):
    f = rng.uniform(165, 235)
    x = modal(n, [(f, 1, 0.07), (f * rng.uniform(1.8, 2.1), 0.85, 0.05), (f * rng.uniform(3.1, 3.6), 0.75, 0.038), (f * 5.6, 0.4, 0.024)], 0.8)
    x += 0.55 * tf_noise(n, lambda t, f: band(f, 750, 0.9) * np.exp(-np.maximum(t, 0) / 0.012) * (t > -0.002), rng, 128)
    add(x, x[:n // 2].copy(), rng.uniform(0.018, 0.028), 0.28)
    return x


@cue("step_wet", -29, 4)
def step_wet(n, rng):
    c = rng.uniform(1700, 2500)
    x = tf_noise(n, lambda t, f: band(f, c * (1 - 3 * np.clip(t, 0, 0.2)), 0.95) * ramp(t, -0.002, 0.004) * np.exp(-np.maximum(t, 0) / 0.026), rng, 128)
    add(x, modal(n, [(150, 1, 0.05), (310, 0.5, 0.03)], 1.5), 0.0, 1.1)
    for _ in range(3):
        f = rng.uniform(650, 1500)
        add(x, drop(n, f, f * rng.uniform(1.25, 1.7), 0.012, 0.03), rng.uniform(0.02, 0.075), rng.uniform(0.35, 0.8))
    return x


@cue("dodge", -24)
def dodge(n, rng):
    flap = lambda t: 0.6 + 0.4 * np.sin(2 * np.pi * (24 * t + 40 * t * t))
    x = tf_noise(n, lambda t, f: band(f, lerp_exp(320, 1700, t / 0.12), 0.75) * ramp(t, 0, 0.1) * (1 - ramp(t, 0.12, 0.16)) * flap(t), rng, 512)
    snap = tf_noise(n, lambda t, f: band(f, 1500, 1.1) * np.exp(-np.maximum(t - 0.118, 0) / 0.017) * (t > 0.116), rng, 128)
    tail = tf_noise(n, lambda t, f: band(f, 800, 0.8) * ramp(t, 0.13, 0.15) * np.exp(-np.maximum(t - 0.14, 0) / 0.05) * flap(t), rng, 256)
    return 0.6 * x + 1.25 * snap + 0.55 * tail


# --- Weapons. The three shuttle taps climb D, A, E -------------------------------------------

def tap(n, rng, f, hard, brassy=0.0):
    x = wood(n, f, rng, 0.085, hard)
    x += 0.35 * wood(n, f * 1.51, rng, 0.05, hard)
    x += 0.35 * tf_noise(n, lambda t, fr: band(fr, 1500 + 900 * hard, 0.7) * ramp(t, 0, 0.01) * np.exp(-np.maximum(t, 0) / 0.028), rng, 256)
    add(x, pluck(f * 2, n, rng, 0.25, 0.6) * 0.18, 0.006)
    if brassy:
        add(x, brass(n, f * 2, brassy, 0.16) + modal(n, [(f * 4, brassy * 0.5, 0.22)], 0.2), 0.003)
    return room(x, 0.14, rng, 0.18)


@cue("strike_1", -22)
def strike_1(n, rng):
    return tap(n, rng, hz("D4"), 0.35)


@cue("strike_2", -21.5)
def strike_2(n, rng):
    return tap(n, rng, hz("A4"), 0.5)


@cue("strike_3", -20)
def strike_3(n, rng):
    return tap(n, rng, hz("E5"), 0.8, 0.45)


@cue("strike_heavy", -18)
def strike_heavy(n, rng):
    x = 0.85 * drop(n, 170, 74, 0.03, 0.3)
    x += 0.95 * modal(n, [(176, 0.8, 0.2), (263, 0.8, 0.17), (418, 0.95, 0.14), (655, 0.8, 0.1), (1040, 0.55, 0.06), (1720, 0.3, 0.035)], 0.6)
    x += 1.1 * tf_noise(n, lambda t, f: band(f, 900, 1.2) * np.exp(-np.maximum(t, 0) / 0.02) * (t > -0.002), rng, 128)
    for at, g in [(0.072, 0.3), (0.118, 0.2), (0.151, 0.11)]:  # the reel rattles on its axle
        add(x, wood(n, 610 * rng.uniform(0.95, 1.05), rng, 0.04, 0.6), at, g)
    return room(x, 0.22, rng, 0.4)


@cue("strike_quick", -23.5)
def strike_quick(n, rng):
    flick = tf_noise(n, lambda t, f: band(f, lerp_exp(3000, 7200, t / 0.03), 0.4) * ramp(t, -0.002, 0.012) * np.exp(-np.maximum(t - 0.01, 0) / 0.014), rng, 128)
    x = 0.9 * flick
    add(x, modal(n, [(2637, 0.7, 0.10), (2660, 0.4, 0.09), (5190, 0.45, 0.06), (7930, 0.25, 0.035)], 0.08), 0.014, 0.5)
    add(x, wood(n, 980, rng, 0.03, 0.7), 0.014, 0.6)
    return x


@cue("swap", -25)
def swap(n, rng):
    x = np.zeros(n)
    add(x, brass(n, 620, 0.8, 0.06) + 0.35 * click(n, rng, 3300), 0.0)
    for i, at in enumerate([0.058, 0.088, 0.124, 0.168]):
        add(x, brass(n, 980 + 45 * i, 0.35, 0.025) + 0.25 * click(n, rng, 4600, 1.0) + 0.25 * wood(n, 760, rng, 0.02), at, 0.75 + 0.06 * i)
    add(x, brass(n, hz("A4"), 0.9, 0.09) + 0.6 * wood(n, 330, rng, 0.05) + 0.3 * click(n, rng, 2400), 0.222)
    return room(x, 0.12, rng, 0.2)


# --- Iri ---------------------------------------------------------------------------------

@cue("hurt", -23)
def hurt(n, rng):
    """A sharp breath in, then a small voiced 'uh' that is mostly air."""
    forms = [(690, 0.20, 1.0), (1420, 0.16, 0.75), (2750, 0.14, 0.5), (3900, 0.14, 0.3)]
    vowel = lambda f, k: sum(a * band(f, c * k, w) for c, w, a in forms)
    gasp = tf_noise(n, lambda t, f: (vowel(f, 1.12) + 0.10 * band(f, 5200, 0.6)) * ramp(t, 0, 0.035) * (1 - ramp(t, 0.06, 0.105)), rng, 512)
    out = tf_noise(n, lambda t, f: (vowel(f, 0.97 - 0.25 * np.clip(t - 0.1, 0, 0.2)) + 0.05 * band(f, 5200, 0.6)) * ramp(t, 0.105, 0.125)
                   * np.exp(-np.maximum(t - 0.125, 0) / 0.055), rng, 512)
    t = times(n)
    f0 = (268 - 190 * np.maximum(t - 0.11, 0)) * (1 + 0.006 * filt(rng.standard_normal(n), "low", 40) * 20)
    voiced = np.zeros(n)
    for h in range(1, 19):
        voiced += vowel(h * f0, 0.97) / h ** 0.75 * np.sin(2 * np.pi * h * np.cumsum(f0) / SR + h * 0.7)
    voiced *= ramp(t, 0.108, 0.13) * np.exp(-np.maximum(t - 0.13, 0) / 0.05)
    return room(0.75 * gasp / gasp.std() * 0.1 + out / out.std() * 0.1 + voiced / voiced.std() * 0.075, 0.08, rng, 0.2)


@cue("drink", -24)
def drink(n, rng):
    x = np.zeros(n)
    add(x, drop(n, 380, 820, 0.012, 0.055) + 0.5 * modal(n, [(1250, 1, 0.02)], 0.2) + 0.35 * click(n, rng, 1600, 3), 0.004, 1.1)
    add(x, tf_noise(n, lambda t, f: band(f, 2600, 0.7) * ramp(t, 0, 0.03) * np.exp(-np.maximum(t, 0) / 0.03), rng, 256), 0.05, 0.12)
    for at, f, g in [(0.165, 210, 0.9), (0.315, 185, 1.0)]:
        t = times(n)
        glide = f * (1 + 1.1 * ramp(t, 0.0, 0.085))
        body = np.sin(2 * np.pi * np.cumsum(glide) / SR) + 0.45 * np.sin(4 * np.pi * np.cumsum(glide) / SR) + 0.2 * np.sin(6 * np.pi * np.cumsum(glide) / SR)
        add(x, body * ramp(t, 0, 0.012) * (1 - ramp(t, 0.055, 0.115)), at, g)
        add(x, tf_noise(n, lambda t, fr: band(fr, 900, 0.7) * np.exp(-np.maximum(t, 0) / 0.02) * (t > 0), rng, 256), at, 0.35)
        add(x, drop(n, 700, 1100, 0.02, 0.04), at + 0.085, 0.22)
    return room(x, 0.08, rng, 0.2)


# --- Warnings. Each one has its own shape: clicks, rising whine, thin squeal, falling whistle, groan, rustle ---

@cue("tell_nipper", -19)
def tell_nipper(n, rng):
    x = np.zeros(n)
    for i, at in enumerate([0.004, 0.292, 0.58]):
        k = 1 + 0.05 * i
        jaw = modal(n, [(1840 * k, 1, 0.05), (2930 * k, 0.8, 0.04), (4370 * k, 0.6, 0.025), (6150 * k, 0.4, 0.015)], 0.1)
        add(x, 0.6 * jaw + wood(n, 360 * k, rng, 0.05, 0.8), at, 0.55 + 0.1 * i)
        add(x, jaw + 0.6 * click(n, rng, 3600, 2.5) + 0.4 * modal(n, [(720 * k, 1, 0.06)], 0.3), at + 0.047, 0.8 + 0.15 * i)
        spring = tone(1100 * k + 500 * np.exp(-times(n) / 0.03), n, [1, 0, 0.4]) * np.exp(-times(n) / 0.035)
        add(x, spring, at + 0.05, 0.11)
    return room(x, 0.14, rng, 0.25)


@cue("tell_knot", -20)
def tell_knot(n, rng):
    t = times(n)
    u = t / t[-1]
    f = lerp_exp(210, 930, u ** 1.25) * (1 + (0.004 + 0.018 * u) * np.sin(2 * np.pi * np.cumsum(5 + 11 * u) / SR))
    whine = tone(f, n, [1, 0.35, 0.5, 0.2, 0.28, 0.1, 0.14]) + 0.5 * tone(f * 1.007, n, [1, 0.3, 0.4, 0.15, 0.2])
    coil = stick_slip(n, lambda u: 11 + 46 * u * u, lambda u: 0.35 + 0.6 * u, [(1150, 1, 0.03), (1930, 0.7, 0.022), (3300, 0.4, 0.012)], rng, 0.04, lambda u: 0.8 + 0.5 * u)
    air = tf_noise(n, lambda t, f: band(f, lerp_exp(700, 3200, t), 0.4) * ramp(t, 0, 0.9), rng, 512)
    env = ramp(t, 0, 0.12) * (0.4 + 0.6 * u) * (1 - ramp(t, 0.955, 1.0))
    return room(0.3 * whine * env + 0.5 * coil + 0.35 * air * env, 0.12, rng, 0.3)


@cue("tell_stitch", -20)
def tell_stitch(n, rng):
    t = times(n)
    u = np.clip(t / 1.06, 0, 1)
    f = lerp_exp(520, 1480, u ** 1.5) * (1 + 0.012 * filt(rng.standard_normal(n), "low", 25) * 25)
    rough = 0.65 + 0.35 * np.tanh(3 * np.sin(2 * np.pi * np.cumsum(17 + 30 * u) / SR))
    squeal = tone(f, n, [1, 0.55, 0.5, 0.3, 0.22, 0.12]) * rough * ramp(t, 0.02, 0.5) * (1 - ramp(t, 1.04, 1.075))
    fibres = stick_slip(n, lambda u: 16 + 70 * u ** 2, lambda u: (0.6 + 0.4 * u) * (u < 0.88), [(1450, 1, 0.014), (2600, 0.8, 0.01), (4700, 0.5, 0.006)], rng, 0.3, lambda u: 0.8 + 0.7 * u)
    x = 0.17 * squeal + 0.65 * fibres
    add(x, pluck(hz("E6"), n, rng, 0.35, 0.8) * 0.8 + 0.3 * click(n, rng, 5200), 1.082, 1.2)
    return room(x, 0.12, rng, 0.25)


@cue("tell_wing", -20)
def tell_wing(n, rng):
    t = times(n)
    u = t / t[-1]
    f = lerp_exp(2150, 560, u ** 1.15) * (1 + 0.006 * np.sin(2 * np.pi * 6.2 * t))
    env = ramp(t, 0, 0.14) * (0.55 + 0.45 * u) * (1 - ramp(t, 0.9, 1.0))
    breath = filt(rng.standard_normal(n), "low", 130, 2)
    breath = breath / breath.std()
    whistle = tone(f, n, [1, 0.10, 0.05]) * (1 + 0.22 * breath)
    halo = tf_noise(n, lambda t, fr: band(fr, lerp_exp(2150, 560, np.clip(t, 0, 1) ** 1.15), 0.14), rng, 1024)
    wing = tf_noise(n, lambda t, fr: band(fr, 480, 0.9) * ramp(t, 0.35, 0.92) * (1 - ramp(t, 0.93, 1.0)), rng, 512)
    return room((0.5 * whistle + 0.45 * halo) * env + 0.4 * wing, 0.18, rng, 0.4)


TIMBER = [(168, 1, 0.09), (297, 0.95, 0.07), (462, 0.8, 0.055), (790, 0.6, 0.035), (1260, 0.4, 0.02), (2050, 0.2, 0.012)]


@cue("tell_stamp", -19)
def tell_stamp(n, rng):
    x = stick_slip(n, lambda u: 19 + 66 * u ** 1.4, lambda u: (0.45 + 0.55 * u) * (1 - ramp(np.array(u), 0.94, 1.0)), TIMBER, rng, 0.16, lambda u: 0.7 + 1.2 * u ** 1.3)
    t = times(n)
    u = t / t[-1]
    strain = tone(lerp_exp(82, 158, u ** 1.3) * (1 + 0.01 * np.sin(2 * np.pi * 7 * t)), n, [0.5, 1, 0.8, 0.7, 0.5, 0.35, 0.25, 0.15])
    x += 0.16 * strain * ramp(t, 0.1, 1.0) * (1 - ramp(t, 1.28, 1.38))
    add(x, wood(n, 540, rng, 0.05, 0.9), 1.27, 0.7)
    return room(x, 0.2, rng, 0.45)


@cue("tell_ring", -20)
def tell_ring(n, rng):
    ev, t = [], 0.01
    while t < 1.33:
        u = t / 1.4
        f = lerp_exp(1100, 5200, u) * np.exp(rng.normal(0, 0.45))
        ev.append((t, min(rng.pareto(2.2) + 0.2, 2.5) * (0.25 + 0.75 * u ** 1.4), [(f, 1, rng.uniform(0.004, 0.018)), (f * 1.62, 0.5, 0.006)]))
        t += rng.exponential(1 / (26 + 170 * u))
    fold = lambda t: 0.55 + 0.45 * np.sin(2 * np.pi * (5 * t + 5.5 * t * t))
    sheet = tf_noise(n, lambda t, f: band(f, lerp_exp(900, 4300, t / 1.4), 0.62) * (0.12 + ramp(t, 0, 1.3)) * (1 - ramp(t, 1.32, 1.4)) * fold(t) * ramp(t, 0, 0.05), rng, 512)
    return room(0.65 * grains(n, ev, rng) + 0.65 * sheet, 0.1, rng, 0.25)


# --- Clasps, freeing and stamps ------------------------------------------------------------

def latch(n, rng, f=700.0):
    x = brass(n, f, 0.7, 0.05) + 0.4 * wood(n, 420, rng, 0.04, 0.6) + 0.3 * click(n, rng, 3000)
    add(x, brass(n, f * 0.78, 0.9, 0.07) + 0.4 * click(n, rng, 2200), 0.031)
    return x


@cue("clasp_open", -19.5)
def clasp_open(n, rng):
    x = 0.7 * latch(n, rng)
    for i, name in enumerate(["D4", "A4", "D5", "F#5", "A5"]):
        add(x, reed(hz(name), n, rng, 0.5), 0.05 + 0.014 * i, [0.6, 0.5, 0.42, 0.36, 0.24][i])
    t = times(n)
    warm = sum(tone(hz(k) * d, n, [1, 0.3, 0.12]) for k in ["D4", "F#4", "A4"] for d in (0.998, 1.002))
    return room(x + 0.07 * warm * ramp(t, 0.05, 0.16) * (1 - ramp(t, 0.25, 0.5)), 0.25, rng, 0.5)


@cue("clasp_cap", -19)
def clasp_cap(n, rng):
    x = 0.5 * bell(hz("E6"), n, 1.4, 0.9) + 0.42 * bell(hz("A6"), n, 0.4, 0.7)
    x *= 1 - 0.85 * ramp(times(n), 0.33, 0.37)  # the lid closes on the ringing chime
    shut = 1.1 * latch(n, rng, 540) + 0.7 * drop(n, 260, 120, 0.015, 0.09)
    add(x, shut, 0.352, 0.95)
    return room(x, 0.2, rng, 0.35)


@cue("boss_free", -17.5)
def boss_free(n, rng):
    flutter = lambda t: 0.55 + 0.45 * np.sin(2 * np.pi * (11 * t - 2.6 * t * t))
    cloth = tf_noise(n, lambda t, f: (band(f, lerp_exp(420, 2100, t / 0.7), 0.85) + 0.25 * band(f, 5200, 0.6)) * ramp(t, 0, 0.16)
                     * np.exp(-np.maximum(t - 0.3, 0) / 0.33) * flutter(t), rng, 512)
    crack = tf_noise(n, lambda t, f: band(f, 1300, 1.1) * np.exp(-np.maximum(t - 0.1, 0) / 0.02) * (t > 0.098), rng, 128)
    x = 0.32 * cloth + 0.3 * crack
    for name, at, g in [("D3", 0.12, 0.5), ("A3", 0.13, 0.35), ("D5", 0.12, 0.8), ("A4", 0.46, 0.8), ("G3", 0.80, 0.4), ("D4", 0.82, 0.35), ("B4", 0.84, 0.3), ("E5", 0.80, 0.7)]:
        add(x, reed(hz(name), n, rng, 0.7) if name in ("D5", "A4", "E5") else pluck(hz(name), n, rng, 2.2, 0.4) * 1.4, at, g)
    add(x, bell(hz("E5"), n, 0.8, 2.2), 0.80, 0.55)
    for i, name in enumerate(["B5", "D6", "F#6", "B6"]):
        add(x, bell(hz(name), n, 0.2, 0.9), 0.95 + 0.09 * i, 0.10)
    return room(x, 0.4, rng, 1.1, 0.5) * (1 - ramp(times(n), 1.5, 1.8))


@cue("post_stamp", -19)
def post_stamp(n, rng):
    x = 1.2 * drop(n, 190, 92, 0.02, 0.17) + 0.8 * modal(n, [(240, 1, 0.09), (505, 0.6, 0.06), (910, 0.35, 0.035)], 1.2)
    x += 0.7 * tf_noise(n, lambda t, f: band(f, 850, 1.0) * np.exp(-np.maximum(t, 0) / 0.016) * (t > -0.002), rng, 128)
    peel = tf_noise(n, lambda t, f: band(f, 2600, 0.6) * ramp(t, 0.13, 0.2) * (1 - ramp(t, 0.21, 0.26)), rng, 256)
    x += 0.2 * peel
    for i, name in enumerate(["D6", "A5", "E6"]):  # three petals fold open on the ferry notes
        add(x, brass(n, 1150 + 160 * i, 0.4, 0.03) + 0.25 * click(n, rng, 3800, 1.2) + 0.34 * modal(n, [(hz(name), 1, 0.3), (hz(name) * 2.76, 0.2, 0.08)], 0.3), 0.33 + 0.055 * i, 0.8)
    return room(x, 0.2, rng, 0.35)


# --- Menus -------------------------------------------------------------------------------

@cue("ui_tap", -33)
def ui_tap(n, rng):
    x = tf_noise(n, lambda t, f: band(f, 2700, 0.75) * np.exp(-np.maximum(t, 0) / 0.006) * (t > -0.001), rng, 128)
    return x + 0.55 * modal(n, [(780, 1, 0.035), (1320, 0.5, 0.02)], 0.6)


@cue("ui_back", -33.5)
def ui_back(n, rng):
    x = tf_noise(n, lambda t, f: band(f, lerp_exp(3800, 1300, t / 0.09), 0.5) * ramp(t, -0.002, 0.018) * (1 - ramp(t, 0.03, 0.098)), rng, 256)
    add(x, modal(n, [(560, 1, 0.03)], 0.8), 0.052, 0.35)
    return x
