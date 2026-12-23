"""A right hand as one distance field, in millimetres: x towards the thumb side, y along the fingers, z out of the back."""
import numpy as np
from sdf import *

# Where each finger starts, bends twice and ends, and how thick it is there. The first bend lies on the knuckle bone's axis.
FINGERS = {
    'index': ([[25, 80, 0], [28.5, 118, 1.5], [30.0, 140, 0.5], [30.5, 153, -1.5]], [9.6, 8.6, 7.5, 6.4]),
    'middle': ([[8.5, 83, 1.5], [9.5, 121, 3.0], [10.0, 146, 1.5], [10.0, 161, -0.8]], [9.8, 8.8, 7.6, 6.5]),
    'ring': ([[-8.5, 79, 0.5], [-9.5, 116, 2.0], [-10.5, 139, 0.8], [-11.0, 153, -1.2]], [9.2, 8.2, 7.2, 6.2]),
    'little': ([[-24.5, 72, -1.5], [-28.0, 103, -0.5], [-30.0, 121, -1.2], [-31.0, 134, -2.8]], [8.2, 7.1, 6.3, 5.4]),
    'thumb': ([[21, 14, -8], [37, 42, -15], [44.5, 66, -20], [47.0, 82, -23]], [12.5, 10.2, 9.2, 7.6]),
}
FLEX = {'thumb': np.array([0.62, -0.10, 0.78])}


def frame(name):
    """Unit vectors along and out of the back of each stretch of a finger."""
    pts = np.array(FINGERS[name][0], np.float32)
    way = np.diff(pts, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    up = FLEX.get(name, np.array([0, 0, 1.0]))
    out = up - way * (way @ up)[:, None]
    return pts, way, out / np.linalg.norm(out, axis=1, keepdims=True)


class Hand:
    def __init__(self, fine=False, only=None):
        """`only` keeps the palm and one finger, so that a finger's sleeve never catches its neighbour."""
        self.fine, self.only = fine, only

    def finger(self, p, name):
        pts, rad = FINGERS[name]
        pts = np.array(pts, np.float32)
        d = chain(p, pts, rad, 0)
        d = smin(d, ball(p, pts[1], rad[1] + 0.35), 4)
        d = smin(d, ball(p, pts[2], rad[2] + 0.25), 4)
        # Soft pads on the palm side.
        _, way, out = frame(name)
        for i in range(3):
            mid = (pts[i] + pts[i + 1]) / 2 - out[i] * 2.2
            d = smin(d, egg(p, mid, [rad[i] * 0.80, np.linalg.norm(pts[i + 1] - pts[i]) * 0.36, rad[i] * 0.85], self._axes(way[i], out[i])), 5)
        return d

    @staticmethod
    def _axes(way, out):
        return np.stack([np.cross(way, out), way, out])

    def __call__(self, p):
        palm = None
        for name in ['index', 'middle', 'ring', 'little']:
            a = np.array(FINGERS[name][0][0], np.float32)
            e = rod(p, [a[0] * 0.52, 4, 1], a, 10.5, 10.0)
            palm = e if palm is None else smin(palm, e, 16)
        palm = smin(palm, egg(p, [21, 32, -9], [13, 27, 11.5], euler(0, 0, 20)), 12)
        palm = smin(palm, egg(p, [-20, 30, -8], [11, 28, 10.5]), 12)
        palm = smin(palm, egg(p, [0, -14, 0], [25.5, 40, 18.0]), 18)
        palm = smax(palm, -egg(p, [2, 50, -19], [13, 22, 7]), 12)
        # The web of the thumb.
        palm = smin(palm, chain(p, [[20, 62, -2], [30, 48, -10]], [7.0, 7.0]), 16)
        d = palm
        if self.only is not None:
            d = smin(d, self.finger(p, self.only), 9 if self.only == 'thumb' else 7)
        else:
            four = None
            for name in ['index', 'middle', 'ring', 'little']:
                e = self.finger(p, name)
                four = e if four is None else smin(four, e, 2.0)
            d = smin(smin(d, four, 7), self.finger(p, 'thumb'), 9)
        for name in ['index', 'middle', 'ring', 'little']:
            a = np.array(FINGERS[name][0][0], np.float32)
            d = smin(d, ball(p, a + [0, 0, 4.2], 6.6), 6)
        return d - self.marks(p) if self.fine else d

    def marks(self, p):
        out = np.zeros(len(p), np.float32)
        x, y, z = p.T
        back = step(-1, 4, z)
        for name in FINGERS:
            pts, way, up = frame(name)
            rad = FINGERS[name][1]
            near = step(rad[1] + 5, rad[1] + 1.5, self.finger(p, name) + rad[1])
            if name != 'thumb':
                near = near * step(pts[0][1] + 8, pts[0][1] + 14, y)
            for j, wide in ((1, 6.5), (2, 5.0)):
                q = p - pts[j]
                along, over = q @ way[j - 1], q @ up[j - 1]
                w = near * bell(along, 0, wide)
                out -= 0.34 * w * step(1, 5, over) * (0.5 + 0.5 * np.cos(along * 2.4 + 0.10 * (q @ np.cross(way[j - 1], up[j - 1])) ** 2)) ** 2
                for o in (-0.9, 0.9):
                    out -= 0.45 * near * step(0, -4, over) * bell(along, o + 0.5, 0.45)
            # The nail: a plate with a groove round it.
            tip = pts[3]
            q = p - tip
            along, over, across = q @ way[2], q @ up[2], q @ np.cross(way[2], up[2])
            r = rad[3]
            edge = (np.abs(across / (r * 0.86)) ** 4 + np.abs((along - 0.6) / (r * 1.12)) ** 4) ** 0.25
            on = step(0.5, 2.5, over)
            out += on * (0.30 * step(1.02, 0.90, edge) - 0.55 * bell(edge, 1.07, 0.09))
        # Tendons, veins and the lines of the palm.
        for name in ['index', 'middle', 'ring', 'little']:
            a = FINGERS[name][0][0]
            t = np.clip((y - 8) / (a[1] - 8), 0, 1)
            out += 0.55 * back * bell(x, a[0] * (0.42 + 0.58 * t), 1.8) * step(0.10, 0.45, t) * step(1.0, 0.9, t)
        for f in (0.0, 2.1):
            out += 0.40 * back * bell(x + 3 + 9 * np.sin(y * 0.055 + f) + 6 * f, 0, 1.3) * step(12, 24, y) * step(66, 54, y)
        inside = step(-3, -7, z)
        for a, b, c in ((64, 0.18, 0.006), (54, -0.32, -0.006)):
            out -= 0.8 * inside * bell(y, a + b * x + c * x * x, 0.8) * step(-36, -26, x) * step(34, 24, x)
        out -= 0.8 * inside * bell(np.hypot(x - 32, y - 30), 26, 0.9) * step(8, 16, y)
        for h in (-6.0, -9.5):
            out -= 0.40 * step(0, -4, z) * bell(y, h + 0.006 * x * x, 0.7)
        return out
