"""Turns the sculpted head into parts: skin, eyes, lid rims, lashes, brows, mouth and ears, with face changes as morphs."""
import numpy as np
from scipy.interpolate import RegularGridInterpolator
from sdf import *
from head_map import *
from head_shape import Head, EYE, BALL, LIP_Y
from part import Part, grid, to_game, smooth

from people_bones import *
from face_bits import eye, lash, brow, mouth, ear

PIVOT_EYE, PIVOT_MOUTH = 0.125, 0.0635
MORPHS = {
    'male': dict(male=1), 'old': dict(old=1), 'heavy': dict(heavy=1), 'nose': dict(nose=1), 'broad': dict(broad_nose=1),
    'lips': dict(lips=1), 'jaw': dict(jaw=1), 'cheek': dict(cheek=1), 'brow': dict(brow=1), 'long': dict(long_face=1), 'hook': dict(hook=1),
    'child': dict(child=1), 'lid': dict(lid=1),
}
# How many steps each stretch between two named lines gets: (Iri, townsperson).
FINE_ROWS = [2] * 10 + [1] + [2] * 19
FINE_COLS = [2] * 12 + [1] * 10


def lines(steps, coarse=False):
    out = [0.0]
    for i, s in enumerate(steps):
        s = 1 if coarse else s
        out += [i + (k + 1) / s for k in range(s)]
    return np.array(out)


def pack(b, w):
    """Up to four (bone, weight) columns."""
    n = len(w[0])
    bo, we = np.zeros((n, 4), int), np.zeros((n, 4))
    for i, (x, y) in enumerate(zip(b, w)):
        bo[:, i], we[:, i] = x, np.maximum(y, 0)
    return bo, we


class HeadPart:
    def __init__(self, coarse, atlas, ear_place, base=None, only=None):
        self.base = base or {}
        self.net = Net(Head(False, **self.base))
        self.rows = lines(FINE_ROWS[:LAST], coarse)
        c = lines(FINE_COLS[:COLS], coarse)
        self.cols = np.concatenate([-c[::-1], c[1:]])
        self.atlas, self.ear_place = atlas, ear_place
        self.part = Part()
        self.only = MORPHS if only is None else {k: MORPHS[k] for k in only}
        self.coarse = coarse
        C, R = np.meshgrid(self.cols, self.rows)
        self.shape = C.shape
        self.p = self.net.at(C.ravel(), R.ravel())
        self.field = self.net.head
        self.n = slope(self.field, self.p, 0.5)
        self.moved = {}
        for name, g in self.only.items():
            net = Net(Head(False, **{**self.base, **g}))
            q = net.at(C.ravel(), R.ravel())
            self.moved[name] = (q, slope(net.head, q, 0.5))
        self.col, self.row = C.ravel(), R.ravel()

    def build(self):
        self.skin()
        for s in (-1, 1):
            eye(self, s)
            lash(self, s)
            brow(self, s)
            ear(self, s, self.ear_place)
        mouth(self)
        return self.part

    # Colour and weights

    def blood(self, p):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        on = step(20, 50, z)
        b = 0.12 + 0.18 * on * bell(x, 40, 17) * bell(y, 95, 15) + 0.15 * bell(x, 0, 11) * bell(y, 91, 8) * on
        b += 0.10 * on * bell(x, 0, 14) * bell(y, 30, 9) + 0.04 * on * bell(np.hypot(x - 32, y - 123), 14, 5)
        r = self.row
        rows = NAMES
        lip = step(rows['liptop'] - 0.12, rows['liptop'] + 0.12, r) * step(rows['lipend'] + 0.12, rows['lipend'] - 0.12, r) * step(26.0, 24.0, np.interp(np.abs(self.col), np.arange(COLS + 1), self.net.x))
        lip = lip * step(48, 40, x)
        return np.clip(np.maximum(b, lip * 0.74), 0, 1)

    def weigh(self, p):
        """Points in head metres (y up from the bone)."""
        x, y = np.abs(p[:, 0]), p[:, 1]
        front = step(0.030, 0.055, -p[:, 2])
        row = self.row
        lid = front * step(0.0125, 0.0185, x) * step(0.052, 0.046, x)
        up = lid * np.interp(row, [NAMES['brow'], NAMES['fold'], NAMES['crease'], NAMES['upper'] + 0.01], [0, 0.18, 0.42, 1.0]) * (row <= NAMES['upper'])
        low = lid * np.interp(row, [NAMES['lower'] - 0.01, NAMES['bag'], NAMES['cheek']], [1.0, 0.22, 0]) * (row >= NAMES['lower'])
        eyes = np.maximum(up, low)
        # The mouth bone stretches downwards from a point just above the lip line. The pull is chosen so that the lower lip
        # drops as one piece, the chin follows a little and the corners stay shut.
        below = np.maximum(PIVOT_MOUTH * 1000 - y * 1000, 1.0)
        drop = np.interp(row, [NAMES['line'] + 0.01, NAMES['lowroll'], NAMES['lipend'], NAMES['sulcus'], NAMES['chin'], LAST - 5], [3.5, 3.4, 3.1, 2.7, 2.1, 0])
        ends = np.interp(row, [NAMES['line'], NAMES['lowroll'], NAMES['lipend'], NAMES['chin']], [0.0247, 0.027, 0.032, 0.046])
        mouth = np.clip(drop / below, 0, 1) * (row > NAMES['line'] + 0.005) * front * step(ends, 0.008, x)
        a = 1 - step(-0.055, 0.005, y + 0.10 * p[:, 2])
        chest = a * step(-0.055, -0.098, y)
        rest = 1 - np.maximum(eyes, mouth)
        return pack([HEAD, NECK, EYES, MOUTH], [rest * (1 - a), rest * a * (1 - 0), eyes, mouth])

    def skin(self):
        rows, cols = self.shape
        i_up, i_low = np.argmin(np.abs(self.rows - NAMES['upper'])), np.argmin(np.abs(self.rows - NAMES['lower']))
        i_mouth = np.argmin(np.abs(self.rows - NAMES['line']))
        self.marks = (i_up, i_low, i_mouth)
        # Beside the eyes the two sheets share their edge exactly.
        a, b = i_up * cols + np.arange(cols), i_low * cols + np.arange(cols)
        joined = np.linalg.norm(self.p[a] - self.p[b], axis=1) < 0.6
        for q, m in [(self.p, self.n)] + list(self.moved.values()):
            q[b[joined]], m[b[joined]] = q[a[joined]], m[a[joined]]
        P, N = self.p, self.n
        ao = hollow(self.net.head, P, N) * 0.9 + 0.1
        ao = np.maximum(ao, 0.55 * step(LAST - 6.5, LAST - 4.5, self.row))
        uv = self.atlas.place(self.col, self.row)
        uv2 = np.stack([self.col * 0.0 + np.arctan2(np.copysign(P[:, 0], np.where(np.abs(self.col) > COLS - 0.01, self.col, P[:, 0])), P[:, 2] + 10) * 78 / 34.0, -P[:, 1] / 34.0], 1)
        full = np.zeros((0, 3), int)
        lods = [np.zeros((0, 3), int)] * 2
        # Three sheets: down to the upper lids, from the lower lids to the lip line, and below it.
        for a, b in [(0, i_up), (i_low, i_mouth), (i_mouth, rows - 1)]:
            r = np.arange(a, b + 1)
            full = np.concatenate([full, grid(rows, cols, r)])
            for k, st in enumerate([(2, 2), (4, 4)] if not self.coarse else [(1, 2), (2, 3)]):
                lods[k] = np.concatenate([lods[k], grid(rows, cols, self._keep(r, st[0]), self._sides(cols, st[1]))])
        d = {k: to_game(q - P) for k, (q, _) in self.moved.items()}
        dn = {k: (m * [1, 1, -1] - N * [1, 1, -1]) for k, (_, m) in self.moved.items()}
        weigh = lambda p: self.weigh(p)
        # The slot row is shared, so the lower sheet needs its own copies for the lip to part.
        lower = np.arange(i_mouth * cols, (i_mouth + 1) * cols)
        n0 = rows * cols
        take = np.concatenate([np.arange(n0), lower])
        swap = lambda t: np.where((t >= lower[0]) & (t <= lower[-1]) & (t.max(1) > lower[-1])[:, None], t - lower[0] + n0, t)
        self.row = np.concatenate([self.row, np.full(cols, NAMES['line'] + 0.02)])
        self.col = self.col[take]
        self.take = take
        blood = self.blood(P[take])
        self.part.add(to_game(P)[take], swap(full), 'skin', 'skin', n=(N * [1, 1, -1])[take].astype(np.float32), uv=uv[take], uv2=uv2[take], ao=ao[take], gloss=0.42, extra=blood, weigh=weigh,
                      lods=[swap(q) for q in lods], morphs={k: q[take] for k, q in d.items()})
        self.part.turns = {k: q[take] for k, q in dn.items()}

    @staticmethod
    def _keep(r, st):
        k = list(r[::st])
        if k[-1] != r[-1]:
            k.append(r[-1])
        return np.array(k)

    def _sides(self, cols, st):
        mid = cols // 2
        half = [0] + list(range(st, mid, st))
        if mid - half[-1] < st and len(half) > 1:
            half[-1] = mid
        else:
            half.append(mid)
        return np.array(sorted({mid - h for h in half} | {mid + h for h in half}))

    def strip(self, a, b, slot, kind, sheets=None, **kw):
        """A sheet between matching lines of points (rows, n, 3) in millimetres."""
        q = np.stack([a, b]) if sheets is None else sheets
        r, c = q.shape[:2]
        p = to_game(q.reshape(-1, 3))
        t = grid(r, c)
        return self.part.add(p, t, slot, kind, **kw)

    def _slit(self, i_row, lo, hi, q):
        """Points of one net line between two distances from the middle, for one side."""
        cols = self.shape[1]
        x = self.net.x
        at = np.interp(np.abs(self.cols), np.arange(COLS + 1), x)
        take = [j for j in range(cols) if lo - 0.01 <= at[j] <= hi + 0.01]
        return [i_row * cols + j for j in take]

    def _moves(self, fn):
        """The same shape on every changed face, as differences."""
        base = fn(self.p, self.n)
        return base, {k: to_game((fn(q, m) - base).reshape(-1, 3)) for k, (q, m) in self.moved.items()}
