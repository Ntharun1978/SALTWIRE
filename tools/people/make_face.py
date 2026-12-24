"""Faces made of a real human head: skin, eyes, lashes, teeth and tongue as one piece that can blink, talk and show a mood.
Every movement is a change of shape called "do_..." that scripts/art/face_model.gd hands to the engine."""
import numpy as np
import human_net as net
import human_skin as skin
import iri_hair
import store
from part import Part, tangents, to_game
from people_bones import HEAD, NECK, CHEST, BUN
from sdf import step
from scipy.interpolate import PchipInterpolator

IRI_MIX = {'african': 0.62, 'caucasian': 0.22, 'asian': 0.16}
IRI = {
    'head/head-oval': 0.55, 'head/head-age-decr': 0.25, 'head/head-scale-horiz-decr': 0.28, 'head/head-fat-decr': 0.25, 'forehead/forehead-scale-vert-decr': 0.35,
    'chin/chin-width-decr': 0.55, 'chin/chin-jaw-drop-decr': 0.20, 'chin/chin-height-decr': 0.10,
    'mouth/mouth-upperlip-volume-decr': 0.35, 'mouth/mouth-lowerlip-volume-decr': 0.40, 'mouth/mouth-cupidsbow-incr': 0.35, 'mouth/mouth-scale-horiz-decr': 0.12,
    'nose/nose-width3-decr': 0.45, 'nose/nose-point-width-decr': 0.35, 'nose/nose-scale-horiz-decr': 0.25, 'nose/nose-volume-decr': 0.25, 'cheek/%s-cheek-bones-incr': 0.45,
    'eyes/%s-eye-scale-incr': 0.95, 'eyes/%s-eye-corner2-up': 0.35, 'neck/neck-scale-horiz-decr': 0.45, 'neck/neck-scale-depth-decr': 0.30,
}

def shape(recipe):
    """Both halves of the face for names with %s."""
    out = {}
    for k, w in recipe.items():
        out.update(net.sides(k, w) if '%s' in k else {k: w})
    return net.blend(out)


def hairline(p):
    """0 below the hairline, 1 above it, with a soft band between."""
    return iri_hair.above(p) / 0.17 + 0.52


def neck(p, slim=50.0, top=-22.0):
    """Below the collar the neck runs straight down, slim enough for any coat, and the shoulders are left out."""
    q = p.copy()
    d = step(top, top - 24, p[:, 1])
    axis = np.array([0, 0, -22.0])
    flat = (p - axis) * [1, 0, 1.0]
    r = np.maximum(np.linalg.norm(flat, axis=1), 1e-6)
    # What is left of the shoulders at the back goes too, or it would stand out behind a collar.
    d = np.maximum(d, step(56, 76, r) * step(top + 22, top + 4, p[:, 1]) * step(15, -15, p[:, 2]))
    want = np.minimum(r, slim + 0.10 * (r - slim))
    q += flat * ((want / r - 1) * d)[:, None]
    return q


def weigh(q):
    """Points in millimetres. The neck follows three bones, everything above it the head."""
    y, z = q[:, 1], q[:, 2]
    a = 1 - step(-55, 5, y - 0.10 * z)
    chest = a * step(-55, -98, y)
    b = np.zeros((len(q), 4), int)
    b[:, :3] = [HEAD, NECK, CHEST]
    return b, np.stack([1 - a, a - chest, chest, 0 * a], 1)


def layers(U, Q):
    """Moves the islands of the library's texture into one square: the face large, neck, ears' insides and mouth beside it."""
    import scipy.sparse as sp
    from scipy.sparse.csgraph import connected_components
    n = Q.max() + 1
    _, name = connected_components(sp.csr_matrix((np.ones(Q[:, 1:].size), (np.repeat(Q[:, 0], 3), Q[:, 1:].ravel())), (n, n)), False)
    out, of = np.zeros_like(U), name[Q[:, 0]]
    for i in np.unique(of):
        on = of == i
        lo, hi = U[on].reshape(-1, 2).min(0), U[on].reshape(-1, 2).max(0)
        if on.sum() > 1500:
            box = (0.0, 0.0, 0.745, 1.0)
        elif hi[1] < 0.2:
            box = (0.75, 0.34, 0.25, 0.24)
        elif hi[0] < 0.2:
            box = (0.75, 0.60, 0.12, 0.12)
        else:
            box = (0.75, 0.0, 0.25, 0.32)
        a = (U[on] - lo) / (hi - lo)
        a[..., 1] = 1 - a[..., 1]
        out[on] = np.array(box[:2]) + 0.004 + a * (np.array(box[2:]) - 0.008)
    return out


def hollow(mesh, p, n, rays=72, off=0.5):
    """The share of open sky over each point."""
    rng = np.random.default_rng(5)
    seen = np.zeros(len(p))
    for _ in range(rays):
        d = rng.normal(size=3)
        d = n + d / np.linalg.norm(d) * 0.98
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        seen += ~mesh.ray.intersects_any(p + n * off, d)
    return seen / rays


def corners(F, U):
    """Points that differ in their texture place are kept apart."""
    key = np.concatenate([F.reshape(-1, 1), np.round(U.reshape(-1, 2) * 1e5)], 1).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    f = inv.reshape(-1, 4)
    return F.reshape(-1)[first], U.reshape(-1, 2)[first], np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])


def lash_places():
    """For every lash point how far along the lid and how far out it lies, and whether it is a lower lash."""
    F, _ = net.faces('lash')
    near, count = {}, {}
    for f in F:
        for i in range(4):
            a, b = f[i], f[(i + 1) % 4]
            near.setdefault(a, set()).add(b)
            near.setdefault(b, set()).add(a)
            count[min(a, b), max(a, b)] = count.get((min(a, b), max(a, b)), 0) + 1
    rim, out, left = {}, {}, set(near)
    for (a, b), c in count.items():
        if c == 1:
            rim.setdefault(a, []).append(b)
            rim.setdefault(b, []).append(a)
    while left:
        piece, todo = set(), [next(iter(left))]
        while todo:
            a = todo.pop()
            if a not in piece:
                piece.add(a)
                todo += near[a]
        left -= piece
        ends = [a for a in piece if len(near[a]) == 2]
        paths = []
        for c in ends:
            for go in rim[c]:
                q = [c, go]
                while q[-1] not in ends:
                    q.append([x for x in rim[q[-1]] if x != q[-2]][0])
                paths.append(q)
        most = max(map(len, paths))
        root = min([q for q in paths if len(q) == most], key=lambda q: net.BASE[q, 2].mean())
        low = net.BASE[root, 1].mean() < 7.262
        far, along, todo = {a: 0 for a in root}, {a: i / (most - 1) for i, a in enumerate(root)}, list(root)
        while todo:
            a = todo.pop(0)
            for b in near[a]:
                if b not in far:
                    far[b], along[b] = far[a] + 1, along[a]
                    todo.append(b)
        top = max(far.values())
        out.update({a: (along[a], far[a] / top, low) for a in piece})
    return out


class Frame:
    """The net of one head as the game draws it: which faces are kept, where they lie on the texture, and how a shape becomes points.
    `place` turns net units into millimetres and `slim` is the radius of the neck inside a collar."""

    # Where the neck begins to grow slimmer, in millimetres.
    collar = -22.0

    def __init__(self, v, place=net.fit, slim=50.0):
        p0 = place(v)
        F, Q = net.faces('body')
        U = net.UV[Q]
        here = p0[F]
        keep = (here[:, :, 1] > -112).all(1) & ~((here[:, :, 1] < -30) & (np.hypot(here[:, :, 0], here[:, :, 2] + 22) > 105)).any(1)
        self.F, self.U, Q = F[keep], U[keep], Q[keep]
        self.P = layers(self.U, Q)
        self.count = len(p0)
        self.S, self.fine = net.halve(self.F, self.count)
        self.halves = np.concatenate([self.fine[:, [0, 1, 2]], self.fine[:, [0, 2, 3]]])
        self.at, self.uv, self.tri = corners(self.F, self.P)

    def skin(self, v, place=net.fit, slim=50.0):
        """All fine points and their normals. The first `count` are the points of the net itself."""
        q = self.S @ neck(place(v), slim, self.collar)
        return q, net.normals(q, self.fine)


def solid_of(frame, q):
    import trimesh
    return trimesh.Trimesh(q, frame.halves, process=False)


def sheet_of(frame, q, n, solid):
    ao, some = np.ones(len(q)), np.unique(frame.fine)
    ao[some] = hollow(solid, q[some], n[some], 48)
    cut = lambda A: np.concatenate([A[:, [0, 1, 2]], A[:, [0, 2, 3]]])
    return skin.Sheet(q, n, ao, frame.halves, cut(net.halve_places(frame.P)), cut(net.halve_places(frame.U)))


FLIP = np.array([1, 1, -1.0])


def ball_dirs(turns, rings):
    A, B = np.meshgrid(np.linspace(0, 2 * np.pi, turns + 1)[:-1], rings)
    return np.stack([np.sin(B) * np.cos(A), np.sin(B) * np.sin(A), np.cos(B)], -1).reshape(-1, 3)


def fill(part, frame, v, others, place=net.fit, slim=50.0, eye=(20, (0, 0.10, 0.20, 0.30, 0.42, 0.56, 0.72, 0.90, 1.12, 1.36)), far_lashes=True):
    """Puts skin, lashes, teeth, tongue and eyes into a part. `others` are further shapes of the same head,
    {(name of the change, name of the change of light): (net points, place, slim)}."""
    q, n = frame.skin(v, place, slim)
    solid = solid_of(frame, q)
    k = frame.count
    p, m, at = q[:k], n[:k], frame.at
    used = np.unique(frame.F)
    ao = np.ones(k)
    ao[used] = hollow(solid, p[used], m[used])
    moves = {}
    for (go, turn), (w, there, thin) in others.items():
        a, b = frame.skin(w, there, thin)
        moves[go], moves[turn] = to_game(a[:k] - p)[at], ((b[:k] - m) * FLIP)[at]
    lay = np.stack([np.arctan2(p[:, 0], p[:, 2] + 10) * 78 / 34.0, -p[:, 1] / 34.0], 1)
    tri, light = frame.tri[:, ::-1], (m * FLIP)[at].astype(np.float32)
    part.add(to_game(p)[at], tri, 'skin', 'skin', n=light, uv=frame.uv, uv2=lay[at], ao=ao[at], gloss=0.42, extra=step(98, 124, p[:, 1])[at], weigh=lambda _: weigh(p[at]), t=tangents(to_game(p)[at], tri, light, frame.uv), morphs=moves)
    head = lambda q: (np.tile([HEAD, 0, 0, 0], (len(q), 1)), np.tile([1.0, 0, 0, 0], (len(q), 1)))

    def loose(name, slot, kind, places=None, ao=None, **kw):
        G, _ = net.faces(name)
        ids, inv = np.unique(G, return_inverse=True)
        g = inv.reshape(-1, 4)
        t = np.concatenate([g[:, [2, 1, 0]], g[:, [3, 2, 0]]])
        t = np.concatenate([t, t[:, ::-1]]) if name == 'lash' else t
        q = place(v)[ids]
        m = net.normals(place(v), G)[ids]
        lods = [t if far_lashes else t[:0]] * 2 if name == 'lash' else None
        part.add(to_game(q), t, slot, kind, n=(m * FLIP).astype(np.float32), uv2=places(ids) if places else None, ao=ao(q), weigh=head, lods=lods,
                 morphs={go: to_game(there(w)[ids] - q) for (go, _), (w, there, _) in others.items()}, hold=name == 'lash', **kw)
    where = lash_places()
    loose('lash', 'lash', 'hair', lambda ids: np.array([[where[i][0] + (2.0 if where[i][2] else 0.0), where[i][1]] for i in ids]), ao=lambda q: 1.0)
    # The mouth is measured shut, so the light that reaches teeth and tongue when it opens is set by how far forwards they lie.
    inside = lambda q: 0.06 + 0.50 * step(62, 100, q[:, 2])
    loose('teeth', 'teeth', 'plain', gloss=0.8, ao=inside)
    loose('tongue', 'tongue', 'plain', gloss=0.7, ao=lambda q: 0.8 * inside(q))
    turns, rings = eye
    d = ball_dirs(turns, rings)
    # The clear front of the eye stands out a little, but keeps the plain sphere's directions for light, so that its glint is round.
    long = (1 + 0.035 * step(0.50, 0.15, np.repeat(rings, turns)))[:, None]
    g = np.array([[i * turns + j, (i + 1) * turns + j, (i + 1) * turns + (j + 1) % turns, i * turns + (j + 1) % turns] for i in range(len(rings) - 1) for j in range(turns)])
    t = np.concatenate([g[:, [2, 1, 0]], g[:, [3, 2, 0]]])
    balls = lambda w, there: [there(c[None])[0] + d * (r * np.linalg.norm(there(np.array([[1.0, 0, 0]])) - there(np.zeros((1, 3))))) * long for c, r in net.balls(w)]
    rest = balls(v, place)
    for i in (0, 1):
        moved = {go: to_game(balls(w, there)[i] - rest[i]) for (go, _), (w, there, _) in others.items() if go.startswith('who_')}
        part.add(to_game(rest[i]), t, 'iris', 'eye', n=(d * FLIP).astype(np.float32), uv2=d[:, :2], ao=hollow(solid, rest[i], d, 60, 0.35), gloss=0.9, weigh=head, morphs=moved)
    return solid, q, n


def care(q):
    """Where the net may not be thinned as much: eyes, nose and mouth."""
    q = q * [1000, 1000, -1000.0]
    return 1 + 5.0 * step(30, 55, q[:, 2]) * step(20, 36, q[:, 1]) * step(160, 148, q[:, 1]) - 0.75 * np.maximum(step(182, 196, q[:, 1]), step(-20, -40, q[:, 1]))


def at_rest(v, does):
    """Lips closed and their corners lifted a little."""
    return v + 0.24 * does['smile'] + 0.26 * does['press'] + 0.05 * does['up']


def puff(part, solid):
    at = iri_hair.root(iri_hair.Skull(solid)) + iri_hair.KNOT * 45
    iri_hair.puff(part, at, np.array([54.0, 49.0, 54.0]), iri_hair.turn_to(iri_hair.KNOT), iri_hair.one(BUN))


def build():
    does = net.moves(IRI_MIX)
    v = at_rest(net.BASE + net.blend(net.person(IRI_MIX)) + shape(IRI), does)
    frame, part = Frame(v), Part()
    solid, q, n = fill(part, frame, v, {('do_' + k, 'turn_' + k): (v + d, net.fit, 50.0) for k, d in does.items()})
    puff(part, solid)
    eye = net.fit(net.balls(v)[0][0])
    a, b = skin.paint(sheet_of(frame, q, n, solid), eye, hairline, skin.brows(eye, many=470, thick=4.0, long=40.0, arch=3.6, tail=17.0))
    for name, px in {'iri_skin_a.png': a, 'iri_skin_b.png': b, 'coils.png': iri_hair.coils()}.items():
        skin.save(px, store.OUT.parents[1] / 'assets/people' / name)
    return {'iri_face': part.done((9600, 3300, 950), True, care), 'iri_hair': iri_hair.build(solid)}, []
