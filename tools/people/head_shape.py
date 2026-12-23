"""The sculpted head and neck as one distance field. Every measure can be moved by a face's own numbers."""
import numpy as np
from sdf import *

EYE = np.array([32.0, 125.0, 66.5], np.float32)
BALL = 12.4
LIP_Y = 49.5

# What a face may change, with the value of the plain young woman's face.
PLAIN = dict(male=0.0, old=0.0, child=0.0, heavy=0.0, nose=0.0, broad_nose=0.0, lips=0.0, jaw=0.0, cheek=0.0, chin=0.0, brow=0.0,
             lid=0.0, long_face=0.0, hook=0.0)


class Head:
    def __init__(self, fine=False, **over):
        self.g = dict(PLAIN, **over)
        self.fine = fine

    def _nose(self, p):
        g = self.g
        n = 1 + 0.10 * g['male'] + 0.16 * g['nose'] - 0.30 * g['child'] + 0.06 * g['old']
        w = 1 + 0.10 * g['male'] + 0.24 * g['broad_nose'] - 0.10 * g['child'] + 0.05 * g['old']
        up = 0.0 - 3.0 * g['child'] * -1 - 2.5 * g['old'] - 1.5 * g['hook']
        tip = np.array([0, 86.5 + up, 86.0 + 12.0 * n])
        root = np.array([0, 131, 79.5 + 1.5 * g['male'] - 2 * g['child']])
        mid = root * 0.42 + tip * 0.58 + np.array([0, 0, 1.2 * n + 3.2 * g['hook'] + 1.0 * g['male'] - 1.5 * g['child']])
        d = chain(p, [root, mid, tip], [5.4 * w, 5.8 * w, 7.0 * w], 4)
        d = smin(d, egg(p, [0, 100, 78], [15.5 * w, 27, 13 * n]), 9)
        d = smin(d, ball(p, tip + [0, 0.3, 0.0], 7.8 * w), 7)
        d = smin(d, ball(p, tip + [3.2 * w, 0.2, 0.3], 5.6 * w), 4)
        wing = np.array([11.6 * w, 81.5 + 0.5 * up, 85.0 + 3.5 * n])
        d = smin(d, egg(p, wing, [5.6 * w, 6.6, 11.0 * n], euler(-14, 22, 0)), 9.0)
        d = smin(d, chain(p, [tip + [0, -5.5, -3], [0, 75.5 + 0.5 * up, 88]], [3.6, 3.6]), 3)
        return d, tip, wing, w, n

    def _lips(self, p):
        g = self.g
        f = 1 + 0.35 * g['lips'] - 0.18 * g['male'] - 0.38 * g['old'] - 0.1 * g['child']
        w = 1 + 0.05 * g['male'] + 0.04 * g['heavy'] - 0.16 * g['child'] + 0.04 * g['lips']
        z = 0.8 * (f - 1) * 4 - 2.2 * g['old'] - 1.2
        up = [[0, LIP_Y + 4.4 * f, 88.6 + z], [6.5 * w, LIP_Y + 5.0 * f, 88.0 + z], [15 * w, LIP_Y + 3.0 * f, 84.2 + z * 0.7], [24.5 * w, LIP_Y + 0.4, 77.5]]
        lo = [[0, LIP_Y - 5.4 * f, 86.6 + z], [8 * w, LIP_Y - 5.2 * f, 86.0 + z], [16 * w, LIP_Y - 3.4 * f, 82.6 + z * 0.7], [24.5 * w, LIP_Y - 0.4, 77.3]]
        a = chain(p, up, [4.5 * f, 4.7 * f, 3.4 * f, 1.4], 2)
        b = chain(p, lo, [5.7 * f, 5.6 * f, 4.2 * f, 1.4], 2)
        return a, b

    def __call__(self, p):
        g = self.g
        male, old, child, heavy = g['male'], g['old'], g['child'], g['heavy']
        # A little asymmetry, so that no face is a mirror image of itself.
        side = p[:, 0]
        q = p.copy()
        front = step(20, 60, p[:, 2])
        q[:, 0] = np.abs(side + 0.9 * front * step(120, 40, p[:, 1]))
        q[:, 1] = p[:, 1] - front * side * 0.012
        x, y, z = q[:, 0], q[:, 1], q[:, 2]
        # The skull.
        d = egg(q, [0, 156, -9], [73.5 + 2 * male + 1.5 * child, 76, 95])
        d = smin(d, egg(q, [0, 160 + 4 * child, 20 + 2 * child], [61 + 3 * child, 52, 64.5 + 1.5 * child - 2.0 * male]), 14)
        d = smin(d, egg(q, [0, 128, -50], [58, 58, 50]), 20)
        # Upper jaw, muzzle and chin.
        j = 1 + 0.09 * male + 0.13 * g['jaw'] + 0.05 * heavy - 0.04 * child
        c = 1 + 0.10 * male - 0.18 * child + 0.12 * g['chin']
        low = -4.0 * male - 5.0 * g['long_face'] + 8.0 * child
        face = egg(q, [0, 92, 36], [54, 50, 47.5])
        face = smin(face, egg(q, [0, 54, 57], [27 * j, 27, 27.0 - 2.5 * old]), 26)
        chin = egg(q, [0, 20 + low, 69 + 1.5 * male - 5 * child + 2 * old], [17.5 * j, 14.5 * c, 16.5 * c])
        jaw = chain(q, [[5, 15 + low, 60], [28 * j, 25 + 0.6 * low, 33], [43 * j, 44 + 0.5 * low, 2], [53, 92, -6]], [9.0, 10.0, 9.5, 12], 14)
        face = smin(face, smin(chin, jaw, 22), 26)
        face = smin(face, egg(q, [0, 32 + 0.5 * low, 36], [31 * j, 17, 40]), 12)
        cheek = egg(q, [30 + 2 * heavy, 70, 38 + 2 * heavy], [28 + 5 * heavy + 2 * child - 3.0 * old - 1.5 * male, 37 + 3 * heavy, 38 + 3 * heavy + 1.5 * child - 2.5 * old])
        face = smin(face, cheek, 26)
        if heavy > 0:
            face = smin(face, egg(q, [16, 6 + 0.5 * low, 34], [34, 16 * heavy + 1, 34]), 20)
        # Cheekbones and the arch towards the ear.
        bone = egg(q, [42, 99, 50], [21, 13 + g['cheek'] * 2, 19 + 2.5 * g['cheek'] + 1.0 * old - 1.5 * child], euler(0, -24, 14))
        bone = smin(bone, chain(q, [[47, 101, 42], [57, 106, 4]], [9, 7]), 18)
        face = smin(face, bone, 22)
        d = smin(d, face, 26)
        # Brow ridge, temples and sockets.
        b = 1.0 + 0.9 * male + 0.6 * g['brow'] - 0.8 * child
        d = smin(d, chain(q, [[7, 141, 78.5], [24, 146.5, 73.5], [42, 143, 57]], [5.2 + 0.7 * b, 5.0 + 0.8 * b, 5.5], 8), 16)
        d = smax(d, -egg(q, [82, 140, 28], [15, 26, 30]), 26)
        d = smax(d, -egg(q, [30.5, 126.5, 88], [18.5, 12.0 - 1.5 * male, 11.0 + 1.2 * male + 1.4 * old - 1 * child]), 13)
        d = smax(d, -egg(q, [15.5, 126, 86], [6.0, 10, 7.5]), 12)
        # The lids lie over the eyeball.
        eye = EYE + [0, 0, 0.4 * child]
        lids = ball(q, eye, BALL + 1.9)
        bag = egg(q, eye + [0, -8.5, 0.5], [14, 7, 11.4 + 1.6 * old])
        d = smin(d, smin(lids, bag, 7), 9.0)
        nose, tip, wing, w, n = self._nose(q)
        d = smin(d, nose, 9)
        # The groove behind the wing of the nose, then the nostril.
        d = d + 0.6 * bell(length(q - (wing + [6.6 * w, 0.0, -5.5])), 0, 4.2)
        a, e = self._lips(q)
        rim = 3.0
        lips = smin(a, e, 0.8)
        d = smin(d, egg(q, [0, 57, 71.5], [21, 16, 12.0]), 10)
        d = smin(d, lips, rim)
        d = d + 0.8 * bell(x, 0, 2.8) * bell(y, 66, 6) * step(70, 80, z)
        d = d - 0.35 * bell(x, 4.6, 1.9) * bell(y, 65, 7) * step(70, 80, z)
        # Corners of the mouth sit in a small dimple.
        d = d + 1.3 * bell(length(q - np.array([26, LIP_Y - 0.5, 78], np.float32)), 0, 4.0)
        d = d + 1.4 * bell(x, 0, 15) * bell(y, 31.5 + 0.4 * low, 4.5) * step(60, 75, z)
        d = self._neck(q, d)
        return d - self._marks(p, q)

    def nostril(self, p):
        """How far a point lies outside the opening of a nostril. The hole is only darkened, never dug."""
        q = p.copy()
        q[:, 0] = np.abs(q[:, 0])
        _, tip, wing, w, n = self._nose(q)
        return egg(q, [6.3 * w, 75.4 + 0.7 * (tip[1] - 86.5), 85.5 + 6.0 * n], [2.9 * w, 3.0, 6.0 * n], euler(18, -22, 20))

    def _neck(self, q, d):
        g = self.g
        r = 40.5 + 11.0 * g['male'] + 9 * g['heavy'] - 7 * g['child'] - 1.5 * g['old']
        n = rod(q * np.array([1.0, 1, 0.97], np.float32), [0, 44, -20], [0, -100, -27], r - 1.5, r + 4)
        n = smin(n, chain(q, [[54, 74, -26], [35, 0, -4], [11, -84, 20]], [9, 7.5 + g['male'], 6], 14), 26)
        n = smin(n, rod(q, [18, 100, -56], [30, -115, -58], 18 + 6 * g['male'], 24 + 6 * g['male']), 26)
        n = smin(n, rod(q, [0, 2, 20 - 9 * g['child']], [0, -60, 16 - 6 * g['child']], 8 + 4 * g['male'], 8), 20)
        if g['male'] > 0.3:
            n = smin(n, egg(q, [0, -14, 30], [6, 9, 8 * g['male']]), 7)
        n = smax(n, -egg(q, [0, -92, 34], [8, 9, 9]), 8)
        return smin(d, n, 20)

    def _marks(self, p, q):
        """Folds that lie on the skin. Thin ones only reach the texture."""
        g = self.g
        x, y, z = q[:, 0], q[:, 1], q[:, 2]
        on = step(30, 55, z)
        old = g['old']
        out = np.zeros(len(p), np.float32)
        # Crease of the upper lid with the soft fold above it.
        u = np.clip((x - 17) / 30, 0, 1)
        crease = 128.2 + 9.0 * np.maximum(np.sin(np.pi * u ** 0.85), 0) ** 0.8 - 2.0 * old * u + 1.5 * u
        in_eye = step(14, 20, x) * step(54, 46, x) * on
        out -= 0.75 * in_eye * step(18, 24, x) * bell(y, crease, 1.2)
        out += (0.45 + 1.5 * old + 0.9 * g['lid']) * in_eye * bell(y, crease + 3.6 - 0.8 * old, 2.6)
        # Under the eye.
        low = 114.5 - 5.0 * np.sin(np.pi * np.clip((x - 14) / 34, 0, 1))
        out -= (0.35 + 1.1 * old) * step(13, 19, x) * step(50, 38, x) * on * bell(y, low, 1.6 + 0.6 * old)
        # From the wing of the nose to the corner of the mouth.
        fx = curve(y, [[30, 33], [48, 32.5], [62, 27.5], [76, 20], [88, 16.5]])
        fold = step(24, 52, y) * step(92, 78, y) * on
        out -= (0.30 + 1.25 * old + 0.5 * g['male']) * fold * bell(x, fx, 1.9 + 0.6 * old)
        out += (0.35 + 1.5 * old + 0.8 * g['heavy']) * fold * bell(x, fx + 5.5, 4.5)
        out -= (0.15 + 1.1 * old) * bell(x, 28.5, 1.8) * step(14, 24, y) * step(47, 38, y) * on
        if self.fine:
            out += self._fine(p, x, y, z, on)
        return out

    def _fine(self, p, x, y, z, on):
        g = self.g
        old = g['old']
        out = np.zeros(len(p), np.float32)
        sx = p[:, 0]
        wob = np.sin(sx * 0.11 + 1.3) * 1.6 + np.sin(sx * 0.23) * 0.7
        for k, h in enumerate([158, 166.5, 175, 183]):
            out -= (0.03 + 0.55 * old) * on * step(48, 30, x) * bell(y, h + wob * (1 + 0.3 * k), 0.8) * (1 - 0.15 * k)
        for a in (-0.55, -0.15, 0.25):
            line = 124 + (x - 48) * a
            out -= (0.02 + 0.45 * old) * step(48, 51, x) * step(64, 56, x) * step(20, 35, z) * bell(y, line, 0.6)
        out -= (0.05 + 0.6 * old) * on * bell(x, 5.5 + 0.10 * (y - 140), 0.9) * step(133, 138, y) * step(153, 146, y)
        # Fine upright creases in the lips and the soft ridge at their edge.
        lip = np.minimum(*self._lips(np.stack([x, y, z], 1)))
        out -= 0.07 * step(0.8, 0.1, lip) * (0.5 + 0.5 * np.sin(sx * 3.1 + 0.8 * np.sin(y * 0.7) + 1.7 * np.sin(sx * 0.9))) ** 2
        out -= 0.10 * old * step(0.5, 1.5, lip) * step(6, 3, lip) * on * (0.5 + 0.5 * np.sin(sx * 1.7 + np.sin(sx * 0.6))) ** 4
        # Rings on the neck.
        for h in (-22, -52):
            out -= (0.22 + 0.8 * old) * step(20, 36, z + 0.3 * x) * bell(y, h + 0.004 * sx * sx, 1.0) * step(60, 30, x)
        return out
