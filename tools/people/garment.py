"""Nets of clothing: rows and columns laid over a field or a hanging sheet, turned into parts and into the shared texture."""
import numpy as np
from sdf import *
from atlas import Place, between
from part import grid, tangents, to_game, smooth
from people_bones import *

FLIP = np.array([1, 1, -1], np.float32)


class Net:
    """`rays(u, v, g)` gives starts, directions and reach for a field; `field(g, fine)` makes the field for figure numbers g.
    A hanging sheet gives `sheet(u, v, g, fine)` instead. `u` runs around and `v` down, both from 0 to 1."""

    def __init__(self, box, weigh, field=None, rays=None, sheet=None, tile=(6, 6), room_v=None, room_u=None, g=None, turn=1, inside=None, around=None):
        self.box, self.weigh, self.field, self.rays, self.sheet = box, weigh, field, rays, sheet
        self.tile, self.g, self.turn = tile, g or {}, turn
        self.inside = inside
        self.around = around
        # `room_u` and `room_v` give (lines, how much texture each stretch gets).
        ru, rv = room_u or ([0, 1], None), room_v or ([0, 1], None)
        self.place = None if box is None else Place(*box, ru[0], rv[0], ru[1], rv[1])

    def at(self, u, v, g=None, fine=False):
        """Points and outward normals in millimetres."""
        g = self.g if g is None else {**self.g, **g}
        u, v = np.asarray(u, np.float32), np.asarray(v, np.float32)
        if self.sheet is not None:
            e = 0.004 if not fine else 0.0012
            f = lambda a, b: self.sheet(a, b, g, fine).astype(np.float32)
            p = f(u, v)
            du = f(u + e, v) - f(u - e, v)
            dv = f(u, np.minimum(v + e, 1)) - f(u, np.maximum(v - e, 0))
            n = np.cross(du, dv) * self.turn
            return p, n / np.maximum(length(n), 1e-9)[:, None]
        f = self.field(g, fine)
        start, way, far = self.rays(u, v, g)
        p, _ = march(f, start.astype(np.float32), way.astype(np.float32), far.astype(np.float32), 34)
        return p, slope(f, p, 1.2 if not fine else 0.4)

    def add(self, part, us, vs, slot, kind, side=1, morphs=None, gloss=0.2, extra=0.5, thin=((2, 2), (3, 4)), tone=1.0, ao=None, both=False, flat=False):
        us, vs = np.asarray(us, float), np.asarray(vs, float)
        U, V = np.meshgrid(us, vs)
        p, n = self.at(U.ravel(), V.ravel())
        s = np.array([side, 1, 1], np.float32)
        q, gn = to_game(p * s), (n * s * FLIP).astype(np.float32)
        g = grid(len(vs), len(us))
        f = np.cross(q[g[:, 1]] - q[g[:, 0]], q[g[:, 2]] - q[g[:, 0]])
        flip = (f * gn[g].mean(1)).sum() < 0
        g = g[:, ::-1] if flip else g
        lods = []
        for sv, su in thin:
            lods.append(grid(len(vs), len(us), keep(len(vs), sv), keep(len(us), su), flip=flip))
        moves = {}
        for name, m in (morphs or {}).items():
            moves[name] = to_game((self.at(U.ravel(), V.ravel(), m)[0] - p) * s)
        uv = None if self.place is None or flat else self.place.place(U.ravel(), V.ravel())
        uv2 = np.stack([U.ravel() * self.tile[0], V.ravel() * self.tile[1]], 1)
        near = self.around(self.g) if self.around is not None else (self.field(self.g, False) if self.field is not None else None)
        shade = 1.0 if near is None else 0.42 + 0.58 * hollow(near, p, n, (5, 14, 32))
        if ao is not None:
            shade = shade * ao(U.ravel(), V.ravel())
        w = (lambda _, p=p, side=side: self.weigh(p * [side, 1, 1], side))
        if both:
            # Cloth seen from inside as well, with the same points, so that the inside can never come through. The shader darkens it.
            g, *lods = [np.concatenate([q_, q_[:, ::-1]]) for q_ in [g] + lods]
        return part.add(q, g, slot, kind, n=gn, uv=uv, uv2=uv2, ao=shade, gloss=gloss, extra=extra, tone=tone, weigh=w, lods=lods, morphs=moves)

    def bake(self, canvas, us, vs):
        us, vs = np.asarray(us, float), np.asarray(vs, float)
        U, V = np.meshgrid(us, vs)
        p, n = self.at(U.ravel(), V.ravel())
        q, gn = to_game(p), (n * FLIP).astype(np.float32)
        t = tangents(q, grid(len(vs), len(us)), gn, np.stack([U.ravel() * self.tile[0], V.ravel() * self.tile[1]], 1))
        a, b = self.place.texels()
        a, b = a.ravel(), b.ravel()
        hi, shade = np.zeros((a.size, 3), np.float32), np.ones(a.size, np.float32)
        f = self.field(self.g, True) if self.field is not None else None
        for i in range(0, a.size, 40000):
            s = slice(i, i + 40000)
            r, hi[s] = self.at(a[s], b[s], None, True)
            if f is not None:
                shade[s] = hollow(f, r, hi[s], (1.0, 2.5, 6.0))
        x, y, w, h = self.box
        if f is None:
            # Hollows of a sheet: where the fine shape lies below its own blurred copy.
            from scipy.ndimage import gaussian_filter
            r = np.concatenate([self.at(a[i:i + 40000], b[i:i + 40000], None, True)[0] for i in range(0, a.size, 40000)])
            m = np.stack([gaussian_filter(r[:, k].reshape(h, w), 9, mode='nearest') for k in range(3)], -1).reshape(-1, 3)
            shade = np.clip(1 + ((r - m) * hi).sum(1) * 0.10, 0.35, 1)
        g = lambda k: between(self.place, us, vs, k.reshape(len(vs), len(us), -1))
        # Phones store the texture in blocks of 4 x 4. Shade that changes within a block would show as dark squares.
        from scipy.ndimage import gaussian_filter
        canvas.bake(self.place, (hi * FLIP).reshape(h, w, 3), g(gn), g(t), gaussian_filter((0.40 + 0.60 * shade).reshape(h, w), 2.5, mode='nearest'))


def keep(n, st):
    k = list(range(0, n - 1, st))
    if len(k) > 1 and n - 1 - k[-1] < (st + 1) // 2:
        k.pop()
    return np.array(k + [n - 1])


# Weights. Points are millimetres with z forwards; `side` is -1 for the left.

def torso_weights(p, side=1):
    p = np.asarray(p, np.float32)
    x, y = np.abs(p[:, 0]), p[:, 1]
    a, b = step(870, 1010, y), step(1020, 1160, y)
    c = step(1276, 1336, y)
    out = step(84, 146, x) * step(1130, 1240, y) * 0.65
    left = p[:, 0] < 0
    bo = np.zeros((len(p), 4), int)
    we = np.zeros((len(p), 4))
    bo[:] = [HIPS, SPINE, CHEST, NECK]
    we[:, 0], we[:, 1], we[:, 2], we[:, 3] = 1 - a, a * (1 - b), a * b * (1 - c), c
    up = out > 0
    bo[up, 3] = np.where(left[up], COLLAR[-1], COLLAR[1])
    we[up, 3] = out[up]
    we[up, 2] *= 1 - out[up]
    return bo, we


def lower_weights(p, side=1):
    """Hips to thighs, for trouser seats and the tops of legs."""
    y = p[:, 1]
    down = step(905, 762, y)
    r = step(-26, 26, p[:, 0])
    bo = np.tile([HIPS, THIGH[-1], THIGH[1], 0], (len(p), 1))
    return bo, np.stack([1 - down, down * (1 - r), down * r, 0 * r], 1)


def leg_weights(p, side):
    y = p[:, 1]
    bo, we = lower_weights(p)
    b, c = step(505, 405, y), step(118, 66, y)
    under = y < 600
    bo[under] = [THIGH[side], SHIN[side], FOOT[side], 0]
    we[under] = np.stack([1 - b, b * (1 - c), b * c, 0 * b], 1)[under]
    return bo, we


def skirt_weights(share, top=880, low=660, behind=None, knee=None, split=75):
    """Cloth that hangs from the hips and is carried by the thighs. `behind` is the share at the back, which stays with the hips
    when a person sits down. Below the heights in `knee` the cloth follows the shins, so that it hangs from a sitter's knees."""
    def f(p, side=1):
        back = share if behind is None else behind + (share - behind) * step(-70, 30, p[:, 2])
        down = step(top, low, p[:, 1]) * back
        r = step(-split, split, p[:, 0])
        shin = 0 * r if knee is None else step(knee[0], knee[1], p[:, 1]) * step(-60, 30, p[:, 2])
        hips = (1 - down) * (1 - step(0, 0.35, shin))
        leg = 1 - hips
        w = np.stack([hips, leg * (1 - r) * (1 - shin), leg * r * (1 - shin), leg * (1 - r) * shin, leg * r * shin], 1)
        b = np.tile([HIPS, THIGH[-1], THIGH[1], SHIN[-1], SHIN[1]], (len(p), 1))
        most = np.argsort(-w, axis=1, kind='stable')[:, :4]
        w = np.take_along_axis(w, most, 1)
        return np.take_along_axis(b, most, 1), w / w.sum(1, keepdims=True)
    return f


def arm_weights(p, side):
    from figure_shape import ARM_AT, ALONG, UPPER, LOWER
    t = (p * [side, 1, 1] - ARM_AT()) @ ALONG
    a, b, c = step(-58, 42, t), step(UPPER - 46, UPPER + 46, t), step(UPPER + LOWER - 26, UPPER + LOWER + 10, t)
    bo = np.tile([COLLAR[side], ARM[side], FORE[side], HAND[side]], (len(p), 1))
    return bo, np.stack([1 - a, a * (1 - b), a * b * (1 - c), a * b * c], 1)


def foot_weights(p, side):
    bend = 115
    a = step(bend - 24, bend + 18, p[:, 2])
    c = step(118, 66, p[:, 1])
    bo = np.tile([SHIN[side], FOOT[side], TOE[side], 0], (len(p), 1))
    return bo, np.stack([1 - c, c * (1 - a), c * a, 0 * a], 1)
