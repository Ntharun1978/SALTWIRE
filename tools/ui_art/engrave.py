"""Engraves the stamp pictures and the paper grain. Usage: python3 tools/ui_art/engrave.py [name...]
Needs numpy, scipy, pillow and cairosvg. Each picture is drawn as grey shapes in pictures.py, then turned
into line work the way a banknote is cut: dark tones become thick lines, light tones thin ones.
Writes white images with ink in the alpha channel to assets/ui, so the interface can tint them."""
import io, math, pathlib, sys
import cairosvg
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from pictures import PICTURES

OUT = pathlib.Path("assets/ui")
UP = 3


def raster(svg, w, h):
    png = cairosvg.svg2png(bytestring=svg.encode(), output_width=w * UP, output_height=h * UP, background_color="white")
    return np.asarray(Image.open(io.BytesIO(png)).convert("L"), dtype=np.float32) / 255.0


def cut(lum, period, angle, bend, floor=0.06):
    """Line screen. The lines bow a little with the tones, so rounded shapes look round."""
    h, w = lum.shape
    soft = ndi.gaussian_filter(lum, 5 * UP)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    p = period * UP
    a = math.radians(angle)
    d = x * math.sin(a) + y * math.cos(a) + soft * bend * UP
    wave = np.abs((d / p) % 1.0 - 0.5) * 2.0
    need = np.clip(1.0 - lum - floor, 0, 1) ** 0.85
    ink = np.clip((need * 1.02 - wave) * p / 2.0 + 0.5, 0, 1)
    ink[need <= 0.012] = 0
    return ink


def outline(lum, k=0.10):
    g = ndi.gaussian_filter(lum, UP * 0.5)
    return np.clip((np.hypot(ndi.sobel(g, 0), ndi.sobel(g, 1)) - k) * 3.0, 0, 1)


def engrave(name, svg, w, h, period, bend=22.0):
    lum = raster(svg, w, h)
    a = cut(lum, period, 0.0, bend)
    b = cut(np.clip(lum * 1.7, 0, 1), period, 58.0, bend * 0.6)
    mask = np.maximum(np.maximum(a, b), outline(lum) * 0.9)
    small = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", (w, h), (255, 255, 255, 255))
    out.putalpha(small)
    out.save(OUT / f"{name}.png", optimize=True)


def grain(n=512):
    """Tiling paper fibre: soft mottling, short hairs and fine tooth. Dark and light in one image."""
    r = np.random.default_rng(11)

    def noise(s):
        a = ndi.gaussian_filter(r.standard_normal((n, n)), s, mode="wrap")
        return a / a.std()
    base = noise(26) * 0.55 + noise(7) * 0.35 + noise(1.1) * 0.55
    hairs = np.zeros((n, n))
    for _ in range(420):
        x, y, a = r.uniform(0, n), r.uniform(0, n), r.uniform(0, math.tau)
        v = r.choice([-1.0, 1.0]) * r.uniform(1.0, 2.6)
        for _ in range(r.integers(10, 34)):
            hairs[int(y) % n, int(x) % n] += v
            a += r.normal(0, 0.16)
            x, y = x + math.cos(a), y + math.sin(a)
    base += ndi.gaussian_filter(hairs, 0.8, mode="wrap") * 2.0
    a = np.clip(np.abs(base) * 13, 0, 60).astype(np.uint8)
    rgb = np.where(base[..., None] > 0, np.array([255, 252, 240]), np.array([74, 52, 26])).astype(np.uint8)
    Image.fromarray(np.dstack([rgb, a]), "RGBA").save(OUT / "grain.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[1:]
    for name, (draw, w, h) in PICTURES.items():
        if not only or name in only:
            engrave(name, draw(), w, h, 5.0 if h == 400 else 4.2)
    if not only or "grain" in only:
        grain()
