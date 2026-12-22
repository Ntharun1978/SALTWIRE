#!/usr/bin/env python3
"""Paints the four tiling textures every surface shader shares. Run by hand; the PNGs are committed.

python3 tools/make_textures.py     writes assets/textures/{paint,water,leaves}.png
Needs numpy and Pillow. Nothing here is downloaded: all of it is noise, strokes and leaf outlines."""
import math
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/textures"
rng = np.random.default_rng(41)


def unit(a):
    lo, hi = np.percentile(a, 0.5), np.percentile(a, 99.5)
    return np.clip((a - lo) / (hi - lo), 0, 1)


def noise(n, beta, low=0.0):
    """Tiling noise with a 1/f^beta spectrum. `low` removes waves longer than n/low."""
    f = np.fft.fftfreq(n) * n
    r = np.hypot(*np.meshgrid(f, f))
    r[0, 0] = 1
    amp = r ** -beta
    amp[r < low] = 0
    amp[0, 0] = 0
    return np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * amp))


def sample(a, x, y):
    n = a.shape[0]
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    g = lambda i, j: a[(y0 + j) % n, (x0 + i) % n]
    return (g(0, 0) * (1 - fx) + g(1, 0) * fx) * (1 - fy) + (g(0, 1) * (1 - fx) + g(1, 1) * fx) * fy


def strokes(n):
    """Speckle dragged along a curling field, which leaves marks like a dry brush."""
    field = unit(noise(n, 2.2)) * 2 * math.pi * 1.2
    speck = noise(n, 0.55, 6)
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    total = np.zeros((n, n))
    for way in (1, -1):
        x, y = xx.copy(), yy.copy()
        for _ in range(13):
            a = sample(field, x, y)
            x += np.cos(a) * way
            y += np.sin(a) * way
            total += sample(speck, x, y)
    return unit(total)


def cells(n, count):
    """Distances to the nearest and second nearest scattered point."""
    p = rng.random((count, 2)) * n
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    d1, d2 = np.full((n, n), 1e9), np.full((n, n), 1e9)
    for px, py in p:
        dx, dy = np.abs(xx - px), np.abs(yy - py)
        d = np.hypot(np.minimum(dx, n - dx), np.minimum(dy, n - dy))
        d2 = np.where(d < d1, d1, np.minimum(d2, d))
        d1 = np.minimum(d1, d)
    return d1, d2


def save(name, channels):
    a = np.stack([np.round(np.clip(c, 0, 1) * 255) for c in channels], -1).astype(np.uint8)
    Image.fromarray(a, "RGBA").save(OUT / name, optimize=True)
    print(name, a.shape)


def paint():
    # R broad drifts, G brush marks, B stones and pebbles, A billows.
    n = 512
    d1, d2 = cells(n, 110)
    stones = unit(d2 - d1)
    billow = np.zeros((n, n))
    warp = unit(noise(n, 2.0, 2)) * 18
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    for count, weight in [(14, 1.0), (60, 0.5), (240, 0.25), (900, 0.12)]:
        near, _ = cells(n, count)
        size = n / math.sqrt(count)
        puff = 1 - np.clip(near / size, 0, 1) ** 1.6
        billow += sample(puff, xx + warp, yy + np.roll(warp, 131, 0)) * weight
    save("paint.png", [unit(noise(n, 1.7, 1)), strokes(n), stones, unit(billow)])


def water():
    # RG slope, B height, A web of light.
    n = 512
    h = unit(noise(n, 1.9, 3)) + 0.35 * unit(noise(n, 1.5, 9))
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 22
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 22
    d1, d2 = cells(n, 90)
    wob = unit(noise(n, 2.8, 3)) * 34
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    web = np.exp(-sample(d2 - d1, xx + wob, yy + np.roll(wob, 97, 0)) / 4.5)
    save("water.png", [gx * 0.5 + 0.5, gy * 0.5 + 0.5, unit(h), web])


def leaf(draw, x, y, ang, length, width, shade, s, vein=0.0):
    """One pointed leaf from its stalk outward."""
    c, k = math.cos(ang), math.sin(ang)
    side = []
    for t in np.linspace(0, 1, 13):
        w = width * (math.sin(math.pi * t ** 0.72) ** 0.85)
        side.append((t * length, w))
    pts = [(x + c * a - k * b, y + k * a + c * b) for a, b in side]
    pts += [(x + c * a + k * b, y + k * a - c * b) for a, b in reversed(side)]
    half = [(x + c * a, y + k * a) for a, _ in side] + [(x + c * a + k * b, y + k * a - c * b) for a, b in reversed(side)]
    lite = int(np.clip(shade, 0, 1) * 255)
    draw.polygon([(p * s, q * s) for p, q in pts], fill=(lite, 255))
    draw.polygon([(p * s, q * s) for p, q in half], fill=(int(lite * 0.86), 255))
    if vein:
        draw.line([(x * s, y * s), ((x + c * length * 0.9) * s, (y + k * length * 0.9) * s)], fill=(min(255, int(lite * 1.12)), 255), width=max(1, int(vein * s)))


def leaves():
    """Four 256 px sprays: round broadleaf, drooping mangrove, blossom, fern. R shade, G height in the card, A cut-out."""
    n, s = 256, 4
    tiles = []
    r = np.random.default_rng(9)
    for kind in range(4):
        im = Image.new("LA", (n * s, n * s), (90, 0))
        d = ImageDraw.Draw(im)
        if kind == 0:
            for i in range(120):
                q = i / 120
                rad = 92 * math.sqrt(1 - q) * r.uniform(0.86, 1.06)
                a = i * 2.39996
                x, y = 128 + math.cos(a) * rad, 128 + math.sin(a) * rad
                leaf(d, x, y, a + r.uniform(-0.7, 0.7), r.uniform(30, 42), r.uniform(11, 15), 0.42 + 0.5 * q + r.uniform(-0.07, 0.07), s, 1.2)
        elif kind == 1:
            for i in range(110):
                q = i / 110
                a = i * 2.39996
                rad = 74 * math.sqrt(1 - q) * r.uniform(0.86, 1.06)
                x, y = 128 + math.cos(a) * rad, 96 + math.sin(a) * rad * 0.82
                leaf(d, x, y, math.pi / 2 + math.cos(a) * -0.95 + r.uniform(-0.3, 0.3), r.uniform(44, 66), r.uniform(6.5, 9.5), 0.42 + 0.5 * q + r.uniform(-0.07, 0.07), s, 1.0)
        elif kind == 2:
            for i in range(64):
                q = i / 64
                a = i * 2.39996
                rad = 100 * math.sqrt(1 - q) * r.uniform(0.9, 1.04)
                x, y = 128 + math.cos(a) * rad, 128 + math.sin(a) * rad
                turn, size = r.random() * 6, r.uniform(15, 22)
                for k in range(5):
                    b = turn + k * 2 * math.pi / 5
                    leaf(d, x, y, b, size, size * 0.42, 0.55 + 0.42 * q + r.uniform(-0.05, 0.05), s)
                d.ellipse([(x - 3.4) * s, (y - 3.4) * s, (x + 3.4) * s, (y + 3.4) * s], fill=(168, 255))
        else:
            for i in range(24):
                t = i / 23
                y = 246 - t * 226
                size = 92 * math.sin(math.pi * (0.16 + 0.80 * t)) ** 0.9 + 7
                for side in (-1, 1):
                    leaf(d, 128, y, -math.pi / 2 + side * (1.22 - 0.35 * t), size, 7.2 - 3 * t, 0.5 + 0.42 * t + r.uniform(-0.05, 0.05), s, 0.9)
            d.line([(128 * s, 252 * s), (128 * s, 20 * s)], fill=(120, 255), width=int(3.4 * s))
        im = im.resize((n, n), Image.LANCZOS)
        a = np.asarray(im).astype(float) / 255
        # Spread the shade past the outline so mipmaps do not pull in the background.
        shade, alpha = a[..., 0], a[..., 1]
        blur = np.asarray(Image.fromarray((shade * alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))).astype(float)
        base = np.asarray(Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))).astype(float)
        fill = np.where(alpha > 0.9, shade, np.where(base > 1, blur / np.maximum(base, 1), 0.6))
        yy = np.linspace(1, 0, n)[:, None] * np.ones((1, n))
        tiles.append(np.stack([fill, yy, np.zeros_like(fill), alpha], -1))
    top = np.concatenate(tiles[:2], 1)
    low = np.concatenate(tiles[2:], 1)
    sheet = np.concatenate([top, low], 0)
    save("leaves.png", [sheet[..., i] for i in range(4)])


paint()
water()
leaves()
