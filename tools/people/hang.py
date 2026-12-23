"""Cloth that hangs free: skirts, coat tails, aprons, collars and scarves, as sheets over (u, v)."""
import numpy as np
from sdf import *
from figure_shape import *


def sweep(n_seed, count):
    rng = np.random.default_rng(n_seed)
    k = np.sort(rng.uniform(0.02, 0.98, count))
    return np.stack([k, rng.uniform(0.6, 1.0, count), rng.uniform(0.014, 0.032, count), rng.uniform(-0.03, 0.03, count)], 1)


def hang(top, low, flare, ease=10.0, gap=0.0, folds=8.0, seed=1, count=13, dip=0.0, hem=14.0, share=None):
    """Cloth from height `top` to `low`. `flare` is how far it stands out at the hem: (side, front, back).
    `gap` opens the front by that many degrees, `folds` is how deep the falls of cloth are at the hem."""
    falls = sweep(seed, count)

    def sheet(u, v, g, fine):
        body = Figure(**g)
        a0 = np.radians(gap)
        a = a0 + u * (2 * np.pi - 2 * a0)
        c, s = np.cos(a), np.sin(a)
        far = np.maximum(-c, 0)
        end = low - dip * far ** 2 + (dip * 0.4 * np.maximum(c, 0) ** 6 if gap else 0)
        y = top + (end - top) * v
        w, f, b = body.widths(np.maximum(y, 850))
        # The seat pushes the cloth out behind.
        b = b + 14 * bell(y, 850, 60) * body.girth
        out = np.clip((top - y) / (top - low), 0, 1.2) ** 1.15
        r = np.stack([np.sign(s) * np.abs(s) ** 0.92 * (w + ease + flare[0] * out), y, np.sign(c) * np.abs(c) ** 0.92 * (np.where(c > 0, f + flare[1] * out, b + flare[2] * out) + ease)], 1)
        n = np.stack([s, 0 * s, c], 1)
        wave = np.zeros_like(u)
        for k, h, wide, lean in falls:
            at = k + lean * v
            du = (u - at + 0.5) % 1 - 0.5 if not gap else u - at
            wide = wide * (0.75 + 0.7 * v)
            wave += h * (np.exp(-(du / wide) ** 2) - 0.45 * np.exp(-((np.abs(du) - 1.8 * wide) / wide) ** 2))
        r = r + n * (folds * wave * step(0.02, 0.75, v) * (0.35 + 0.65 * v))[:, None]
        if fine:
            down = (1 - v) * (top - low)
            t = u * 900
            d = stitch(down - hem, t) - 0.7 * bell(down, hem + 1.2, 1.0) + 0.5 * step(hem + 1, hem - 1, down)
            for k in ((0.25, 0.75) if gap else (0.25, 0.5, 0.75)):
                d = d + seam((u - k) * 900)
            if gap:
                for e in (u * 900, (1 - u) * 900):
                    d = d + stitch(e - 9, down) + 0.5 * step(12, 10, e)
            rng = np.random.default_rng(seed + 50)
            for _ in range(26):
                k, q = rng.uniform(0, 1), rng.uniform(0.05, 0.95)
                l, m = rng.uniform(0.05, 0.12), rng.uniform(-0.3, 0.3)
                line = u - k - m * 0.12 * (v - q)
                d = d + rng.uniform(0.4, 1.4) * bell(line, 0, 0.004) * bell(v, q, l)
            r = r + n * d[:, None]
        return r
    return sheet


def apron(low, ease, over=0.0):
    """Bib and skirt in one piece, tied at the waist."""
    def sheet(u, v, g, fine):
        body = Figure(**g)
        y = 1172 + (low - 1172) * v
        half = np.radians(np.interp(y, [low, 760, 900, 985, 1010, 1030, 1100, 1172], [70, 72, 74, 72, 48, 36, 32, 27]))
        a = (u - 0.5) * 2 * half
        w, f, _ = body.widths(np.maximum(y, 850))
        out = np.clip((985 - y) / (985 - low), 0, 1) ** 1.1
        bust = 34 * body.curve * body.girth * bell(y, 1140, 46) * bell(np.abs(a), 0.45, 0.5)
        c, s = np.cos(a), np.sin(a)
        lift = ease + 5 + over * out + 8 * bell(y, 1010, 40)
        # Hips are squarer than an ellipse, and a thigh that takes the weight comes forward and out.
        square = (np.abs(s) ** 2.25 + np.abs(c) ** 2.25) ** (-1 / 2.25)
        lift = lift + (4 + 12 * np.abs(s)) * bell(y, 850, 120)
        r = np.stack([s * (w * square + lift + 6 * out), y, c * (f * square + lift + bust + 5 * out)], 1)
        n = np.stack([s, 0 * s, c], 1)
        wave = sum(h * np.sin(a * k + p) for k, h, p in ((9, 0.6, 0.4), (14, 0.4, 2.0), (5, 0.6, 1.0)))
        r = r + n * (wave * (0.6 + 6.5 * out) * step(1000, 940, y) - 3.5 * bell(y, 984, 7))[:, None]
        if fine:
            edge = np.minimum(u, 1 - u) * 2 * half * (w + 20)
            d = stitch(edge - 7, y) + stitch((1 - v) * (1172 - low) - 9, a * 150) + stitch(1172 - y - 9, a * 150)
            pocket = np.maximum(np.abs(a * 150) - 62, np.abs(y - 850) - 46)
            d = d + 1.1 * step(1, -1, pocket) + stitch(pocket + 4, a * 150 + y) + seam(a * 150) * (pocket < 0)
            r = r + n * d[:, None]
        return r
    return sheet


def neck_ring(a, g, y=1322.0):
    """The edge of clothes round the neck at an angle from the front."""
    body = Figure(**g)
    k = 0.5 + 0.5 * body.girth
    c, s = np.cos(a), np.sin(a)
    w = (59 - 3 * body.curve) * k
    return np.stack([s * w, np.full_like(a, y), -5 + c * np.where(c > 0, 46 * k, (66 - 4 * body.curve) * k)], 1), np.stack([s, 0 * s, c], 1)


def collar(profile, gap=14.0, drop=26.0, points=16.0, wave=0.0, seed=2, thick=0.0):
    """A band round the neck that may turn over. `profile` holds (height, how far out). The front falls by `drop`."""
    prof = np.array(profile, float)
    phase = np.random.default_rng(seed).uniform(0, 6, 8)

    def sheet(u, v, g, fine):
        a0 = np.radians(gap)
        a = a0 + u * (2 * np.pi - 2 * a0)
        t = v * (len(prof) - 1)
        k = np.arange(len(prof))
        from scipy.interpolate import PchipInterpolator
        y, out = PchipInterpolator(k, prof[:, 0])(t), PchipInterpolator(k, prof[:, 1])(t)
        ring, n = neck_ring(a, g)
        front = np.maximum(np.cos(a), 0)
        ring[:, 1] = y - drop * front ** 3 - points * (np.maximum(np.cos(a - a0), 0) ** 24 + np.maximum(np.cos(a + a0), 0) ** 24) * step(0.5, 1, v)
        if wave:
            r = sum(np.sin(a * q + phase[i] + v * 7 * (-1) ** i) / (i + 1.5) for i, q in enumerate((3, 5, 7, 11)))
            out = out + wave * r
            ring[:, 1] += wave * 0.6 * np.sin(a * 4 + phase[5] + v * 5)
        return ring + n * out[:, None]
    return sheet
