"""The sculpted head and neck as one distance field. Every measure can be moved by a face's own numbers."""
import numpy as np
from sdf import *

EYE = np.array([32.0, 125.0, 66.5], np.float32)
BALL = 12.4
LIP_Y = 60.0
# The mouth at rest, right half: upper edge of the lips, the line between them and their lower edge, as (distance, height).
LIP_TOP = [(0, 68.2), (4.6, 70.2), (11.8, 68.0), (17.3, 65.4), (25, 61.6)]
LIP_LINE = [(0, 59.8), (7.5, 60.3), (17.3, 60.1), (25, 61.3)]
LIP_END = [(0, 49.6), (8, 50.2), (17.3, 54.0), (25, 60.8)]
MOUTH_END = 25.0

# What a face may change, with the value of the plain young woman's face.
PLAIN = dict(male=0.0, old=0.0, child=0.0, heavy=0.0, nose=0.0, broad_nose=0.0, lips=0.0, jaw=0.0, cheek=0.0, chin=0.0, brow=0.0,
             lid=0.0, long_face=0.0, hook=0.0, neck=0.0)


class Head:
    def __init__(self, fine=False, **over):
        self.g = dict(PLAIN, **over)
        self.fine = fine

    def _nose(self, p):
        g = self.g
        n = 1 + 0.12 * g['male'] + 0.18 * g['nose'] - 0.26 * g['child'] + 0.05 * g['old']
        w = 1 + 0.13 * g['male'] + 0.24 * g['broad_nose'] - 0.08 * g['child'] + 0.06 * g['old']
        up = 1.6 * g['child'] - 1.2 * g['male'] - 2.5 * g['old'] - 1.5 * g['hook']
        tip = np.array([0, 90.6 + up, 86.5 + 11.0 * n])
        root = np.array([0, 131, 77.5 + 2.5 * g['male'] - 2.0 * g['child']])
        mid = root * 0.42 + tip * 0.58 + np.array([0, 0, -0.6 * n + 3.6 * g['hook'] + 1.4 * g['male'] - 1.5 * g['child']])
        d = chain(p, [root, mid, tip], [4.6 * w, 4.9 * w, 6.2 * w], 4)
        d = smin(d, egg(p, [0, 105, 74.5], [16.0 * w, 25, 12.5 * n]), 11)
        d = smin(d, ball(p, tip + [0, 0.4, 0.8], 6.8 * w), 6)
        wing = np.array([10.6 * w, 87.0 + 0.5 * up, 83.0 + 3.0 * n])
        d = smin(d, egg(p, wing, [4.6 * w, 5.6, 9.0 * n], euler(-14, 24, 0)), 9.5)
        # Flesh fills the hollow between the wing and the bridge.
        d = smin(d, rod(p, wing + [-1.6 * w, 3.0, 0.5], [4.5 * w, 110, 80.0], 5.0 * w, 4.4 * w), 8)
        # The rim of the nostril runs from the tip to the wing.
        d = smin(d, chain(p, [tip + [2.5 * w, -2.6, -1.5], wing + [-0.6, -2.4, 3.5], wing + [0.6, -2.8, -3.0]], [3.0 * w, 2.5 * w, 2.4 * w], 2), 5)
        d = smin(d, chain(p, [tip + [0, -4.8, -3], [0, 82.0 + 0.4 * up, 86.5]], [3.3, 3.5]), 3)
        return d, tip, wing, w, n

    def _lips(self, x, y):
        """How far the lips stand out, and how far a place lies inside their coloured part (above 0)."""
        g = self.g
        full = 1 + 0.32 * g['lips'] - 0.22 * g['male'] - 0.40 * g['old'] - 0.05 * g['child']
        u = np.clip(x / MOUTH_END, 0, 1)
        top, line, end = curve(x, LIP_TOP), curve(x, LIP_LINE), curve(x, LIP_END)
        a, b = np.maximum(top - line, 0.8), np.maximum(line - end, 0.8)
        side = np.sqrt(np.maximum(1 - u ** 2.4, 0))
        s, t = (y - line) / a, (line - y) / b
        # Each lip rolls out from the line, is fullest near its middle and ends in a soft edge.
        upper = np.where(s >= 0, np.clip(s / 0.42, 0, 1) ** 0.55 * step(1.75, 0.35, s), 0)
        lower = np.where(t >= 0, np.clip(t / 0.36, 0, 1) ** 0.5 * step(1.55, 0.42, t), 0)
        out = side * full * (3.0 * upper * (1 + 0.16 * bell(x, 0, 4.0)) + 3.9 * lower * (1 + 0.10 * bell(x, 7.5, 6)))
        out = out - 0.45 * step(27, 22, x) * bell(y, line, 0.8)
        return out, np.minimum(1 - s, 1 - t) * step(MOUTH_END + 0.5, MOUTH_END - 1, x)

    def __call__(self, p):
        g = self.g
        male, old, child, heavy = g['male'], g['old'], g['child'], g['heavy']
        # A little asymmetry, so that no face is a mirror image of itself.
        side = p[:, 0]
        q = p.copy()
        front = step(20, 60, p[:, 2])
        q[:, 0] = np.abs(side + 0.7 * front * step(120, 40, p[:, 1]))
        q[:, 1] = p[:, 1] - front * side * 0.009
        x, y, z = q[:, 0], q[:, 1], q[:, 2]
        # The skull.
        d = egg(q, [0, 156, -9], [73.0 + 2 * male + 1.5 * child, 76, 95])
        d = smin(d, egg(q, [0, 161 + 4 * child, 20 + 2 * child], [60 + 3 * child, 51, 65.5 + 1.5 * child - 2.5 * male]), 14)
        d = smin(d, egg(q, [0, 130, -48], [58, 56, 50]), 20)
        # The middle of the face, then a lower face that narrows towards the chin.
        j = 1 + 0.10 * male + 0.12 * g['jaw'] + 0.07 * heavy - 0.11 * child
        c = 1 + 0.12 * male - 0.14 * child + 0.12 * g['chin']
        low = -4.5 * male - 5.0 * g['long_face'] + 6.0 * child
        face = egg(q, [0, 100, 30], [56, 42, 46.5])
        face = smin(face, egg(q, [0, 65, 34], [38.5 * j, 41, 45.5 - 2.0 * old]), 18)
        chin = egg(q, [0, 27.5 + low, 64.5 + 2.0 * male - 5 * child + 1.5 * old], [15.0 * j, 13.0 * c, 18 * c])
        gonion = [34.5 * j, 57 + 0.4 * low, 1]
        jaw = chain(q, [gonion, [22.5 * j, 39.5 + 0.7 * low, 32], [11 * j, 28.5 + low, 58]], [9.5, 9.5, 9.5], 12)
        jaw = smin(jaw, rod(q, gonion, [51, 94, -7], 9.5, 10.5), 16)
        face = smin(face, jaw, 24 - 8 * male)
        # The floor under the jaw rises towards the neck.
        floor = (16.0 + low - (3.0 + 7 * heavy) * step(66, 30, z) + (66 - z) * (0.17 - 0.12 * heavy) - y) * 0.98
        face = smin(smax(face, floor, 14), chin, 15)
        cheek = egg(q, [31 + 2 * heavy, 82 - 3 * heavy - 3 * child, 38 + 2 * heavy], [22 + 7 * heavy + 6 * child - 3.0 * old - 1.5 * male, 27 + 6 * heavy + 2 * child, 31 + 5 * heavy + 5.5 * child - 3 * old])
        face = smin(face, cheek, 16 + 6 * max(child, 0))
        # Cheekbones and the arch towards the ear.
        bone = egg(q, [41, 102, 48], [18, 11.5 + 1.5 * g['cheek'], 18.5 + 2.2 * g['cheek'] + 1.0 * old - 1.5 * child], euler(0, -26, 14))
        bone = smin(bone, chain(q, [[49, 104, 38], [58.5, 108, 4]], [7.5, 6]), 14)
        face = smin(face, bone, 16)
        d = smin(d, face, 22)
        # Below the cheekbone the face is drawn in a little.
        d = d + (0.6 + 1.6 * old + 1.4 * male + 1.2 * g['cheek'] - 1.6 * heavy - 1.0 * child) * bell(length((q - np.array([50, 74, 32], np.float32)) * np.array([1, 1, 0.7], np.float32)), 0, 17)
        # Brow ridge, temples and sockets.
        b = 1.0 * male + 0.6 * g['brow'] - 0.4 * child
        d = smin(d, chain(q, [[8, 144.5, 76.0], [24, 148.5, 72.5], [42, 145.5, 57]], [5.0 + 1.0 * b, 4.8 + 1.0 * b, 5.0], 8), 16)
        d = smax(d, -egg(q, [84, 142, 28], [15, 27, 32]), 30)
        d = smax(d, -egg(q, [31, 131.5 - 1.2 * male, 89], [17.5, 10.0 - 0.8 * male, 11.5 + 0.8 * male + 1.4 * old - 1 * child]), 11)
        d = smax(d, -egg(q, [15.5, 127, 86.5], [5.0, 8, 6.0]), 12)
        # The lids lie over the eyeball. Age lets the lower one sag.
        eye = EYE + [0, 0, 0.4 * child]
        lids = ball(q, eye, BALL + 1.5)
        d = smin(d, lids, 5.0)
        # Smooth skin from the lid down to the cheek, without a step.
        d = smin(d, egg(q, [32, 109.5, 58.5], [19, 13, 14.5 - 2.5 * old]), 11.0)
        if old > 0:
            d = smin(d, egg(q, eye + [0, -9.5, 0.0], [13, 6.0, 10.5 + 2.2 * old]), 7.0)
        nose, tip, wing, w, n = self._nose(q)
        d = smin(d, nose, 11)
        # The groove behind the wing of the nose, then the nostril.
        d = d + 0.4 * bell(length(q - (wing + [6.0 * w, 0.0, -5.0])), 0, 3.6)
        # The gentle mound of the teeth, the lips on it, and the groove above them.
        d = smin(d, egg(q, [0, 62, 62], [25 + 1.5 * male, 21, 23.0 + 0.8 * male - 1.5 * old]), 14)
        out, _ = self._lips(x, y)
        d = d - out * step(55, 68, z)
        d = d + 0.45 * bell(x, 0, 3.0) * bell(y, 75, 5) * step(70, 80, z)
        d = d - 0.35 * bell(x, 4.6, 1.9) * bell(y, 74, 6) * step(70, 80, z)
        d = d + 0.30 * bell(length(q - np.array([27.5, 61.0, 74], np.float32)), 0, 4.6)
        d = d + 1.2 * bell(x, 0, 15) * bell(y, 42.0 + 0.4 * low, 4.5) * step(60, 75, z)
        d = self._neck(q, d)
        return d - self._marks(p, q)

    def nostril(self, p):
        """How far a point lies outside the opening of a nostril. The hole is only darkened, never dug."""
        q = p.copy()
        q[:, 0] = np.abs(q[:, 0])
        _, tip, wing, w, n = self._nose(q)
        return egg(q, [6.0 * w, 81.4 + 0.6 * (tip[1] - 90.6), 85.0 + 5.4 * n], [2.6 * w, 2.4, 5.2 * n], euler(18, -22, 20))

    def _neck(self, q, d):
        g = self.g
        # Iri's neck is slim. Townspeople (neck=1) have one of common width, nearly the same for women and men.
        r = 32.5 + 13.0 * g['male'] + g['neck'] * (12.0 - 8.0 * g['male']) + 9 * g['heavy'] - 5 * g['child'] - 1.0 * g['old']
        m = max(g['male'], 0.0)
        n = rod(q * np.array([1.0, 1, 0.95], np.float32), [0, 52, -20 + 3 * g['neck'] * (1 - m)], [0, -100, -20 + 5 * m + 3 * g['neck'] * (1 - m)], r - 0.5, r + 3)
        n = smin(n, chain(q, [[46 + 5 * m, 84, -27], [24 + 11 * m, 0, -5], [10, -84, 19]], [7, 5.5 + 2 * m, 5.5], 14), 18 + 6 * m)
        n = smin(n, rod(q, [13, 104, -54], [22, -115, -40], 14 + 8 * m, 16 + 5 * m), 20 + 6 * m)
        n = smin(n, rod(q, [0, 10, 14 - 6 * g['child']], [0, -60, 14 - 5 * g['child']], 8 + 4 * m, 8), 20)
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
        u = np.clip((x - 17) / 31, 0, 1)
        crease = 128.8 + 6.4 * np.maximum(np.sin(np.pi * u ** 0.85), 0) ** 0.8 - 2.0 * old * u + 1.2 * u
        in_eye = step(14, 20, x) * step(52, 46, x) * on
        out -= (0.85 - 0.3 * g['lid']) * in_eye * step(18, 24, x) * step(49, 38, x) * bell(y, crease, 1.1)
        out += (0.10 + 1.5 * old + 1.1 * g['lid']) * in_eye * step(50, 40, x) * bell(y, crease + 3.4 - 0.8 * old, 2.6)
        # Under the eye.
        low = 113.0 - 4.0 * np.sin(np.pi * np.clip((x - 14) / 34, 0, 1))
        out -= (0.05 + 1.1 * old) * step(13, 19, x) * step(50, 38, x) * on * bell(y, low, 1.8 + 0.6 * old)
        # From the wing of the nose to the corner of the mouth.
        fx = curve(y, [[42, 34], [60, 33.0], [72, 28], [83, 20.5], [93, 16.5]])
        fold = step(38, 60, y) * step(96, 84, y) * on
        out -= (0.10 + 1.25 * old + 0.35 * g['male']) * fold * bell(x, fx, 2.2 + 0.6 * old)
        out += (0.12 + 1.4 * old + 0.6 * g['heavy']) * fold * bell(x, fx + 5.5, 4.5)
        out -= 1.0 * old * bell(x, 29, 1.8) * step(26, 36, y) * step(58, 50, y) * on
        if self.fine:
            out += self._fine(p, x, y, z, on)
        return out

    def _fine(self, p, x, y, z, on):
        g = self.g
        old = g['old']
        out = np.zeros(len(p), np.float32)
        sx = p[:, 0]
        wob = np.sin(sx * 0.045 + 0.6) * 1.3 + np.sin(sx * 0.13 + 2.0) * 0.45
        for k, h in enumerate([160, 168, 176, 184]):
            out -= (0.02 + 0.40 * old) * on * step(46, 24, x + 5 * np.sin(sx * 0.03 + k * 2.1)) * bell(y, h + wob * (1 + 0.5 * k), 0.9) * (1 - 0.18 * k)
        for a in (-0.55, -0.15, 0.25):
            line = 124 + (x - 48) * a
            out -= (0.02 + 0.45 * old) * step(48, 51, x) * step(64, 56, x) * step(20, 35, z) * bell(y, line, 0.6)
        out -= (0.05 + 0.6 * old) * on * bell(x, 5.5 + 0.10 * (y - 140), 0.9) * step(133, 138, y) * step(153, 146, y)
        # Fine upright creases in the lips and the soft ridge at their edge.
        _, lip = self._lips(x, y)
        out -= 0.07 * step(0.0, 0.25, lip) * on * (0.5 + 0.5 * np.sin(sx * 3.1 + 0.8 * np.sin(y * 0.7) + 1.7 * np.sin(sx * 0.9))) ** 2
        out -= 0.10 * old * step(0.0, -0.3, lip) * step(-1.6, -0.8, lip) * step(26, 20, x) * on * (0.5 + 0.5 * np.sin(sx * 1.7 + np.sin(sx * 0.6))) ** 4
        # Rings on the neck.
        for h in (-22, -52):
            out -= (0.22 + 0.8 * old) * step(20, 36, z + 0.3 * x) * bell(y, h + 0.004 * sx * sx, 1.0) * step(60, 30, x)
        return out
