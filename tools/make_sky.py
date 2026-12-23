#!/usr/bin/env python3
"""Grows a day of fair-weather cloud and photographs it once, for the sky dome. Run by hand; the PNG is committed.

python3 tools/make_sky.py     writes assets/textures/clouds.png
Needs numpy, scipy and Pillow. A slab of air 1.1 to 3.1 km up is filled with heaped noise, the sun is marched through it from
the game's own sun direction, and every direction of the upper half of the sky is integrated through the result.

The picture holds the sky in two halves, one above the other, to stay within 1024 pixels: the first half turn on top.
Down each half the height `y` of the view direction runs from 1 to 0 as (row share)^1.5, so the horizon gets most rows.
R sunlight, G light from the sky, B cover, A how far off the cloud is."""
import math
import pathlib
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/textures/clouds.png"
YAW, PITCH = math.radians(-52.0), math.radians(-41.0)  # SeaSky.SUN_YAW and SUN_PITCH
SUN = np.array([math.sin(YAW) * math.cos(PITCH), -math.sin(PITCH), math.cos(YAW) * math.cos(PITCH)])
BASE, TOP, TILE = 1100.0, 3100.0, 24000.0  # metres
NX, NY = 480, 40
rng = np.random.default_rng(12)


def noise(shape, beta, low=1.0, squash=1.0):
    """Tiling noise in any number of dimensions with a 1/f^beta spectrum, from 0 to 1."""
    grids = np.meshgrid(*[np.fft.fftfreq(n) * n * (squash if i == 1 and len(shape) == 3 else 1.0) for i, n in enumerate(shape)], indexing="ij")
    r = np.sqrt(sum(g * g for g in grids))
    r[(0,) * len(shape)] = 1
    amp = r ** -beta
    amp[r < low] = 0
    a = np.real(np.fft.ifftn(np.fft.fftn(rng.standard_normal(shape)) * amp))
    lo, hi = np.percentile(a, 1), np.percentile(a, 99)
    return np.clip((a - lo) / (hi - lo), 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def balls(n, count):
    """1 in the middle of scattered cells, 0 at their edges. Heaps of it look like cauliflower."""
    side = max(2, round(count ** (1 / 3)))
    cell = rng.random((side, side, side, 3))
    g = (np.indices((n, n, n)).reshape(3, -1).T / n * side).astype(np.float32)
    home = np.floor(g).astype(int)
    best = np.full(len(g), 9.0, np.float32)
    for off in np.ndindex(3, 3, 3):
        c = home + np.array(off) - 1
        p = c + cell[tuple((c % side).T)]
        best = np.minimum(best, ((g - p) ** 2).sum(1))
    return np.clip(1 - np.sqrt(best).reshape(n, n, n), 0, 1)


def volume():
    up = (np.arange(NY) + 0.5) / NY
    where = noise((NX, NX), 2.1, 2)
    tall = noise((NX, NX), 2.8, 2)
    shape = noise((NX, NY, NX), 2.0, 5, 12.0)
    cover = smooth(0.62, 0.90, where)
    height = 0.16 + 0.84 * smooth(0.25, 0.95, tall) * cover
    h = up[None, :, None] / height[:, None, :]
    profile = smooth(0.0, 0.06, up)[None, :, None] * (1 - smooth(0.35, 1.0, h))
    return np.clip(profile * cover[:, None, :] * 1.5 - (1 - shape) * 0.85, 0, 1).astype(np.float32)


def shade(rho):
    """Cloud between each cell and the sun, summed layer by layer from the top."""
    step = (TOP - BASE) / NY
    ds = step / SUN[1]
    dx, dz = SUN[0] * ds / (TILE / NX), SUN[2] * ds / (TILE / NX)
    out = np.zeros_like(rho)
    gx, gz = np.meshgrid(np.arange(NX), np.arange(NX), indexing="ij")
    for j in range(NY - 2, -1, -1):
        above = out[:, j + 1, :] + rho[:, j + 1, :] * ds
        out[:, j, :] = map_coordinates(above, [gx + dx, gz + dz], order=1, mode="grid-wrap")
    return out


def main():
    rho = volume()
    dark = shade(rho)
    puffs = 0.55 * balls(112, 216) + 0.3 * balls(112, 1728) + 0.15 * balls(112, 13824)
    puffs = ((puffs - puffs.min()) / (puffs.max() - puffs.min())).astype(np.float32)
    w, h, steps = 2048, 512, 220
    y = ((np.arange(h)[::-1] + 0.5) / h) ** 1.5
    turn = ((np.arange(w) + 0.5) / w - 0.5) * 2 * math.pi
    flat = np.sqrt(1 - y * y)
    earth = 6.37e6
    # Where the ray meets the slab over a round earth.
    t0 = -earth * y + np.sqrt((earth * y) ** 2 + 2 * earth * BASE)
    t1 = -earth * y + np.sqrt((earth * y) ** 2 + 2 * earth * TOP)
    sun = np.zeros((h, w)); air = np.zeros((h, w)); clear = np.ones((h, w)); far = np.zeros((h, w))
    sx, sz = np.sin(turn)[None, :], np.cos(turn)[None, :]
    jitter = 0.25 + 0.5 * rng.random((h, w))
    for i in range(steps):
        t = t0[:, None] + (t1 - t0)[:, None] * (i + jitter) / steps
        ds = ((t1 - t0) / steps)[:, None]
        px, pz = sx * flat[:, None] * t + 5200.0, sz * flat[:, None] * t - 1900.0
        up = t * y[:, None] + (t * flat[:, None]) ** 2 / (2 * earth)
        at = [px / TILE * NX, (up - BASE) / (TOP - BASE) * NY - 0.5, pz / TILE * NX]
        r = map_coordinates(rho, at, order=1, mode="grid-wrap")
        fine = map_coordinates(puffs, [px / 1700 * 112, up / 1700 * 112, pz / 1700 * 112], order=1, mode="grid-wrap")
        soft = np.clip(t / 26000.0, 0, 1)
        r = np.clip(r - (1 - fine) * 0.66 * (1 - 0.55 * soft) - 0.5 * smooth(22000.0, 70000.0, t), 0, 1)
        thick = r * 0.022
        d = map_coordinates(dark, at, order=1, mode="grid-wrap") * 0.022
        lit = 0.62 * np.exp(-d) + 0.38 * np.exp(-d * 0.18)
        lit *= 1 - 0.55 * np.exp(-r * 9.0)  # Thin skin scatters little: the powder look of a sunlit heap.
        stop = 1 - np.exp(-thick * ds)
        got = clear * stop
        sun += got * lit
        air += got * (0.35 + 0.65 * np.clip((up - BASE) / (TOP - BASE) * 1.6, 0, 1))
        far += got * t
        clear *= 1 - stop
    cover = 1 - clear
    k = np.maximum(cover, 1e-4)
    sun, air, far = sun / k, air / k, far / k
    # High ice cloud behind the heaps, combed by one wind.
    n = 1024
    ice, comb = noise((n, n), 1.35, 2), noise((n, n), 1.0, 6)
    s = 1.0 / (y[:, None] + 0.13)
    u, v = sx * flat[:, None] * s, sz * flat[:, None] * s
    a, b = u * 0.86 + v * 0.5, -u * 0.5 + v * 0.86
    take = lambda m, p, q: map_coordinates(m, [p * n, q * n], order=1, mode="grid-wrap")
    warp = take(ice, a * 0.05 + 0.3, b * 0.05)
    veil = smooth(0.46, 0.95, take(ice, a * 0.045 + warp * 0.10, b * 0.16)) * (0.35 + 0.65 * take(comb, a * 0.05 + warp * 0.05, b * 0.42))
    veil *= smooth(0.03, 0.25, y)[:, None] * 0.38
    total = cover + (1 - cover) * veil
    q = np.maximum(total, 1e-4)
    mix = lambda c, i: (c * cover + i * (1 - cover) * veil) / q
    sun, air, far = mix(sun, 0.95), mix(air, 1.0), mix(far, 9000.0)
    # Clear sky keeps the colours of the nearest cloud, so filtering does not darken the edges.
    gone = total < 0.004
    sun[gone], air[gone] = 0.8, 0.8
    out = np.stack([sun, air, total, 1 - np.exp(-far / 30000.0)], -1)
    print("cover", cover.mean(), "sun", sun[~gone].min(), sun[~gone].max(), "air", air[~gone].min(), air[~gone].max())
    img = (np.clip(np.concatenate([out[:, :1024], out[:, 1024:]], 0), 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(OUT, optimize=True)


if __name__ == "__main__":
    main()
