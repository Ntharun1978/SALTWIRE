"""The body from the neck down as distance fields, in millimetres from the ground (x to her right, y up, z forwards),
and the folds that cloth makes over it."""
import numpy as np
from sdf import *
from people_bones import *

# Height, half width, front, back: a straight and a curved figure.
STRAIGHT = np.array([[740, 118, 78, 92], [800, 136, 88, 104], [850, 142, 92, 110], [910, 136, 92, 98], [985, 128, 90, 82], [1060, 134, 96, 86], [1130, 143, 104, 96], [1190, 142, 97, 100], [1235, 126, 78, 90], [1265, 88, 58, 74], [1290, 58, 48, 62], [1330, 50, 44, 56]], float)
CURVED = np.array([[740, 122, 78, 96], [800, 148, 88, 114], [850, 154, 93, 118], [910, 142, 90, 102], [985, 112, 80, 76], [1060, 118, 87, 80], [1130, 129, 99, 90], [1190, 132, 93, 92], [1235, 116, 73, 82], [1265, 80, 54, 68], [1290, 52, 45, 56], [1330, 45, 41, 50]], float)
ARM_AT = lambda broad=1.0: np.array([134.0 * broad, 1238.0, -12.0], np.float32)
ALONG = np.array([np.sin(SLOPE), -np.cos(SLOPE), 0], np.float32)
OUT = np.array([np.cos(SLOPE), np.sin(SLOPE), 0], np.float32)
UPPER, LOWER = 235.0, 205.0
LEG_X = 82.0


def mirror(p):
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    return q


class Figure:
    """`curve` runs from 0 to 1. `girth` and `broad` multiply. `belly` is in millimetres."""

    def __init__(self, curve=0.5, girth=1.0, belly=0.0, broad=1.0):
        self.curve, self.girth, self.belly, self.broad = curve, girth, belly, broad

    def widths(self, y):
        t = STRAIGHT * (1 - self.curve) + CURVED * self.curve
        up = step(1110, 1210, y)
        w = curve(y, t[:, [0, 1]]) * (self.girth * (1 - up) + self.broad * up)
        g = self.girth * (1 - up) + (0.5 + 0.5 * self.girth) * up
        front = curve(y, t[:, [0, 2]]) * g + self.belly * bell(y, 985, 95)
        return w, front, curve(y, t[:, [0, 3]]) * g

    def torso(self, p):
        q = mirror(p)
        x, y, z = q.T
        w, front, back = self.widths(y)
        deep = np.where(z > 0, front, back)
        k = 2.25
        r = (np.abs(x / w) ** k + np.abs(z / deep) ** k) ** (1 / k)
        d = (r - 1) * np.minimum(w, deep) * 0.82
        g, b, c = self.girth, self.broad, self.curve
        if c > 0:
            d = smin(d, egg(q, [54, 1146, 62 * g], [46 * g, 46, (30 + 26 * c) * g]), 34)
        d = smin(d, egg(q, [62 * g, 838, -50 * g], [60 * g, 66, 58 * g]), 40)
        # Shoulder girdle: the slope from the neck, the round of the shoulder and the blades behind.
        d = smin(d, chain(q, [[24 + 3 * (1 - c), 1322, -25 - 11 * (1 - c)], [66, 1276, -26 - 4 * (1 - c)], [122 * b, 1244, -14]], [20, 24, 30], 12), 34)
        d = smin(d, chain(q, [[14, 1256, 40], [80, 1262, 22], [126 * b, 1246, 0]], [9, 11, 22], 10), 26)
        d = smin(d, egg(q, [72 * b, 1175, -78], [40, 54, 24]), 30)
        d = smax(d, -(rod(q, [0, 1080, -112], [0, 1230, -118], 9)), 26)
        return d

    def arm(self, p, thick=1.0):
        """The right arm. Mirror the points for the left one."""
        a = ARM_AT(self.broad)
        k = (0.35 + 0.65 * self.girth) * (1.10 - 0.14 * self.curve) * thick
        at = lambda t, o=0, z=0: a + ALONG * t + OUT * o + np.array([0, 0, z], np.float32)
        d = chain(p, [at(6), at(60), at(120), at(200), at(238)], [40 * k, 43 * k, 41 * k, 36.5 * k, 34.5 * k], 10)
        d = smin(d, chain(p, [at(80, 3, 12), at(170, 0, 14)], [30 * k, 27 * k]), 18)
        d = smin(d, chain(p, [at(236, 0, -3), at(292, 2, 2), at(380, 0, 0), at(446, 0, 0)], [34 * k, 36.5 * k, 29 * k, 24.5 * k], 10), 14)
        return smin(d, ball(p, at(236, 0, -14), 21 * k), 12)

    def leg(self, p):
        """The right leg."""
        g = 0.4 + 0.6 * self.girth
        x = LEG_X
        d = chain(p, [[x + 2, 838, 0], [x + 1, 640, 6], [x, 470, 4]], [82 * g, 68 * g, 50 * g], 14)
        d = smin(d, ball(p, [x, 457, 8], 43 * g), 18)
        d = smin(d, chain(p, [[x, 440, -4], [x, 330, -12], [x, 200, -10], [x, 90, -8]], [48 * g, 47 * g, 37 * g, 33], 10), 16)
        d = smin(d, egg(p, [x + 2, 345, -28], [40 * g, 90, 34 * g]), 18)
        return d


# Folds

class Folds:
    """Ridges of cloth on a sheet measured in millimetres: (u0, v0, u1, v1, bow, width, height). `loop` is the length around."""

    def __init__(self, lines, loop=None):
        self.lines, self.loop = np.asarray(lines, np.float32), loop

    def __call__(self, u, v, least=0.0, most=1e9):
        out = np.zeros(len(u), np.float32)
        for u0, v0, u1, v1, bow, w, h in self.lines:
            if w < least or w >= most:
                continue
            du = u - u0
            if self.loop:
                mid = (u1 - u0) / 2
                du = (du - mid + self.loop / 2) % self.loop - self.loop / 2 + mid
            dv = v - v0
            ax, ay = u1 - u0, v1 - v0
            size = np.hypot(ax, ay)
            ax, ay = ax / size, ay / size
            s = (du * ax + dv * ay) / size
            on = (s > -0.08) & (s < 1.08)
            if not on.any():
                continue
            s1 = s[on]
            off = (dv[on] * ax - du[on] * ay) - bow * 4 * s1 * (1 - s1)
            q = off / w
            shape = np.where(q > 0, np.exp(-(q / 0.75) ** 2), np.exp(-(q / 1.25) ** 2)) - 0.42 * np.exp(-((np.abs(q) - 1.9) / 0.9) ** 2)
            out[on] += h * shape * np.maximum(np.sin(np.pi * np.clip((s1 + 0.08) / 1.16, 0, 1)), 0) ** 0.8
        return out


def scatter(rng, count, loop, v_range, long, wide, high, lean, bow=10, focus=None):
    """Loose ridges. `lean` is the spread of their angle from level in degrees, `focus` pulls them towards some heights."""
    out = []
    for _ in range(count):
        v = rng.uniform(*v_range) if focus is None else np.clip(rng.normal(focus[rng.integers(len(focus))][0], focus[0][1]), *v_range)
        u = rng.uniform(0, loop)
        a = np.radians(rng.uniform(-lean, lean) + (180 if rng.random() < 0.5 else 0))
        l = rng.uniform(*long)
        w = rng.uniform(*wide)
        out.append([u, v, u + np.cos(a) * l, v + np.sin(a) * l, rng.uniform(-bow, bow), w, rng.uniform(*high) * w / wide[1]])
    return out


def seam(d, width=1.2, deep=0.9):
    """A sewn line at distance 0 with a raised edge beside it."""
    return -deep * np.exp(-(d / width) ** 2) + 0.5 * deep * np.exp(-((d - 3.2) / 2.2) ** 2)


def stitch(d, along, step_mm=3.2):
    """Short threads in a row."""
    return 0.45 * np.exp(-(d / 0.65) ** 2) * (np.abs(np.sin(np.pi * along / step_mm)) > 0.35)
