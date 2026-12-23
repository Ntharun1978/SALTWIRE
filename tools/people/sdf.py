"""Distance fields for sculpting people. Points are (N, 3) arrays in millimetres: x to her right, y up, z forwards."""
import numpy as np


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def length(v):
    return np.sqrt((v * v).sum(-1))


def ball(p, c, r):
    return length(p - np.asarray(c, np.float32)) - r


def egg(p, c, r, turn=None):
    """An ellipsoid. `turn` is a 3x3 matrix whose rows are its axes."""
    q = p - np.asarray(c, np.float32)
    if turn is not None:
        q = q @ np.asarray(turn, np.float32).T
    r = np.asarray(r, np.float32)
    a = length(q / r)
    b = np.maximum(length(q / (r * r)), 1e-6)
    return a * (a - 1) / b


def rod(p, a, b, ra, rb=None):
    """A capsule that may taper."""
    rb = ra if rb is None else rb
    a, b = np.asarray(a, np.float32), np.asarray(b, np.float32)
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return length(p - a - t[:, None] * ab) - (ra + (rb - ra) * t)


def chain(p, pts, radii, k=0.0):
    """Tapered capsules through a list of points."""
    d = None
    for i in range(len(pts) - 1):
        e = rod(p, pts[i], pts[i + 1], radii[i], radii[i + 1])
        d = e if d is None else (np.minimum(d, e) if k == 0 else smin(d, e, k))
    return d


def brick(p, c, half, turn=None, r=0.0):
    q = p - np.asarray(c, np.float32)
    if turn is not None:
        q = q @ np.asarray(turn, np.float32).T
    q = np.abs(q) - (np.asarray(half, np.float32) - r)
    return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bell(x, c, s):
    return np.exp(-((x - c) / s) ** 2)


def march(field, start, way, far, steps=48, near=0.0, slack=0.8):
    """Walks from `far` back towards the start of each ray and stops on the skin."""
    t = np.full(len(start), far, np.float32) if np.isscalar(far) else far.astype(np.float32).copy()
    live = np.arange(len(start))
    for _ in range(steps):
        d = field(start[live] + way[live] * t[live, None])
        top = far if np.isscalar(far) else far[live]
        t[live] = np.minimum(np.maximum(t[live] - d * slack, near), top)
        live = live[np.abs(d) > 0.01]
        if len(live) == 0:
            break
    return start + way * t[:, None], t


def slope(field, p, e=0.25):
    """The unit normal of a field."""
    out = np.zeros_like(p)
    for i in range(3):
        o = np.zeros(3, np.float32)
        o[i] = e
        out[:, i] = field(p + o) - field(p - o)
    return out / np.maximum(length(out), 1e-9)[:, None]


def hollow(field, p, n, reach=(1.5, 4, 9, 18, 34)):
    """Ambient light left at a point, from 0 to 1, by looking along the normal."""
    lost, w = 0.0, 1.0
    for r in reach:
        lost = lost + w * np.clip((r - field(p + n * r)) / r, 0, 1)
        w *= 0.72
    return np.clip(1 - 0.42 * lost, 0, 1)


def curve(x, pts):
    """A smooth line through (x, y) pairs that never overshoots, for scalar control of a shape."""
    from scipy.interpolate import PchipInterpolator
    pts = np.asarray(pts, float)
    x = np.clip(x, pts[0, 0], pts[-1, 0])
    return PchipInterpolator(pts[:, 0], pts[:, 1])(x).astype(np.float32)


def euler(x, y, z):
    """Rows are the axes of a body turned about x, then y, then z (degrees)."""
    a, b, c = np.radians([x, y, z])
    rx = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    ry = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    rz = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return (rz @ ry @ rx).T
