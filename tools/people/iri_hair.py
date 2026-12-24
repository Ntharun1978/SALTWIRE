"""Iri's hair: drawn back from a soft hairline to a high tie, a round puff of tight coils above it and a few loose curls."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
from sdf import *
from part import Part, grid, to_game
from strands import *
from shapes import put, tube, spline, one, turn_to
from people_bones import *

KNOT = unit(np.array([0, 0.90, -0.44]))
LINE = np.array([(0, 0.485), (0.14, 0.505), (0.40, 0.50), (0.62, 0.43), (0.82, 0.29), (1.00, 0.07), (1.16, -0.16), (1.28, -0.42), (1.44, -0.24), (1.75, -0.30), (2.1, -0.50), (3.1416, -0.62)])
# One tile of coils is this wide, in millimetres.
TILE = 46.0


class Skull:
    """A real head seen from its middle, in place of a sculpted one."""

    def __init__(self, solid):
        self.solid = solid

    def cast(self, centre, d):
        at, ray, _ = self.solid.ray.intersects_location(np.tile(np.asarray(centre, float), (len(d), 1)), d.astype(float), multiple_hits=False)
        out = np.asarray(centre, float) + d * 85.0
        out[ray] = at
        return out


def above(p):
    """How far a point lies above the hairline, in radians."""
    d = unit(p - CENTRE)
    az = np.arctan2(d[..., 0], d[..., 2])
    return np.arcsin(np.clip(d[..., 1], -1, 1)) - hairline(az, 0.0, LINE) + 0.014 * np.sin(az * 19 + 1) + 0.010 * np.sin(az * 43)


def coils(size=512, many=560, seed=9):
    """Tight curls seen from above, on a tile: red says how far out a hair reaches, green its shade."""
    rng = np.random.default_rng(seed)
    px = size / TILE
    high, tone = Image.new('L', (size, size), 0), Image.new('L', (size, size), 0)
    a, b = ImageDraw.Draw(high), ImageDraw.Draw(tone)
    for k in range(many):
        reach = (k + 0.5) / many
        c = rng.uniform(0, size, 2)
        turns, r0, r1 = rng.uniform(1.1, 2.4), rng.uniform(1.6, 2.8), rng.uniform(3.2, 5.4)
        s = np.linspace(0, 1, 30)
        t = rng.uniform(0, 6.28) + rng.choice([-1, 1]) * s * turns * 2 * np.pi
        r = (r0 + (r1 - r0) * s) * px
        drift = rng.normal(0, 3.0, 2) * px
        x, y = c[0] + np.cos(t) * r + drift[0] * s, c[1] + np.sin(t) * r * rng.uniform(0.6, 1) + drift[1] * s
        shade = int(rng.uniform(90, 255))
        for i in range(29):
            for ox in (-size, 0, size):
                for oy in (-size, 0, size):
                    line = [(x[i] + ox, y[i] + oy), (x[i + 1] + ox, y[i + 1] + oy)]
                    if -20 < line[0][0] < size + 20 and -20 < line[0][1] < size + 20:
                        a.line(line, fill=int(255 * reach * (0.80 + 0.20 * np.sin(np.pi * s[i]))), width=6)
                        b.line(line, fill=shade, width=6)
    h = gaussian_filter(np.asarray(high, np.float32) / 255, 0.8, mode='wrap')
    # Every height covers the same share of the tile, and coils gather in clumps with dark gaps between them.
    clump = gaussian_filter(rng.normal(size=h.shape), 24, mode='wrap')
    h = h / h.std() + 0.9 * clump / clump.std()
    h = (h.ravel().argsort().argsort() / h.size).reshape(h.shape)
    g = gaussian_filter(np.asarray(tone, np.float32) / 255, 0.8, mode='wrap')
    return np.stack([h, g, np.zeros_like(h)], -1)


def puff(part, core, size, m, weigh, layers=8, across=6):
    """A ball of coils: thin shells, each showing only the hairs that reach it."""
    line = np.linspace(-1, 1, across)
    A, B = np.meshgrid(np.tan(line * np.pi / 4), np.tan(line * np.pi / 4))
    sheets = []
    for axis in range(3):
        for s in (-1, 1):
            d = np.stack([np.full_like(A, float(s)), A * s, B], -1)
            sheets.append(unit(np.roll(d, axis, -1)))
    lump = lambda d: 1 + 0.05 * np.sin(d[..., 0] * 5 + 1) * np.sin(d[..., 1] * 4) + 0.045 * np.sin(d[..., 2] * 6 + d[..., 0] * 3)
    for k in range(-1, layers):
        t = max(k, 0) / (layers - 1)
        for i, d in enumerate(sheets):
            grow = (0.74 + 0.40 * t if k >= 0 else 0.73) * lump(d)
            q = core + (d * size * grow[..., None]) @ m
            out = unit((d / size) @ m).reshape(-1, 3)
            p = to_game(q.reshape(-1, 3))
            g = grid(across, across)
            f = np.cross(p[g[:, 1]] - p[g[:, 0]], p[g[:, 2]] - p[g[:, 0]])
            n = out * [1, 1, -1.0]
            # The engine's order: faces are turned when the pieces are written.
            g = g[:, ::-1] if (f * n[g].sum(1)).sum() < 0 else g
            uv = np.stack([np.arctan(A), np.arctan(B)], -1).reshape(-1, 2) * size[0] / TILE + np.array([0.37, 0.21]) * i + 0.05 * t * np.array([np.sin(i * 2.0), np.cos(i * 1.3)])
            thin = grid(across, across, [0, 2, 5], [0, 2, 5])
            f = np.cross(p[thin[:, 1]] - p[thin[:, 0]], p[thin[:, 2]] - p[thin[:, 0]])
            thin = thin[:, ::-1] if (f * n[thin].sum(1)).sum() < 0 else thin
            none = np.zeros((0, 3), int)
            some = k in (-1, 2, 4, 6)
            part.add(p, g, 'hair', 'coil', n=n.astype(np.float32), uv=np.full((len(p), 2), max(t, 0.0) if k >= 0 else -1.0), uv2=uv, ao=0.35 + 0.65 * (0.45 + 0.55 * t) * (0.62 + 0.38 * out[:, 1] * 0.5 + 0.19), weigh=weigh,
                     lods=[thin if some else none, thin if k in (0, 4) else none], hold=True, tone=1.0)


def root(head):
    return on_head(KNOT[None], head)[0] - KNOT * 5


def build(solid):
    p = Part()
    skull = Skull(solid)
    h = Hair(p, {}, {}, head=skull, line=LINE)
    h.cap(KNOT, 5.0, layers=((0, 0.0), (1.8, 0.42)), cols=68, rows=12, wisps=0.0, groove=1.0, stop=0.95)
    rng = np.random.default_rng(3)
    # Short new hairs along the hairline.
    n = 150
    az = rng.uniform(-1.30, 1.30, n)
    d0 = aim(az, hairline(az, 0.0, LINE) - rng.uniform(0.0, 0.07, n))
    s = np.linspace(0, 1, 5)
    d = slerp(d0[:, None], np.broadcast_to(KNOT, (n, 5, 3)), (s[None] * rng.uniform(0.08, 0.22, n)[:, None])[..., None])
    side = np.cross(d0, KNOT)
    d = unit(d + side[:, None] * (rng.normal(0, 0.16, n)[:, None] * s ** 2)[..., None])
    q = on_head(d, skull) + d * (0.5 + 4.5 * s ** 1.6)[None, :, None] * rng.uniform(0.4, 1.4, n)[:, None, None]
    h.locks(q, d, 6.0 * np.ones((n, 5)), cut0=0.58, cut1=0.86, seed=4, both=False, gloss=0.3)
    # The tie.
    at = root(skull)
    m = turn_to(KNOT)
    band = [(30, -6), (35, -3), (37, 1), (37, 7), (35, 11), (30, 14)]
    a = np.linspace(0, 2 * np.pi, 27)[:-1]
    rows = np.stack([at + np.stack([np.cos(a) * (r + 1.2 * np.sin(5 * a + k)), np.full(26, y + 1.2 * np.sin(3 * a + 1)), np.sin(a) * (r + 1.2 * np.sin(5 * a + k))], 1) @ m for k, (r, y) in enumerate(band)])
    put(p, rows, 'ribbon', 'cloth', one(HEAD), tile=40, few=(2, 2))
    bun = one(BUN)
    for k in (-1, 1):
        t = np.linspace(0, 1, 9)
        line = spline([at + np.array([k * 12, 0, -36]), at + np.array([k * 30, -16, -62]), at + np.array([k * 38, -62, -76]), at + np.array([k * 54, -118, -70])], 9)
        wide = np.interp(t, [0, 0.25, 1], [5, 11, 13])
        x = np.linspace(-1, 1, 5)
        way = unit(np.array([1.0, 0, k * -0.5]))
        strip = line[:, None] + way * (x[None] * wide[:, None])[..., None] + np.array([0, 0, -1.0]) * (3.0 * np.cos(x * 2.2 + t[:, None] * 5))[..., None]
        strip[-1, :, 1] += 9 * np.abs(x)
        put(p, strip, 'ribbon', 'cloth', bun, closed=False, both=1.2, tile=40, few=(2, 2))
        knot = spline([at + np.array([0, 4, -37]), at + np.array([k * 20, 20, -48]), at + np.array([k * 34, 10, -52]), at + np.array([k * 20, -4, -46]), at + np.array([0, 2, -39])], 10)
        put(p, tube(knot, 6.5, 7, 0.4, ends=False, hint=(0, 0.3, 1)), 'ribbon', 'cloth', bun, tile=40, few=(2, 2))
    # Single curls that spring out of the puff.
    b = Hair(p, {}, {}, weigh=bun, head=skull)
    core = at + KNOT * 45
    many = 34
    d = spread(many, -0.50, 1.0, 5) @ m
    corkscrew(b, core + d * 42, unit(d + rng.normal(0, 0.45, (many, 3))), rng.uniform(16, 32, many), 3.4, 2.6, 4.4, 19, 0.45, rng, 5)
    # Loose curls before the ears and on the nape. They swing on their own bone.
    l = Hair(p, {}, {}, weigh=one(LOCKS), head=skull)
    for k in (-1, 1):
        az = k * np.array([1.12, 1.19, 1.25])
        d = aim(az, hairline(az, 0.0, LINE) + np.array([0.10, 0.05, 0.02]))
        corkscrew(l, on_head(d, skull) + d * 2.5, unit(d * 0.30 + [0, -1.0, 0.06]), np.array([58, 74, 50]) * rng.uniform(0.9, 1.1, 3), 3.5, 6.5, 5.6, 46, 0.15, rng, 50 + k)
    az = np.pi + np.linspace(-0.55, 0.55, 7) + rng.normal(0, 0.04, 7)
    d = aim(az, hairline(az, 0.0, LINE) + 0.03)
    corkscrew(l, on_head(d, skull) + d * 2, unit(d * 0.5 + [0, -1.0, 0]), rng.uniform(16, 32, 7), 3.2, 3.0, 4.5, 21, 0.4, rng, 71)
    return p.done((8300, 2600, 780))


def corkscrew(hair, start, way, long, radius, turns, wide, rows, droop, rng, seed):
    """Strips that wind like a spring from `start` along `way`."""
    n = len(start)
    s = np.linspace(0, 1, rows)
    way = unit(np.asarray(way, float))
    a = unit(np.cross(way, rng.normal(0, 1, (n, 3)) + [0.1, 0, 0]))
    b = np.cross(way, a)
    f = rng.uniform(0, 6.28, n)[:, None] + rng.choice([-1, 1], n)[:, None] * s[None] ** 0.9 * turns * rng.uniform(0.85, 1.2, n)[:, None] * 2 * np.pi
    r = radius * rng.uniform(0.8, 1.2, n)[:, None] * np.interp(s, [0, 0.15, 0.8, 1], [0.2, 1.0, 0.95, 0.55])
    far = np.asarray(long, float)[:, None] * s
    q = start[:, None] + way[:, None] * far[..., None] + np.array([0, -1.0, 0]) * (droop * far * s)[..., None]
    q = q + a[:, None] * (np.cos(f) * r)[..., None] + b[:, None] * (np.sin(f) * r)[..., None]
    look = unit(a[:, None] * np.cos(f)[..., None] + b[:, None] * np.sin(f)[..., None])
    w = wide * np.interp(s, [0, 0.15, 0.75, 1], [0.7, 1, 0.9, 0.25])[None] * rng.uniform(0.8, 1.2, n)[:, None]
    hair.locks(q, look, w, cut0=0.03, cut1=0.72, tone=rng.uniform(0.75, 1.15, n), both=True, slim=True, seed=seed, gloss=0.35, ao=(0.7, 1.0))
