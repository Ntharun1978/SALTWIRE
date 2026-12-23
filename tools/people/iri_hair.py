"""Iri's hair: drawn up from a soft hairline to a high tie, a burst of curls above it and loose curls round the face."""
import numpy as np
from sdf import *
from part import Part
from strands import *
from shapes import put, tube, spline, one, turn_to
from people_bones import *
from make_hair import ringlets

KNOT = unit(np.array([0, 0.88, -0.47]))


def curl(start, way, bend, length, turn, droop, n):
    """A path that leaves along `way` and rolls up around `bend`, tighter towards its end."""
    at, d = np.array(start, float), unit(np.array(way, float))
    axis = unit(np.array(bend, float) - d * (np.array(bend, float) @ d))
    pts = []
    for i in range(n):
        t = i / (n - 1)
        pts.append(at.copy())
        a = turn * (0.4 + 1.2 * t) / (n - 1)
        d = d * np.cos(a) + np.cross(axis, d) * np.sin(a) + axis * (axis @ d) * (1 - np.cos(a))
        d = unit(d + np.array([0, -1.0, 0]) * droop / n)
        at = at + d * length / (n - 1) * (1.15 - 0.40 * t)
    return np.array(pts)


def build():
    from make_head import IRI
    p = Part()
    h = Hair(p, IRI, {})
    h.cap(KNOT, 6.5, layers=((0, 0.0), (2.4, 0.40)), cols=68, rows=12, wisps=0.05, groove=1.2, stop=0.94)
    rng = np.random.default_rng(3)
    # Short new hairs along the hairline.
    n = 56
    az = rng.uniform(-1.5, 1.5, n)
    d0 = aim(az, hairline(az) - 0.02)
    s = np.linspace(0, 1, 4)
    d = slerp(d0[:, None], np.broadcast_to(KNOT, (n, 4, 3)), (s[None] * rng.uniform(0.12, 0.24, n)[:, None])[..., None])
    side = np.cross(d0, KNOT)
    d = unit(d + side[:, None] * (rng.normal(0, 0.12, n)[:, None] * s ** 2)[..., None])
    q = on_head(d, h.head) + d * (0.8 + 8 * s ** 1.4)[None, :, None] * rng.uniform(0.6, 1.3, n)[:, None, None]
    h.locks(q, d, 8.0 * np.ones((n, 4)), cut0=0.55, cut1=0.9, seed=4, both=False, gloss=0.4)
    # The tie.
    root = on_head(KNOT[None], h.head)[0] - KNOT * 4
    m = turn_to(KNOT)
    band = [(33, -8), (39, -4), (41, 1), (41, 9), (39, 13), (34, 16)]
    a = np.linspace(0, 2 * np.pi, 27)[:-1]
    rows = np.stack([root + np.stack([np.cos(a) * (r + 1.2 * np.sin(5 * a + k)), np.full(26, y + 1.2 * np.sin(3 * a + 1)), np.sin(a) * (r + 1.2 * np.sin(5 * a + k))], 1) @ m for k, (r, y) in enumerate(band)])
    put(p, rows, 'ribbon', 'cloth', one(HEAD), tile=40, few=(2, 2))
    bun = one(BUN)
    for k in (-1, 1):
        t = np.linspace(0, 1, 9)
        line = spline([root + np.array([k * 12, 0, -40]), root + np.array([k * 30, -16, -66]), root + np.array([k * 38, -62, -80]), root + np.array([k * 54, -118, -74])], 9)
        wide = np.interp(t, [0, 0.25, 1], [5, 11, 13])
        x = np.linspace(-1, 1, 5)
        side = unit(np.array([1.0, 0, k * -0.5]))
        strip = line[:, None] + side * (x[None] * wide[:, None])[..., None] + np.array([0, 0, -1.0]) * (3.0 * np.cos(x * 2.2 + t[:, None] * 5))[..., None]
        strip[-1, :, 1] += 9 * np.abs(x)
        put(p, strip, 'ribbon', 'cloth', bun, closed=False, both=1.2, tile=40, few=(2, 2))
        knot = spline([root + np.array([0, 4, -41]), root + np.array([k * 20, 20, -52]), root + np.array([k * 34, 10, -56]), root + np.array([k * 20, -4, -50]), root + np.array([0, 2, -43])], 10)
        put(p, tube(knot, 6.5, 7, 0.4, ends=False, hint=(0, 0.3, 1)), 'ribbon', 'cloth', bun, tile=40, few=(2, 2))
    # The burst.
    b = Hair(p, IRI, {}, weigh=bun)
    core = root + KNOT * 44
    az, el = np.meshgrid(np.linspace(0, 2 * np.pi, 21), np.linspace(-1.2, 1.5, 10))
    ball = np.stack([np.cos(az) * np.cos(el), np.sin(el), np.sin(az) * np.cos(el)], -1) @ m
    b._sheet(core + ball * [46, 42, 46], np.stack([az * 0.5, el * 0.5], -1), np.full(az.shape, 0.02), 0.6, 0.5, 0.2, {}, ((2, 2), (3, 4)), False, ball)
    # Loose curls of three sizes, as strips of strands: the large ones give the outline, the small ones fill it.
    for n, reach, long, turn, wide, seed in ((38, 36, (84, 124), (4.2, 6.6), 18.0, 5), (44, 34, (70, 110), (6.5, 10.0), 14.0, 6), (22, 44, (50, 84), (7.0, 11.0), 9.0, 7)):
        d = spread(n, -0.62, 1.0, seed) @ m
        paths = np.stack([curl(core + d[i] * reach + rng.normal(0, 3, 3), d[i] + rng.normal(0, 0.22, 3), rng.normal(0, 1, 3), rng.uniform(*long), rng.uniform(*turn), 0.45, 10) for i in range(n)])
        size = wide * np.interp(np.linspace(0, 1, 10), [0, 0.3, 1], [0.8, 1, 0.20])[None] * rng.uniform(0.8, 1.2, n)[:, None]
        b.locks(paths, np.repeat(d[:, None], 10, 1), size, cut0=0.08, cut1=0.76, seed=seed, both=True, tone=rng.uniform(0.72, 1.2, n), slim=True)
    # Loose curls: a side-swept fringe, one before each ear and a few on the nape. They swing on their own bone.
    l = Hair(p, IRI, {}, weigh=one(LOCKS))
    sweep(l, rng)
    # Curls that spill out of it: over the forehead towards her left, and shorter at the other side.
    az = np.concatenate([np.linspace(-0.92, 1.08, 22), np.linspace(-0.70, 0.90, 14)])
    d = aim(az, hairline(az) + np.concatenate([np.full(22, 0.03), np.full(14, 0.15)]) + rng.normal(0, 0.035, 36))
    ringlets(l, d, 32, 1.2, 8.5, 11.5, 31, lift=9, close=0.65, rows=10, drop=0.65, both=True, ao=(0.62, 1.0), slim=True)
    for k in (-1, 1):
        tendrils(l, k, rng)
        nape = aim(np.pi - k * rng.uniform(0.35, 0.95, 5), rng.uniform(-0.62, -0.48, 5))
        ringlets(l, nape, 30, 1.5, 6.5, 8.0, 40 + k, lift=6, rows=10, drop=1.6, both=True, slim=True)
    return p.done((8300, 2600, 800))


def sweep(l, rng):
    """The fringe: locks that rise out of a parting, arch over the forehead with air below them and end above the brows."""
    s = np.linspace(0, 1, 9)
    for side, many, far, seed in ((1, 26, 1.0, 21), (-1, 13, 0.62, 22)):
        out, look = [], []
        for j in range(many):
            t = j / (many - 1)
            root = np.array([-14 + side * (2 + 10 * t) + rng.normal(0, 2), 0, 0])
            # Angle round the head and height above the middle of the skull along the lock.
            az = np.arctan2(root[0], 78) + side * s ** 0.9 * far * (1.08 - 0.34 * t) * rng.uniform(0.85, 1.12)
            el = 0.60 + 0.16 * t - (0.40 + 0.10 * t) * s ** 1.5 * rng.uniform(0.80, 1.06) * (1.0 if side > 0 else 0.92)
            el = el + 0.045 * np.sin(s * 7.5 + rng.uniform(0, 6.3)) * s
            d = aim(az, el)
            up = (3 + 7 * np.sin(np.pi * np.clip(s * 0.82 + 0.10, 0, 1)) + 2 * s ** 3) * (0.70 + 0.55 * t) * rng.uniform(0.85, 1.15)
            q = on_head(d, l.head) + d * up[:, None]
            # The tip flicks outwards.
            q = q + np.array([side * 5.0, 4.0 * rng.uniform(-0.4, 1.0), 0.0]) * (step(0.72, 1.0, s) ** 1.5)[:, None]
            out.append(q)
            look.append(d)
        n = len(out)
        wide = 15.0 * np.interp(s, [0, 0.25, 0.7, 1], [0.7, 1.0, 0.80, 0.14])[None] * rng.uniform(0.75, 1.25, n)[:, None]
        l.locks(np.array(out), np.array(look), wide, cut0=0.02, cut1=0.80, tone=rng.uniform(0.82, 1.2, n), both=False, slim=True, seed=seed, tiles=0.13, gloss=0.5)


def tendrils(l, k, rng):
    """Long loose spirals before the ear."""
    n = 6
    s = np.linspace(0, 1, 17)
    az = k * rng.uniform(1.00, 1.24, n)
    d = aim(az, hairline(az) + rng.uniform(0.0, 0.10, n))
    root = on_head(d, l.head)
    out = unit(d * [1, 0, 1])
    side = np.cross(out, [0, 1.0, 0])
    long = rng.uniform(58, 104, n)[:, None]
    f = rng.uniform(0, 6.28, n)[:, None] + k * s[None] * rng.uniform(2.0, 3.0, n)[:, None] * 2 * np.pi
    r = 6.2 * np.interp(s, [0, 0.2, 0.8, 1], [0.1, 0.9, 1.0, 0.6])[None] * rng.uniform(0.8, 1.2, n)[:, None]
    axis = root[:, None] + out[:, None] * (3 + 9 * np.sin(np.pi * np.clip(s * 0.9 + 0.08, 0, 1)))[None, :, None] + np.array([0, -1.0, 0]) * (long * s)[..., None]
    q = axis + out[:, None] * (np.cos(f) * r)[..., None] + side[:, None] * (np.sin(f) * r)[..., None]
    look = unit(out[:, None] * np.cos(f)[..., None] + side[:, None] * np.sin(f)[..., None])
    l.locks(q, look, 7.5 * np.interp(s, [0, 0.2, 0.8, 1], [0.7, 1, 0.9, 0.18])[None] * np.ones((n, 1)), cut0=0.05, cut1=0.72, seed=50 + k, both=True, tone=rng.uniform(0.85, 1.15, n), slim=True)
