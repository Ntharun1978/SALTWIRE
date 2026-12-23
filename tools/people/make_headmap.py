"""Bakes the fine shape of a young and of an old head, and of an ear, into the shared texture."""
import numpy as np
from sdf import *
from atlas import Canvas, between
from head_map import *
from head_mesh import HeadPart, lines, FINE_ROWS, FINE_COLS
from head_shape import Head
from make_head import place, ear_place
from part import tangents, grid, to_game
import face_bits
import layout


def bake_head(canvas, box, base):
    pl = place(box)
    rows, c = lines(FINE_ROWS[:LAST]), lines(FINE_COLS[:COLS])
    cols = np.concatenate([-c[::-1], c[1:]])
    net = Net(Head(False, **base))
    C, R = np.meshgrid(cols, rows)
    p = net.at(C.ravel(), R.ravel())
    theta, t = net.last
    n = slope(net.head, p, 0.5)
    flip = np.array([1, 1, -1], np.float32)
    uv2 = np.stack([np.arctan2(np.copysign(p[:, 0], np.where(np.abs(C.ravel()) >= cols[-1], C.ravel(), p[:, 0])), p[:, 2] + 10) * 78 / 34.0, -p[:, 1] / 34.0], 1)
    tan = tangents(to_game(p), grid(len(rows), len(cols)), (n * flip).astype(np.float32), uv2)
    field = lambda a: a.reshape(len(rows), len(cols), -1)
    low_n = between(pl, cols, rows, field(n * flip))
    low_t = between(pl, cols, rows, field(tan))
    guess = between(pl, cols, rows, field(np.stack([theta, t], 1)))
    fine = Net(Head(True, **base))
    U, V = pl.texels()
    hi, shade = np.zeros((U.size, 3), np.float32), np.zeros(U.size, np.float32)
    for a in range(0, U.size, 60000):
        s = slice(a, a + 60000)
        g = guess.reshape(-1, 2)[s]
        q = fine.at(U.ravel()[s], V.ravel()[s], (g[:, 0], g[:, 1]))
        hi[s] = slope(fine.head, q, 0.18)
        shade[s] = hollow(fine.head, q, hi[s], (0.6, 1.2, 2.4))
        # Nothing lights the inside of a nostril.
        shade[s] *= step(-0.5, 1.1, fine.head.nostril(q)) * 0.95 + 0.05
    # Under the jaw the head shades itself in the game already.
    soft = step(LAST - 7.0, LAST - 5.0, V.ravel()) * 0.35
    shade = shade + (1 - shade) * soft
    light = (0.30 + 0.70 * shade) * np.minimum(1, 4 * shade + 0.05)
    canvas.bake(pl, hi.reshape(low_n.shape) * flip, low_n, low_t, light.reshape(U.shape))


def bake_ear(canvas):
    pl = ear_place()
    F, R = pl.texels()
    e = 0.004
    f = lambda r, a: face_bits.ear_world(face_bits.ear_at(r, a), 1) * [1, 1, -1]
    du, dv = f(R, F + e) - f(R, F - e), f(R + e, F) - f(np.maximum(R - e, 0), F)
    hi = np.cross(du, dv)
    rr = np.array([0, 0.22, 0.42, 0.56, 0.68, 0.77, 0.84, 0.90, 0.96, 1.0, 1.12, 1.5])
    ff = np.linspace(-np.pi, np.pi, 29)
    A, B = np.meshgrid(ff, rr)
    low = to_game(face_bits.ear_world(face_bits.ear_at(B, A), 1).reshape(-1, 3))
    from part import smooth
    t = face_bits.faced(low, grid(len(rr), 29), np.stack([np.where(B < 1, 1, 0.3), 0 * B, np.where(B < 1, -0.5, 0.8)], -1).reshape(-1, 3))
    n = smooth(low, t)
    tan = tangents(low, t, n, np.stack([A.ravel(), B.ravel() * 1.2], 1))
    look = between(pl, ff, rr, n.reshape(len(rr), 29, 3))
    hi *= np.sign((hi * look).sum(-1, keepdims=True))
    hi /= np.maximum(np.linalg.norm(hi, axis=-1, keepdims=True), 1e-9)
    canvas.bake(pl, hi, look, between(pl, ff, rr, tan.reshape(len(rr), 29, 4)))


def build():
    c = Canvas()
    bake_head(c, layout.YOUNG, dict(neck=1.0))
    bake_head(c, layout.OLD, dict(old=1.0, neck=1.0))
    bake_ear(c)
    return {}, [(b, c.px[b[1]:b[1] + b[3], b[0]:b[0] + b[2]].copy()) for b in (layout.YOUNG, layout.OLD, layout.EAR)]
