"""The eight tiling close-up textures: skin, plain weave, knit, twill, leather, metal, hair and wood.
Red and green hold a normal, blue the tone (0.5 is neutral) and alpha the height, or for hair how far each strand reaches."""
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

N = 512
rng = np.random.default_rng(7)
Y, X = np.mgrid[0:N, 0:N].astype(np.float64) / N
TAU = 2 * np.pi


def unit(a):
    lo, hi = np.percentile(a, 0.5), np.percentile(a, 99.5)
    return np.clip((a - lo) / (hi - lo), 0, 1)


def noise(beta, low=0.0, high=1e9, stretch=(1, 1)):
    f = np.fft.fftfreq(N) * N
    r = np.hypot(*np.meshgrid(f * stretch[0], f * stretch[1]))
    r[0, 0] = 1
    amp = r ** -beta
    amp[(r < low) | (r > high)] = 0
    amp[0, 0] = 0
    return unit(np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * amp)))


def cells(count, jitter=1.0):
    """Distances to the two nearest points and the number of the nearest, tiling."""
    p = rng.random((count, 2))
    all_p = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    d, k = cKDTree(all_p).query(np.stack([X.ravel(), Y.ravel()], 1), k=2)
    return d[:, 0].reshape(N, N) * np.sqrt(count), d[:, 1].reshape(N, N) * np.sqrt(count), (k[:, 0] % count).reshape(N, N)


def layer(height, tone, alpha, bump):
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * bump
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * bump
    k = 1 / np.sqrt(1 + gx * gx + gy * gy)
    return np.stack([-gx * k * 0.5 + 0.5, gy * k * 0.5 + 0.5, np.clip(tone, 0, 1), np.clip(alpha, 0, 1)], -1)


def skin():
    d1, d2, _ = cells(1500)
    e1, e2, _ = cells(420)
    h = 0.55 * np.clip((d2 - d1) * 2.0, 0, 1) ** 0.6 + 0.35 * np.clip((e2 - e1) * 2.2, 0, 1) ** 0.7
    pore, _, k = cells(260)
    h -= 0.75 * np.exp(-(pore / 0.16) ** 2)
    h = gaussian_filter(h, 0.8, mode='wrap')
    tone = 0.5 + 0.20 * (noise(1.6, 1) - 0.5) + 0.16 * (noise(0.8, 10, 60) - 0.5) - 0.10 * np.exp(-(pore / 0.14) ** 2)
    fleck, _, k = cells(70)
    tone -= 0.16 * np.exp(-(fleck / 0.10) ** 2) * (rng.random(70)[k] > 0.6)
    return layer(h, tone, h, 2.4)


def weave():
    n = 36
    warp = 0.05 * (noise(1.4, 2, 40, (1, 6)) - 0.5) / n * 4
    u, v = (X + warp) * n, (Y + warp.T) * n
    over = (np.floor(u) + np.floor(v)) % 2
    a, b = np.abs(np.sin(np.pi * u)), np.abs(np.sin(np.pi * v))
    along_u, along_v = np.cos((v % 1 - 0.5) * np.pi), np.cos((u % 1 - 0.5) * np.pi)
    h = np.where(over > 0, a ** 0.55 * (0.5 + 0.5 * b), b ** 0.55 * (0.5 + 0.5 * a))
    slub_u = rng.random(n)[np.floor(X * n).astype(int) % n]
    slub_v = rng.random(n)[np.floor(Y * n).astype(int) % n]
    h = h * (0.8 + 0.3 * np.where(over > 0, slub_u, slub_v)) + 0.12 * noise(0.4, 60)
    tone = 0.36 + 0.20 * unit(h) + 0.05 * np.where(over > 0, slub_u, slub_v) + 0.16 * (noise(1.8, 1) - 0.5) + 0.02
    return layer(gaussian_filter(h, 0.7, mode='wrap'), tone, h, 1.7)


def knit():
    n, m = 15, 20
    u, v = X * n, Y * m
    fu = u % 1 - 0.5
    lean = v + np.abs(fu) * 1.15
    leg = np.abs(np.abs(fu) - 0.25) * 4
    h = np.sqrt(np.clip(1 - leg ** 2, 0, 1)) * (0.55 + 0.45 * np.abs(np.sin(np.pi * lean)) ** 0.6)
    ply = 0.5 + 0.5 * np.sin(TAU * (lean * 3 + np.sign(fu) * fu * 2))
    h = h + 0.12 * ply + 0.18 * noise(0.5, 50)
    tone = 0.30 + 0.28 * unit(h) + 0.18 * (noise(1.6, 1) - 0.5)
    return layer(gaussian_filter(h, 1.0, mode='wrap'), tone, h, 2.6)


def twill():
    n = 44
    d = (X * n + Y * n) % 1
    h = np.abs(np.sin(np.pi * d)) ** 0.7
    t = np.abs(np.sin(np.pi * X * n * 1.0 + 0.4)) ** 0.5
    thread = rng.random(n * 2)[np.floor(X * n * 2).astype(int)]
    h = h * 0.8 + 0.25 * t + 0.15 * noise(0.4, 60)
    tone = 0.385 + 0.16 * unit(h) + 0.07 * thread + 0.20 * (noise(1.7, 1) - 0.5)
    return layer(gaussian_filter(h, 0.7, mode='wrap'), tone, h, 1.5)


def leather():
    d1, d2, k = cells(900)
    e1, e2, _ = cells(120)
    h = np.clip((d2 - d1) * 1.8, 0, 1) ** 0.5 * 0.7 + np.clip((e2 - e1) * 6, 0, 1) ** 0.5 * 0.35
    crack = noise(1.3, 3, 60, (1, 2.5))
    h -= 0.6 * np.exp(-((crack - 0.5) / 0.03) ** 2)
    h = gaussian_filter(h, 0.8, mode='wrap')
    worn = noise(1.7, 1)
    tone = 0.38 + 0.12 * unit(h) + 0.40 * (worn - 0.5) + 0.10 * noise(0.7, 20) + 0.05 * rng.random(900)[k]
    return layer(h, tone, 0.4 * unit(h) + 0.6 * worn, 2.0)


def metal():
    scratch = np.zeros((N, N))
    for a in range(9):
        th = rng.random() * np.pi
        w = noise(0.2, 80)
        f = np.fft.fftfreq(N) * N
        fx, fy = np.meshgrid(f, f)
        keep = np.exp(-((fx * np.cos(th) + fy * np.sin(th)) / 3.0) ** 2)
        s = np.real(np.fft.ifft2(np.fft.fft2(w - 0.5) * keep))
        scratch += np.clip(unit(s) - 0.86, 0, 1) * 5 * noise(1.5, 1)
    dent = noise(2.2, 2, 30)
    h = 0.9 * dent - 0.10 * scratch
    stain = noise(1.5, 1)
    tone = 0.5 + 0.30 * (stain - 0.5) - 0.12 * np.exp(-((noise(1.4, 4) - 0.3) / 0.12) ** 2) + 0.12 * scratch
    return layer(gaussian_filter(h, 0.6, mode='wrap'), tone, stain, 1.6)


def hair():
    n = 74
    drift = 0.010 * np.sin(TAU * (Y + 0.2)) + 0.004 * np.sin(TAU * (2 * Y + X)) + 0.002 * np.sin(TAU * (5 * Y + 2 * X))
    h, reach, tone = np.zeros((N, N)), np.zeros((N, N)), np.zeros((N, N))
    for lay, (m, big) in enumerate([(n, 1.0), (int(n * 1.6), 0.8)]):
        u = ((X + drift * (1 if lay == 0 else -0.8)) * m + 0.37 * lay) % m
        k = np.floor(u).astype(int) % m
        off = 0.32 * (rng.random(m)[k] - 0.5)
        c = np.clip(1 - np.abs(u % 1 - 0.5 - off) * 2.4, 0, 1)
        far = (0.25 + 0.75 * rng.random(m) ** 0.8)[k]
        lift = rng.random(m)[k]
        top = c ** 0.6 * (0.5 + 0.5 * lift) * big
        win = top > h
        h = np.where(win, top, h)
        reach = np.where(win, np.clip(c * 1.5, 0, 1) * far, reach)
        tone = np.where(win, lift, tone)
    clump = 0.5 + 0.5 * np.sin(TAU * (X * 7 + 0.05 * np.sin(TAU * Y))) * (0.6 + 0.4 * np.sin(TAU * (X * 3 + 0.3)))
    h = h + 0.35 * clump
    shade = 0.24 + 0.34 * tone + 0.16 * clump + 0.10 * (noise(1.2, 2, 90, (1, 12)) - 0.5)
    shade *= 0.55 + 0.45 * np.clip(h, 0, 1)
    return layer(gaussian_filter(h, 0.6, mode='wrap'), shade * 1.25, np.maximum(reach, 0.02), 1.9)


def wood():
    ring = noise(1.5, 1, 40, (1, 9))
    g = 0.5 + 0.5 * np.sin(TAU * (X * 9 + 2.2 * ring))
    fine = noise(0.5, 30, 1e9, (1, 14))
    h = 0.4 * g + 0.6 * fine
    tone = 0.32 + 0.22 * g + 0.20 * fine + 0.10 * (noise(1.6, 1) - 0.5)
    return layer(gaussian_filter(h, 0.6, mode='wrap'), tone, h, 1.4)


def sheet():
    """All eight, four across and two down, for the array texture import."""
    a = [skin(), weave(), knit(), twill(), leather(), metal(), hair(), wood()]
    return np.concatenate([np.concatenate(a[:4], 1), np.concatenate(a[4:], 1)], 0)
