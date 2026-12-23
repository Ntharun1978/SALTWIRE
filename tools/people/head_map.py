"""Lays an ordered net over the sculpted head. Its lines run along the lids, the wings of the nose and the edge of the lips,
so few triangles hold the shape, and every head shares one net, one texture layout and one set of face changes."""
import numpy as np
from scipy.interpolate import PchipInterpolator, RegularGridInterpolator
from sdf import *
from head_shape import Head, LIP_TOP, LIP_LINE, LIP_END

# Columns: how far from the middle of the face, then angles round to the back.
FRONT = [0, 3.5, 7.5, 11.8, 17.3, 21, 25, 29, 33, 37.5, 42, 47, 52]
ROUND = [50, 61, 73, 85, 98, 112, 128, 145, 162, 180]
# Rows: name, height along the front as (x, y) pairs, height at the ear, height at the back of the head.
ROWS = [
    ('browtop', [(0, 154), (17, 155), (32, 159), (47, 155), (60, 151)], 149, 150),
    ('brow', [(0, 144), (17, 145.5), (32, 149.5), (47, 146), (60, 140)], 138, 137),
    ('fold', [(0, 133), (11, 132.5), (17.3, 131.5), (33, 140.5), (47, 133), (60, 131)], 129, 124),
    ('crease', [(0, 128.8), (11, 128.0), (17.3, 126.6), (25, 133.4), (33, 135.2), (40, 133.4), (47, 129.0), (60, 127.8)], 124, 118),
    ('upper', [(0, 125), (11, 124.4), (17.3, 122.9), (20, 125.6), (24.5, 129.1), (30.5, 130.9), (36, 130.6), (42, 128.5), (47, 125.2), (60, 124.5)], 121, 113),
    ('lower', [(0, 125), (11, 124.4), (17.3, 122.9), (21, 121.0), (26, 119.6), (32, 119.0), (38, 119.6), (43, 121.8), (47, 125.2), (60, 124.5)], 121, 113),
    ('bag', [(0, 119), (11, 118), (17.3, 115.5), (32, 112), (47, 118), (60, 118.5)], 115, 106),
    ('cheek', [(0, 110), (11, 108), (17.3, 105), (32, 103), (47, 108.5), (60, 109)], 107, 97),
    ('wingtop', [(0, 98), (11.8, 95.5), (17.3, 94), (25, 93), (47, 98), (60, 100)], 98, 88),
    ('tip', [(0, 90.6), (7.5, 90.2), (11.8, 88.6), (17.3, 87.6), (25, 86.5), (47, 90), (60, 92)], 90, 80),
    ('nostril', [(0, 84.8), (4, 84), (7.5, 83), (11.8, 82.4), (17.3, 82.4), (25, 81), (47, 83), (60, 85)], 84, 73),
    ('base', [(0, 80), (7.5, 79.8), (11.8, 79.6), (17.3, 78.6), (25, 75), (47, 77), (60, 79)], 78, 66),
    ('liptop', LIP_TOP + [(33, 67.5), (47, 71), (60, 72.5)], 72, 58),
    ('uproll', [(0, 64.4), (6, 65.6), (17.3, 62.7), (25, 61.05), (33, 64.5), (47, 68), (60, 69.5)], 68, 54),
    ('line', LIP_LINE + [(33, 61.8), (47, 65), (60, 66.5)], 65, 50),
    ('lowroll', [(0, 54.8), (8, 55.4), (17.3, 57.2), (25, 60.6), (33, 58.8), (47, 61), (60, 62)], 61, 44),
    ('lipend', LIP_END + [(33, 55), (47, 57), (60, 57.5)], 56, 37),
    ('sulcus', [(0, 42), (11.8, 42.4), (25, 46), (47, 50.5), (60, 52)], 50, 29),
    ('chin', [(0, 28), (11.8, 29), (25, 34), (47, 43), (60, 46)], 44, 20),
]
CROWN = [90, 74, 57, 41, 28, 17]
UNDER = [(-34, 38, 13), (-66, 28, 4)]
NECK = [(3, 9, -10), (-25, -25, -30), (-52, -52, -56), (-92, -92, -92)]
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
        # Beside the eyes and the mouth both edges of a slit are one line.
        names = [q[0] for q in ROWS]
        beside = (fine >= 47) | (fine <= 17.3)
        lines[names.index('lower')][beside] = lines[names.index('upper')][beside]
        n = LAST + 1
        self.front = np.zeros((n, 241))
        self.front[:FIRST] = 150
        self.front[k] = lines
        for i in range(len(UNDER)):
            self.front[k[-1] + 1 + i] = 39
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
