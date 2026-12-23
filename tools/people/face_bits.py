"""Eyes, lid rims, lashes, brows, the inside of the mouth and ears. They follow the net of the head in head_mesh.py."""
import numpy as np
from sdf import *
from head_map import NAMES, COLS
from head_shape import EYE, BALL, LIP_Y
from part import grid, to_game, smooth, tangents
from people_bones import *

IRIS = 5.95
IN, OUT = 17.3, 47.0


def faced(p, t, towards):
    """Turns a sheet so that it faces a direction (one, or one per point)."""
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    w = np.broadcast_to(np.asarray(towards, np.float32), p.shape)[t].mean(1)
    return t if (f * w).sum() > 0 else t[:, ::-1]


def one(bone):
    return lambda p: (np.tile([bone, 0, 0, 0], (len(p), 1)), np.tile([1.0, 0, 0, 0], (len(p), 1)))


def eye(h, s):
    c = EYE * [s, 1, 1] + [0, 0.012 * 32 * s, 0]
    ang = [0, 11, 20, 28.7, 35, 47, 62, 80] if not h.coarse else [0, 17, 28.7, 45, 78]
    seg = 18 if not h.coarse else 12
    rows, plane = [], []
    for a in ang:
        t = np.radians(a)
        f = np.linspace(0, 2 * np.pi, seg + 1)
        r = BALL + 0.95 * max(0.0, 1 - (a / 30.0) ** 2)
        rows.append(np.stack([np.cos(f) * np.sin(t) * r, np.sin(f) * np.sin(t) * r, np.full(seg + 1, np.cos(t) * r)], 1))
        plane.append(np.stack([np.cos(f), np.sin(f)], 1) * np.sin(t) * BALL / IRIS)
    q = np.stack(rows)
    p = to_game((q + c).reshape(-1, 3))
    n = q.reshape(-1, 3) / np.linalg.norm(q.reshape(-1, 3), axis=1, keepdims=True) * [1, 1, -1]
    y, x = q.reshape(-1, 3)[:, 1], np.abs(q.reshape(-1, 3)[:, 0])
    shade = 1 - 0.55 * step(0.5, 6.0, y) - 0.30 * step(8, 14, x) - 0.12 * step(-3, -6, y)
    t = faced(p, grid(len(ang), seg + 1), n)
    few = grid(len(ang), seg + 1, [0, 2, len(ang) - 1], np.arange(0, seg + 1, 3))
    low = faced(p, few, n)
    child = 'child' in h.moved
    h.part.add(p, t, 'iris', 'eye', n=n.astype(np.float32), uv2=np.concatenate(plane), ao=shade, gloss=0.95, weigh=one(GAZE), lods=[low, low])
    for low_lid in (False, True):
        i = h.marks[1] if low_lid else h.marks[0]
        take = h._slit(i, IN, OUT, None)
        take = [j for j in take if h.col[j] * s > 0]

        def rim(P, N, take=take, low_lid=low_lid):
            a = P[take]
            d = a - c
            r = np.linalg.norm(d, axis=1, keepdims=True)
            d = d / r
            open_way = np.array([0, 1.0 if low_lid else -1.0, 0])
            w = step(IN, IN + 5, np.abs(a[:, 0:1])) * step(OUT, OUT - 4, np.abs(a[:, 0:1]))
            b = c + d * (BALL + 0.9) + open_way * 0.45 * w
            e = c + d * (BALL + 0.05) + open_way * 0.25 * w
            g = c + d * (BALL - 1.6) - open_way * 1.0
            return np.stack([a, b, e, g])
        base, moves = h._moves(rim)
        m = base.shape[1]
        p = to_game(base.reshape(-1, 3))
        t = faced(p, grid(4, m), np.array([0, 0.5 if low_lid else -0.5, -1.0]))
        corner = step(IN + 5, IN + 0.5, np.abs(base[:, :, 0])).reshape(-1)
        blood = np.repeat([0.25, 0.42, 0.50, 0.55], m) + 0.15 * corner
        lodk = faced(p, grid(4, m, [0, 3], np.arange(0, m, 2) if m % 2 else None), np.array([0, 0.5 if low_lid else -0.5, -1.0]))
        h.part.add(p, t, 'skin', 'skin', ao=np.repeat([0.95, 0.92, 0.88, 0.70], m) * (1 - (0.0 if low_lid else 0.12)), gloss=np.repeat([0.5, 0.8, 0.95, 0.95], m), extra=np.clip(blood, 0, 1),
                   weigh=one(EYES), lods=[lodk, lodk], morphs=moves)


def lash(h, s):
    c = EYE * [s, 1, 1]
    for low_lid in (False,):
        i = h.marks[1] if low_lid else h.marks[0]
        take = [j for j in h._slit(i, IN + 3, OUT, None) if h.col[j] * s > 0]

        def hairs(P, N, take=take, low_lid=low_lid):
            a = P[take]
            u = np.clip((np.abs(a[:, 0]) - IN) / (OUT - IN), 0, 1)[:, None]
            size = (3.2 if low_lid else 5.6) * (0.55 + 0.75 * u) * step(0, 0.16, u) * (1 - 0.25 * step(0.85, 1, u))
            out = np.concatenate([(u - 0.42) * 0.8 * s, np.zeros_like(u), np.ones_like(u)], 1)
            out /= np.linalg.norm(out, axis=1, keepdims=True)
            up = np.array([0, -1.0 if low_lid else 1.0, 0])
            root = a + np.array([0, 0, -0.5]) - up * 0.3
            mid = root + out * size * 0.55 + up * size * (0.16 if low_lid else -0.02)
            tip = root + out * size * 0.86 + up * size * (0.5 if low_lid else 0.42)
            return np.stack([root, mid, tip])
        base, moves = h._moves(hairs)
        m = base.shape[1]
        p = to_game(base.reshape(-1, 3))
        t = grid(3, m)
        both = np.concatenate([t, t[:, ::-1]])
        along = np.abs(base[:, :, 0]).reshape(-1)
        uv2 = np.stack([along / 26.0, np.repeat([0.0, 0.25, 0.5], m) + 0.3], 1)
        n = np.tile([0, 0.6, -0.8], (len(p), 1)).astype(np.float32)
        h.part.add(p, both, 'lash', 'hair', n=n, t=tangents(p, t, n, uv2), uv2=uv2, ao=0.6, gloss=0.15, glow=np.repeat([0.0, 0.42, 0.93], m),
                   weigh=one(EYES), lods=[t, np.zeros((0, 3), int)], morphs=moves)


def brow_line(x):
    """Middle and half height of a brow: level at its inner end, a soft arch, a thin tail."""
    mid = np.interp(x, [13, 18, 24, 31, 38, 45, 53], [148.0, 148.7, 149.8, 151.2, 151.6, 150.2, 146.4])
    return mid, np.interp(x, [13, 16, 24, 36, 45, 53], [2.8, 4.2, 4.3, 3.5, 2.4, 0.9])


def brow(h, s):
    """Two thin layers of hair that follow the ridge."""
    x = np.array([13.5, 18, 24, 30, 36, 42, 47.5, 51.5]) if h.coarse else np.array([13, 15.5, 18.5, 22, 26, 30, 34, 38, 42, 45.5, 49, 52])
    mid, half = brow_line(x)
    at = np.interp(x, h.net.x[:len(h.net.x) - 6], np.arange(COLS + 1)[:len(h.net.x) - 6])
    sheets = [(1.0, 0.0)] if h.coarse else [(1.0, 0.0), (0.8, 0.45)]

    def lay(net):
        out = []
        for size, up in sheets:
            for k, lift in ((-1, 0.25), (0, 1.0), (1, 0.35)):
                y = mid + k * half * size
                # Straight in front, on the skin.
                o = np.stack([x * s, y, np.full(len(x), 20.0)], 1).astype(np.float32)
                w = np.tile(np.array([0, 0, 1], np.float32), (len(x), 1))
                q, _ = march(net.head, o, w, 90.0)
                out.append(q + slope(net.head, q, 0.6) * (lift + up))
        return np.stack(out)
    from head_map import Net
    from head_shape import Head
    from head_mesh import MORPHS
    base = lay(h.net)
    moves = {}
    for name in h.moved:
        moves[name] = to_game((lay(Net(Head(False, **{**h.base, **MORPHS[name]}))) - base).reshape(-1, 3))
    m = len(x)
    p = to_game(base.reshape(-1, 3))
    tris, uv2, cut = [], [], []
    way = np.interp(x, [13, 18, 26, 52], [60, 42, 18, -12])
    for k in range(len(sheets)):
        tris.append(grid(3, m) + 3 * m * k)
        for r, dy in enumerate((-1, 0, 1)):
            a = np.radians(way)
            dx, y = x - 13, dy * half
            uv2.append(np.stack([(-dx * np.sin(np.radians(16)) + y * np.cos(np.radians(16))) / 22.0 + 0.37 * k, (dx * np.cos(np.radians(16)) + y * np.sin(a)) / 60.0 + 0.2 * k], 1))
            edge = np.interp(x, [13, 17, 44, 52], [0.62, 0.24, 0.22, 0.62])
            cut.append(np.clip(edge + (0.36 if dy else -0.12) + 0.08 * k, 0, 0.97))
    t = faced(p, np.concatenate(tris), [0, 0, -1.0])
    uv2 = np.concatenate(uv2)
    n = np.tile(np.array([0.1 * s, 0.35, -0.93], np.float32), (len(p), 1))
    h.part.add(p, t, 'brow', 'hair', n=n, t=tangents(p, t, n, uv2), uv2=uv2, ao=0.7, gloss=0.0, glow=np.concatenate(cut), weigh=one(BROWS), morphs=moves)


def mouth(h):
    i = h.marks[2]
    take = h._slit(i, 0, 25.0, None)

    def inside(P, N):
        a = P[take]
        w = step(25, 18, np.abs(a[:, 0:1]))
        back = np.array([0, 0, -1.0])
        return np.stack([a, a + back * 5 * w + [0, 1.0, 0], a + back * 17 * w, a + back * 5 * w - [0, 1.0, 0] * w, a])
    base, moves = h._moves(inside)
    m = base.shape[1]
    p = to_game(base.reshape(-1, 3))
    drop = np.repeat([0.0, 0.0, 0.5, 1.0, 1.0], m) * step(24.7, 8, np.abs(base[:, :, 0])).reshape(-1)
    pull = lambda q: (np.tile([HEAD, MOUTH, 0, 0], (len(q), 1)), np.stack([1 - drop, drop, 0 * drop, 0 * drop], 1))
    n = np.tile(np.array([0, 0, -1.0], np.float32), (len(p), 1))
    t = faced(p, grid(5, m)[2 * (m - 1) * 0:], [0, 0, -1.0])
    few = faced(p, grid(5, m, [0, 2, 4], np.arange(0, m, 2) if m % 2 else None), [0, 0, -1.0])
    h.part.add(p, np.concatenate([t, t[:, ::-1]]), 'mouth', 'plain', n=n, ao=np.repeat([0.6, 0.25, 0.1, 0.25, 0.6], m), gloss=0.5, weigh=pull, lods=[few, np.zeros((0, 3), int)], morphs=moves)
    if h.coarse:
        return
    x = np.linspace(-17, 17, 13)
    z = 75.0 - 0.022 * x * x
    a = np.stack([x, np.full(13, LIP_Y + 6.5), z], 1)
    b = np.stack([x, LIP_Y - 0.6 + 0.0035 * x * x, z + 0.4], 1)
    p = to_game(np.stack([a, b]).reshape(-1, 3))
    h.part.add(p, faced(p, grid(2, 13), [0, 0, -1.0]), 'teeth', 'plain', ao=0.6, gloss=0.75, tone=np.repeat([[0.6] * 3, [1.0] * 3], 13, 0), weigh=one(HEAD), lods=[np.zeros((0, 3), int)] * 2)


def ear_at(r, f):
    """One right ear in its own axes: x back, y up, z out from the head, in millimetres. r runs 0-1 over the front, 1-1.5 behind."""
    a, b = np.cos(f), np.sin(f)
    # The outline: full above, drawn in at the lobe, flat along the cheek.
    wide = np.where(a > 0, 18.5, 14.5) * (1 - 0.30 * step(0.0, -1.0, b)) * (1 + 0.05 * step(0.2, 0.9, b))
    tall = np.where(b > 0, 31.0, 30.0)
    rr = np.minimum(r, 1.0)
    x = a * wide * rr + 1.5 * b
    y = b * tall * rr
    lobe = step(-0.55, -0.85, b * rr)
    rim = bell(rr, 0.90, 0.085) * (1 - lobe) * (0.35 + 0.65 * step(-0.95, -0.2, a))
    z = 7.5 * step(0.1, 0.95, rr) * (0.45 + 0.55 * step(-0.8, 0.6, a))
    z += 3.4 * rim - 1.6 * bell(rr, 0.76, 0.07) * (1 - lobe) * step(-0.6, 0.1, a)
    # The inner fold and the bowl.
    z += 3.2 * bell(np.hypot((x + 3) / 12.0, (y + 3.0) / 17.0), 1.0, 0.20) * step(-0.75, 0.0, a) * (1 - lobe)
    z -= 5.5 * bell(np.hypot((x + 3.5) / 10.5, (y + 5) / 13.0), 0, 0.72)
    z += 5.0 * bell(np.hypot(x + 12.5, (y + 3) * 0.7), 0, 4.0)
    z += 1.6 * bell(np.hypot(x + 4, y + 17), 0, 4.5) + 2.0 * lobe * bell(rr, 0.7, 0.35)
    behind = np.clip((r - 1) / 0.5, 0, 1)
    z = z - behind * (3 + 11 * step(-0.6, 0.6, a)) - 2.0 * step(0, 0.35, behind)
    x = x - a * wide * 0.42 * behind ** 1.3
    y = y - b * tall * 0.34 * behind ** 1.3
    return np.stack([x, y, z], -1)


EAR_TURN = euler(0, 0, 0)


def ear_world(q, s, grow=1.0):
    """Ear axes to head millimetres. The ear leans back and stands off the skull."""
    lean, open_ = np.radians(12), np.radians(19)
    grow = grow * 0.94
    x, y, z = q[..., 0] * grow, q[..., 1] * grow, q[..., 2] * grow
    y, x = y * np.cos(lean) - x * np.sin(lean), y * np.sin(lean) + x * np.cos(lean)
    out = z * np.cos(open_) + (x + 14) * np.sin(open_)
    back = x * np.cos(open_) - z * np.sin(open_)
    return np.stack([(58.5 + out) * s, 107 + y, -9 - back], -1)


def ear(h, s, atlas):
    rr = np.array([0, 0.22, 0.42, 0.56, 0.68, 0.77, 0.84, 0.90, 0.96, 1.0, 1.12, 1.5]) if not h.coarse else np.array([0, 0.35, 0.60, 0.77, 0.90, 1.0, 1.5])
    seg = 28 if not h.coarse else 14
    f = np.linspace(-np.pi, np.pi, seg + 1)
    R, F = np.meshgrid(rr, f, indexing='ij')
    q = ear_world(ear_at(R, F), s)
    base = to_game(q.reshape(-1, 3))
    t = faced(base, grid(len(rr), seg + 1), np.stack([np.where(R < 1, 1, 0.3) * s, 0 * R, np.where(R < 1, -0.5, 0.8)], -1).reshape(-1, 3))
    old = to_game(ear_world(ear_at(R, F), s, 1.09).reshape(-1, 3)) - base
    moves = {'old': old, 'male': old * 0.6, 'child': -old * 0.3}
    moves = {k: v for k, v in moves.items() if k in h.moved}
    uv = atlas.place(F.ravel(), R.ravel())
    ao = 1 - 0.55 * bell(np.hypot((q[..., 1] - 101) / 14, (q[..., 2] + 6) / 11), 0, 0.8) * (R < 0.7)
    k1 = grid(len(rr), seg + 1, np.arange(0, len(rr), 2) if len(rr) % 2 else [0, 3, 5, 7, 9, 11], np.arange(0, seg + 1, 2))
    k2 = grid(len(rr), seg + 1, [0, len(rr) - 2, len(rr) - 1], np.arange(0, seg + 1, 7))
    flip = lambda g: faced(base, g, np.stack([np.where(R < 1, 1, 0.3) * s, 0 * R, np.where(R < 1, -0.5, 0.8)], -1).reshape(-1, 3))
    h.part.add(base, t, 'skin', 'skin', uv=uv, uv2=np.stack([F.ravel(), R.ravel() * 1.2], 1), ao=ao.ravel(), gloss=0.35, extra=0.42, weigh=one(HEAD), lods=[flip(k1), flip(k2)], morphs=moves)
