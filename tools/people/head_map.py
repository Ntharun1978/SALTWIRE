"""Lays an ordered net over the sculpted head. Its lines run along the lids, the wings of the nose and the edge of the lips,
so few triangles hold the shape, and every head shares one net, one texture layout and one set of face changes."""
import numpy as np
from scipy.interpolate import PchipInterpolator, RegularGridInterpolator
from sdf import *
from head_shape import Head

# Columns: how far from the middle of the face, then angles round to the back.
FRONT = [0, 3.5, 7.5, 11.8, 17.3, 21, 25, 29, 33, 37.5, 42, 47, 52]
ROUND = [50, 61, 73, 85, 98, 112, 128, 145, 162, 180]
# Rows: name, height along the front as (x, y) pairs, height at the ear, height at the back of the head.
ROWS = [
    ('browtop', [(0, 152), (17, 153), (32, 156), (47, 152), (60, 149)], 148, 150),
    ('brow', [(0, 142), (17, 142.5), (32, 146.5), (47, 143), (60, 139)], 137, 137),
    ('fold', [(0, 132), (11, 131), (17.3, 129.5), (33, 139.0), (47, 131), (60, 130)], 128, 124),
    ('crease', [(0, 128.5), (11, 127.6), (17.3, 126.0), (25, 134.0), (33, 136.2), (40, 133.6), (47, 128.4), (60, 127.5)], 124, 118),
    ('upper', [(0, 125), (11, 124.4), (17.3, 122.9), (21, 125.4), (25, 127.3), (30.5, 128.3), (36, 128.1), (42, 126.8), (47, 124.6), (60, 124.5)], 121, 113),
    ('lower', [(0, 125), (11, 124.4), (17.3, 122.9), (21, 121.4), (26, 120.1), (32, 119.4), (38, 119.9), (43, 121.8), (47, 124.6), (60, 124.5)], 121, 113),
    ('bag', [(0, 118), (11, 117), (17.3, 115), (32, 111.5), (47, 117), (60, 118)], 115, 106),
    ('cheek', [(0, 107), (11, 105), (17.3, 103), (32, 102), (47, 107), (60, 108)], 106, 96),
    ('wingtop', [(0, 95), (11.8, 92), (17.3, 91), (25, 90), (47, 96), (60, 98)], 96, 86),
    ('tip', [(0, 86.5), (7.5, 86), (11.8, 84), (17.3, 83), (25, 82), (47, 86), (60, 88)], 87, 77),
    ('nostril', [(0, 79), (4, 78.3), (7.5, 77.3), (11.8, 76.8), (17.3, 77.2), (25, 76), (47, 78), (60, 80)], 80, 69),
    ('base', [(0, 73.5), (7.5, 73.3), (11.8, 73.3), (17.3, 72.5), (25, 69), (47, 71), (60, 73)], 73, 61),
    ('liptop', [(0, 57.8), (4.8, 59.6), (11.8, 57.6), (17.3, 54.6), (25, 49.9), (33, 57), (47, 63), (60, 65)], 66, 52),
    ('uproll', [(0, 53.6), (6, 54.6), (17.3, 51.8), (25, 49.7), (33, 54), (47, 60), (60, 62)], 62, 47),
    ('line', [(0, 49.4), (7.5, 50.0), (17.3, 49.4), (25, 49.5), (33, 51), (47, 57), (60, 59)], 59, 42),
    ('lowroll', [(0, 44), (8, 44.2), (17.3, 45.8), (25, 49.2), (33, 48), (47, 53), (60, 55)], 55, 36),
    ('lipend', [(0, 38.8), (8, 39.2), (17.3, 42.4), (25, 48.6), (33, 44), (47, 49), (60, 51)], 50, 29),
    ('sulcus', [(0, 31), (11.8, 31.4), (25, 35.5), (47, 43), (60, 46)], 45, 22),
    ('chin', [(0, 19), (11.8, 20), (25, 25), (47, 36), (60, 40)], 39, 14),
]
CROWN = [90, 74, 57, 41, 28, 17]
UNDER = [(-34, 34, 8), (-66, 24, 0)]
NECK = [(-3, 6, -12), (-25, -25, -30), (-52, -52, -56), (-92, -92, -92)]
FIRST = len(CROWN)
NAMES = {q[0]: FIRST + i for i, q in enumerate(ROWS)}
LAST = FIRST + len(ROWS) + len(UNDER) + len(NECK) - 1
COLS = len(FRONT) + len(ROUND) - 1


class Net:
    """Points on a head by (column, row). Columns run from -COLS (back, over her left) through 0 (nose) to COLS."""

    def __init__(self, head):
        self.head = head
        depth = 88 * np.sqrt(1 - (np.array(FRONT) / 76.0) ** 2)
        self.angle = np.concatenate([np.degrees(np.arctan2(FRONT, depth)), ROUND])
        self.x = np.concatenate([FRONT, [56, 60], np.full(len(ROUND) - 2, 62.0)])
        fine = np.linspace(0, 60, 241)
        k = np.arange(len(ROWS)) + FIRST
        lines = np.stack([PchipInterpolator(*np.array(q[1], float).T)(fine) for q in ROWS])
        chin = lines[-1]
        n = LAST + 1
        self.front = np.zeros((n, 241))
        self.front[:FIRST] = 150
        self.front[k] = lines
        for i in range(len(UNDER)):
            self.front[k[-1] + 1 + i] = 31
        self.side, self.back = np.zeros(n), np.zeros(n)
        self.side[:FIRST], self.back[:FIRST] = 150, 150
        self.side[k], self.back[k] = [q[2] for q in ROWS], [q[3] for q in ROWS]
        self.pitch, self.free = np.zeros(n), np.zeros(n)
        self.pitch[:FIRST], self.free[:FIRST] = CROWN, 1
        self.deep = np.zeros(n)
        self.deep[:FIRST] = -5
        for i, (a, s, b) in enumerate(UNDER):
            j = k[-1] + 1 + i
            self.pitch[j], self.side[j], self.back[j], self.deep[j] = a, s, b, [46, 44][i]
        for i, (f, s, b) in enumerate(NECK):
            j = k[-1] + 1 + len(UNDER) + i
            self.front[j], self.side[j], self.back[j], self.deep[j] = f, s, b, -20
        self.anchor = np.zeros(n)
        self.anchor[FIRST:k[-1] + 1] = 1
        self.anchor[FIRST - 1] = 0.5
        g = lambda v: PchipInterpolator(np.arange(n), v)
        # Rows between the named ones bend smoothly, but never across a slit.
        self.tab = {q: g(getattr(self, q)) for q in ['side', 'back', 'pitch', 'deep', 'anchor']}
        self.y_at = RegularGridInterpolator((np.arange(n), fine), self.front)

    def rays(self, col, row, theta=None):
        c = np.abs(col)
        i = np.arange(COLS + 1)
        x = np.interp(c, i, self.x)
        th = np.interp(c, i, self.angle) if theta is None else theta
        nominal = np.interp(c, i, self.angle)
        y_front = self.y_at(np.stack([row, np.clip(x, 0, 60)], 1))
        a = step(40, 78, nominal)
        b = step(85, 165, nominal)
        y = y_front * (1 - a) + a * (self.tab['side'](row) * (1 - b) + b * self.tab['back'](row))
        crown = step(FIRST, FIRST - 1, row)
        pitch = self.tab['pitch'](row) * np.where(crown > 0, 1, 1 - step(38, 80, nominal))
        # Beside and behind the face the rays start further back the lower they are, as the neck does.
        round_ = step(38, 80, nominal)
        lean = np.interp(row, [0, FIRST, FIRST + 7, LAST - 3], [-5, -5, -6, -20]) - 6 * b * step(FIRST - 1, FIRST + 3, row)
        deep = self.tab['deep'](row) * (1 - round_) + lean * round_
        s = np.sign(col) + (col == 0)
        t, f = np.radians(th), np.radians(pitch)
        way = np.stack([np.sin(t) * np.cos(f) * s, np.sin(f), np.cos(t) * np.cos(f)], 1)
        # Under the chin the rays fan out from a line inside the jaw, not from one point.
        under = np.interp(row, [FIRST + len(ROWS) - 1, FIRST + len(ROWS), FIRST + len(ROWS) + 1, FIRST + len(ROWS) + 2], [0, 1, 1, 0]) * step(80, 50, nominal)
        start = np.stack([under * 0.62 * x * s, y, deep - under * 0.62 * x], 1)
        return start.astype(np.float32), way.astype(np.float32), x, nominal

    def at(self, col, row, guess=None):
        """Points in millimetres. `guess` is (angle, distance) from a coarser pass."""
        col, row = np.asarray(col, float), np.asarray(row, float)
        hold = self.tab['anchor'](row) * step(52, 40, np.interp(np.abs(col), np.arange(COLS + 1), self.x))
        theta, far = (None, 190.0) if guess is None else (guess[0], guess[1] + 4.0)
        for k in range(5 if guess is None else 1):
            start, way, x, nominal = self.rays(col, row, theta)
            p, t = march(self.head, start, way, far, 40 if guess is None else 14)
            if theta is None:
                theta = nominal.copy()
            if guess is None:
                want = np.degrees(np.arctan2(x, np.maximum(p[:, 2] - start[:, 2] * 0, 20)))
                theta = theta + (want - theta) * hold * (1.0 if k < 2 else 0.7)
                far = 190.0
        self.last = (theta, t)
        return p
