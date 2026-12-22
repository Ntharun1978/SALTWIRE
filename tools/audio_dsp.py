"""Small synthesis kit behind tools/make_audio.py. Everything here is original and sample-free."""
import re
import zlib

import numpy as np
from scipy import ndimage, signal

SR = 44100
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def rng_for(name):
    """One fixed random stream per sound, so editing one cue never changes another."""
    return np.random.default_rng(zlib.crc32(name.encode()))


def hz(name):
    letter, sharp, octave = re.fullmatch(r"([A-G])(#?)(\d)", name).groups()
    return 440.0 * 2 ** ((NOTE[letter] + len(sharp) + 12 * (int(octave) + 1) - 69) / 12)


def db(x):
    return 10 ** (x / 20)


def n_of(seconds):
    return int(round(seconds * SR))


def times(n):
    return np.arange(n) / SR


def add(buf, x, at=0.0, gain=1.0):
    """Mixes x into a one-shot buffer and drops what does not fit."""
    i = n_of(at)
    m = min(len(x), len(buf) - i)
    if m > 0:
        buf[i:i + m] += gain * x[:m]


def add_loop(buf, x, at, gain=1.0, pan=0.0):
    """Mixes x into a stereo loop. Tails wrap round to the start, so the seam is exact."""
    idx = (n_of(at) + np.arange(len(x))) % buf.shape[1]
    angle = (pan + 1) * np.pi / 4
    np.add.at(buf[0], idx, x * gain * np.cos(angle))
    np.add.at(buf[1], idx, x * gain * np.sin(angle))


def filt(x, kind, f, order=2):
    return signal.sosfilt(signal.butter(order, f, kind, fs=SR, output="sos"), x)


def ramp(t, a, b):
    """0 before a, 1 after b, smooth between."""
    u = np.clip((t - a) / max(b - a, 1e-9), 0, 1)
    return u * u * (3 - 2 * u)


def lerp_exp(a, b, u):
    return a * (b / a) ** np.clip(u, 0, 1)


def band(f, centre, octaves):
    """Bell-shaped gain on a log frequency axis."""
    return np.exp(-0.5 * (np.log2(np.maximum(f, 20.0) / centre) / octaves) ** 2)


def tf_noise(n, gain, rng, win=1024, loop=False):
    """White noise painted with gain(t, f), a picture of its spectrum over time."""
    hop = win // 4
    w = np.sin(np.pi * (np.arange(win) + 0.5) / win)
    frames = int(np.ceil(n / hop)) if loop else int(np.ceil((n + win) / hop))
    if loop:
        assert n % hop == 0, "loop length must be a whole number of hops"
    f = np.fft.rfftfreq(win, 1 / SR)
    src = rng.standard_normal(n if loop else n + 2 * win)
    out = np.zeros(n if loop else n + 2 * win)
    for start in range(0, frames, 512):
        k = np.arange(start, min(start + 512, frames))
        idx = k[:, None] * hop + np.arange(win)
        if loop:
            idx %= n
        t = (k * hop + (win / 2 if loop else -win / 2)) / SR
        spec = np.fft.rfft(src[idx] * w, axis=1) * gain(t[:, None], f[None, :])
        np.add.at(out, idx, np.fft.irfft(spec, win, axis=1) * w / 2.0)
    return out if loop else out[win:win + n]


def contact(x, ms):
    """Softens a strike: a longer contact is a softer mallet."""
    m = max(int(ms * SR / 1000), 1)
    k = np.sin(np.pi * (np.arange(m) + 0.5) / m)
    return signal.fftconvolve(x, k / k.sum())[:len(x)]


def modal(n, modes, soft_ms=0.3, bend=None):
    """Struck solid. modes: (frequency, level, seconds to fall 60 dB)."""
    t = times(n)
    ph = t if bend is None else np.cumsum(bend(t)) / SR
    x = np.zeros(n)
    for f, a, t60 in modes:
        if f < SR * 0.45:
            x += a * np.exp(-6.908 * t / t60) * np.sin(2 * np.pi * f * ph)
    return contact(x, soft_ms)


def pluck(f, n, rng, t60=2.0, bright=0.5, pos=0.21, grain=0.35):
    """Karplus-Strong string with fractional tuning and a plucking-point notch."""
    s = 0.42 - 0.3 * bright
    d = SR / f - s
    m = int(d) - 1
    u = d - m
    lag = np.array([-(u - 1) * (u - 2) * (u - 3) / 6, u * (u - 2) * (u - 3) / 2,
                    -u * (u - 1) * (u - 3) / 2, u * (u - 1) * (u - 2) / 6])
    g = 10 ** (-3 / (f * t60))
    a = np.zeros(m + 5)
    a[0] = 1.0
    a[m:m + 5] -= np.convolve(lag, [g * (1 - s), g * s])
    p = int(round(SR / f))
    exc = np.zeros(n)
    k = min(p, n)
    tri = np.interp(np.arange(k) / p, [0, 0.5 * pos, pos, 1], [0, 1, 0, 0])
    exc[:k] = tri * (1 - grain) + grain * rng.standard_normal(k) * np.hanning(k)
    exc = filt(exc, "low", 900 + 6500 * bright, 1)
    back = max(int(pos * p), 1)
    exc[back:] -= 0.9 * exc[:-back].copy()
    return filt(signal.lfilter([1.0], a, exc), "high", max(40.0, f * 0.5), 1)


def in_step(x, y, f):
    """Delays y by less than one period so its fundamental adds to x. Out of step, the two would cancel."""
    m = min(len(x), n_of(0.12))
    e = np.exp(-2j * np.pi * f * times(m)) * np.hanning(m)
    turn = np.angle((y[:m] * e).sum() / (x[:m] * e).sum()) % (2 * np.pi)
    k = int(round(turn / (2 * np.pi) * SR / f))
    return np.concatenate([np.zeros(k), y[:len(y) - k]])


def tone(freq, n, harmonics, phase=0.0):
    """Harmonic oscillator that follows a frequency curve. Partials near the top fade out."""
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(freq, n)) / SR + phase
    x = np.zeros(n)
    for h, a in enumerate(harmonics, 1):
        x += a * np.sin(h * ph) * np.clip((16000 - h * np.broadcast_to(freq, n)) / 3000, 0, 1)
    return x


def grains(n, events, rng):
    """Many small knocks. events: (time, level, [(frequency, level, t60)])."""
    x = np.zeros(n)
    for at, level, modes in events:
        m = min(int(SR * max(q[2] for q in modes) * 1.1) + 32, n)
        add(x, modal(m, modes, 0.12), at, level)
    return x


def stick_slip(n, rate, level, modes, rng, jitter=0.25, slide=lambda u: 1.0):
    """Creaks: a surface sticks, slips and knocks its resonances at an uneven, changing rate."""
    t, end, ev = 0.004, n / SR, []
    while t < end:
        u = t / end
        k = slide(u)
        ev.append((t, level(u) * rng.uniform(0.55, 1.0),
                   [(f * k * rng.uniform(0.985, 1.015), a * rng.uniform(0.6, 1.2), q) for f, a, q in modes]))
        t += (1 + jitter * rng.standard_normal() * 0.8) / rate(u) if jitter else 1 / rate(u)
        t = max(t, ev[-1][0] + 0.0015)
    return grains(n, ev, rng)


def impulse_response(t60_low, t60_high, rng, n=None, predelay=0.012, early=6):
    """Synthetic room: a few early reflections, then noise that loses its treble first."""
    n = n or n_of(t60_low * 1.1)
    def shape(t, f):
        t60 = t60_high + (t60_low - t60_high) / (1 + (f / 1800.0) ** 1.4)
        return np.exp(-6.908 * np.maximum(t, 0) / t60) * ramp(f, 90, 260) * ramp(t, 0, predelay * 2)
    x = tf_noise(n, shape, rng, 512)
    for _ in range(early):
        at = rng.uniform(predelay * 0.4, predelay * 3.5)
        x[n_of(at)] += rng.choice([-1, 1]) * rng.uniform(2, 5) * np.exp(-at * 20)
    return x / np.sqrt((x ** 2).sum())


def room(x, wet, rng, t60=0.35, high=0.15):
    """Adds a small space to a one-shot, inside its own length."""
    ir = impulse_response(t60, high, rng, predelay=0.004)
    return x + wet * signal.fftconvolve(x, ir)[:len(x)]


def hall_loop(buf, wet, rng, low, high):
    """Stereo reverb worked out on a circle, so the tail of the last bar rings into the first."""
    n = buf.shape[1]
    out = buf.copy()
    mid = buf.mean(axis=0)
    for c in range(2):
        ir = np.zeros(n)
        h = impulse_response(low, high, rng, predelay=0.02)
        ir[:len(h)] = h
        send = np.fft.rfft(0.6 * buf[c] + 0.4 * mid)
        out[c] += wet * np.fft.irfft(send * np.fft.rfft(ir), n)
    return out


def filt_loop(x, response):
    """Zero-phase filter on a circle. response(f) is a gain."""
    n = x.shape[-1]
    return np.fft.irfft(np.fft.rfft(x) * response(np.fft.rfftfreq(n, 1 / SR)), n)


# --- Loudness, after ITU-R BS.1770 -------------------------------------------------------

def k_weight(x):
    def biquad(f0, q, gain=None):
        k = np.tan(np.pi * f0 / SR)
        a0 = 1 + k / q + k * k
        a = [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]
        if gain is None:
            return [1, -2, 1], a
        vh = 10 ** (gain / 20)
        vb = vh ** 0.4996667741545416
        return [(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0], a
    y = signal.lfilter(*biquad(1681.974450955533, 0.7071752369554196, 3.999843853973347), x)
    return signal.lfilter(*biquad(38.13547087602444, 0.5003270373238773), y)


def blocks(x):
    """Loudness of every 400 ms window. Short sounds are padded with silence first."""
    x = np.atleast_2d(x)
    w = n_of(0.4)
    x = np.pad(x, ((0, 0), (0, max(w, 0))))
    e = np.cumsum((k_weight(x) ** 2).sum(axis=0))
    e = np.concatenate([[0], e])
    i = np.arange(0, x.shape[1] - w + 1, n_of(0.02))
    return -0.691 + 10 * np.log10(np.maximum((e[i + w] - e[i]) / w, 1e-12))


def loudness(x, loop=False):
    """One-shots: the loudest 400 ms. Loops: gated programme loudness of two passes."""
    if not loop:
        return float(blocks(x).max())
    b = blocks(np.tile(np.atleast_2d(x), 2))
    p = 10 ** (b[b > -70] / 10)
    p = p[10 * np.log10(p) > 10 * np.log10(p.mean()) - 10]
    return float(10 * np.log10(p.mean()))


def true_peak(x):
    """Peak in dBFS after four-times oversampling, which finds peaks between samples."""
    y = signal.resample_poly(np.atleast_2d(x), 4, 1, axis=1)
    return float(20 * np.log10(max(np.abs(y).max(), 1e-9)))


def tame(x, ceiling):
    """Leaves quiet samples alone and rounds the tallest peaks under the ceiling."""
    knee = 0.6 * ceiling
    a = np.abs(x)
    over = np.maximum(a - knee, 0)
    room_left = ceiling - knee
    return np.sign(x) * np.where(a > knee, knee + room_left * np.tanh(over / room_left), a)


def limit_loop(x, ceiling, ms=9.0):
    """Look-ahead limiter on a circle: dips the volume around a peak instead of bending its shape."""
    w = 2 * (int(ms * SR / 2000)) + 1
    need = np.minimum(1.0, ceiling / np.maximum(np.abs(x).max(axis=0), 1e-9))
    held = ndimage.minimum_filter1d(need, w, mode="wrap")
    k = np.hanning(w + 2)[1:-1]
    return x * ndimage.convolve1d(held, k / k.sum(), mode="wrap")


def master(x, target, loop=False):
    """Removes DC, sets the loudness, rounds peaks and closes both ends."""
    x = np.atleast_2d(np.asarray(x, float))
    n = x.shape[1]
    ceiling = db(-6.0 if loop else -2.0)  # layers add up, so they leave more headroom
    if loop:
        x = filt_loop(x, lambda f: (f / 30.0) ** 2 / (1 + (f / 30.0) ** 2))
    else:
        x = signal.sosfilt(signal.butter(2, 35, "high", fs=SR, output="sos"), x)
        fade = np.ones(n)
        a, b = min(n_of(0.0012), n // 8), min(n_of(0.03), n // 4)
        fade[:a] = 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
        fade[-b:] = 0.5 + 0.5 * np.cos(np.pi * np.arange(1, b + 1) / b)
        x = x * fade
    first = gain = db(target - loudness(x, loop))
    for _ in range(12):
        y = limit_loop(x * gain, ceiling) if loop else tame(x * gain, ceiling)
        short = target - loudness(y, loop)
        if abs(short) < 0.05:
            break
        gain = min(gain * db(short), first * 2)  # never crush a sound just to reach a number
    return y - (y.mean(axis=1, keepdims=True) if loop else 0)
