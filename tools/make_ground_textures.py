#!/usr/bin/env python3
"""Surfaces with real grain: broken rock, trodden grit, and tufts of grass. Run by hand; the PNGs are committed.

python3 tools/make_ground_textures.py     writes assets/textures/{rock_tex,grit_tex,blades}.png; with the word `blades` only the last
Needs numpy, scipy and Pillow. Nothing is downloaded: rock is split and worn noise, grit is thousands of pebbles laid on each
other, grass is drawn blade by blade.

rock and grit: RG slope of the surface (0.5 is flat), B how high a spot lies, A blotches in rock, matted grass in grit."""
import math
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/textures"
N = 1024
rng = np.random.default_rng(77)
YY, XX = np.mgrid[0:N, 0:N].astype(float)


def unit(a, cut=0.5):
    lo, hi = np.percentile(a, cut), np.percentile(a, 100 - cut)
    return np.clip((a - lo) / (hi - lo), 0, 1)


def noise(beta, low=1.0, high=1e9, stretch=1.0):
    f = np.fft.fftfreq(N) * N
    r = np.hypot(*np.meshgrid(f, f * stretch))
    r[0, 0] = 1
    amp = r ** -beta
    amp[(r < low) | (r > high)] = 0
    return np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * amp))


def warp(a, dx, dy):
    return map_coordinates(a, [YY + dy, XX + dx], order=1, mode="grid-wrap")


def plates(count):
    """Distance to the crack between cells, and a number and a tilt for each cell."""
    p = rng.random((count, 2)) * N
    tree = cKDTree(p, boxsize=N)
    d, i = tree.query(np.stack([XX.ravel(), YY.ravel()], 1), k=2)
    edge = (d[:, 1] - d[:, 0]).reshape(N, N)
    i = i[:, 0].reshape(N, N)
    lean = rng.normal(size=(count, 2))
    off = (np.stack([XX, YY], -1) - p[i] + N / 2) % N - N / 2
    return edge, rng.random(count)[i], (off * lean[i]).sum(-1) / (N / math.sqrt(count))


def slopes(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    k = np.sqrt(gx * gx + gy * gy + 1)
    return -gx / k * 0.5 + 0.5, -gy / k * 0.5 + 0.5


def save(name, channels):
    a = np.stack([np.round(np.clip(c, 0, 1) * 255) for c in channels], -1).astype(np.uint8)
    Image.fromarray(a, "RGBA").save(OUT / name, optimize=True)
    print(name, a.shape)


def rock():
    bend = unit(noise(1.9, 2)) * 90, unit(noise(1.9, 2)) * 90
    h = np.zeros((N, N))
    for count, tall, crack in [(26, 1.0, 9.0), (150, 0.42, 5.0), (900, 0.14, 2.6)]:
        edge, tone, lean = plates(count)
        block = tone * 0.55 + lean * 0.75 - 0.55 * np.exp(-edge / crack)
        h += warp(block, *bend) * tall
        bend = bend[0] * 0.6, bend[1] * 0.6
    h += unit(noise(1.3, 4)) * 0.55 + unit(noise(0.7, 60)) * 0.12
    # Weather rounds the lips and leaves the cracks sharp.
    h = np.minimum(h, gaussian_filter(h, 5, mode="wrap") + 0.10)
    h = gaussian_filter(h, 0.7, mode="wrap")
    hollow = unit(h - gaussian_filter(h, 24, mode="wrap"), 1.0)
    r, g = slopes(h, 9.0)
    blot = unit(noise(1.5, 3)) * 0.65 + unit(noise(0.8, 30)) * 0.35
    save("rock_tex.png", [r, g, hollow, unit(blot)])


def grit():
    h = unit(noise(1.4, 6)) * 0.5
    tone = unit(noise(1.6, 3)) * 0.35 + 0.30 + unit(noise(0.35, 90)) * 0.20
    for count, big in [(5200, (1.6, 3.4)), (1500, (3.4, 6.5)), (260, (6.5, 13.0)), (36, (13.0, 21.0))]:
        for _ in range(count):
            cx, cy = rng.random(2) * N
            a = rng.uniform(*big)
            b, turn, lift = a * rng.uniform(0.55, 0.95), rng.random() * math.pi, rng.uniform(0.5, 1.0)
            m = int(a) + 2
            ys, xs = np.mgrid[-m:m + 1, -m:m + 1] + 0.0
            u = (xs * math.cos(turn) + ys * math.sin(turn)) / a
            v = (-xs * math.sin(turn) + ys * math.cos(turn)) / b
            d = np.abs(u) ** 2.5 + np.abs(v) ** 2.5
            inside = d < 1
            iy, ix = (int(cy) + ys.astype(int)) % N, (int(cx) + xs.astype(int)) % N
            dome = h[int(cy) % N, int(cx) % N] * 0.4 + lift * a * 0.055 * np.sqrt(np.clip(1 - d, 0, 1)) + 0.2
            old = h[iy, ix]
            take = inside & (dome > old)
            h[iy, ix] = np.where(take, dome, old)
            shade = rng.uniform(0.30, 1.0)
            tone[iy, ix] = np.where(take, shade * (0.80 + 0.2 * (1 - d)), tone[iy, ix] * np.where(d < 1.5, 0.82, 1.0))
    r, g = slopes(gaussian_filter(h, 0.6, mode="wrap"), 5.0)
    # Matted grass: thousands of short strokes, later ones brighter.
    s = 2
    im = Image.new("L", (N * s, N * s), 70)
    d = ImageDraw.Draw(im)
    lean = unit(noise(2.0, 2)) * 5.0
    for i in range(70000):
        x, y = rng.random(2) * N
        a = lean[int(y), int(x)] + rng.normal(0, 0.7)
        long = rng.uniform(9, 24)
        c = int(np.clip(40 + 150 * (i / 70000) ** 1.2 + rng.normal(0, 26), 20, 250))
        ex, ey = x + math.cos(a) * long, y + math.sin(a) * long
        for ox in (0, -N):
            for oy in (0, -N):
                d.line([((x + ox) * s, (y + oy) * s), ((ex + ox) * s, (ey + oy) * s)], fill=c, width=int(rng.uniform(2, 5)))
    mat = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255
    save("grit_tex.png", [r, g, np.clip(tone, 0, 1), unit(mat)])


def blades():
    """Four tufts side by side. R light along the blade, G dry share, A cut-out."""
    w, hgt, s = 256, 256, 4
    rng = np.random.default_rng(78)  # Its own, so that the grass can change without the rock.
    tiles = []
    for kind in range(4):
        shade = Image.new("L", (w * s, hgt * s), 0)
        dry = Image.new("L", (w * s, hgt * s), 0)
        cut = Image.new("L", (w * s, hgt * s), 0)
        ds, dd, dc = ImageDraw.Draw(shade), ImageDraw.Draw(dry), ImageDraw.Draw(cut)
        count = [128, 112, 92, 118][kind]
        for i in range(count):
            q = i / count
            x0 = w / 2 + rng.normal(0, 42)
            x0 = float(np.clip(x0, 26, w - 26))
            tall = hgt * float(np.clip(rng.normal(0.62, 0.17), 0.26, 0.96)) * (1 - 0.25 * abs(x0 - w / 2) / (w / 2))
            fall = (x0 - w / 2) * 0.55 + rng.normal(0, 26)
            fall = float(np.clip(fall, -(x0 - 6), w - 6 - x0))
            wide = rng.uniform(1.7, 3.3) * (1.3 if kind == 2 else 1.0)
            lite = 0.42 + 0.50 * q + rng.normal(0, 0.10)
            brown = max(0.0, rng.normal(0.18, 0.22))
            steps = 9
            row = []
            for k in range(steps + 1):
                t = k / steps
                row.append((x0 + fall * t ** 2.1, hgt - 1 - tall * (t - 0.10 * t * t * abs(fall) / 60), wide * (1 - t ** 2.2) * 0.5 + 0.35))
            for k in range(steps):
                (xa, ya, wa), (xb, yb, wb) = row[k], row[k + 1]
                t = (k + 0.5) / steps
                p = [(xa - wa, ya), (xa + wa, ya), (xb + wb, yb), (xb - wb, yb)]
                p = [(a * s, b * s) for a, b in p]
                c = int(255 * np.clip(lite * (0.45 + 0.60 * t), 0, 1))
                ds.polygon(p, fill=c)
                rib = [((xa) * s, ya * s), ((xa + wa) * s, ya * s), ((xb + wb) * s, yb * s), (xb * s, yb * s)]
                ds.polygon(rib, fill=int(c * 0.80))
                dd.polygon(p, fill=int(255 * np.clip(brown + 0.55 * max(0.0, t - 0.7) * 2, 0, 1)))
                dc.polygon(p, fill=255)
        a = [np.asarray(m.resize((w, hgt), Image.LANCZOS)).astype(float) / 255 for m in (shade, dry, cut)]
        tiles.append(a)
    sh, dr, cu = [np.concatenate([t[i] for t in tiles], 1) for i in range(3)]
    # Spread colour past the outline so mipmaps do not pull in black.
    soft = lambda m, r: gaussian_filter(m, r)
    for m in (sh, dr):
        fill = np.where(cu > 0.95, m, 0)
        near = np.where(soft((cu > 0.95) * 1.0, 3) > 0.02, soft(fill, 3) / np.maximum(soft((cu > 0.95) * 1.0, 3), 1e-3), 0.5)
        m[:] = np.where(cu > 0.95, m, near)
    save("blades.png", [sh, dr, np.zeros_like(sh), cu])


if __name__ == "__main__":
    import sys
    if "blades" not in sys.argv:
        rock()
        grit()
    blades()
