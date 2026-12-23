"""Iri's clothes, hands and gear: teal courier jacket over a cream shirt, ink trousers, strapped boots, satchel and reel."""
import numpy as np
from sdf import *
from atlas import Canvas
from part import Part
from clothes import *
from garment import *
from hang import *
from hand_mesh import add_hand
import layout
import make_folk as folk
import shapes
from shapes import put, lathe, slab, tube, spline, turn_to, one
from strands import unit
import iri_hair

IRI = dict(curve=0.82, girth=0.93, belly=0.0, broad=1.0)
even = folk.even
TOP_Y = [1312, 1296, 1280, 1266, 1254, 1243, 1232, 1218, 1202, 1186, 1170, 1155, 1140, 1124, 1106, 1086, 1066, 1046, 1028, 1012, 998, 984, 968, 950]
SLEEVE_T = [-46, -30, -14, 2, 18, 36, 56, 78, 100, 120, 138, 154, 168, 180, 189, 196, 201, 206]
folk_base = dict(folk.BASE)


def jacket_extra(u, y, p):
    """Curved seams that shape the front and the back, with their stitches."""
    x = np.abs(u)
    front = p[:, 2] > -6
    line = np.where(front, 74 + 26 * step(1040, 1160, y) - 12 * bell(y, 1000, 50), 290 + 30 * bell(y, 1010, 60))
    d = np.abs(x - line)
    return (seam(d, 1.2, 1.1) + stitch(d - 4, y)) * step(1222, 1205, y)


JACKET = trunk(7.0, trunk_folds(21, 5.0), extra=jacket_extra)


def trunk_part(canvas):
    p = Part()
    n = len(TOP_Y)
    net = Net(layout.IRI_TORSO, torso_weights, JACKET, lambda u, v, g: around_body(v, u, TOP_Y), tile=(10, 5), room_v=(even(n - 1), np.maximum(np.abs(np.diff(TOP_Y)), 13)), g=IRI, around=bulk)
    net.add(p, even(38), even(n - 1), 'teal', 'twill', thin=((2, 2), (4, 4)))
    net.bake(canvas, even(76), even(2 * (n - 1)))
    strap = lambda *a, **k: folk.add_strap(p, JACKET, *a, **k)
    # The cream edge of the shirt and the overlapping front with its piping.
    strap([[3, y] for y in np.linspace(1262, 966, 14)], 26, 2.4, 20, 'teal', 'twill', lift=0.5)
    for a in (-5.2, 11.2):
        strap([[a, y] for y in np.linspace(1262, 966, 14)], 3.4, 2.2, 18, 'cream', 'cloth', 3, lift=0.8)
    folk.buttons(p, JACKET, [(0.055, y) for y in (1192, 1146, 1100, 1054)], 7.0)
    # Belt, buckle, and the satchel strap from the right shoulder to the left hip.
    strap([[a, 984 - 5 * np.cos(np.radians(a))] for a in range(-180, 181, 10)], 36, 3.6, 44, 'hide', lift=6.0)
    a, n_, _ = folk.anchor(JACKET, 0.0, 979, 11.0)
    buckle(p, a, 24, 25)
    strap([[a, 984 - 5 * np.cos(np.radians(a))] for a in range(26, 47, 4)], 40, 5.5, 5, 'hide', lift=6.0)
    path = [[52, 1268], [44, 1240], [33, 1205], [18, 1165], [0, 1120], [-20, 1078], [-43, 1040], [-68, 1006], [-86, 985]]
    curve_ = spline(path, 26)
    strap(curve_, 27, 3.4, 30, 'tan', lift=3.4)
    back = spline([[-95, 985], [-118, 1012], [-140, 1055], [-160, 1105], [-180, 1160], [-203, 1212], [-222, 1250], [-236, 1272]], 26)
    strap(back, 27, 3.4, 26, 'tan', lift=3.4)
    q, n_, _ = folk.anchor(JACKET, np.radians(24), 1183, 7.5)
    buckle(p, q, 19, 15, tilt=0.95)
    return p.done((2900, 1000, 300))


def buckle(p, at, w, h, tilt=0.0, bone=torso_weights):
    t = np.linspace(0, 2 * np.pi, 25)[:-1]
    loop = np.stack([np.sign(np.cos(t)) * np.abs(np.cos(t)) ** 0.35 * w, np.sign(np.sin(t)) * np.abs(np.sin(t)) ** 0.35 * h, 0 * t], 1)
    c, s = np.cos(tilt), np.sin(tilt)
    m = np.array([[c, s, 0], [-s, c, 0], [0, 0, 1.0]])
    out = unit(loop)
    rows = [((loop + out * np.cos(b) * 2.9 + np.array([0, 0, 1.0]) * np.sin(b) * 2.6) @ m) + at for b in np.linspace(0, 2 * np.pi, 8)]
    put(p, np.stack(rows), 'brass', 'metal', bone, gloss=0.85, few=(3, 4), ao=0.95)
    put(p, tube(np.array([[-w, 0, 1.5], [0, 0, 3.5], [w + 1, 0, 2.5]]) @ m + at, 2.1, 6), 'brass', 'metal', bone, gloss=0.85, few=(9, 9))


def skirt_part(canvas):
    p = Part()
    top, low = 1000, 730
    fn = hang(top, low, (52, 40, 58), 13, 3.0, 13, 14, 15, 26)
    net = Net(layout.SKIRT, skirt_weights(0.95, 930, 770), sheet=fn, tile=(13, 3.6), g=IRI, turn=-1)
    cut = 1 - 24.0 / (top - low)
    shade = lambda u, v: 1 - 0.10 * v
    net.add(p, even(64), np.append(np.linspace(0, cut, 11), []), 'teal', 'twill', both=5.0, ao=shade, thin=((2, 2), (4, 4)))
    net.add(p, even(64), [cut, cut + 0.006, 1 - 0.012, 1.0], 'cream', 'cloth', both=5.0, ao=shade, thin=((1, 2), (3, 4)))
    a, n = net.at(even(64), np.ones(65))
    put(p, np.stack([a, a - [0, 1.8, 0] - n * 2.5, a - n * 5]), 'cream', 'cloth', skirt_weights(0.95, 930, 770), closed=False, ao=np.array([0.95, 0.75, 0.5]), few=(1, 2))
    return p.done((1900, 700, 200))


def arms_part(canvas):
    p = Part()
    n = len(SLEEVE_T)
    kw = dict(ease=8.5, end=206.0, cuff=1.0, full=9.0, folds=sleeve_folds(31, 5.5))
    lines = scatter(np.random.default_rng(9), 22, 283, (150, 196), (28, 60), (3.5, 5.5), (1.4, 3.0), 12, 4)
    # Gathers run along the arm into the band.
    kw['folds'].lines = np.concatenate([kw['folds'].lines, np.array([[u, 200, u + np.random.default_rng(int(abs(u) * 7 + (u > 0))).uniform(-8, 8), 128, 3, 4.2, 3.0] for u in np.arange(-140, 141, 18.8)], np.float32)])
    for s in (-1, 1):
        net = sleeve_net(layout.IRI_SLEEVE, SLEEVE_T, **kw)
        net.g = IRI
        net.add(p, even(26), even(n - 1), 'cream', 'cloth', s, thin=((2, 2), (4, 4)))
        if s == 1:
            net.bake(canvas, even(52), even(2 * (n - 1)))
        flip = np.array([s, 1, 1.0])
        w = lambda q, s=s: arm_weights(q, s)
        ring(p, [(193, 3), (194, 10), (198, 12.5), (214, 11), (218, 9.5), (220, 3)], 'teal', 'twill', s, w)
        skin = bare_arm_net(np.linspace(196, 452, 15))
        skin.g = IRI
        skin.add(p, even(20), even(14), 'skin', 'skin', s, gloss=0.40, extra=0.18, thin=((2, 2), (4, 4)))
        wraps(p, s, w)
        add_hand(p, s, False, 'skin', rest()[HAND[s]], 0.96)
    # Teo's thread, tied around her finger.
    body_hand = rest()[HAND[-1]]
    t = np.linspace(0, 2 * np.pi, 15)[:-1]
    from hand_mesh import to_body
    for y, r in ((97.5, 9.9), (100.0, 10.0), (102.4, 9.9)):
        loop = [np.stack([-9.2 + np.cos(t) * (r + np.cos(b) * 1.5), np.full(14, y) + np.sin(b) * 1.5, 1.2 + np.sin(t) * (r + np.cos(b) * 1.5)], 1) for b in np.linspace(0, 2 * np.pi, 6)]
        q = np.stack([to_body(l, -1, body_hand, 0.96) * [1000, 1000, -1000] for l in loop])
        put(p, q, 'thread', 'twill', one(KNUCKLE[-1]), tile=9, few=(3, 3))
    return p.done((5400, 2000, 560))


def ring(p, spots, slot, kind, s, w, wob=0.0, seg=26, gloss=0.3, thick=1.0, tile=60.0):
    body = Figure(**IRI)
    a = even(seg)[:-1] * 2 * np.pi
    rows = []
    for t, r in spots:
        way = np.cos(a)[:, None] * OUT + np.sin(a)[:, None] * np.array([0, 0, 1.0])
        tt = t + wob * np.sin(a + 0.6)
        start = ARM_AT() + ALONG * np.broadcast_to(tt, a.shape)[:, None]
        q, _ = march(body.arm, start.astype(np.float32), way.astype(np.float32), 90.0, 26)
        rows.append((q + way * r) * [s, 1, 1])
    put(p, np.stack(rows), slot, kind, w, few=(2, 2), gloss=gloss, tile=tile, ao=0.75 + 0.25 * np.clip(np.array([r for _, r in spots]) / 4.0, 0, 1))


def wraps(p, s, w):
    """A leather strip wound round the wrist: each turn overlaps the one before."""
    turns = 7
    for i in range(turns):
        t = 332 + i * 14.5
        ring(p, [(t - 1, 0.6), (t, 3.2), (t + 1.6, 3.9), (t + 15, 2.5), (t + 18, 0.5)], 'hide', 'leather', s, w, 5.0 * (-1) ** (s > 0), 18, 0.45)
    body = Figure(**IRI)
    c, _ = march(body.arm, (ARM_AT() + ALONG * 344)[None].astype(np.float32), np.array([[0.3, 0, 0.95]], np.float32), 80.0, 26)
    m = c[0] * [s, 1, 1] + np.array([0, 0, 3.6])
    put(p, tube(spline([m + [-9, 6, -2], m + [0, 0, 2.0], m + [10, -9, 0], m + [13, -24, -1]], 7), 2.4, 6, 0.6), 'tan', 'leather', w, few=(9, 2))


def legs_part():
    p = Part()
    seat = seat_net(layout.SEAT)
    seat.g = IRI
    seat.add(p, even(32), even(len(SEAT_Y) - 1), 'ink', 'twill', thin=((2, 2), (4, 4)))
    # Close to the calf inside the boot, with a soft fall of cloth over its edge.
    net = leg_net(layout.LEG, table=([90, 285, 300, 322, 350, 400, 455, 700], [0.3, 0.3, 1.5, 7.0, 9.0, 5.0, 3.5, 3.5]))
    net.g = IRI
    # More rows where the cloth folds over the boot.
    ys = LEG_Y[:14] + [396, 376, 358, 342, 328, 315, 304, 292, 270]
    vs = np.interp(-np.array(ys, float), -np.array(LEG_Y, float), even(len(LEG_Y) - 1))
    for s in (-1, 1):
        net.add(p, even(24), vs, 'ink', 'twill', s, thin=((2, 2), (4, 4)))
    return p.done((1900, 640, 180))


def boots_part(canvas):
    p = Part()
    top = 278.0
    kw = dict(thick=4.0, tall=True)
    shaft, foot = shaft_net(layout.IRI_BOOT, top, **kw), foot_net(layout.IRI_FOOT, top=top, **kw)
    shaft.g = foot.g = IRI
    f = boot_field(top, **kw)(IRI, False)
    shaft.bake(canvas, even(40), even(18))
    foot.bake(canvas, even(40), even(2 * (len(FOOT_Z) - 1)))
    fine = np.sort(np.concatenate([even(9), even(9)[:-1] + 1 / 18.0]))
    for s in (-1, 1):
        w = lambda q, s=s: boot_weights(q, s)
        shaft.add(p, even(24), fine[1:], 'hide', 'leather', s, gloss=0.55, thin=((2, 2), (4, 4)))
        z = np.linspace(0, 1, 2 * len(FOOT_Z) - 1)
        foot.add(p, even(24), z[::1], 'hide', 'leather', s, gloss=0.55, thin=((2, 2), (4, 4)))
        put(p, sole_rows(20.0, 10.0, 34) * [s, 1, 1], 'sole', 'leather', lambda q, s=s: foot_weights(q, s), gloss=0.15, tile=50, few=(2, 2))
        # The turned-down cuff, rounder at its edge.
        loop(p, f, [(top - 20, -14), (top - 2, -5), (top + 5, 0), (top + 6, 4), (top + 1, 8.5), (top - 14, 9.5), (top - 28, 9.8), (top - 32, 8.4), (top - 30, 3)], 'tan', s, w, 30, wave=3.0)
        for y, lean in ((222, 4.0), (170, -4.0), (118, 9.0)):
            loop(p, f, [(y - 9.5, 0.4), (y - 9, 3.2), (y, 3.9), (y + 9, 3.2), (y + 9.5, 0.4)], 'tan', s, w, 26, lean=lean)
            way = np.array([[0.93, 0, 0.36]], np.float32)
            q, _ = march(f, np.array([[LEG_X, y + lean * 0.36, -4]], np.float32), way, 90.0, 30)
            side = np.array([-0.36, 0, 0.93])
            put_buckle(p, q[0] + way[0] * 4.6, way[0], side, s, w)
        # One strap over the instep.
        a = np.linspace(-1.35, 1.35, 15)
        rows = []
        for dz, h in ((-9, 0.4), (-8.5, 3.0), (0, 3.8), (8.5, 3.0), (9, 0.4)):
            st = np.stack([np.full(15, LEG_X), np.full(15, 38.0), 66 + dz - 6 * np.cos(a)], 1).astype(np.float32)
            wy = np.stack([np.sin(a), np.cos(a), 0 * a], 1).astype(np.float32)
            q, _ = march(f, st, wy, 80.0, 30)
            rows.append((q + wy * h) * [s, 1, 1])
        put(p, np.stack(rows), 'tan', 'leather', lambda q, s=s: foot_weights(q, s), closed=False, gloss=0.5, few=(2, 2))
    return p.done((4100, 1500, 420))


def loop(p, f, spots, slot, s, w, seg, lean=0.0, wave=0.0):
    """A leather ring around the boot. `spots` are (height, how far off the leather)."""
    a = even(seg)[:-1] * 2 * np.pi
    way = np.stack([np.sin(a), 0 * a, np.cos(a)], 1).astype(np.float32)
    rows = []
    for y, r in spots:
        h = y + lean * np.cos(a) + wave * np.sin(a * 2 + 1) * (r > 6)
        q, _ = march(f, np.stack([np.full_like(a, LEG_X), np.minimum(h, 330), np.full_like(a, -4)], 1).astype(np.float32), way, 78.0, 30)
        rows.append((q + way * r) * [s, 1, 1])
    r = np.array([r for _, r in spots])
    put(p, np.stack(rows), slot, 'leather', w, few=(2, 2), gloss=0.5, ao=0.55 + 0.45 * np.clip(r / 3.5, 0, 1))


def put_buckle(p, at, way, side, s, w, half=(8.5, 11.5)):
    t = np.linspace(0, 2 * np.pi, 17)[:-1]
    c = np.sign(np.cos(t)) * np.abs(np.cos(t)) ** 0.4 * half[0]
    d = np.sign(np.sin(t)) * np.abs(np.sin(t)) ** 0.4 * half[1]
    ring_ = side * c[:, None] + np.array([0, 1.0, 0]) * d[:, None]
    out = unit(ring_)
    rows = [(at + ring_ + out * np.cos(b) * 1.9 + way * np.sin(b) * 1.8) * [s, 1, 1] for b in np.linspace(0, 2 * np.pi, 6)]
    put(p, np.stack(rows), 'brass', 'metal', w, gloss=0.85, few=(3, 4), ao=0.95)
    put(p, tube([(at - side * half[0]) * [s, 1, 1], (at + way * 2) * [s, 1, 1], (at + side * half[0]) * [s, 1, 1]], 1.5, 5), 'brass', 'metal', w, gloss=0.85, few=(9, 9))


def cowl_part():
    """The rolled collar of the cape: soft wool thrown in loose folds, with a brass clasp."""
    p = Part()

    def weigh(q, s=1):
        a = step(1268, 1345, q[:, 1]) * 0.6
        b, w = torso_weights(np.where(q[:, 1:2] > 1270, q * [0.6, 1, 1], q))
        neck = q[:, 1] > 1262
        b[neck] = [CHEST, NECK, 0, 0]
        w[neck] = np.stack([1 - a, a, 0 * a, 0 * a], 1)[neck]
        return b, w
    for prof, drop, wave, seed in (([(1212, 74), (1226, 80), (1250, 68), (1276, 46), (1296, 34), (1300, 22)], 14, 3.0, 5), ([(1254, 34), (1262, 56), (1288, 58), (1314, 46), (1326, 28), (1318, 12), (1298, 4)], 34, 6.0, 3), ([(1296, 26), (1310, 41), (1336, 40), (1354, 28), (1354, 12), (1330, 2)], 24, 5.0, 8)):
        net = Net(None, weigh, sheet=collar(prof, gap=0, drop=drop, points=0, wave=wave, seed=seed), tile=(8, 1.6), g=IRI)
        net.add(p, even(44), even(10), 'cape', 'wool', thin=((2, 2), (4, 4)), ao=lambda u, v: 0.45 + 0.55 * np.sin(np.pi * np.clip(v, 0.03, 0.97)) ** 0.7)
    at, way = np.array([4.0, 1222.0, 124.0]), np.array([0.03, 0.30, 0.95])
    put(p, lathe(at, way, [(0.1, -4), (21, -4), (22.5, -1), (22, 1.8), (19, 3.0), (17.5, 1.8), (12, 2.6), (6, 5.2), (0.1, 6.2)], 26), 'brass', 'metal', one(CHEST), gloss=0.85, few=(2, 2), hold=True)
    return p.done((1900, 700, 200))


def satchel_part():
    """A canvas courier bag. It hangs from its own bone on her left hip."""
    p = Part()
    at = np.array([-214.0, 835, -30])
    t = euler(0, -7, 6)
    W = one(SIDE)
    to = lambda q: np.asarray(q, float) @ t + at
    rng = np.random.default_rng(2)

    def bag(size, soft, sag, seg=6):
        q = slab([0, 0, 0], np.eye(3), size, soft, seg)
        # Canvas bulges in the middle and sags at the bottom.
        x, y, z = q[..., 0], q[..., 1], q[..., 2]
        full = np.cos(np.clip(y / size[1], -0.5, 0.5) * np.pi) * np.cos(np.clip(z / size[2], -0.5, 0.5) * np.pi * 0.9)
        q[..., 0] = x * (1 + sag * full) + 1.2 * np.sin(y * 0.09 + z * 0.05)
        q[..., 1] = y - 5 * np.cos(np.clip(z / size[2], -0.5, 0.5) * np.pi) * (y < 0)
        return q
    body = bag((58, 160, 196), 16, 0.30)
    mid = np.linspace(0, 1, 9)
    k = len(body) // 2
    body = np.concatenate([body[:k], body[k - 1] + (body[k] - body[k - 1]) * mid[1:-1, None, None], body[k:]])
    x, y, z = body[..., 0].copy(), body[..., 1], body[..., 2]
    body[..., 0] = x * (1 + 0.28 * np.cos(np.clip(y / 170, -0.5, 0.5) * np.pi) * np.cos(np.clip(z / 210, -0.5, 0.5) * np.pi))
    put(p, to(body), 'linen', 'cloth', W, few=(2, 2), tile=70)
    # The flap: over the top and two thirds down the outside.
    u, v = np.linspace(-1, 1, 15), np.linspace(0, 1, 16)
    U, V = np.meshgrid(u, v)
    path = spline([[30, 70, 0], [16, 88, 0], [-18, 90, 0], [-37, 72, 0], [-45, 20, 0], [-44, -30, 0], [-41, -48, 0]], 16)

    def flap(off, grow=0.0):
        z = U * (101 + grow)
        x, y = path[:, 0][:, None], path[:, 1][:, None]
        e = np.gradient(path, axis=0)
        n = unit(np.stack([-e[:, 1], e[:, 0]], 1))
        n = n * np.sign(n[:, 0] * -1 + n[:, 1])[:, None]
        round_ = 7 * step(0.80, 1.0, V) * np.abs(U) ** 4
        bulge = 1.5 * np.sin(U * 5 + V * 4) - 4 * np.abs(U) ** 3
        return np.stack([x + n[:, :1] * (off + bulge), y + n[:, 1:] * (off + bulge) + round_, z * np.ones_like(V)], -1)
    put(p, to(flap(2.5)), 'linen', 'cloth', W, closed=False, both=2.5, tile=70, few=(2, 2), ao=0.95, tone=1.06)
    edge = flap(2.0, 0.5)
    rim = np.concatenate([edge[:, 0], edge[-1, 1:-1], edge[::-1, -1]])
    put(p, tube(to(rim), 3.4, 6, 0.75), 'tan', 'leather', W, few=(2, 2), gloss=0.4)
    for z in (-58.0, 58.0):
        line = spline([[-34, 84, z], [-49, 58, z], [-54, 12, z], [-52, -34, z], [-46, -66, z]], 12)
        put(p, flat_strap(to(line), t[2], 11, 3.2), 'tan', 'leather', W, few=(2, 1), gloss=0.45)
        c = to([-57, -30, z])
        turn = np.linspace(0, 2 * np.pi, 17)[:-1]
        wide, tall = np.sign(np.cos(turn)) * np.abs(np.cos(turn)) ** 0.4 * 15, np.sign(np.sin(turn)) * np.abs(np.sin(turn)) ** 0.4 * 11
        ring_ = c + t[2] * wide[:, None] + t[1] * tall[:, None]
        o = unit(ring_ - c)
        put(p, np.stack([ring_ + o * np.cos(b) * 2.0 - t[0] * np.sin(b) * 2.0 for b in np.linspace(0, 2 * np.pi, 6)]), 'brass', 'metal', W, gloss=0.85, few=(3, 4), ao=0.95)
        put(p, tube([c - t[2] * 14, c - t[0] * 2, c + t[2] * 14], 1.7, 5), 'brass', 'metal', W, gloss=0.85, few=(9, 9))
    # A stamp on the flap: a teal wave in a ring.
    c = to([-51.0, 30, 0])
    put(p, lathe(c, -t[0], [(24, -1), (24, 1.0), (20.5, 1.0), (20.5, -1)], 24, t[1]), 'teal', 'cloth', W, few=(2, 3))
    s = np.linspace(-1, 1, 12)
    for h in (-6.0, 4.0):
        put(p, tube([c - t[0] * 0.4 + t[2] * a * 14 + t[1] * (h + 3.2 * np.sin(a * 6)) for a in s], 1.7, 5, 0.6), 'teal', 'cloth', W, few=(9, 2))
    for z in (-86.0, 86.0):
        a = [-112, 985, 30 - z * 0.05]
        line = spline([a, [-150, 962, -12 - z * 0.42], to([6, 78, z])], 12)
        put(p, flat_strap(line, np.array([0.2, 0, 1.0]), 12, 3.4), 'tan', 'leather', lambda q: mix_side(q), few=(2, 1), gloss=0.45)
        c = to([6, 80, z])
        q_ = np.linspace(0, 2 * np.pi, 15)[:-1]
        put(p, np.stack([c + t[2] * (np.cos(q_) * (11 + 2 * np.cos(b)))[:, None] + t[1] * (np.sin(q_) * (11 + 2 * np.cos(b)))[:, None] + t[0] * 2 * np.sin(b) for b in np.linspace(0, 2 * np.pi, 6)]), 'brass', 'metal', W, gloss=0.85, few=(3, 4))
    return p.done((2200, 800, 220))


def mix_side(q):
    a = step(985, 930, q[:, 1])
    return np.tile([HIPS, SIDE, 0, 0], (len(q), 1)), np.stack([1 - a, a, 0 * a, 0 * a], 1)


def flat_strap(line, side, half, thick):
    """Rings of a flat strip with soft edges."""
    line = np.asarray(line, float)
    way = unit(np.gradient(line, axis=0))
    side = unit(np.asarray(side, float) - way * (way @ np.asarray(side, float))[:, None])
    up = np.cross(way, side)
    shape = [(-half, -thick / 2), (-half, thick * 0.3), (-half * 0.86, thick / 2), (half * 0.86, thick / 2), (half, thick * 0.3), (half, -thick / 2)]
    return np.stack([line + side * a + up * b for a, b in shape], 1)


def spool_part():
    """The brass reel between her shoulders, wound with cream thread. It spins on its own bone."""
    p = Part()
    at = np.array([0, 1145.0, -158.0])
    W = one(SPOOL)
    r = 126.0
    back = np.array([0, 0, -1.0])
    wound = [(r * 0.80 + 3.4 * np.sin(h * 0.55) + 1.2 * np.sin(h * 1.7), h) for h in np.linspace(-27, 27, 19)]
    put(p, lathe(at, back, wound, 40), 'thread_cream', 'twill', W, tile=26, few=(3, 2), ao=np.linspace(0.75, 0.75, 19) + 0.2 * np.sin(np.linspace(0, np.pi, 19)))
    for q in (-1.0, 1.0):
        z = 30.0 * q
        prof = [(r * 0.76, z - 4), (r * 0.95, z - 4.5), (r * 0.985, z - 4), (r * 1.01, z - 1.5), (r * 1.01, z + 2.5), (r * 0.985, z + 5), (r * 0.95, z + 4.5), (r * 0.925, z + 2.6), (r * 0.84, z + 2.4), (r * 0.82, z + 4.0), (r * 0.79, z + 4.0), (r * 0.76, z + 1)]
        put(p, lathe(at, back, prof, 48), 'brass', 'metal', W, gloss=0.85, few=(2, 2), ao=0.95)
    for i in range(6):
        a = 2 * np.pi * i / 6
        d = np.array([np.cos(a), np.sin(a), 0])
        s = np.array([-d[1], d[0], 0])
        line = [at + d * k + back * 31 for k in (26, 34, 50, 74, 92, 101)]
        ring_ = tube(line, [11, 9, 7, 7, 9, 13], 10, 0.55, ends=False, hint=s)
        put(p, ring_, 'brass', 'metal', W, gloss=0.8, few=(2, 2), ao=0.95)
        put(p, lathe(at + d * r * 0.885 + back * 32, back, [(4.6, 0), (4.4, 1.8), (2.6, 3.4), (0.1, 3.8)], 10), 'brass', 'metal', W, gloss=0.9, few=(9, 3))
    put(p, lathe(at, back, [(r * 0.80, 23), (r * 0.4, 24), (0.1, 24)], 32), 'dark', 'wood', W, few=(1, 2), ao=0.35)
    put(p, lathe(at, back, [(34, 24), (35, 30), (35, 38), (32, 41), (27, 41.5), (26, 45), (22, 47), (13, 47.5), (12, 51), (9, 53), (0.1, 53.5)], 28), 'brass', 'metal', W, gloss=0.85, few=(2, 2), ao=0.95)
    for i in range(6):
        a = 2 * np.pi * (i + 0.5) / 6
        put(p, lathe(at + np.array([np.cos(a), np.sin(a), 0]) * 29.5 + back * 41, back, [(3.0, 0), (2.8, 1.6), (0.1, 2.2)], 8), 'brass', 'metal', W, gloss=0.9, few=(9, 3))
    peg = at + np.array([r * 0.62, 0, 0]) + back * 34
    put(p, lathe(peg, back, [(7, 0), (7, 3), (5, 4), (5, 10), (9.5, 12), (10, 20), (8, 25), (0.1, 26)], 16), 'tan', 'wood', W, gloss=0.4, few=(2, 2))
    loose = [at + np.array([np.cos(a) * r * 0.90, np.sin(a) * r * 0.90, -10 + 14 * np.sin(3 * a)]) for a in np.linspace(3.6, 5.6, 14)]
    put(p, tube(loose, 1.7, 5), 'thread_cream', 'twill', W, tile=12, few=(2, 2))
    # The leather cradle that carries it, tight to the jacket.
    q = slab(at + np.array([0, 0, 47]), np.eye(3), (118, 150, 30), 12, 5)
    q[..., 2] += 0.0016 * (q[..., 0] ** 2)
    put(p, q, 'hide', 'leather', one(CHEST), gloss=0.45, few=(2, 2), ao=0.8)
    return p.done((3300, 1200, 320))


def build():
    folk.BASE.update(IRI)
    shapes_kept = dict(folk.SHAPES)
    folk.SHAPES.clear()
    canvas = Canvas()
    out = {
        'iri_trunk': trunk_part(canvas), 'iri_skirt': skirt_part(canvas), 'iri_arms': arms_part(canvas), 'iri_legs': legs_part(), 'iri_boots': boots_part(canvas),
        'iri_cowl': cowl_part(), 'iri_satchel': satchel_part(), 'iri_spool': spool_part(), 'iri_hair': iri_hair.build(),
    }
    folk.BASE.update(folk_base)
    folk.SHAPES.update(shapes_kept)
    boxes = [layout.IRI_TORSO, layout.IRI_SLEEVE, layout.IRI_BOOT, layout.IRI_FOOT]
    return out, [(b, canvas.px[b[1]:b[1] + b[3], b[0]:b[0] + b[2]].copy()) for b in boxes]
