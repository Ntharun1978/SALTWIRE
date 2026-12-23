"""Clothes and bodies for townspeople. Every piece has the changes of shape `curve`, `girth`, `belly` and `broad`."""
import numpy as np
from sdf import *
from atlas import Canvas
from part import Part
from clothes import *
from garment import *
from hang import *
import layout
import shapes
from shapes import put, lathe, slab, tube, turn_to, one

BASE = dict(curve=0.5, girth=1.0, belly=0.0, broad=1.0)
SHAPES = {'curve': dict(curve=1.0), 'girth': dict(girth=1.25), 'belly': dict(belly=40.0), 'broad': dict(broad=1.18)}
LEAN = {'girth': SHAPES['girth']}
even = lambda n: np.linspace(0, 1, n + 1)


def anchor(field, a, y, lift=0.0, centre=-6.0):
    """A place on the clothes at angle `a` from the front, its outward direction, and how it moves with each change of shape."""
    def at(g):
        f = field({**BASE, **g}, False)
        way = np.array([[np.sin(a), 0, np.cos(a)]], np.float32)
        p, _ = march(f, np.array([[0, y, centre]], np.float32), way, 260.0, 40)
        n = slope(f, p, 1.2)
        return (p + n * lift)[0], n[0]
    p, n = at({})
    return p, n, {k: at(g)[0] - p for k, g in SHAPES.items()}


def strap(field, path, width, thick, closed=False, lift=1.0, seg=None, rough=0.0):
    """A band that lies on a field. The path holds (angle in degrees, height)."""
    pts = np.array(path, float)
    k = np.linspace(0, 1, len(pts))

    def sheet(u, v, g, fine):
        f = field({**BASE, **g}, False)
        a, y = np.radians(np.interp(u, k, pts[:, 0])), np.interp(u, k, pts[:, 1])
        e = 0.004
        da = np.radians(np.interp(np.minimum(u + e, 1), k, pts[:, 0]) - np.interp(np.maximum(u - e, 0), k, pts[:, 0])) * 120
        dy = np.interp(np.minimum(u + e, 1), k, pts[:, 1]) - np.interp(np.maximum(u - e, 0), k, pts[:, 1])
        size = np.maximum(np.hypot(da, dy), 1e-6)
        s = (v - 0.5) * width
        a, y = a - s * dy / size / 120, y + s * da / size
        start = np.stack([0 * a, y, 0 * a - 6], 1).astype(np.float32)
        way = np.stack([np.sin(a), 0 * a, np.cos(a)], 1).astype(np.float32)
        p, _ = march(f, start, way, 260.0, 30)
        rise = lift + thick * np.clip(1 - np.abs(2 * v - 1) ** 6, 0, 1)
        rise = rise + rough * np.sin(v * 13 + 2.0 * np.sin(u * 5)) * np.clip(1 - np.abs(2 * v - 1) ** 6, 0, 1)
        return p + way * rise[:, None]
    return sheet


def add_strap(part, field, path, width, thick, n, slot, kind='leather', across=5, weigh=torso_weights, **kw):
    v = {9: [0, 0.05, 0.18, 0.34, 0.5, 0.66, 0.82, 0.95, 1.0], 5: [0, 0.06, 0.5, 0.94, 1.0], 3: [0, 0.5, 1.0]}[across]
    net = Net(None, weigh, sheet=strap(field, path, width, thick, **kw), tile=(n * 0.4, width / 60.0), g=BASE)
    net.add(part, even(n), v, slot, kind, morphs=SHAPES, gloss=0.45, ao=lambda u, w: 0.62 + 0.38 * np.clip(np.minimum(w, 1 - w) * 12, 0, 1), thin=((1, 2), (2, 3)))


def buttons(part, field, spots, r=8.0, slot='metal', kind='metal'):
    for a, y in spots:
        p, n, m = anchor(field, a, y, 1.2)
        put(part, lathe(p, n, [(r, 0), (r, 1.6), (r * 0.80, 2.6), (r * 0.66, 2.0), (0.01, 1.8)], 8), slot, kind, torso_weights, tile=20, gloss=0.8, moves=m, few=(4, 2))


def trunks(out, canvas):
    for kind in ('thin', 'thick'):
        net = trunk_net(kind)
        net.g = BASE
        # Only one shirt is tucked in, so rows stop at the belt; hems hang from there.
        us, vs = even(24), even(len(TOPS) - 1)
        p = Part()
        net.add(p, us, vs, 'top', 'cloth', morphs=SHAPES, thin=((2, 2), (4, 4)))
        out['trunk_' + kind] = p.done((0.50, 0.17, 0.05))
        net.bake(canvas, even(48), even(2 * (len(TOPS) - 1)))
    thick = trunk(13.0, THICK_FOLDS)
    p = Part()
    add_strap(p, thick, [[0, 1296], [0, 1250], [0, 1200], [0, 1150], [0, 1100], [0, 1050], [0, 1000], [0, 948]], 30, 2.6, 10, 'trim', 'cloth', lift=0.6)
    buttons(p, thick, [(0.11, y) for y in (1210, 1145, 1080, 1015)], 9.0)
    out['front_buttons'] = p.done((0.50, 0.17, 0.05))
    thin = trunk(6.5, THIN_FOLDS)
    p = Part()
    add_strap(p, thin, [[0, 1290], [0, 1260], [0, 1200], [0, 1140], [0, 1080], [0, 1020], [0, 960]], 24, 1.4, 9, 'top', 'cloth', lift=0.4)
    buttons(p, thin, [(0.0, y) for y in (1262, 1198, 1134, 1070, 1006)], 5.0, 'button', 'plain')
    out['front_shirt'] = p.done((0.45, 0.17, 0.05))


def arms(out, canvas):
    kinds = {
        'long': dict(ts=LONG_T, cuff=26.0, end=440.0),
        'short': dict(ts=SHORT_T, cuff=15.0, end=150.0, ease=12.0),
        'rolled': dict(ts=ROLL_T, cuff=1.0, end=203.0, ease=10.0),
    }
    for name, kw in kinds.items():
        for s, tag in ((-1, 'l'), (1, 'r')):
            ts = kw['ts']
            net = sleeve_net(layout.SLEEVE if name == 'long' else None, **kw)
            net.g = BASE
            n = len(ts)
            vs = np.linspace(0, 1, n)
            # Where a shorter sleeve lies on the texture of the long one.
            if name != 'long':
                long = sleeve_net(layout.SLEEVE, LONG_T).place
                net.place = long
                real = long.place
                at = np.interp(ts, LONG_T, np.linspace(0, 1, len(LONG_T)))
                net.place = type('Shift', (), {'place': staticmethod(lambda u, v, at=at, vs=vs, real=real: real(u, np.interp(v, vs, at)))})()
            p = Part()
            cut = int(np.argmin(np.abs(np.array(ts) - (kw['end'] - kw['cuff'])))) if name != 'rolled' else n - 1
            net.add(p, even(14), vs[:cut + 1], 'top', 'cloth', s, SHAPES, thin=((2, 2), (4, 3)))
            if name != 'rolled':
                net.add(p, even(14), vs[cut:], 'cuff', 'cloth', s, SHAPES, thin=((1, 2), (2, 3)))
                end(p, net, s, 'cuff')
            else:
                roll(p, s)
            out['sleeve_%s_%s' % (name, tag)] = p.done((0.80, 0.26, 0.08) if name == 'short' else (0.42, 0.14, 0.04))
            if name == 'long':
                if s == 1:
                    net.bake(canvas, even(28), even(2 * (n - 1)))
                q = Part()
                skin = bare_arm_net(np.linspace(118, 452, 10))
                skin.g = BASE
                skin.add(q, even(12), even(9), 'skin', 'skin', s, SHAPES, gloss=0.38, extra=0.18, thin=((2, 2), (4, 3)))
                out['bare_arm_' + tag] = q.done((0.62, 0.21, 0.07))


def end(p, net, s, slot, reach=22.0, dark=0.35):
    """The inside of an open end, so that sleeves are not hollow shells."""
    us = even(14)

    def rows(g):
        a, n = net.at(us, np.ones(15), g)
        b = Figure(**{**BASE, **g})
        mid = a[:-1].mean(0)
        return np.stack([a, a + (mid - a) * 0.10, a + (mid - a) * 0.16 - ALONG * reach])
    base = rows({})
    flip = np.array([s, 1, 1.0])
    moves = {k: rows(g) * flip for k, g in SHAPES.items()}
    put(p, base * flip, slot, 'cloth', lambda q: arm_weights(q, s), closed=False, ao=np.array([0.8, 0.7, dark]), moves=moves, few=(1, 2))


def roll(p, s):
    """A sleeve rolled up above the elbow: three turns of cloth."""
    us = even(14)

    def rows(g):
        g = {**BASE, **g}
        body = Figure(**g)
        a = us * 2 * np.pi
        out = []
        for t, r in [(196, 10), (194, 15), (201, 18.5), (212, 18), (217, 15.5), (219, 18), (230, 18.5), (239, 16), (241, 9), (232, 2)]:
            way = np.cos(a)[:, None] * OUT + np.sin(a)[:, None] * np.array([0, 0, 1.0])
            tt = t + 3.0 * np.sin(a * 2 + t * 0.4) + 2.0 * np.sin(a * 5 + t)
            start = ARM_AT(body.broad) + ALONG * tt[:, None]
            q, _ = march(body.arm, start.astype(np.float32), way.astype(np.float32), 90.0, 26)
            out.append(q + way * (r + 1.2 * np.sin(a * 3 + t * 0.7))[:, None])
        return np.stack(out)
    flip = np.array([s, 1, 1.0])
    put(p, rows({}) * flip, 'cuff', 'cloth', lambda q: arm_weights(q, s), closed=False, moves={k: rows(g) * flip for k, g in SHAPES.items()}, ao=np.array([0.7, 0.85, 1, 1, 0.75, 0.95, 1, 0.9, 0.6, 0.3]), few=(2, 2))


def ends(p):
    """The hems of trousers keep their round edge."""
    return 1 + 8.0 * step(0.135, 0.105, p[:, 1])


def legs(out, canvas):
    p = Part()
    net = seat_net(layout.SEAT)
    net.g = BASE
    net.add(p, even(24), even(len(SEAT_Y) - 1), 'legs', 'twill', 1, SHAPES, thin=((2, 2), (4, 4)))
    net.bake(canvas, even(48), even(2 * (len(SEAT_Y) - 1)))
    net = leg_net(layout.LEG)
    net.g = BASE
    n = len(LEG_Y)
    # The lowest rows of narrow trousers are only needed without tall boots.
    full, short = Part(), Part()
    tight = leg_net(layout.LEG, table=([90, 345, 386, 410, 455, 700], [1.0, 1.0, 1.0, 15.0, 11.0, 9.0]))
    tight.g = BASE
    for q in (full, short):
        for s in (-1, 1):
            vs = np.linspace(0, 1, n) if q is full else np.linspace(0, 1, n)[:np.searchsorted(-np.array(LEG_Y), -300) + 1]
            (net if q is full else tight).add(q, even(16), vs, 'legs', 'twill', s, SHAPES, thin=((2, 2), (4, 4)))
    net.bake(canvas, even(32), even(2 * (n - 1)))
    out['seat'], out['trousers'], out['breeches'] = p.done((0.50, 0.17, 0.05)), full.done((0.38, 0.125, 0.04), care=ends), short.done((0.44, 0.13, 0.04), care=lambda p: 1 + 20.0 * bell(p[:, 1], 0.399, 0.022))
    p = Part()
    f = lambda g, fine: (lambda q, b=Figure(**g): b.leg(q) - 1.5)
    ys = [520, 470, 440, 400, 350, 300, 240, 180, 120, 80]
    shin = Net(None, leg_weights, f, around_leg(ys), tile=(5, 6), g=BASE, around=bulk)
    for s in (-1, 1):
        shin.add(p, even(10), even(9), 'stocking', 'wool', s, LEAN, thin=((2, 2), (4, 2)))
    out['shins'] = p.done((0.40, 0.14, 0.05))


def boots(out, canvas):
    for name, top in (('boots', 175.0), ('boots_tall', 385.0)):
        p = Part()
        tall = top > 200
        kw = dict(thick=5.0 if not tall else 11.0, tall=tall)
        shaft = shaft_net(layout.SHAFT, top, **kw)
        foot = foot_net(layout.FOOT, top=top, **kw)
        shaft.g = foot.g = BASE
        for s in (-1, 1):
            shaft.add(p, even(12), even(9), 'boot', 'leather', s, LEAN if tall else None, gloss=0.5, thin=((2, 2), (3, 3)))
            foot.add(p, even(14), even(len(FOOT_Z) - 1), 'boot', 'leather', s, gloss=0.5, thin=((2, 2), (5, 3)))
            put(p, sole_rows(seg=22) * [s, 1, 1], 'sole', 'leather', lambda q, s=s: foot_weights(q, s), gloss=0.15, tile=50, few=(2, 2))
            rim(p, top, s, kw)
            if not tall:
                laces(p, s, boot_field(top, **kw)(BASE, False))
        if not tall:
            shaft.bake(canvas, even(24), even(18))
            foot.bake(canvas, even(28), even(2 * (len(FOOT_Z) - 1)))
        out[name] = p.done((0.36, 0.11, 0.035))


def rim(p, top, s, kw):
    f = boot_field(top, **kw)(BASE, False)
    a = even(12) * 2 * np.pi
    way = np.stack([np.sin(a), 0 * a, np.cos(a)], 1).astype(np.float32)
    start = np.tile(np.array([LEG_X, top, -4], np.float32), (13, 1))
    q, t = march(f, start, way, 78.0, 30)
    rows = np.stack([q, q + [0, 2.5, 0] - way * 1.5, q - way * 4.5 + [0, 1, 0], q - way * 6 - [0, 30, 0]]) * [s, 1, 1]
    put(p, rows, 'boot', 'leather', lambda q_: boot_weights(q_, s), closed=False, ao=np.array([1, 1, 0.7, 0.25]), gloss=0.4, few=(1, 2))


def laces(p, s, f, steps=((66, 92), (52, 104), (40, 118)), half=11.0, slot='lace', seg=5):
    """Crossed laces on the instep, each a short cord pressed onto the leather. Trousers cover the rest of them."""
    def on(x, z, y, lift):
        # From above on the foot, from the front on the shaft.
        w = np.array([[0, 0.75, 0.66]] if y < 108 else [[0, 0.25, 0.97]], np.float32)
        o = np.array([[LEG_X + x, y - 70 * w[0, 1], z - 70 * w[0, 2]]], np.float32)
        q, _ = march(f, o, w / np.linalg.norm(w), 130.0, 30)
        return q[0] + slope(f, q, 1.0)[0] * lift
    marks = [(z, y) for z, y in steps]
    for i in range(len(marks) - 1):
        for k in (-1, 1):
            a, b = on(k * half, *marks[i], 0.5), on(-k * half, *marks[i + 1], 0.5)
            m = on(0, (marks[i][0] + marks[i + 1][0]) / 2, (marks[i][1] + marks[i + 1][1]) / 2, 2.0 + 0.8 * k)
            put(p, tube([a, m, b], [1.9, 1.9, 1.9], seg, ends=False) * [s, 1, 1], slot, 'plain', lambda q: foot_weights(q, s), few=(9, 9), ao=0.9)


HEMS = {
    # top, low, flare (side, front, back), ease, front gap, depth of folds, seed, count, dip, share, columns
    'shirt': (996, 826, (18, 16, 22), 24, 0, 5, 3, 11, 0, 0.6, 34),
    'jacket': (996, 792, (30, 22, 32), 21, 1.6, 7, 4, 11, 10, 0.7, 36),
    'tunic': (1000, 668, (52, 46, 60), 13, 0, 15, 5, 15, 0, 0.95, 42),
    'coat': (1000, 415, (92, 62, 104), 26, 2.0, 14, 6, 15, 20, 0.97, 48),
    'dress': (1000, 240, (104, 96, 116), 10, 0, 34, 7, 17, 0, 0.8, 52),
}


def hem_weights(share, split=75):
    return skirt_weights(share, 920, 740, 0.35, (575, 455), split)


def hems(out, canvas):
    for name, (top, low, flare, ease, gap, folds, seed, count, dip, share, cols) in HEMS.items():
        fn = hang(top, low, flare, ease, gap, folds, seed, count, dip)
        # An open coat parts with the legs.
        split = 30 if name == 'coat' else 75
        net = Net(layout.SKIRT, hem_weights(share, split), sheet=fn, tile=(14, (top - low) / 75.0), g=BASE, turn=-1)
        rows = {'shirt': 4, 'jacket': 5, 'tunic': 7, 'coat': 10, 'dress': 11}[name]
        vs = np.concatenate([even(rows)[:-1], [1 - 7.0 / (top - low), 1.0]])
        p = Part()
        shade = lambda u, v, d=folds: 1 - 0.10 * v
        net.add(p, even(cols), vs, 'top', 'cloth', 1, SHAPES, both=5.0, ao=shade, thin=((2, 2), (4, 4)))
        lip(p, net, cols, share, split)
        out['hem_' + name] = p.done((0.27, 0.095, 0.035), care=lambda q, y=low: 1 + 8.0 * step((y + 34) / 1000, (y + 8) / 1000, q[:, 1]))
        if name == 'coat':
            net.bake(canvas, even(96), even(24))


def lip(p, net, cols, share, split=75, thick=5.0):
    """Closes the lower edge, so that the cloth has a thickness."""
    u = even(cols)

    def rows(g):
        a, n = net.at(u, np.ones(cols + 1), g)
        return np.stack([a, a - [0, 1.5, 0] - n * thick * 0.5, a - n * thick])
    put(p, rows({}), 'top', 'cloth', hem_weights(share, split), closed=False, moves={k: rows(g) for k, g in SHAPES.items()}, ao=np.array([0.95, 0.75, 0.5]), few=(1, 2))


def shoulder_strap(p, field, s, width=17.0, thick=2.0, lift=2.0, n=19):
    """A flat strap from the bib over the shoulder, close to the neck, and down to the back of the waist."""
    z = np.array([92, 60, 20, -20, -52, -76], np.float32)
    x = np.array([58, 72, 84, 85, 82, 76], np.float32)

    def rows(g):
        f = field({**BASE, **g}, False)

        def level(places):
            a = np.radians([q[0] for q in places])
            y = np.array([q[1] for q in places])
            return march(f, np.stack([0 * a, y, 0 * a - 6], 1).astype(np.float32), np.stack([np.sin(a), 0 * a, np.cos(a)], 1).astype(np.float32), 260.0, 30)[0]
        way = np.stack([0 * z, 0 * z + 1.0, z * 0.012], 1).astype(np.float32)
        top = march(f, np.stack([s * x, 0 * z + 1200.0, z * 0.5], 1).astype(np.float32), way / np.linalg.norm(way, axis=1, keepdims=True), 190.0, 40)[0]
        line = shapes.spline(np.concatenate([level([[s * 25, 1158], [s * 25, 1190]]), top, level([[s * 160, 1140], [s * 171, 1070], [s * 179, 992]])]), n).astype(np.float32)
        line = line - slope(f, line, 1.0) * f(line)[:, None]
        out = slope(f, line, 6.0)
        t = np.gradient(line, axis=0)
        side = np.cross(t, out)
        side /= np.linalg.norm(side, axis=1, keepdims=True)
        edge = []
        for v, up in ((-0.5, 0.0), (0.0, thick), (0.5, 0.0)):
            q = (line + side * v * width).astype(np.float32)
            edge.append(q + out * (lift + up - f(q)[:, None]))
        return np.stack(edge, 1)
    put(p, rows({}), 'apron', 'twill', torso_weights, closed=False, moves={k: rows(g) for k, g in SHAPES.items()}, ao=0.9, few=(2, 2), hold=True)


def aprons(out):
    for name, low, ease, over in (('short', 545, 15, 8), ('long', 372, 16, 92)):
        p = Part()
        net = Net(None, lambda q, s=1: blend(q), sheet=apron(low, ease, over), tile=(8, (1172 - low) / 75.0), g=BASE, turn=-1)
        rows = np.concatenate([np.linspace(0, 0.25, 6), np.linspace(0.30, 0.985, 9), [1.0]])
        net.add(p, even(18), rows, 'apron', 'twill', 1, SHAPES, both=2.5, thin=((2, 2), (4, 3)))
        f = trunk(6.5 + ease - 9, THIN_FOLDS)
        for s in (-1, 1):
            shoulder_strap(p, f, s)
        add_strap(p, f, [[70, 985], [100, 987], [140, 985], [178, 984]], 14, 1.8, 6, 'apron', 'twill', 3, lift=6.0)
        add_strap(p, f, [[-70, 985], [-100, 987], [-140, 985], [-178, 984]], 14, 1.8, 6, 'apron', 'twill', 3, lift=6.0)
        a, n, m = anchor(f, np.pi, 984, 9.0)
        for k in (-1, 1):
            put(p, tube(shapes.spline([a, a + [k * 34, 14, -8], a + [k * 52, -6, -8], a + [k * 26, -16, -6], a], 8), 7, 5, 0.3, ends=False, hint=(0, 1, 0)), 'apron', 'twill', torso_weights, moves=m, few=(9, 9))
            put(p, tube([a, a + [k * 14, -60, -10], a + [k * 24, -150, -14]], [6, 8, 9], 5, 0.25, hint=(1, 0, 0)), 'apron', 'twill', torso_weights, moves=m, few=(9, 9))
        out['apron_' + name] = p.done((0.28, 0.10, 0.035))


def blend(p):
    """The bib follows the trunk, the lower part the thighs."""
    b1, w1 = torso_weights(p)
    b2, w2 = skirt_weights(0.94, 900, 690)(p)
    low = p[:, 1] < 880
    b1[low], w1[low] = b2[low], w2[low]
    return b1, w1


def necks(out):
    shapes_n = {k: SHAPES[k] for k in ('curve', 'girth')}

    def one_collar(name, profile, cols, slot, kind, both, **kw):
        p = Part()
        # A collar that turns over ends on its outer side, a plain band begins there.
        net = Net(None, torso_weights, sheet=collar(profile, **kw), tile=(6, 1.2), g=BASE, turn=-1 if both else 1)
        rows = len(profile) - 1 if both is None else 2 * (len(profile) - 1)
        net.add(p, even(cols), even(rows), slot, kind, 1, shapes_n, both=both or False, thin=((2, 2), (3, 4)), ao=lambda u, v: 0.72 + 0.28 * np.sin(np.pi * np.clip(v, 0.05, 0.95)))
        out[name] = p.done((0.45, 0.14, 0.05))
    one_collar('collar_shirt', [(1300, 10), (1322, 6), (1342, 6), (1340, 11), (1320, 16), (1298, 23)], 26, 'top', 'cloth', 1.8, gap=9, drop=24, points=14)
    one_collar('collar_coat', [(1300, 15), (1326, 10), (1348, 11), (1350, 17), (1326, 26), (1292, 40)], 26, 'collar', 'cloth', 4.0, gap=10, drop=46, points=30)
    one_collar('collar_knit', [(1296, 14), (1312, 15), (1330, 13), (1344, 9), (1343, 3), (1326, 0)], 26, 'collar', 'wool', None, gap=0, drop=14, points=0)
    one_collar('collar_band', [(1286, 16), (1306, 11), (1322, 8), (1324, 4), (1306, 2)], 24, 'collar', 'cloth', None, gap=0, drop=26, points=0)
    p = Part()
    for k, (prof, seed) in enumerate([([(1270, 24), (1281, 47), (1301, 54), (1318, 43), (1322, 24), (1312, 10)], 3), ([(1296, 22), (1310, 38), (1332, 40), (1348, 26), (1346, 12), (1330, 4)], 9)]):
        net = Net(None, torso_weights, sheet=collar(prof, gap=0, drop=[34, 22][k], points=0, wave=4.5, seed=seed), tile=(7, 1.6), g=BASE)
        net.add(p, even(30), even(7), 'scarf', 'wool', 1, shapes_n, thin=((2, 2), (3, 3)), ao=lambda u, v: 0.5 + 0.5 * np.sin(np.pi * np.clip(v, 0.03, 0.97)) ** 0.7)
    f = trunk(16.0, THICK_FOLDS)
    for tag, last, wide in (('', 1010, 50), ('_long', 880, 50)):
        q = Part()
        y = np.linspace(1262, last, 12)
        for side, start in ((26, 0), (12, 14)):
            path = [[side + 5 * np.sin(i * 0.5) * (1 if tag else 0.6), h - start * 2] for i, h in enumerate(y)]
            add_strap(q, f, path, wide, 6.5, 14, 'scarf', 'wool', 9, lift=6.0 + start * 0.5, rough=2.6)
        for i in range(9):
            a, n, m = anchor(f, np.radians(26 + (i - 4) * 2.9), last - 2, 8.0)
            put(q, tube([a, a + [0.6 * (i - 4), -12, 1], a + [1.2 * (i - 4), -24, -1]], [2.6, 2.2, 1.4], 4, hint=(1, 0, 0)), 'scarf', 'wool', torso_weights, moves=m, few=(9, 9))
        if tag:
            for y_ in (1170, 1085, 1040, 940):
                a, n, m = anchor(f, np.radians(26), y_, 12.0)
                # A tight knot: one fat turn across the scarf.
                x = np.linspace(-1, 1, 9)
                bow = np.sqrt(np.maximum(1 - x ** 2, 0))
                for tilt, size, out_, up in ((0.16, 21.0, 8.0, 0.0),):
                    line = np.stack([a[0] + 27 * x, a[1] + up + 27 * x * tilt, a[2] - 8 + out_ + 7 * bow], 1)
                    put(q, tube(line, size * (0.55 + 0.45 * bow), 9, 0.7, hint=(0, 1, 0)), 'scarf', 'wool', torso_weights, moves=m, few=(3, 2))
        out['scarf_end' + tag] = q.done((0.31, 0.11, 0.035))
    out['scarf'] = p.done((0.38, 0.13, 0.045))


def badge(out):
    """A felt fish sewn on a coat."""
    a, n, m = anchor(trunk(13.0, THICK_FOLDS), np.radians(-36), 1105, 0.5)
    side = np.cross([0, 1.0, 0], n)
    t = np.linspace(0, 1, 13)
    top = np.interp(t, [0, 0.08, 0.3, 0.55, 0.72, 0.8, 1.0], [1, 8, 15, 13, 5, 6, 17])
    ring = np.concatenate([np.stack([t * 78 - 39, top], 1), np.stack([t[::-1] * 78 - 39, -top[::-1]], 1)])
    at = lambda k, h: a + side * ring[:, :1] * k + np.array([0, 1.0, 0]) * ring[:, 1:] * k + n * h
    p = Part()
    put(p, np.stack([at(1, 0), at(0.98, 2.2), at(0.6, 3.6), at(0.0, 4.0)]), 'badge', 'wool', torso_weights, moves=m, few=(9, 2))
    e = a + side * -24 + np.array([0, 3.0, 0]) + n * 3.5
    put(p, lathe(e, n, [(3.4, 0), (3.0, 1.4), (0.01, 2.0)], 8), 'metal', 'metal', torso_weights, moves=m, few=(9, 9))
    out['badge_fish'] = p.done((0.60, 0.22, 0.08))


def belts(out):
    for name, field, lift in (('belt', trunk(6.5, THIN_FOLDS), 5.0), ('belt_over', trunk(13.0, THICK_FOLDS), 12.0)):
        p = Part()
        add_strap(p, field, [[a, 982] for a in range(-180, 181, 15)], 38, 3.4, 28, 'belt', lift=lift)
        a, n, m = anchor(field, 0.0, 982, lift + 5.0)
        frame = [[-21, -23], [21, -23], [21, 23], [-21, 23], [-21, -23]]
        t = np.linspace(0, 2 * np.pi, 21)[:-1]
        loop = np.stack([np.sign(np.cos(t)) * np.abs(np.cos(t)) ** 0.35 * 23, np.sign(np.sin(t)) * np.abs(np.sin(t)) ** 0.35 * 25, 0 * t], 1) + a
        ring = []
        for b in np.linspace(0, 2 * np.pi, 7):
            c = loop - a
            c = c / np.linalg.norm(c, axis=1, keepdims=True)
            ring.append(loop + c * np.cos(b) * 3.4 + np.array([0, 0, 1.0]) * np.sin(b) * 2.8)
        put(p, np.stack(ring), 'metal', 'metal', torso_weights, moves=m, gloss=0.8, few=(3, 5), ao=0.95)
        put(p, tube([a + [-22, 0, 1], a + [0, 0, 4], a + [24, 0, 3]], 2.4, 6), 'metal', 'metal', torso_weights, moves=m, gloss=0.8, few=(9, 9))
        out[name] = p.done((0.40, 0.14, 0.05))


def build():
    out, canvas = {}, Canvas()
    trunks(out, canvas)
    arms(out, canvas)
    legs(out, canvas)
    boots(out, canvas)
    hems(out, canvas)
    aprons(out)
    necks(out)
    belts(out)
    badge(out)
    boxes = [layout.SEAT, layout.SLEEVE, layout.THIN, layout.THICK, layout.LEG, layout.SHAFT, layout.FOOT, layout.SKIRT]
    return out, [(b, canvas.px[b[1]:b[1] + b[3], b[0]:b[0] + b[2]].copy()) for b in boxes]
