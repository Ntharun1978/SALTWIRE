"""Paints a face: fine relief, colour of blood, lips, brows, lashes' shade, freckles and hair roots, as two textures.
*_a holds the relief (red, green), how hollow a spot is (blue) and where hair or a beard can grow (alpha). *_b holds lips (red),
blood (green), brows (blue) and the grain of the skin (alpha, 0.5 is plain)."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
import human_net as net

SIDE = 1024


class Sheet:
    """Which place on the head every texel shows."""

    def __init__(self, p, n, ao, tris, places, old_places):
        s = SIDE
        got = np.full((s, s, 9), np.nan, np.float32)
        data = np.concatenate([p, n, ao[:, None]], 1)
        for t, u, o in zip(tris, places, old_places):
            x, y = u[:, 0] * s, u[:, 1] * s
            x0, x1, y0, y1 = max(int(x.min()) - 1, 0), min(int(x.max()) + 2, s), max(int(y.min()) - 1, 0), min(int(y.max()) + 2, s)
            d = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
            if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
            a = ((y[1] - y[2]) * (gx + 0.5 - x[2]) + (x[2] - x[1]) * (gy + 0.5 - y[2])) / d
            b = ((y[2] - y[0]) * (gx + 0.5 - x[2]) + (x[0] - x[2]) * (gy + 0.5 - y[2])) / d
            on = (a > -0.2) & (b > -0.2) & (a + b < 1.2)
            w = np.stack([a, b, 1 - a - b], -1)[on]
            got[gy[on], gx[on]] = np.concatenate([w @ data[t], w @ o], 1)
        near = distance_transform_edt(np.isnan(got[..., 0]), return_distances=False, return_indices=True)
        got = got[tuple(near)]
        self.p, self.n, self.ao, self.old = got[..., :3], got[..., 3:6], got[..., 6], got[..., 7:9]

    def mask(self, name, soft=0.0):
        """One of the library's masks, read at the places it was painted for."""
        a = np.asarray(Image.open(net.HERE / ('mask_%s.png' % name)), np.float32) / 255
        m = map_coordinates(a, [(1 - self.old[..., 1]) * a.shape[0] - 0.5, self.old[..., 0] * a.shape[1] - 0.5], order=1, mode='nearest')
        return gaussian_filter(m, soft) if soft else m


def noise(seed, size):
    a = gaussian_filter(np.random.default_rng(seed).normal(size=(SIDE, SIDE)), size)
    return a / a.std()


def brows(eye, seed=4, many=430, thick=4.6, start=10.0, long=42.0, arch=6.5, high=22.5, tail=22.0, angle=78.0):
    """Both brows, hair by hair, seen from the front. Lengths are in millimetres. Returns a function of x and y."""
    res, wide, tall = 24, 160, 70
    im = Image.new('L', (wide * res, tall * res), 0)
    dr = ImageDraw.Draw(im)
    rng = np.random.default_rng(seed)
    for side in (-1, 1):
        for _ in range(many):
            t = rng.random() ** 0.9
            x = start + t * long
            y = high + arch * np.sin(min(t / 0.66, 1) * np.pi / 2) - max(t - 0.66, 0) * tail
            half = thick * min(1, 0.55 + t * 3) * (1 - max(t - 0.45, 0) * 1.35)
            off = rng.uniform(-1, 1) * half
            a = np.radians(angle - (angle - 8) * min(t * 1.7, 1) + rng.normal() * 8) - off / half * 0.4
            size = rng.uniform(4.5, 8.5) * (1 - 0.3 * t)
            s = np.linspace(0, 1, 7)
            px = x + np.cos(a - s * 0.4) * size * s
            py = y + off + np.sin(a - s * 0.4) * size * s
            dr.line([((wide / 2 + side * i) * res, (tall / 2 + high - j) * res) for i, j in zip(px, py)], fill=int(rng.uniform(120, 235)), width=int(rng.integers(5, 10)))
    a = gaussian_filter(np.asarray(im, np.float32) / 255, 3.0)
    soft = gaussian_filter(a, 26)
    at = lambda q, x, y: map_coordinates(q, [(tall / 2 + high - (y - eye[1])) * res, (wide / 2 + x) * res], order=1, cval=0)
    return lambda x, y: np.clip(at(a, x, y) * 0.95 + at(soft, x, y) * 0.50, 0, 1)


def lines(ax, e):
    """The creases of an older face, as seen from the front: how deep each spot lies, 0 to 1."""
    out = np.zeros_like(ax)

    def crease(path, wide, deep):
        nonlocal out
        q = np.array(path, float)
        t = np.linspace(0, 1, 40)
        k = np.linspace(0, 1, len(q))
        q = np.stack([PchipInterpolator(k, q[:, 0])(t), PchipInterpolator(k, q[:, 1])(t)], 1)
        near, along = np.full(ax.shape, 1e9), np.zeros_like(ax)
        for i, (x, y) in enumerate(q):
            d = (ax - x) ** 2 + (e - y) ** 2
            on = d < near
            near[on], along[on] = d[on], t[i]
        out = np.maximum(out, deep * np.exp(-near / wide ** 2) * np.sin(np.pi * np.clip(along * 0.92 + 0.04, 0, 1)) ** 0.6)
    for y, x1, deep in ((41, 32, 0.45), (49, 38, 0.6), (57, 34, 0.45)):
        crease([(0, y), (x1 * 0.5, y + 2.5), (x1, y - 1.5)], 1.5, deep)
    for x1, y1 in ((60, 11), (63, 2), (60, -8)):
        crease([(48.5, y1 * 0.35), (54, y1 * 0.7), (x1, y1)], 1.2, 0.55)
    crease([(17, -11), (30, -17), (44, -11)], 1.8, 0.55)
    crease([(19, -36), (27, -47), (33, -62), (34, -74)], 2.3, 1.0)
    crease([(29, -78), (32, -88), (33, -98)], 1.8, 0.55)
    crease([(5, 12), (5.5, 20), (4.5, 29)], 1.3, 0.45)
    return out


def paint(sheet, eye, hairline, brow, freckles=0.35, age=0.0, beard=None, pores=1.0, blush=1.0, seed=0):
    """`age` runs from 0 to 1. `beard` tells where one can grow."""
    x, y, z = sheet.p[..., 0], sheet.p[..., 1], sheet.p[..., 2]
    ax, front = np.abs(x), np.clip(sheet.n[..., 2] * 1.5, 0, 1)
    e = y - eye[1]
    some = lambda k, size: noise(k + seed, size)
    spot = lambda cx, cy, sx, sy: np.exp(-(((ax - cx) / sx) ** 2 + ((e - cy) / sy) ** 2))
    lips, lids = sheet.mask('lips', 1.2), sheet.mask('eyelids', 2.5)
    ears, inside = sheet.mask('ears', 2.0), sheet.mask('inside_mouth', 1.0)
    # Blood under the skin: cheeks, nose, ears, chin, the rims of the eyes.
    blood = 0.10 + blush * front * (0.26 * spot(46, -32, 20, 17) + 0.26 * spot(0, -28, 13, 11) + 0.08 * spot(0, -92, 18, 11)) + 0.22 * ears + 0.05 * some(5, 26)
    blood = np.clip(np.maximum(blood + 0.10 * lids, inside * 0.95), 0, 1)
    grows = np.clip(hairline(sheet.p) + 0.018 * some(21, 2.5) + 0.012 * some(22, 1.0), 0, 1) * (1 - ears)
    if beard is not None:
        grows = np.maximum(grows, np.clip(beard(sheet.p, eye) + 0.05 * some(23, 1.2), 0, 1) * (1 - lips) * (1 - inside) * (1 - ears))
    hairs = brow(x, y) * (sheet.n[..., 2] > 0.12)
    # Tone: broad patches, then pores, then freckles; the hollows round the eyes are darker.
    grain = 0.5 + 0.022 * some(1, 22) + 0.016 * some(2, 5) + 0.020 * pores * some(3, 1.2)
    grain -= 0.085 * spot(30, 1, 23, 13) * front * (1 - 0.5 * lids) - 0.035 * spot(0, 62, 38, 22) * front - 0.02 * spot(0, -14, 5, 22) * front
    fine = gaussian_filter((some(8, 0.8) > 2.55).astype(float), 0.6)
    grain -= freckles * fine * np.clip(1.5 * spot(30, -24, 34, 17) * front, 0, 1)
    # Relief: pores on the skin, fine upright creases on the lips, single hairs in the brows, lines with age.
    rough = pores * (0.8 * np.minimum(some(31, 0.75), 0.5) + 0.4 * some(32, 1.6))
    high = rough * (1 - lips) * (1 - 0.7 * lids) * (1 + 0.6 * spot(0, -22, 16, 16)) + 1.3 * lips * gaussian_filter(np.random.default_rng(33).normal(size=(SIDE, SIDE)), (3.0, 0.8)) * 5 + 2.2 * brow(x, y)
    hollow = np.clip(sheet.ao, 0, 1)
    if age > 0:
        deep = lines(ax, e) * front * (1 - lips)
        # Spots of the sun, and skin that is no longer even.
        spots = gaussian_filter((some(41, 2.2) > 2.7).astype(float), 1.6)
        grain += age * (0.018 * some(42, 9) - 0.055 * deep - 0.16 * spots * front)
        high = high - age * (17.0 * deep + 0.9 * some(43, 2.6) * front)
        hollow = hollow * (1 - 0.30 * age * deep)
    gy, gx = np.gradient(high)
    dx, dy = gx * 0.085, gy * 0.085
    k = 1 / np.sqrt(1 + dx * dx + dy * dy)
    a = np.stack([-dx * k * 0.5 + 0.5, dy * k * 0.5 + 0.5, hollow, grows], -1)
    b = np.stack([lips * (1 - inside), blood, hairs, np.clip(grain, 0, 1)], -1)
    return a, b


def save(px, path):
    Image.fromarray(np.clip(np.round(px * 255), 0, 255).astype(np.uint8)).save(path, optimize=True)
