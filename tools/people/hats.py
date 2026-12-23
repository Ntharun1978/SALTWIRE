"""Hats and headscarves. They sit on every skull, a little proud of flattened hair."""
import numpy as np
from sdf import *
from part import Part
from shapes import put, tube, spline, one, lathe
from strands import on_head, aim, hairline, slerp, unit, Head, Hair
from people_bones import *

RX, RZ, BACK = 73.0, 90.0, -8.0
TILT = 0.10


def ring(off, y, seg=36, wave=None):
    a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    off = off + (0 if wave is None else wave(a))
    k = 0.93
    c, s = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** k, np.sign(np.sin(a)) * np.abs(np.sin(a)) ** k
    x, z = np.maximum(RX + off, 0.5) * c, BACK + np.maximum(RZ + off * 1.08, 0.5) * s
    return np.stack([x, y + z * TILT, z], 1)


def rows(profile, seg=36, wave=None):
    return np.stack([ring(o, y, seg, None if wave is None else (lambda a, i=i: wave(a, i))) for i, (o, y) in enumerate(profile)])


W = one(HEAD)


def brim(p, wide, droop, kind, tile, seed):
    rng = np.random.default_rng(seed)
    f = rng.uniform(0, 6.28, 4)
    t = np.linspace(0, 1, 7)
    up = lambda a: 9 * np.sin(2 * a + f[0]) + 5 * np.sin(3 * a + f[1]) + 3 * np.sin(5 * a + f[2])
    a = np.linspace(0, 2 * np.pi, 48, endpoint=False)

    def lay(h):
        out = []
        for q in t:
            r = ring(5 + wide * q, 186 + h, 48)
            r[:, 1] += -droop * q ** 1.6 + up(a) * q ** 2
            out.append(r)
        return np.stack(out)
    top, low = lay(2.0), lay(-1.0)
    rim = np.concatenate([top, top[-1:] * [1.012, 1, 1.012] - [0, 1.5, 0], low[::-1]])
    ao = np.concatenate([np.linspace(0.75, 1, 7), [0.95], np.linspace(0.85, 0.5, 7)])
    put(p, rim, 'hat', kind, W, tile=tile, ao=ao, gloss=0.15, few=(2, 2))


def build(out):
    p = Part()
    brim(p, 108, 10, 'cloth', 130, 1)
    put(p, rows([(5, 184), (6, 190), (5, 212), (3, 230), (-4, 244), (-22, 251), (-50, 252), (-72, 250)], 36, lambda a, i: 1.5 * np.sin(3 * a + i)), 'hat', 'cloth', W, tile=130, gloss=0.15)
    put(p, rows([(6, 187), (9, 188), (9.5, 205), (6, 206)]), 'band', 'cloth', W)
    out['hat_straw'] = p.done((0.26, 0.095, 0.035))
    p = Part()
    brim(p, 84, 34, 'wool', 110, 3)
    put(p, rows([(5, 184), (6, 190), (4, 214), (0, 236), (-14, 250), (-34, 250), (-52, 243), (-72, 240)], 36, lambda a, i: 2.5 * np.sin(2 * a + 1 + i * 0.3) * (i > 2)), 'hat', 'wool', W, tile=110, gloss=0.1)
    put(p, rows([(6, 187), (9, 188), (9.5, 202), (6, 203)]), 'band', 'leather', W, gloss=0.4)
    out['hat_wide'] = p.done((0.26, 0.095, 0.035))
    p = Part()
    seams = lambda a, i: -1.6 * np.exp(-((np.abs(np.sin(4 * a)) / 0.12) ** 2)) * (i > 3) + (4 * np.sin(2 * a + 0.7) + 2 * np.sin(5 * a)) * (i in (5, 6))
    put(p, rows([(4, 178), (8, 178), (8.5, 194), (7, 196), (11, 201), (25, 213), (27, 221), (18, 232), (-10, 238), (-45, 240), (-72, 240)], 48, seams), 'hat', 'wool', W, tile=90, ao=np.array([0.6, 0.85, 0.9, 0.7, 0.8, 0.95, 1, 1, 1, 1, 1]))
    put(p, lathe([0, 239, -8], [0, 1, 0], [(8, 0), (7, 3), (0.1, 4.5)], 10), 'hat', 'wool', W, few=(9, 2))
    peak(p, 52, 'band', 'leather', 181, 14)
    out['hat_cap'] = p.done((0.26, 0.095, 0.035))
    p = Part()
    rib = lambda a, i: (1.4 * np.sin(a * 24) if i < 6 else 0.8 * np.sin(a * 24)) + 2.5 * np.sin(2 * a + i) * (i > 6)
    put(p, rows([(5, 166), (12, 164), (16, 171), (16, 192), (12, 198), (7, 197), (9, 206), (8, 222), (0, 240), (-20, 254), (-48, 261), (-72, 263)], 72, rib), 'hat', 'wool', W, tile=80, ao=np.array([0.5, 0.8, 0.95, 1, 0.8, 0.6, 0.85, 1, 1, 1, 1, 1]), few=(2, 4))
    out['hat_beanie'] = p.done((0.26, 0.095, 0.035))
    p = Part()
    put(p, rows([(5, 180), (8, 180), (8, 197), (5, 197)]), 'band', 'cloth', W)
    peak(p, 74, 'hat', 'plain', 190, 22, 0.85)
    out['hat_visor'] = p.done((0.26, 0.095, 0.035))
    p = Part()
    scarf(p)
    out['hat_headscarf'] = p.done((0.26, 0.095, 0.035))


def peak(p, reach, slot, kind, y, droop, gloss=0.5):
    a = np.linspace(-1.12, 1.12, 21)
    t = np.linspace(0, 1, 6)

    def lay(h):
        out = []
        for q in t:
            far = reach * q * np.cos(a * 1.18).clip(0) ** 0.75
            x, z = np.sin(a) * (RX + 5 + far * 0.72), BACK + np.cos(a) * (RZ + 5 + far)
            out.append(np.stack([x, y + z * TILT + h - droop * q ** 1.5 - 9 * np.sin(a) ** 2 * q, z], 1))
        return np.stack(out)
    top, low = lay(1.3), lay(-1.3)
    q = np.concatenate([top, low[::-1]])
    shade = np.concatenate([np.linspace(0.8, 1, 6), np.linspace(0.8, 0.5, 6)])
    from part import smooth, grid, to_game
    from shapes import put as p_put
    p_put(p, top, slot, kind, W, closed=False, ao=np.linspace(0.8, 1, 6), gloss=gloss, both=2.6)
    edge = np.stack([top[-1], top[-1] * [1.004, 1, 1.01] - [0, 1.3, 0], low[-1]])
    p_put(p, edge, slot, kind, W, closed=False, gloss=gloss, few=(1, 2))


def scarf(p):
    h = Head(False)
    az = np.linspace(0, 2 * np.pi, 45)
    v = np.linspace(0, 1, 13)
    A, V = np.meshgrid(az, v)
    turn = np.abs((A + np.pi) % (2 * np.pi) - np.pi)
    edge = aim(A, np.interp(turn, [0, 0.7, 1.1, 1.5, 2.0, 2.6, 3.15], [0.56, 0.54, 0.35, 0.10, -0.30, -0.62, -0.70]))
    knot = unit(np.array([0, 0.9, -0.42]))
    d = slerp(edge, np.broadcast_to(knot, edge.shape), np.clip(V[..., None] * 0.995, 0, 0.995))
    pull = np.sin(turn * 9 + 5 * V + 2 * np.sin(turn * 3)) * step(0.9, 2.2, turn) * step(1, 0.5, V)
    lift = 8.5 + 3 * np.sin(np.pi * V) + 1.8 * pull - 3 * step(0.05, 0, V)
    q = on_head(d, h) + d * lift[..., None]
    under = q[:1] - d[:1] * 5
    put(p, np.concatenate([under, q])[:, :-1], 'hat', 'cloth', W, tile=80, ao=np.concatenate([[0.4], np.linspace(0.8, 1, 13)]))
    k = np.array([0, 88.0, -112])
    put(p, tube(spline([k + [-15, 5, 8], k + [-6, 8, -4], k + [6, -6, -5], k + [15, -3, 8]], 9), [9, 12, 13, 13, 13, 13, 13, 12, 9], 9, 0.8), 'hat', 'cloth', W, few=(2, 2))
    for s in (-1, 1):
        t = np.linspace(0, 1, 7)
        line = np.stack([k[0] + s * (6 + 26 * t), k[1] - 6 - 84 * t ** 1.1, k[2] - 6 - 10 * np.sin(np.pi * t)], 1)
        a = np.linspace(-1, 1, 7)
        wide = np.interp(t, [0, 0.3, 0.8, 1], [7, 17, 24, 3])
        rows_ = line[:, None] + np.stack([a, 0 * a, 0 * a], 1)[None] * wide[:, None, None] + np.array([0, 0, -1.0]) * (4 * np.cos(a * 4 + s)[None] * step(0, 0.4, t)[:, None])[..., None]
        put(p, rows_, 'hat', 'cloth', W, closed=False, both=1.5, few=(2, 2))
