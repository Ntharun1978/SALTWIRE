#!/usr/bin/env python3
"""Paints the four tiling textures every surface shader shares. Run by hand; the PNGs are committed.

python3 tools/make_textures.py [paint|water|leaves]     writes those of assets/textures/{paint,water,leaves}.png
Needs numpy and Pillow. Nothing here is downloaded: all of it is noise and leaf outlines."""
import math
import pathlib
import sys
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


def grain(n):
    """Fine natural speckle at every size, for stone, plaster, earth and cloth."""
    fine = unit(noise(n, 0.45, 48))
    return unit(unit(noise(n, 1.25, 4)) * 0.62 + fine * 0.30 - np.clip(0.16 - fine, 0, 1) * 1.6)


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
    # R broad drifts, G grain, B stones and pebbles, A billows.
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
    save("paint.png", [unit(noise(n, 1.7, 1)), grain(n), stones, unit(billow)])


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


def twigs(d, r, s, n, count, reach, droop):
    """Bent twigs from the middle of the card outward. Returns places for leaves with the way they point."""
    spots = []
    for i in range(count):
        a = i * 2.39996 + r.uniform(-0.3, 0.3)
        x, y, long = n / 2, n * (0.5 - droop * 0.10), reach * r.uniform(0.72, 1.0)
        for k in range(14):
            nx, ny = x + math.cos(a) * long / 14, y + math.sin(a) * long / 14
            d.line([(x * s, y * s), (nx * s, ny * s)], fill=(70, 255), width=max(1, int((3.2 - k * 0.16) * s)))
            x, y = nx, ny
            a += r.uniform(-0.16, 0.16) + droop * 0.13 * math.cos(a)
            spots.append((x, y, a, (k + 1) / 14))
    return spots


def leaves():
    """Four 512 px sprays: round broadleaf, drooping mangrove, blossom, fern. R shade, G height in the card, A cut-out."""
    n, s = 512, 3
    tiles = []
    r = np.random.default_rng(9)
    for kind in range(4):
        im = Image.new("LA", (n * s, n * s), (90, 0))
        d = ImageDraw.Draw(im)
        if kind < 3:
            spots = twigs(d, r, s, n, [15, 14, 17][kind], [226, 214, 214][kind], [0.0, 1.0, 0.0][kind])
            order = r.permutation(len(spots) * [4, 3, 3][kind]) % len(spots)
            for i, at in enumerate(order):
                x, y, a, along = spots[at]
                q = i / len(order)
                x, y = x + r.normal(0, 9), y + r.normal(0, 9)
                lite = 0.34 + 0.46 * q + r.normal(0, 0.09)
                if kind == 0:
                    leaf(d, x, y, a + r.choice([-1, 1]) * r.uniform(0.3, 1.25), r.uniform(26, 44), r.uniform(8.5, 13.5), lite, s, 1.3)
                elif kind == 1:
                    leaf(d, x, y, a * 0.45 + math.pi * 0.27 + r.normal(0, 0.5), r.uniform(40, 66), r.uniform(6.0, 9.5), lite, s, 1.2)
                elif i % 4 == 0:
                    leaf(d, x, y, a + r.uniform(-1.2, 1.2), r.uniform(20, 32), 6.0, lite * 0.55, s, 1.0)
                else:
                    turn, size = r.random() * 6, r.uniform(9, 17)
                    for k in range(5):
                        leaf(d, x, y, turn + k * 2 * math.pi / 5, size, size * 0.40, 0.55 + 0.42 * q + r.uniform(-0.09, 0.06), s)
                    d.ellipse([(x - 2.2) * s, (y - 2.2) * s, (x + 2.2) * s, (y + 2.2) * s], fill=(140, 255))
        else:
            for i in range(34):
                t = i / 33
                x, y = 256 + math.sin(t * 2.4) * 16, 496 - t * 462
                size = 184 * math.sin(math.pi * (0.16 + 0.80 * t)) ** 0.9 + 9
                for side in (-1, 1):
                    way = -math.pi / 2 + side * (1.26 - 0.42 * t)
                    for k in range(int(size / 8)):
                        # Each frond is a row of small leaflets.
                        u = (k + 0.5) / (size / 8)
                        fx, fy = x + math.cos(way) * size * u, y + math.sin(way) * size * u + 16 * u * u
                        for flip in (-1, 1):
                            leaf(d, fx, fy, way + flip * 1.0, 13.0 * (1.05 - u), 4.4, 0.40 + 0.40 * t + 0.14 * u + r.normal(0, 0.05), s)
                    d.line([(x * s, y * s), ((x + math.cos(way) * size) * s, (y + math.sin(way) * size + 16) * s)], fill=(100, 255), width=int(1.6 * s))
            d.line([((256 + math.sin(i / 33 * 2.4) * 16) * s, (496 - i / 33 * 462) * s) for i in range(34)], fill=(96, 255), width=int(4.6 * s))
        im = im.resize((n, n), Image.LANCZOS)
        a = np.asarray(im).astype(float) / 255
        # Spread the shade past the outline so mipmaps do not pull in the background.
        shade, alpha = a[..., 0], a[..., 1]
        blur = np.asarray(Image.fromarray((shade * alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))).astype(float)
        base = np.asarray(Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))).astype(float)
        fill = np.where(alpha > 0.9, shade, np.where(base > 1, blur / np.maximum(base, 1), 0.6))
        yy = np.linspace(1, 0, n)[:, None] * np.ones((1, n))
        tiles.append(np.stack([fill, yy, np.zeros_like(fill), alpha], -1))
    top = np.concatenate(tiles[:2], 1)
    low = np.concatenate(tiles[2:], 1)
    sheet = np.concatenate([top, low], 0)
    save("leaves.png", [sheet[..., i] for i in range(4)])


if __name__ == "__main__":
    for part in sys.argv[1:] or ["paint", "water", "leaves"]:
        {"paint": paint, "water": water, "leaves": leaves}[part]()
