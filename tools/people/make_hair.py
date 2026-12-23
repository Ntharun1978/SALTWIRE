"""Hair, beards and hats for townspeople."""
import numpy as np
from sdf import *
from part import Part, to_game
from strands import *
from shapes import put, tube, lathe, spline, one
from people_bones import *
import hats

WHORL = np.array([0.12, 0.93, -0.34])


def lying(hair, count, length, lift, wide, seed, low=-0.55, whorl=WHORL, sweep=0.25, rows=5, where=None, raise_=0.0, margin=0.04, **kw):
    """Locks that lie on the head, away from the whorl."""
    rng = np.random.default_rng(seed)
    d = spread(count, low, 0.985, seed)
    d = d[above_line(d, margin, raise_)]
    if where is not None:
        d = d[where(d)]
    n = len(d)
    k = unit(whorl)
    t = unit(d - k * 1.0)
    t = unit(t - d * (t * d).sum(1, keepdims=True))
    side = np.cross(d, t)
    lean = rng.normal(0, 0.28, n) + sweep * step(0.1, 0.7, d[:, 2]) * np.sign(d[:, 0] + 0.35)
    t = unit(t + side * lean[:, None])
    long = length * rng.uniform(0.7, 1.25, n) * (0.55 + 0.45 * step(-0.45, 0.35, d[:, 1]))
    s = np.linspace(0, 1, rows)
    way = unit(d[:, None] + t[:, None] * (s[None, :, None] * long[:, None, None] / 86.0) + side[:, None] * (rng.normal(0, 0.10, n)[:, None] * s ** 2)[..., None])
    p = on_head(way, hair.head)
    up = lift * rng.uniform(0.6, 1.25, n)[:, None] * (0.35 + 0.9 * np.sin(np.pi * (0.12 + 0.72 * s)))
    p = p + way * up[..., None]
    w = wide * rng.uniform(0.75, 1.25, n)[:, None] * np.interp(s, [0, 0.3, 0.7, 1], [0.75, 1.0, 0.80, 0.16])
    hair.locks(p, way, w, tone=rng.uniform(0.82, 1.15, n), move=hair.shift(d), both=False, seed=seed, slim=True, **kw)


def ringlets(hair, d, size, turns, radius, wide, seed, lift=8.0, close=0.0, rows=9, drop=0.5, both=True, ao=(0.5, 1.0), slim=False):
    """Curls: strips that wind around a short way out from the scalp."""
    rng = np.random.default_rng(seed)
    n = len(d)
    p0 = on_head(d, hair.head)
    s = np.linspace(0, 1, rows)
    out = unit(d + np.array([0, -drop, 0]) + rng.normal(0, 0.25, (n, 3)))
    # Curls that lie close grow along the scalp rather than away from it.
    out = unit(out - d * ((out * d).sum(1, keepdims=True) * close))
    a = unit(np.cross(out, rng.normal(0, 1, (n, 3))))
    b = np.cross(out, a)
    turn = rng.choice([-1, 1], n)[:, None] * (rng.uniform(0, 6.28, n)[:, None] * 0 + s[None] * turns * 2 * np.pi)
    r = radius * rng.uniform(0.75, 1.25, n)[:, None] * np.interp(s, [0, 0.25, 1], [0.35, 1, 0.85])
    far = size * rng.uniform(0.7, 1.2, n)[:, None] * s
    mid = p0[:, None] + d[:, None] * lift * 0.5 + out[:, None] * far[..., None]
    q = mid + a[:, None] * (np.cos(turn) * r)[..., None] + b[:, None] * (np.sin(turn) * r)[..., None]
    look = unit(a[:, None] * np.cos(turn)[..., None] + b[:, None] * np.sin(turn)[..., None] + d[:, None] * 0.5)
    w = wide * rng.uniform(0.8, 1.2, n)[:, None] * np.interp(s, [0, 0.2, 0.7, 1], [0.7, 1, 0.85, 0.18])
    hair.locks(q, look, w, cut0=0.08, cut1=0.70, tone=rng.uniform(0.78, 1.18, n), move=hair.shift(d), both=both, seed=seed, ao=ao, slim=slim)


def knot_ball(hair, d, r, seed, up=0.0):
    """A bun: strands wound around the way out of the head."""
    d = unit(np.asarray(d, float))
    p0 = on_head(d[None], hair.head)[0]
    c = p0 + d * (r[1] * 0.62 + up)
    x = unit(np.cross(d, [1.0, 0.1, 0.3]))
    z = np.cross(d, x)
    a, b = np.linspace(0, 2 * np.pi, 25), np.linspace(0.06, np.pi * 0.86, 13)
    A, B = np.meshgrid(a, b)
    coil = 1 + 0.055 * np.sin(3 * A + 5.5 * B) + 0.03 * np.sin(5 * A - 9 * B + 1)
    q = c + (x * (np.cos(A) * np.sin(B))[..., None] * r[0] + z * (np.sin(A) * np.sin(B))[..., None] * r[2] + d * (np.cos(B))[..., None] * r[1]) * coil[..., None]
    uv = np.stack([B * 0.55 + 0.05 * np.sin(3 * A), A * 0.42 - B * 0.35], -1)
    move = {k: np.broadcast_to(v[0], q.shape) for k, v in hair.shift(d[None]).items()}
    hair._sheet(q, uv, np.full(A.shape, 0.02), 1.0, 0.55 + 0.45 * np.sin(np.clip(np.pi - B, 0, np.pi / 2)), 0.4, move, ((2, 2), (4, 4)), False, q - c)
    rng = np.random.default_rng(seed)
    n = 16
    s = np.linspace(0, 1, 6)
    A0, B0 = rng.uniform(0, 6.28, n)[:, None], rng.uniform(0.4, 1.9, n)[:, None]
    A1, B1 = A0 + s * rng.uniform(0.9, 1.6, n)[:, None], B0 + s * rng.uniform(-0.5, 0.5, n)[:, None]
    grow = 1.05 + 0.10 * np.sin(np.pi * s) * rng.uniform(0.2, 1.4, n)[:, None]
    l = x * (np.cos(A1) * np.sin(B1))[..., None] * r[0] + z * (np.sin(A1) * np.sin(B1))[..., None] * r[2] + d * np.cos(B1)[..., None] * r[1]
    hair.locks(c + l * grow[..., None], unit(l), np.full((n, 6), 11.0) * np.sin(np.pi * (0.15 + 0.7 * s)), cut0=0.3, cut1=0.8, move={k: np.repeat(v, n, 0) for k, v in hair.shift(d[None]).items()}, both=False, seed=seed)
    return p0, c


def framing(hair, seed, many=9):
    """Fine strands that came loose at the temples and fall beside the face."""
    rng = np.random.default_rng(seed)
    for k in (-1, 1):
        az = k * rng.uniform(0.62, 1.02, many)
        d = aim(az, hairline(az) - rng.uniform(-0.08, 0.05, many))
        s = np.linspace(0, 1, 7)
        long = rng.uniform(55, 105, many)[:, None]
        root = on_head(d, hair.head)
        out = unit(d * [1, 0, 1])
        way = root[:, None] + out[:, None] * (1.5 + 13 * np.sin(np.pi * (0.10 + 0.60 * s)))[None, :, None] + np.array([0, -1.0, 0]) * (long * s ** 1.15 - 4 * np.sin(np.pi * s))[..., None]
        way = way + np.array([k * 1.0, 0, -0.55]) * (16 * s ** 1.5 * rng.uniform(0.5, 1.2, many)[:, None])[..., None]
        hair.locks(way, np.repeat(out[:, None], 7, 1), 9.0 * np.interp(s, [0, 0.3, 1], [0.6, 1, 0.4])[None] * np.ones((many, 1)), cut0=0.2, cut1=0.85, both=True, move=hair.shift(d), slim=True, seed=seed + k, tone=rng.uniform(0.85, 1.15, many))


def hang_weights(q):
    a = step(30, -90, q[:, 1]) * 0.75
    return np.tile([HEAD, CHEST, 0, 0], (len(q), 1)), np.stack([1 - a, a, 0 * a, 0 * a], 1)


def braid(hair, start, end, r=9.5, waves=5.5, n=34):
    t = np.linspace(0, 1, n)
    mid = spline([start, start + (end - start) * 0.12 + [0, 0, -16], start + (end - start) * 0.5 + [0, 0, -14], end], n)
    size = np.interp(t, [0, 0.1, 0.75, 1], [0.9, 1.15, 0.9, 0.55])
    a = t * waves * 2 * np.pi
    for k in range(3):
        f = a + k * 2 * np.pi / 3
        p = mid + np.stack([np.sin(f) * 12.5 * size, 0 * f, np.sin(2 * f) * 6.0 * size], 1)
        rows = tube(p, r * size, 7, 0.8)
        rows = np.concatenate([rows, rows[:, :1]], 1)
        rr, cc = rows.shape[:2]
        uv = np.stack(np.meshgrid(np.linspace(0, 0.45, cc) + 0.3 * k, np.linspace(0, 1.6, rr)), -1)
        centre = np.repeat(rows[:, :-1].mean(1, keepdims=True), cc, 1)
        hair._sheet(rows, uv, np.full((rr, cc), 0.03), [0.95, 1.08, 1.0][k], 0.62 + 0.38 * np.repeat(np.clip(np.sin(2 * f) * 0.5 + 0.5, 0, 1)[np.clip(np.arange(rr) - 2, 0, n - 1)][:, None], cc, 1), 0.4, {}, ((2, 2), (5, 3)), False, rows - centre)
    # The tie and the loose tuft below it.
    put(hair.part, tube([end + [0, 4, 0], end + [0, -4, 0]], 8.5, 8), 'band', 'cloth', hair.weigh, few=(9, 2))
    m, rng = 14, np.random.default_rng(6)
    s = np.linspace(0, 1, 5)
    f = rng.uniform(0, 6.28, m)
    o = np.stack([np.cos(f), 0 * f, np.sin(f)], 1)
    q = end + o[:, None] * (3 + 9 * np.sin(np.pi * s * 0.8))[None, :, None] + np.array([0, -1.0, 0]) * (s * rng.uniform(34, 58, m)[:, None])[..., None]
    hair.locks(q, np.repeat(o[:, None], 5, 1), 12 * np.interp(s, [0, 0.4, 1], [0.6, 1, 0.3])[None] * np.ones((m, 1)), slim=True, seed=6, both=False)


def curtain(hair, flat):
    """Loose hair to below the shoulders, behind the ears."""
    rng = np.random.default_rng(11)
    cols, rows = 30, 11
    v = np.linspace(0, 1, rows)
    for i, (grow, cut) in enumerate([(0.0, 0.0), (4.0, 0.36)]):
        u = np.linspace(-1, 1, cols + 1)
        U, V = np.meshgrid(u, v)
        az = np.pi + U * (np.pi - np.interp(V, [0, 0.35, 1], [1.42, 1.62, 1.95]))
        top = on_head(aim(az[:1], np.full((1, cols + 1), 0.12)), hair.head) + aim(az[:1], np.zeros((1, cols + 1))) * (7 if not flat else 4)
        y = top[..., 1] + (-128 - 14 * np.cos(U * 2.2) - top[..., 1]) * V
        w = np.interp(V, [0, 0.3, 0.6, 1], [82, 80, 74, 70]) + grow
        b = np.interp(V, [0, 0.3, 0.6, 1], [101, 98, 104, 116]) + grow
        q = np.stack([np.sin(az) * w, y, np.cos(az) * b - np.interp(V, [0, 1], [5, 0])], -1)
        q[0] = top[0]
        o = unit(np.stack([np.sin(az), 0 * az, np.cos(az)], -1))
        q = q + o * (3.2 * np.sin(U * 21 + i + 2.0 * V) * step(0.05, 0.4, V))[..., None]
        uv = np.stack([U * 1.5 + 0.4 * i, V * 1.45 + 0.3 * i], -1)
        c = cut + (0.93 - cut) * step(0.80, 1.02, V + 0.05 * np.sin(U * 40)) + 0.5 * step(0.93, 1.0, np.abs(U))
        hair._sheet(q, uv, np.clip(c, 0, 0.97), 1.0 + 0.06 * i, 0.72 + 0.28 * V, 0.45, {}, ((2, 2), (4, 4)), i == 0, o)
    n = 16
    s = np.linspace(0, 1, 7)
    u = rng.uniform(-1, 1, n)
    az = np.pi + u[:, None] * (np.pi - np.interp(s, [0, 0.35, 1], [1.45, 1.60, 1.9]))
    y = 128 + (rng.uniform(-150, -95, n)[:, None] - 128) * s
    o = unit(np.stack([np.sin(az), 0 * az, np.cos(az)], -1))
    grow = rng.uniform(4, 10, n)[:, None]
    q = np.stack([np.sin(az) * (np.interp(s, [0, 0.3, 0.6, 1], [80, 80, 74, 70]) + grow), y, np.cos(az) * (np.interp(s, [0, 0.3, 0.6, 1], [98, 98, 104, 116]) + grow)], -1)
    hair.locks(q, o, 26 * np.interp(s, [0, 0.4, 1], [0.6, 1, 0.45])[None] * rng.uniform(0.7, 1.2, n)[:, None], slim=True, seed=12, both=True, tone=rng.uniform(0.85, 1.2, n), gloss=0.45)


def styles(out):
    for flat in (False, True):
        tag = '_under' if flat else ''
        lift = 2.6 if flat else 5.0

        def make(name, fn, weigh=None):
            p = Part()
            fn(Hair(p, weigh=weigh))
            out['hair_' + name + tag] = p.done((0.27 if flat else 0.32, 0.11, 0.035) if name != 'braid' else (0.18 if flat else 0.24, 0.10, 0.035))

        def short(h):
            h.cap(WHORL, lift if flat else 6.0, layers=((0, 0.0),), rows=8, cols=40)
            lying(h, 110 if flat else 165, 46, 4 if flat else 7, 27, 3, cut0=0.0, where=(lambda d: d[:, 1] < 0.35) if flat else None)

        def bun(h):
            k = [0, -0.10, -1.0] if flat else [0, 0.34, -0.94]
            h.cap(k, lift, cols=52, rows=9)
            knot_ball(h, k, (37, 30, 34) if not flat else (33, 25, 28), 4)
            framing(h, 21, 7)

        def topknot(h):
            if flat:
                return short(h)
            k = [0, 0.97, -0.22]
            h.cap(k, lift, cols=52, rows=9, layers=((0, 0.05), (2, 0.5)))
            knot_ball(h, k, (26, 29, 26), 5)

        def curls(h):
            h.cap(WHORL, lift if flat else 9.0, layers=((0, 0.0),), cols=36, rows=8, low=-0.12)
            d = spread(160, -0.62, 0.99, 1)
            d = d[above_line(d, -0.05)]
            if flat:
                d = d[(d[:, 1] < 0.18)]
            ringlets(h, d, 21 if not flat else 16, 1.05, 10.0, 15.5, 2, lift=14 if not flat else 6, both=False, slim=True, rows=8)

        def braided(h):
            k = [0, -0.28, -0.96]
            h.cap(k, lift * 1.7, cols=52, rows=10)
            p0 = on_head(unit(np.array([k])), h.head)[0]
            framing(h, 33, 8)
            braid(h, p0 + [0, 0, -6], np.array([14.0, -128, -120]))

        def long(h):
            h.cap([0, 0.99, -0.05], lift if flat else 8.0, cols=48, rows=9, groove=0.5)
            curtain(h, flat)

        def tails(h):
            for s in (-1, 1):
                k = unit(np.array([s * 0.86, 0.12, -0.50]))
                h.cap(k, lift, cols=40, rows=8, tiles=4, part_side=s, wisps=0.0)
                p0 = on_head(k[None], h.head)[0] + k * 6
                put(h.part, tube([p0 - k * 5, p0 + k * 4], 11, 9), 'band', 'cloth', h.weigh, few=(9, 2), moves={m: v[0] for m, v in h.shift(k[None]).items()})
                n, rng = 24, np.random.default_rng(5 + s)
                t = np.linspace(0, 1, 7)
                f = rng.uniform(0, 6.28, n)
                a, b = unit(np.cross(k, [0, 1.0, 0])), np.array([0, 1.0, 0])
                o = a * np.cos(f)[:, None] + b * np.sin(f)[:, None]
                puff = 17 * np.sin(np.pi * np.clip(t * 0.8 + 0.12, 0, 1))
                drop = np.stack([s * 34 * np.sin(t * 1.8), 10 * np.sin(t * 3.0) - 98 * t ** 1.5, -10 * t], 1)
                q = p0 + drop * rng.uniform(0.75, 1.1, n)[:, None, None] + o[:, None] * puff[None, :, None]
                h.locks(q, np.repeat(unit(o + k * 0.4)[:, None], 7, 1), 17 * np.interp(t, [0, 0.4, 1], [0.6, 1, 0.35])[None] * np.ones((n, 1)), slim=True, both=False, seed=3, tone=rng.uniform(0.85, 1.15, n), move={m: np.repeat(v, n, 0) for m, v in h.shift(k[None]).items()})
        for name, fn in [('short', short), ('bun', bun), ('topknot', topknot), ('curls', curls)]:
            make(name, fn)
        make('braid', braided, hang_weights)
        make('long', long, hang_weights)
        make('tails', tails)


# Beards

def jaw_rays(az, v, tops):
    """Places around the jaw: v runs from the upper edge to under the chin."""
    top = np.interp(np.abs(az), tops[:, 0], tops[:, 1])
    y = np.interp(v, [0, 0.62, 1], [0, 1, 1.0])
    low = np.interp(np.abs(az), [0, 0.5, 1.0, 1.5], [28, 31, 41, 60])
    start = np.stack([0 * az, top + (low - top) * y, np.full_like(az, 22.0)], -1)
    pitch = -np.interp(v, [0, 0.55, 1], [0, 0.15, 1.15])
    return start, np.stack([np.sin(az) * np.cos(pitch), np.sin(pitch), np.cos(az) * np.cos(pitch)], -1)


def on_jaw(head, start, way):
    s = start.shape
    p, _ = march(head, start.reshape(-1, 3).astype(np.float32), way.reshape(-1, 3).astype(np.float32), 120.0, 40)
    return p.reshape(s)


TOPS = np.array([(0, 48.5), (0.16, 47.5), (0.30, 53), (0.42, 64), (0.60, 80), (0.85, 91), (1.15, 106), (1.45, 134)], float)


def beards(out):
    base = dict(male=1.0, neck=1.0)
    face = {k: g for k, g in JAW.items()}

    def weigh(q):
        a = step(58, 48, q[:, 1]) * step(42, 12, np.abs(q[:, 0])) * step(20, 50, q[:, 2]) * 3.0 / np.maximum(63.5 - q[:, 1], 9)
        return np.tile([HEAD, MOUTH, 0, 0], (len(q), 1)), np.stack([1 - a, a, 0 * a, 0 * a], 1)

    def moustache(h, size):
        rng = np.random.default_rng(8)
        n = 17
        s = np.linspace(0, 1, 5)
        for k in (-1, 1):
            x0, y0 = rng.uniform(1, 17, n), rng.uniform(70.0, 76.5, n)
            x = x0[:, None] + s * rng.uniform(13, 23, n)[:, None] * size
            y = y0[:, None] - s ** 1.4 * (6 + 0.42 * x0[:, None])
            y = np.where(x > 25, y - (x - 25) * 0.55, y)
            start = np.stack([x * k, y, np.full_like(x, 10.0)], -1)
            way = np.broadcast_to(np.array([0, 0, 1.0]), start.shape)
            f = lambda head: on_jaw(head, start, way)
            q0 = f(h.head)
            move = {m: (f(o) - q0).mean(1) for m, o in h.others.items()}
            look = unit(np.stack([x * k / 40, 0 * x + 0.35, np.ones_like(x)], -1))
            q = q0 + look * ((1.4 + 3.6 * np.sin(np.pi * (0.1 + 0.75 * s))) * size)[None, :, None] * rng.uniform(0.6, 1.2, n)[:, None, None]
            h.locks(q, look, 6.0 * np.interp(s, [0, 0.4, 1], [0.7, 1, 0.4])[None] * np.ones((n, 1)), cut0=0.12, cut1=0.8, slim=True, seed=9, both=False, move=move, tiles=0.09, gloss=0.2, tone=rng.uniform(0.85, 1.15, n))

    def sheet(h, lifts, cols=26, rows=8):
        az, v = np.linspace(-1.42, 1.42, cols + 1), np.linspace(-0.05, 1, rows + 1)
        A, V = np.meshgrid(az, v)
        start, way = jaw_rays(A, V, TOPS)
        for i, (lift, cut) in enumerate(lifts):
            up = lift * step(-0.05, 0.35, V) * (0.45 + 0.55 * step(1.42, 0.6, np.abs(A))) + 0.8 + (4.2 * step(0.25, 0.55, V) + 3.0 * bell(V, 0.75, 0.22)) * bell(A, 0, 0.34)
            # It thins out towards the cheek and the ear, a little further down in some places than in others.
            ragged = 0.05 * np.sin(A * 9 + i) + 0.04 * np.sin(A * 23 + 2 * i)
            edge = np.maximum(step(0.50, -0.02, V + ragged) ** 1.4, step(0.90, 1.0, V) * 0.9)
            edge = np.maximum(edge, step(0.78, 1.36, np.abs(A) + ragged) ** 0.8 * 0.95)
            edge = np.maximum(edge, 0.8 * bell(A, 0, 0.13) * step(0.40, 0.05, V))
            uv = np.stack([A * 1.0 + 0.3 * i, V * 0.55 + 0.17 * i], -1)
            f = lambda head: on_jaw(head, start, way) + unit(way + [0, -0.25, 0]) * up[..., None]
            q = f(h.head)
            h._sheet(q, uv, np.clip(cut + (0.93 - cut) * edge, 0, 0.97), 1.0, 0.70 + 0.30 * V, 0.2, {m: f(o) - q for m, o in h.others.items()}, ((2, 2), (4, 4)), False, way)

    def drop(h, n, size, seed):
        rng = np.random.default_rng(seed)
        az = rng.uniform(-1.15, 1.15, n)
        v = rng.uniform(0.22, 0.85, n)
        start, way = jaw_rays(az, v, TOPS)
        root = on_jaw(h.head, start, way)
        move = {m: on_jaw(o, start, way) - root for m, o in h.others.items()}
        s = np.linspace(0, 1, 5)
        fall = unit(way * 0.55 + np.array([0, -1.0, 0]) + np.stack([-0.3 * np.sin(az), 0 * az, 0 * az], 1))
        long = size * rng.uniform(0.6, 1.2, n) * (0.55 + 0.45 * np.cos(az))
        q = root[:, None] + way[:, None] * (3 + 7 * np.sin(np.pi * s * 0.8))[None, :, None] + fall[:, None] * (s * long[:, None])[..., None]
        h.locks(q, np.repeat(way[:, None], 5, 1), 17 * np.interp(s, [0, 0.35, 1], [0.7, 1, 0.12])[None] * np.ones((n, 1)), slim=True, cut0=0.25, cut1=0.92, seed=seed, both=False, move=move, gloss=0.2, tone=rng.uniform(0.82, 1.15, n))
    for name in ('short', 'full', 'moustache'):
        p = Part()
        h = Hair(p, base, face, weigh, 'beard')
        # A face without the beard's own maleness still needs the right shift.
        h.others['male'] = Head(False, male=2.0, neck=1.0)
        if name == 'short':
            sheet(h, [(1.9, 0.04), (3.8, 0.42)])
            moustache(h, 0.75)
        elif name == 'full':
            sheet(h, [(3.0, 0.02), (8.0, 0.30)], 20, 7)
            drop(h, 58, 34, 4)
            moustache(h, 1.0)
        else:
            moustache(h, 1.15)
        d = p.done((0.32, 0.13, 0.05))
        # Shapes were made for a man's face: move the start back so that "male" means the same as on the head.
        d['p'] = d['p'] - d['morphs']['male']
        out['beard_' + name] = d


def build():
    out = {}
    styles(out)
    beards(out)
    hats.build(out)
    return out, []
