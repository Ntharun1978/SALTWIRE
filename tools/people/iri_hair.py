"""Iri's hair: drawn up from a soft hairline to a high tie, a burst of curls above it and loose curls round the face."""
import numpy as np
from sdf import *
from part import Part
from strands import *
from shapes import put, tube, lathe, spline, one, turn_to
from people_bones import *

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


def cord(hair, path, thick, seed, seg=6):
    """One curl as a grooved, tapered roll of strands with a few loose hairs beside it."""
    n = len(path)
    t = np.linspace(0, 1, n)
    rng = np.random.default_rng(seed)
    r = thick * np.interp(t, [0, 0.25, 0.6, 1], [0.75, 1.0, 0.85, 0.22])
    rows = tube(path, r, seg, 0.72, ends=False, hint=rng.normal(0, 1, 3), twist=0.22)
    rows = np.concatenate([rows, rows[:, :1]], 1)
    rr, cc = rows.shape[:2]
    down = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]) / 170.0
    uv = np.stack(np.meshgrid(np.linspace(0, 0.36, cc) + rng.random(), down + rng.random()), -1)
    centre = np.repeat(rows[:, :-1].mean(1, keepdims=True), cc, 1)
    cut = np.repeat(np.interp(t, [0, 0.55, 1], [0.0, 0.05, 0.62])[:, None], cc, 1)
    hair._sheet(rows, uv, cut, rng.uniform(0.82, 1.18), 0.60 + 0.40 * np.repeat(np.sin(np.pi * np.clip(t * 0.8 + 0.15, 0, 1))[:, None], cc, 1), 0.5, {}, ((2, 2), (4, 3)), False, rows - centre)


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
    count = 58
    for i in range(count):
        y = 1 - (i + 0.5) / count * 1.52
        f = i * 2.39996
        r = np.sqrt(max(1 - y * y, 0))
        way = np.array([np.cos(f) * r, y, np.sin(f) * r]) @ m
        bend = np.cross(way, np.array([np.cos(f * 1.7), 0.6, np.sin(f * 1.7)]) @ m) * (1 if i % 2 else -1)
        path = curl(core + way * 34 + rng.normal(0, 3, 3), way + rng.normal(0, 0.12, 3), bend, rng.uniform(88, 138), rng.uniform(4.0, 7.2), rng.uniform(0.3, 0.9), 11)
        cord(b, path, rng.uniform(8.5, 12.5), 100 + i, 6)
    n = 70
    d = spread(n, -0.5, 1.0, 5) @ m
    paths = np.stack([curl(core + d[i] * 40, d[i], rng.normal(0, 1, 3), rng.uniform(60, 125), rng.uniform(2.5, 7), 0.4, 7) for i in range(n)])
    b.locks(paths, np.repeat(d[:, None], 7, 1), np.full((n, 7), 13.0), cut0=0.45, cut1=0.9, seed=8, both=True)
    # Loose curls: a side-swept fringe, one before each ear and a few on the nape. They swing on their own bone.
    l = Hair(p, IRI, {}, weigh=one(LOCKS))
    top = on_head(unit(np.array([[-0.12, 0.62, 0.77]])), l.head)[0]
    fringe = [([0.75, 0.42, 0.55], [-0.55, -0.35, 0.75], 150, 2.9, 1.1), ([0.92, 0.40, 0.30], [-0.35, -0.2, 0.9], 170, 2.6, 1.0), ([0.60, 0.50, 0.62], [-0.55, -0.3, 0.75], 128, 3.3, 1.0), ([-0.72, 0.36, 0.55], [0.45, 0.25, -0.85], 118, 3.1, 1.1), ([-0.85, 0.40, 0.30], [0.40, 0.25, -0.85], 134, 2.8, 1.1)]
    k = 0
    for way, bend, size, turn, droop in fringe:
        for j in range(8):
            path = curl(top + np.array([rng.normal(0, 13), rng.normal(4, 3), rng.normal(-4, 3)]), np.array(way) + rng.normal(0, 0.14, 3), np.array(bend) + rng.normal(0, 0.16, 3), size * rng.uniform(0.62, 0.98), -turn * rng.uniform(0.9, 1.7), droop, 12)
            cord(l, clear(path, l.head, 5.0), rng.uniform(2.4, 4.6), 300 + k, 5)
            k += 1
    for s_ in (-1, 1):
        temple = on_head(unit(np.array([[s_ * 0.90, 0.26, 0.40]])), l.head)[0]
        for j in range(7):
            path = curl(temple + rng.normal(0, 4, 3), np.array([s_ * 0.10, -0.95, 0.02]) + rng.normal(0, 0.10, 3), np.array([rng.choice([-1.0, 1.0]), 0, s_ * 0.35]) + rng.normal(0, 0.3, 3), rng.uniform(60, 118), rng.uniform(2.5, 5.0), 0.8, 11)
            cord(l, clear(path, l.head, 4.0), rng.uniform(2.2, 3.8), 400 + k, 5)
            k += 1
        nape = on_head(unit(np.array([[s_ * 0.42, -0.50, -0.74]])), l.head)[0]
        for j in range(4):
            path = curl(nape + rng.normal(0, 7, 3), np.array([s_ * 0.3, -0.75, -0.35]) + rng.normal(0, 0.15, 3), np.array([1.0, 0, s_ * 0.5]), rng.uniform(45, 85), -rng.uniform(2.5, 4.5), 0.3, 8)
            cord(l, clear(path, l.head, 3.0), rng.uniform(3.4, 5.4), 500 + k, 5)
            k += 1
    return p.done((11500, 4200, 1300))


def clear(path, head, room):
    """Pushes a curl out of the head."""
    q = path.astype(np.float32)
    for _ in range(4):
        d = head(q)
        q = q + slope(head, q, 1.0) * np.maximum(room - d, 0)[:, None]
    return q.astype(float)
