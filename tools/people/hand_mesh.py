"""Nets for the hand: a sleeve for the palm and one for each finger. They dip into each other and share the sculpture's normals."""
import numpy as np
from sdf import *
from atlas import Place, between
from hand_shape import Hand, FINGERS, frame
from part import Part, grid, tangents
from people_bones import *
import layout

PALM_Y = [-24, -14, -5, 5, 16, 28, 40, 52, 63, 72, 79, 85, 88.5]
AROUND = 20


def places():
    x, y, w, h = layout.HAND
    out = {'palm': Place(x, y, 256, h, np.arange(AROUND + 1), np.arange(len(PALM_Y)))}
    for i, name in enumerate(FINGERS):
        out[name] = Place(x + 256 + 96 * (i % 3), y + 256 * (i // 3), 96, 256, [0, 1], [0, 1])
    return out


def palm_net(field, u, v):
    a = u / AROUND * 2 * np.pi
    y = np.interp(v, np.arange(len(PALM_Y)), PALM_Y)
    wide = np.interp(y, [-24, 0, 20, 45, 75, 90], [12, 12, 20, 24, 27, 25])
    mid = np.interp(y, [0, 30, 75], [0, 2, 1])
    start = np.stack([mid + wide * 0.8 * np.cos(a), y, np.zeros_like(y) - 1.5], 1).astype(np.float32)
    way = np.stack([np.cos(a) * 0.9, np.zeros_like(y), np.sin(a)], 1)
    way = (way / np.linalg.norm(way, axis=1, keepdims=True)).astype(np.float32)
    far = np.interp(y, [70, 80, 85, 88.5], [34, 15, 8.5, 0.2])
    p, _ = march(field, start, way, far, 40)
    return p


def finger_net(field, name, u, v):
    pts, way, out = frame(name)
    rad = FINGERS[name][1]
    cut = np.array([0, 0.30, 0.62, 0.86, 1.0])
    size = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    whole = size[-1]
    first = 0.10 if name == 'thumb' else -0.05
    t = (first + (1 - first) * np.minimum(v / 0.9, 1)) * whole
    i = np.clip(np.searchsorted(size, t, side='right') - 1, 0, 2)
    f = (t - size[i]) / np.diff(size)[i]
    base = pts[i] + (pts[i + 1] - pts[i]) * f[:, None]
    # Blend the axes at the joints so that rings turn smoothly.
    j = np.clip(i + np.where(f > 0.5, 1, -1), 0, 2)
    k = (np.abs(f - 0.5) * 1.0)[:, None]
    w, o = way[i] * (1 - k) + way[j] * k, out[i] * (1 - k) + out[j] * k
    w /= np.linalg.norm(w, axis=1, keepdims=True)
    o -= w * (o * w).sum(1, keepdims=True)
    o /= np.linalg.norm(o, axis=1, keepdims=True)
    s = np.cross(w, o)
    a = u * 2 * np.pi - np.pi / 2
    end = np.clip((v - 0.9) / 0.1, 0, 1) * np.pi / 2
    d = (s * np.cos(a)[:, None] + o * np.sin(a)[:, None]) * np.cos(end)[:, None] + w * np.sin(end)[:, None]
    r = np.interp(t, size, rad)
    far = r * 1.55 + 1 + (12 * step(0.42, 0.1, v) if name == 'thumb' else 0)
    p, _ = march(field, base.astype(np.float32), d.astype(np.float32), far.astype(np.float32), 30)
    return p


RINGS = {False: [0, 0.10, 0.22, 0.32, 0.38, 0.44, 0.52, 0.60, 0.65, 0.70, 0.78, 0.86, 0.90, 0.945, 0.98, 1.0], True: [0, 0.20, 0.38, 0.50, 0.66, 0.84, 0.94, 1.0]}
SEG = {False: 10, True: 6}


def to_body(p, s, at, scale=1.0):
    """Hand millimetres to the game's metres at a resting wrist."""
    d = np.array([np.sin(SLOPE), -np.cos(SLOPE), 0])
    out = np.array([np.cos(SLOPE), np.sin(SLOPE), 0])
    q = (p[:, 1:2] * d + p[:, 0:1] * np.array([0, 0, -1.0]) + p[:, 2:3] * out) * 0.001 * scale
    if s < 0:
        q = q * [-1, 1, 1]
    return (q + at).astype(np.float32)


def turn(n, s):
    return to_body(n * 1000, s, np.zeros(3)).astype(np.float32)


def nets(coarse):
    """(name, us, vs, function) for every sleeve."""
    cols = np.linspace(0, AROUND, AROUND + 1 if not coarse else 11)
    rows = np.arange(len(PALM_Y)) if not coarse else np.array([0, 2, 4, 6, 8, 10, 12])
    out = [('palm', cols, rows, lambda f, u, v: palm_net(f, u, v))]
    for name in FINGERS:
        out.append((name, np.linspace(0, 1, SEG[coarse] + 1), np.array(RINGS[coarse]), lambda f, u, v, name=name: finger_net(f, name, u, v)))
    return out


def weigh(s, y, thumb):
    a = np.zeros_like(y) if thumb else step(74, 91, y)
    b = np.zeros_like(y) if thumb else step(110, 126, y)
    wrist = step(8, -16, y)
    z = np.zeros((len(y), 4), int)
    z[:] = [HAND[s], KNUCKLE[s], TIP[s], FORE[s]]
    w = np.stack([(1 - a) * (1 - wrist), a * (1 - b), a * b, wrist], 1)
    return z, w


def add_hand(part, s, coarse, slot, at, scale=1.0, kind='skin'):
    whole = Hand(False)
    pl = places()
    for name, us, vs, fn in nets(coarse):
        field = Hand(False, None if name == 'palm' else name)
        U, V = np.meshgrid(us, vs)
        p = fn(field, U.ravel(), V.ravel())
        n = slope(field, p, 0.6)
        g = grid(len(vs), len(us))
        q = to_body(p, s, at, scale)
        gn = turn(n, s)
        f = np.cross(q[g[:, 1]] - q[g[:, 0]], q[g[:, 2]] - q[g[:, 0]])
        flip = (f * gn[g].mean(1)).sum() < 0
        g = g[:, ::-1] if flip else g
        low = [grid(len(vs), len(us), keep_r=k, keep_c=c, flip=flip) for k, c in fewer(vs, us, coarse)]
        y = p[:, 1]
        thumb = name == 'thumb'
        blood = 0.20 + (0.30 * step(rows_tip(name) - 22, rows_tip(name) - 4, y) if name != 'palm' else 0.22 * step(-2, -8, p[:, 2]))
        joint = sum(bell(length(p - q0), 0, 8.5) for q0 in np.array(FINGERS[name][0][1:3])) if name != 'palm' else 0
        blood = np.clip(blood + 0.22 * joint * step(0, 4, p[:, 2]), 0, 1)
        ao = 0.55 + 0.45 * hollow(whole, p, n, (2, 5, 10))
        uv = pl[name].place(U.ravel(), V.ravel())
        uv2 = np.stack([U.ravel() * (0.36 if name == 'palm' else 1.6), V.ravel() * (0.36 if name == 'palm' else 2.6)], 1)
        w = lambda q_, y=y, thumb=thumb: weigh(s, y, thumb)
        paint, made = slot, kind
        part.add(q, g, paint, made, n=gn, uv=uv, uv2=uv2, ao=ao, gloss=0.40 if made == 'skin' else 0.3, extra=blood if made == 'skin' else 0.5, weigh=w, lods=low)


def rows_tip(name):
    return FINGERS[name][0][3][1] + 6 if name != 'palm' else 200


def fewer(vs, us, coarse):
    n, m = len(vs), len(us)
    if coarse:
        a = ([0] + list(range(2, n, 2)) + ([n - 1] if (n - 1) % 2 else []), range(0, m, 2) if (m - 1) % 2 == 0 else range(m))
        return [a, ([0, n // 2, n - 1], [0, (m - 1) // 2, m - 1] if m < 9 else [0, 3, 5, 8, m - 1])]
    a = ([0] + list(range(2, n - 1, 2)) + [n - 1], range(0, m, 2))
    return [a, ([0, n // 3, 2 * n // 3, n - 1], [0, (m - 1) // 3, 2 * (m - 1) // 3, m - 1])]


def bake(canvas):
    """The fine shape of the hand, for both sides."""
    pl = places()
    at = np.zeros(3)
    for name, us, vs, fn in nets(False):
        only = None if name == 'palm' else name
        low, fine = Hand(False, only), Hand(True, only)
        U, V = np.meshgrid(us, vs)
        p = fn(low, U.ravel(), V.ravel())
        n = turn(slope(low, p, 0.6), 1)
        g = grid(len(vs), len(us))
        t = tangents(to_body(p, 1, at), g, n, np.stack([U.ravel(), V.ravel()], 1))
        a, b = pl[name].texels()
        q = np.concatenate([fn(fine, a.ravel()[i:i + 50000], b.ravel()[i:i + 50000]) for i in range(0, a.size, 50000)])
        hi = np.concatenate([slope(fine, q[i:i + 50000], 0.15) for i in range(0, len(q), 50000)])
        shade = np.concatenate([hollow(fine, q[i:i + 50000], hi[i:i + 50000], (0.5, 1.0, 2.0)) for i in range(0, len(q), 50000)])
        f = lambda k: k.reshape(len(vs), len(us), -1)
        canvas.bake(pl[name], turn(hi, 1).reshape(a.shape + (3,)), between(pl[name], us, vs, f(n)), between(pl[name], us, vs, f(t)), (0.45 + 0.55 * shade).reshape(a.shape))
