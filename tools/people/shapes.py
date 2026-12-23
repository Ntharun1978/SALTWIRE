"""Small solid shapes with soft edges for buckles, buttons, tools and hats. Points are millimetres with z forwards."""
import numpy as np
from sdf import *
from part import grid, smooth, to_game, KINDS
from people_bones import *


def one(bone):
    return lambda p: (np.tile([bone, 0, 0, 0], (len(p), 1)), np.tile([1.0, 0, 0, 0], (len(p), 1)))


def put(part, rows, slot, kind, weigh, closed=True, tile=60.0, gloss=0.3, extra=0.5, tone=1.0, ao=None, moves=None, few=None, both=False, near=None, hold=False):
    """Skins rows of points (r, c, 3). `moves` maps names to one shift, or to shifted rows."""
    q = np.asarray(rows, np.float32)
    if closed:
        q = np.concatenate([q, q[:, :1]], 1)
    r, c = q.shape[:2]
    p = to_game(q.reshape(-1, 3))
    t = grid(r, c)
    n = smooth(p, t)
    mid = q.reshape(-1, 3).mean(0)
    # Faces point away from the middle of each row, or from the middle of the whole for open sheets.
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    centre = to_game(np.repeat(q[:, :-1].mean(1, keepdims=True), c, 1).reshape(-1, 3)) if closed else to_game(mid)[None]
    out = (p - centre)
    if (f * out[t].mean(1)).sum() < 0:
        t, n = t[:, ::-1], -n
    along = np.cumsum(np.concatenate([np.zeros((r, 1)), np.linalg.norm(np.diff(q, axis=1), axis=2)], 1), 1)
    down = np.cumsum(np.concatenate([np.zeros((1, c)), np.linalg.norm(np.diff(q, axis=0), axis=2)], 0), 0)
    uv2 = np.stack([along.ravel() / tile, down.ravel() / tile], 1)
    kr, kc = few or (2, 2)
    from garment import keep
    flip = lambda g: g if len(g) == 0 or (np.cross(p[g[:, 1]] - p[g[:, 0]], p[g[:, 2]] - p[g[:, 0]]) * n[g].mean(1)).sum() > 0 else g[:, ::-1]
    lods = [flip(grid(r, c, keep(r, kr), keep(c, kc))), flip(grid(r, c, keep(r, kr * 2), keep(c, kc * 2)))]
    shift = {}
    for k, m in (moves or {}).items():
        m = np.asarray(m, np.float32)
        if m.ndim == 1:
            shift[k] = np.tile(to_game(m), (len(p), 1))
        else:
            m = np.concatenate([m, m[:, :1]], 1) if closed else m
            shift[k] = to_game((m - q).reshape(-1, 3))
    if ao is None:
        ao = 0.80 + 0.20 * n[:, 1]
    elif np.ndim(ao) == 1 and len(ao) == r:
        ao = np.repeat(ao, c)
    if near is not None:
        ao = ao * (0.4 + 0.6 * hollow(near, q.reshape(-1, 3), n * [1, 1, -1], (5, 14, 32)))
    if both:
        part.add(p - n * both * 0.001, t[:, ::-1], slot, kind, n=-n, uv2=uv2, ao=np.asarray(ao) * 0.55, gloss=gloss, extra=extra, tone=0.8, weigh=lambda _: weigh(q.reshape(-1, 3)), lods=[g[:, ::-1] for g in lods], morphs=shift)
    return part.add(p, t, slot, kind, n=n, uv2=uv2, ao=ao, gloss=gloss, extra=extra, tone=tone if np.ndim(tone) < 1 or len(np.atleast_1d(tone)) != r else np.repeat(tone, c), weigh=lambda _: weigh(q.reshape(-1, 3)), lods=lods, morphs=shift, hold=hold)


def turn_to(way, up=(0, 1, 0)):
    """Rows: x, the way, z, for shapes that stand along a direction."""
    y = np.asarray(way, float) / np.linalg.norm(way)
    x = np.cross(y, up)
    if np.linalg.norm(x) < 1e-3:
        x = np.cross(y, [0, 0, 1.0])
    x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)])


def lathe(centre, way, profile, seg=16, up=(0, 1, 0), arc=None):
    """(radius, height) pairs spun around a direction."""
    m = turn_to(way, up)
    a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    return np.stack([np.asarray(centre) + np.stack([np.cos(a) * r, np.full(seg, h), np.sin(a) * r], 1) @ m for r, h in profile])


def tube(points, radii, seg=8, flat=1.0, hint=(0, 0, 1), ends=True, power=1.0, twist=0.0):
    """A tube through points; `flat` squeezes it across `hint`."""
    pts = np.asarray(points, float)
    way = np.gradient(pts, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    radii = np.broadcast_to(np.asarray(radii, float), (len(pts),))
    side = np.asarray(hint, float)
    rows = []
    a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    for i, (p, w, r) in enumerate(zip(pts, way, radii)):
        side = side - w * (side @ w)
        if np.linalg.norm(side) < 1e-4:
            side = np.cross(w, [0.3, 0.8, 0.2])
        side = side / np.linalg.norm(side)
        up = np.cross(w, side)
        b = a + twist * i
        c, s = np.sign(np.cos(b)) * np.abs(np.cos(b)) ** power, np.sign(np.sin(b)) * np.abs(np.sin(b)) ** power
        ring = p + side * (c * r)[:, None] + up * (s * r * flat)[:, None]
        if ends and i == 0:
            rows += [np.tile(p - w * r * 0.55 * min(1, flat * 1.5), (seg, 1)), p + (ring - p) * 0.72 - w * r * 0.36 * min(1, flat * 1.5)]
        rows.append(ring)
        if ends and i == len(pts) - 1:
            rows += [p + (ring - p) * 0.72 + w * r * 0.36 * min(1, flat * 1.5), np.tile(p + w * r * 0.55 * min(1, flat * 1.5), (seg, 1))]
    return np.stack(rows)


def spline(points, count):
    from scipy.interpolate import CubicSpline
    p = np.asarray(points, float)
    t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    return CubicSpline(t, p)(np.linspace(0, t[-1], count))


def slab(centre, turn, size, soft=3.0, seg=4):
    """A box with rounded edges, `seg` points on each corner. Rows run along the turned y axis."""
    hx, hy, hz = np.asarray(size, float) / 2
    soft = min(soft, hx * 0.98, hy * 0.98, hz * 0.98)
    ring = []
    for k, (sx, sz) in enumerate([(1, 1), (-1, 1), (-1, -1), (1, -1)]):
        for a in np.linspace(0, np.pi / 2, seg) + k * np.pi / 2:
            ring.append([sx * (hx - soft), sz * (hz - soft), np.cos(a), np.sin(a)])
    ring = np.array(ring)
    rows = []
    tilt = np.linspace(0, np.pi / 2, max(seg - 1, 2))
    line = [(-hy, -1.0)] + [(-hy + soft * (1 - np.sin(b)), -np.cos(b)) for b in tilt] + [(hy - soft * (1 - np.sin(b)), np.cos(b)) for b in tilt[::-1]] + [(hy, 1.0)]
    for i, (y, _) in enumerate(line):
        if i in (0, len(line) - 1):
            k, r = 0.0, 0.0
        else:
            b = tilt[i - 1] if i <= len(tilt) else tilt[::-1][i - 1 - len(tilt)]
            k, r = 1.0, soft * np.sin(b)
        x = ring[:, 0] * k + ring[:, 2] * r
        z = ring[:, 1] * k + ring[:, 3] * r
        rows.append(np.stack([x, np.full(len(x), y), z], 1) @ np.asarray(turn, float) + np.asarray(centre))
    return np.stack(rows)
