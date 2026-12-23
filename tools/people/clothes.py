"""The cut of the clothes: fields and hanging sheets over the figure, shared by townspeople and Iri."""
import numpy as np
from sdf import *
from figure_shape import *
from garment import *


def around_body(v, u, tops, centre=-6.0):
    """Level rays out of the middle of the trunk. u starts at the back."""
    a = (u - 0.5) * 2 * np.pi
    y = np.interp(v, np.linspace(0, 1, len(tops)), tops)
    # The opening for the neck lies lower in front.
    y = y - 26 * np.maximum(np.cos(a), 0) ** 2 * step(1255, 1318, y)
    way = np.stack([np.sin(a), np.zeros_like(a), np.cos(a)], 1)
    return np.stack([np.zeros_like(a), y, np.full_like(a, centre)], 1), way, np.full(len(a), 260.0)


def torso_uv(q):
    """Millimetres around the trunk (0 in front) and height."""
    return np.arctan2(q[:, 0], q[:, 2] + 6) * 130.0, q[:, 1]


# Trunk

def trunk_folds(seed, big):
    rng = np.random.default_rng(seed)
    lines = []
    # Pulls from the arms towards the chest and the small of the back.
    for s in (-1, 1):
        for a, b in [((178, 1168), (95, 1128)), ((176, 1140), (105, 1082)), ((182, 1105), (120, 1040)), ((226, 1165), (300, 1120)), ((228, 1135), (305, 1060)), ((222, 1100), (270, 1020))]:
            j = rng.uniform(-14, 14, 4)
            lines.append([a[0] * s + j[0], a[1] + j[1], b[0] * s + j[2], b[1] + j[3], rng.uniform(-12, 12), rng.uniform(10, 15), big * rng.uniform(0.7, 1.1)])
    # Cloth that settles above the belt.
    lines += scatter(rng, 14, 817, (985, 1060), (70, 150), (10, 15), (0.3 * big, 0.65 * big), 26, 10)
    lines += scatter(rng, 10, 817, (1090, 1230), (60, 140), (8, 12), (0.15 * big, 0.35 * big), 70, 16)
    return Folds(lines, 817)


THIN_FOLDS, THICK_FOLDS = trunk_folds(3, 6.2), trunk_folds(8, 7.0)


def trunk(ease, folds, low=940, extra=None):
    def field(g, fine):
        body = Figure(**g)

        def f(p):
            u, y = torso_uv(p)
            d = body.torso(p) - ease - 3.0 * step(1120, 1000, y) * step(960, 1000, y)
            d = d - folds(u, y, 0 if fine else 5.5)
            if fine:
                x = np.abs(p[:, 0])
                side = np.abs(np.abs(u) - 204)
                d = d - seam(side) * step(1180, 1150, y)
                # Shoulder seam and the seam round the armhole.
                d = d - seam(p[:, 2] + 6 - 0.06 * x) * step(1230, 1250, y) * step(60, 75, x)
                arm = np.hypot((y - 1212) / 1.25, 0.9 * (p[:, 2] + 8))
                d = d - seam(np.abs(x - 142 - 0.0 * arm)) * step(1150, 1170, y)
                if extra is not None:
                    d = d - extra(u, y, p)
            return d
        return f
    return field


def pocket(u, y, at, half):
    """A patch pocket with a flap and a row of stitches."""
    du, dy = np.abs(u - at[0]), y - at[1]
    edge = np.maximum(du - half[0], np.abs(dy) - half[1])
    out = 1.3 * step(1.0, -1.0, edge) + stitch(edge + 4, u + y)
    flap = np.maximum(du - half[0] - 1, np.abs(dy - half[1] * 0.72) - half[1] * 0.30)
    return out + 1.2 * step(0.8, -0.8, flap) + stitch(flap + 3.5, u)


def thick_extra(u, y, p):
    return pocket(np.abs(u), y, (118, 1146), (34, 38)) * step(-1e9, 0, -p[:, 2] - 10) * (p[:, 2] > 0)


TOPS = [1318, 1304, 1289, 1272, 1255, 1240, 1222, 1200, 1175, 1148, 1120, 1090, 1060, 1034, 1010, 988, 966, 944]


def trunk_net(kind):
    from layout import THIN, THICK
    thin = kind == 'thin'
    field = trunk(6.5 if thin else 13.0, THIN_FOLDS if thin else THICK_FOLDS, extra=None if thin else thick_extra)
    n = len(TOPS)
    return Net(THIN if thin else THICK, torso_weights, field, lambda u, v, g: around_body(v, u, TOPS), tile=(11, 5), room_v=(np.linspace(0, 1, n), np.maximum(np.abs(np.diff(TOPS)), 20)), around=lambda g: bulk(g))


def bulk(g):
    """The whole dressed body, for how much light reaches a place."""
    body = Figure(**g)

    def f(p):
        q = mirror(p)
        return np.minimum(np.minimum(body.torso(p) - 6, body.arm(q) - 8), body.leg(q) - 8)
    return f


# Arms

def sleeve_folds(seed, big):
    rng = np.random.default_rng(seed)
    lines = []
    # The inner bend of the elbow lies in front, a quarter of the way round from the outside.
    for k, t in enumerate([176, 196, 214, 231, 248, 266, 288]):
        j = rng.uniform(-5, 5, 2)
        lean = (t - 232) * 0.35
        lines.append([10 + rng.uniform(-18, 14), t - lean + j[0], 132 + rng.uniform(-14, 22), t + lean * 0.4 + j[1], (t - 232) * 0.35, rng.uniform(5.5, 8.5), big * (1.0 - abs(t - 232) / 130)])
    for k in range(5):
        t = rng.uniform(190, 280)
        lines.append([160 + rng.uniform(-10, 10), t, 260 + rng.uniform(-20, 20), t + rng.uniform(-30, 30), rng.uniform(-10, 10), rng.uniform(5, 8), big * 0.55])
    # Long drags down the upper arm and gathers above the cuff.
    lines += scatter(rng, 9, 283, (20, 170), (60, 120), (5, 8), (0.3 * big, 0.6 * big), 75, 14)
    lines += scatter(rng, 14, 283, (300, 395), (40, 100), (4, 7), (0.25 * big, 0.6 * big), 30, 8)
    return Folds(lines, 283)


SLEEVE_FOLDS = sleeve_folds(5, 6.0)


def arm_uv(p, body):
    q = p - ARM_AT(body.broad)
    t = q @ ALONG
    return np.arctan2(q[:, 2] + 0.0, q @ OUT) * 45.0, t


def sleeve(ease=9.0, end=440.0, cuff=26.0, folds=SLEEVE_FOLDS, full=0.0, gather=None, seams=True, taper=0.0):
    """`cuff` is the depth of the band at the end; `full` puffs the cloth out above it."""
    def field(g, fine):
        body = Figure(**g)

        def f(p):
            u, t = arm_uv(p, body)
            d = body.arm(p)
            at_cuff = step(end - cuff - 2.0, end - cuff + 0.5, t)
            loose = ease + full * step(end - cuff - 110, end - cuff - 20, t) - taper * step(120, end - cuff, t)
            loose = loose * (0.25 + 0.75 * step(-10, 120, t))
            loose = loose * (1 - step(end - cuff - 14, end - cuff - 1, t) * 0.45)
            loose = loose * (1 - at_cuff) + at_cuff * (ease * 0.55 + 3.6)
            d = d - loose - folds(u, t + (440 - end) * 0, 0 if fine else 5.4) * (1 - at_cuff) * step(-20, 30, t)
            if fine:
                if seams:
                    d = d - seam(np.abs(np.abs(u) - 138)) * (t < end - cuff)
                e = np.abs(t - (end - cuff) - 3)
                d = d - at_cuff * (stitch(e, u) + stitch(t - end + 4, u))
            d = smin(d, body.torso(p) - 5.0, 16)
            # The end is cut off square; the far side of the cut is inside the sleeve.
            return d
        return f
    return field


def around_arm(ts, broad=True):
    def rays(u, v, g):
        a = u * 2 * np.pi + np.pi
        t = np.interp(v, np.linspace(0, 1, len(ts)), ts)
        k = Figure(**g)
        at = ARM_AT(k.broad)
        way = np.cos(a)[:, None] * OUT + np.sin(a)[:, None] * np.array([0, 0, 1.0])
        far = np.interp(t, [-60, 0, 120, 450], [62, 84, 86, 72])
        return at + ALONG * t[:, None], way, far
    return rays


LONG_T = [-46, -26, -6, 18, 48, 82, 116, 150, 180, 204, 222, 238, 256, 278, 306, 338, 368, 396, 411.5, 414.5, 427, 440]
SHORT_T = [-46, -26, -6, 18, 48, 82, 112, 133.5, 136.5, 150]
ROLL_T = [-46, -26, -6, 18, 48, 82, 116, 148, 172, 190, 200, 203]


def sleeve_net(box, ts, tile_v=None, **kw):
    n = len(ts)
    size = (ts[-1] - ts[0]) / 75.0 if tile_v is None else tile_v
    return Net(box, arm_weights, sleeve(**kw), around_arm(ts), tile=(4, size), room_v=(np.linspace(0, 1, n), np.maximum(np.diff(ts), 6)), around=lambda g: bulk(g))


def bare_arm_net(ts):
    """Skin of the arm between two distances from the shoulder."""
    f = lambda g, fine: (lambda p, b=Figure(**g): b.arm(p))
    return Net(None, arm_weights, f, around_arm(ts), tile=(7, (ts[-1] - ts[0]) / 34.0), around=lambda g: bulk(g))


# Legs

def leg_folds(seed, big):
    rng = np.random.default_rng(seed)
    lines = []
    # Behind the knee and across its front, then where the cloth rests on the boot.
    for t in [400, 422, 442, 462, 484, 508]:
        j = rng.uniform(-6, 6, 2)
        lines.append([-250 + rng.uniform(-20, 20), t + j[0], -95 + rng.uniform(-20, 20), t + j[1] + (t - 452) * 0.3, (t - 452) * 0.3, rng.uniform(5.5, 9), big])
        if t in (422, 462, 508):
            lines.append([-60, t + 12, 60, t + 12 + j[1] * 3, -22, 7, big * 0.22])
    lines += scatter(rng, 16, 345, (100, 215), (60, 150), (5.5, 9), (0.5 * big, 1.05 * big), 24, 12)
    lines += scatter(rng, 9, 345, (560, 800), (70, 150), (5, 9), (0.25 * big, 0.55 * big), 65, 14)
    for u0, u1 in ((-70, 10), (60, -20), (100, 30)):
        lines.append([u0, 800, u1, 745 + rng.uniform(-10, 10), 10, 7, big * 0.7])
    return Folds(lines, 345)


LEG_FOLDS = leg_folds(12, 6.4)


def hip_x(g):
    return LEG_X


def trousers(ease=(9.0, 10.0, 17.0), low=95.0, folds=LEG_FOLDS, table=None):
    """`ease` at the thigh, the knee and the hem, or a `table` of heights and eases for trousers worn inside boots."""
    line, room = table or ([90, 180, 290, 455, 700], [ease[2] + 5, ease[2], ease[1], ease[1], ease[0]])
    tight = 0.0 if table is None else 300.0
    def field(g, fine):
        body = Figure(**g)

        def f(p):
            q = mirror(p)
            x, y, z = q.T
            u = np.arctan2(q[:, 0] - LEG_X, z + 2) * 55.0
            loose = np.interp(y, line, room)
            d = body.leg(q) - loose - folds(u, y, 0 if fine else 5.4) * step(860, 780, y) * step(tight - 20, tight + 10, y)
            # The trunk ends between the thighs.
            d = smin(d, body.torso(p) - 5.0 - 5.5 * step(925, 950, y) + 110 * step(822, 735, y), 26)
            if fine:
                out = np.abs(u - 86)
                d = d - (seam(out) + stitch(out - 4.5, y)) * step(low, low + 20, y)
                d = d - (seam(np.abs(u + 86))) * step(780, 740, y)
                d = d - stitch(y - low - 16, u) - seam(y - low - 16, 1.4, 0.5)
                # Fly and slanted pockets.
                d = d - seam(np.abs(p[:, 0] - 14)) * (z > 0) * step(850, 862, y)
                d = d - (seam(np.abs(x - 92 - 0.28 * (900 - y)), 1.4, 1.6)) * (z > 0) * step(842, 852, y) * step(944, 934, y)
            return d
        return f
    return field


SEAT_Y = [992, 975, 950, 922, 895, 868, 842, 818, 797, 778]
LEG_Y = [850, 812, 772, 728, 680, 630, 582, 540, 510, 488, 468, 450, 432, 412, 386, 350, 308, 264, 222, 186, 155, 128, 108, 95]


def seat_net(box, ease=5.0, **kw):
    f = trousers(**kw)
    return Net(box, lower_weights, f, lambda u, v, g: around_body(v, u, SEAT_Y, -4), tile=(11, 3), around=lambda g: bulk(g))


def around_leg(ys):
    def rays(u, v, g):
        a = (u - 0.5) * 2 * np.pi
        y = np.interp(v, np.linspace(0, 1, len(ys)), ys)
        way = np.stack([np.sin(a), 0 * a, np.cos(a)], 1)
        far = np.full(len(a), 170.0)
        inward = way[:, 0] < -0.05
        far[inward] = np.minimum(far[inward], (LEG_X - 1.5) / -way[inward, 0])
        return np.stack([np.full_like(y, LEG_X), y, np.full_like(y, -4.0)], 1), way, far
    return rays


def leg_net(box, ys=LEG_Y, tile=(5, 10), **kw):
    n = len(ys)
    return Net(box, leg_weights, trousers(**kw), around_leg(ys), tile=tile, room_v=(np.linspace(0, 1, n), np.abs(np.diff(ys))), around=lambda g: bulk(g))


# Boots

def boot_field(top=175.0, thick=5.0, wear=1.0, tall=False):
    """A laced leather boot. The foot points forwards; y is the height above the ground."""
    rng = np.random.default_rng(4)
    creases = Folds([[-60, 118 + rng.uniform(-3, 3), 60, 118 + rng.uniform(-3, 3), 4, 3.5, 2.0], [-55, 104, 50, 107, -4, 3.0, 1.6], [-50, 131, 55, 128, 5, 3.0, 1.5]])
    ankle = Folds([[-80, 118, 60, 104, -8, 6, 3.4], [-60, 96, 80, 110, 8, 6, 3.0], [-110, 140, 20, 128, -6, 6, 2.4], [-20, 150, 110, 138, 6, 6, 2.2]] + ([[-110, 190, 40, 205, 8, 7, 3.0], [-60, 236, 110, 222, 8, 7, 2.6], [-120, 262, 30, 272, 6, 7, 2.0]] if tall else []), 260)

    def field(g, fine):
        body = Figure(**g)

        def f(p):
            q = mirror(p)
            x, y, z = q.T
            o = q - np.array([LEG_X, 0, 0], np.float32)
            foot = chain(o, [[0, 44, -34], [1, 50, 34], [3, 38, 112], [0, 35, 158]], [33, 32, 34, 29], 16)
            foot = smin(foot, egg(o, [2, 34, 128], [43, 27, 58]), 14)
            foot = smin(foot, egg(o, [0, 74, 14], [30, 30, 52], euler(-24, 0, 0)), 24)
            foot = smax(foot, 15 - y, 5)
            shaft = rod(o, [0, 80, -10], [0, top + 60, -12 if not tall else -14], 39 + thick * 0.4, 48 + thick + (6 if tall else 0))
            d = smin(foot, shaft, 26)
            u = np.arctan2(o[:, 0], o[:, 2] + 10) * 41.0
            d = d - ankle(u, y, 0 if fine else 5) * step(80, 95, y)
            d = d - creases(o[:, 0], z, 0 if fine else 9) * step(40, 55, y) * wear
            if fine:
                # Toe cap, heel counter, the welt line and stitching.
                cap = z - 146 + 0.004 * o[:, 0] ** 2
                d = d - 0.9 * step(-0.6, 0.6, cap) - stitch(cap - 3.5, o[:, 0]) - stitch(cap - 6.5, o[:, 0] + 1.5)
                back = np.hypot(z + 40, (y - 20) * 0.75) - 62
                d = d - 0.9 * step(0.6, -0.6, back) * (z < 10) - stitch(back + 3.5, y) * (z < 10)
                side = np.abs(np.abs(u) - 26 - 0.12 * (y - 80)) * step(60, 75, y)
                d = d - (seam(side, 1.1, 1.0) + stitch(side - 4, y)) * (y > 66) * (z > -20)
                d = d - stitch(y - top + 7, u) - seam(y - top + 12, 1.2, 0.6)
            return d
        return f
    return field


SHAFT_V = [0, 0.03, 0.16, 0.30, 0.44, 0.58, 0.70, 0.80, 0.90, 1.0]
FOOT_Z = [-68, -64, -52, -34, -10, 14, 40, 66, 90, 112, 132, 150, 166, 178, 186, 189]


def shaft_net(box, top=175.0, low=62.0, **kw):
    ys = [top, top - 3] + [top + (low - top) * v for v in SHAFT_V[2:]]
    n = len(ys)
    return Net(box, boot_weights, boot_field(top, **kw), around_leg(ys), tile=(4, (top - low) / 75.0), room_v=(np.linspace(0, 1, n), np.maximum(np.abs(np.diff(ys)), 5)), around=lambda g: bulk(g))


def boot_weights(p, side):
    bo, we = foot_weights(p, side)
    # Tall boots reach the knee.
    b = step(505, 405, p[:, 1])
    bo[:, 3] = THIGH[side]
    we *= b[:, None]
    we[:, 3] += 1 - b
    return bo, we


def foot_net(box, **kw):
    zs = np.array(FOOT_Z, float)

    def rays(u, v, g):
        a = (u - 0.5) * 2 * np.pi
        z = np.interp(v, np.linspace(0, 1, len(zs)), zs)
        # The ends close like the ends of an egg.
        tip = np.clip((z - 150) / 39, 0, 1) * np.pi / 2
        back = np.clip((-34 - z) / 34, 0, 1) * np.pi / 2
        base = np.clip(z, -34, 150)
        f = np.sin(tip) - np.sin(back)
        c = np.where(z > 0, np.cos(tip), np.cos(back))
        way = np.stack([np.sin(a) * c, np.cos(a) * c, f], 1)
        far = np.where(way[:, 1] > 0.3, np.interp(z, [-34, 14, 40, 90, 150], [40, 46, 52, 48, 60]), 75.0)
        return np.stack([np.full_like(z, LEG_X), np.full_like(z, 38.0), base], 1), way, far
    n = len(zs)
    return Net(box, foot_weights, boot_field(**kw), rays, tile=(3.4, 3.4), room_v=(np.linspace(0, 1, n), np.maximum(np.diff(zs), 7)), around=lambda g: bulk(g))


def sole_rows(heel=22.0, sole=11.0, seg=26, grow=4.0):
    """Outline loops of a welted sole with a heel, from the welt down and in."""
    a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    c, s = np.cos(a), np.sin(a)
    # Around the foot: s runs from heel (-1) to toe (1).
    z = np.where(s > 0, 62 + 130 * s, 62 - 130 * np.abs(s))
    wide = np.interp(z, [-70, -58, -36, 0, 40, 80, 118, 150, 176, 194], [10, 24, 33, 31, 29, 35, 41, 37, 25, 8])
    x = np.sign(c) * wide * np.abs(c) ** 0.42 + np.interp(z, [-70, 60, 120, 194], [0, 0, 4, -3])
    lift = np.interp(z, [120, 194], [0, 7])
    ring = lambda g, y: np.stack([LEG_X + x * (1 + g / 38.0), np.broadcast_to(y, x.shape) + lift, 62 + (z - 62) * (1 + g / 130.0)], 1)
    under = np.where(z < 8, 0.0, np.interp(z, [8, 60, 100], [heel - sole, 6, 0]))
    return np.stack([ring(-3, heel + 3.5), ring(grow, heel + 3), ring(grow + 0.8, heel), ring(grow, heel - 4), ring(grow - 1.5, heel - 5), ring(grow - 1.0, under + 2.0), ring(grow - 3.0, under), ring(-26, under)])
