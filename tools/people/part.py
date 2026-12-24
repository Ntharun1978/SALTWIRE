"""One piece of a person: a mesh with smooth normals, texture places, bone weights and cheaper index lists.
Sculpting uses millimetres with z forwards. Everything stored here is in metres in the game's axes (forwards is -z)."""
import numpy as np

KINDS = dict(skin=0, cloth=1, wool=2, twill=3, leather=4, metal=5, hair=6, wood=7, eye=8, glow=9, plain=10, coil=11, strand=12)


def to_game(p):
    return np.asarray(p, np.float32) * np.array([0.001, 0.001, -0.001], np.float32)


class Part:
    """`slots` names the colours a look must supply. Each vertex holds the number of its slot and a tone that multiplies it."""

    def __init__(self):
        self.p, self.n, self.t, self.uv, self.uv2 = [], [], [], [], []
        self.ao, self.tone, self.slot, self.info = [], [], [], []
        self.bones, self.weights = [], []
        self.tris = [[], [], []]
        self.morphs = {}
        self.slots = []
        self.count = 0
        # Pieces that keep their own index lists when the part is made lighter, such as loose strands.
        self.held = []

    def slot_id(self, name):
        if name not in self.slots:
            self.slots.append(name)
        return self.slots.index(name)

    def add(self, p, tris, slot, kind, n=None, t=None, uv=None, uv2=None, ao=1.0, tone=1.0, gloss=0.2, glow=0.0, extra=0.5, weigh=None, lods=None, morphs=None, sign=1.0, hold=False):
        """`p` is (N, 3) in game metres. `weigh` turns points into (bones, weights). `lods` are two cheaper index lists."""
        p = np.asarray(p, np.float32)
        m = len(p)
        tris = np.asarray(tris, np.int32).reshape(-1, 3)
        if n is None:
            n = smooth(p, tris)
        if uv is None:
            uv = np.zeros((m, 2)) + FLAT
        if uv2 is None:
            uv2 = np.zeros((m, 2))
        if t is None:
            t = tangents(p, tris, n, uv2)
        full = lambda v, w=None: np.broadcast_to(np.asarray(v, np.float32), (m,) if w is None else (m, w)).copy()
        self.p.append(p)
        self.n.append(n)
        self.t.append(t if t.shape[1] == 4 else np.concatenate([t, np.full((m, 1), sign)], 1))
        self.uv.append(uv)
        self.uv2.append(uv2)
        self.ao.append(full(ao))
        tone = np.asarray(tone, np.float32)
        self.tone.append(full(tone[..., None] if tone.ndim == 1 and len(tone) == m and m != 3 else tone, 3))
        self.slot.append(np.full(m, self.slot_id(slot)))
        self.info.append(np.stack([np.full(m, KINDS[kind] / 15.0), full(gloss), full(glow), full(extra)], 1))
        b, w = weigh(p) if weigh is not None else (np.zeros((m, 4), int), np.tile([1.0, 0, 0, 0], (m, 1)))
        w = w / w.sum(1, keepdims=True)
        self.bones.append(b)
        self.weights.append(w)
        lods = [tris, tris] if lods is None else [np.asarray(q, np.int32).reshape(-1, 3) for q in lods]
        for k, q in enumerate([tris] + lods):
            self.tris[k].append(clean(p, q) + self.count)
        for name, d in (morphs or {}).items():
            self.morphs.setdefault(name, []).append((self.count, np.asarray(d, np.float32)))
        self.held.append(hold)
        self.count += m
        return slice(self.count - m, self.count)

    def done(self, goals=None, seams=False, care=None):
        """`goals` are the numbers of triangles wanted for the full part and its two cheaper versions, or shares of what may be lightened."""
        out = {k: np.concatenate(getattr(self, k)) for k in ['p', 'n', 't', 'uv', 'uv2', 'ao', 'tone', 'slot', 'info', 'bones', 'weights']}
        out['tris'] = [np.concatenate(q) if q else np.zeros((0, 3), int) for q in self.tris]
        out['morphs'] = {}
        for name, bits in self.morphs.items():
            d = np.zeros((self.count, 3), np.float32)
            for at, q in bits:
                d[at:at + len(q)] = q
            out['morphs'][name] = d
        out['slots'] = self.slots
        if goals is not None:
            from lighten import lighten
            stay = [np.concatenate([np.zeros((0, 3), int)] + [q for q, h in zip(self.tris[k], self.held) if h]) for k in range(3)]
            free = [q for q, h in zip(self.tris[0], self.held) if not h]
            if goals[0] < 2:
                goals = [int(k * sum(len(q) for q in free)) + len(t) for k, t in zip(goals, stay)]
            if free:
                got = lighten(out, np.concatenate(free), [max(g - len(s), 0) for g, s in zip(goals, stay)], seams, None if care is None else care(out['p']))
                # Strands come last: their soft edges mix with what is drawn before them.
                out['tris'] = [np.concatenate([b, a]) for a, b in zip(stay, got)]
        return trim(out)


def trim(d):
    """Drops the points no triangle uses."""
    used = np.zeros(len(d['p']), bool)
    for t in d['tris']:
        used[t.ravel()] = True
    to = np.cumsum(used) - 1
    for k in ['p', 'n', 't', 'uv', 'uv2', 'ao', 'tone', 'slot', 'info', 'bones', 'weights']:
        d[k] = d[k][used]
    d['morphs'] = {k: v[used] for k, v in d['morphs'].items()}
    d['tris'] = [to[t] for t in d['tris']]
    return d


FLAT = np.array([0.998, 0.998], np.float32)


def clean(p, tris):
    """Leaves out triangles without an area."""
    if len(tris) == 0:
        return tris
    a, b, c = p[tris[:, 0]], p[tris[:, 1]], p[tris[:, 2]]
    return tris[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-10]


def smooth(p, tris, weld=True):
    """Area-weighted normals. Vertices that share a place share a normal, so texture seams do not show."""
    face = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    n = np.zeros_like(p)
    for k in range(3):
        np.add.at(n, tris[:, k], face)
    if weld:
        _, same = np.unique(np.round(p * 20000).astype(np.int64), axis=0, return_inverse=True)
        same = same.reshape(-1)
        total = np.zeros((same.max() + 1, 3), np.float32)
        np.add.at(total, same, n)
        n = total[same]
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def tangents(p, tris, n, uv):
    """The direction in which u grows, with the handedness of v in the fourth number (as Godot wants it)."""
    a, b, c = tris[:, 0], tris[:, 1], tris[:, 2]
    e1, e2 = p[b] - p[a], p[c] - p[a]
    d1, d2 = uv[b] - uv[a], uv[c] - uv[a]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    r = np.where(np.abs(r) < 1e-12, 1e-12, r)[:, None]
    tu = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r
    tv = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / r
    size = np.linalg.norm(np.cross(e1, e2), axis=1, keepdims=True)
    tu = tu / np.maximum(np.linalg.norm(tu, axis=1, keepdims=True), 1e-9) * size
    tv = tv / np.maximum(np.linalg.norm(tv, axis=1, keepdims=True), 1e-9) * size
    u, v = np.zeros_like(p), np.zeros_like(p)
    for k in range(3):
        np.add.at(u, tris[:, k], tu)
        np.add.at(v, tris[:, k], tv)
    u = u - n * (u * n).sum(1, keepdims=True)
    lone = np.linalg.norm(u, axis=1) < 1e-12
    u[lone] = np.cross(n[lone], [0.1, 0.9, 0.3])
    u /= np.maximum(np.linalg.norm(u, axis=1, keepdims=True), 1e-12)
    # Godot builds the binormal as cross(normal, tangent) * w and expects it to point where v falls.
    w = np.where((np.cross(n, u) * v).sum(1) < 0, 1.0, -1.0)
    return np.concatenate([u, w[:, None]], 1).astype(np.float32)


def grid(rows, cols, keep_r=None, keep_c=None, flip=False, base=0):
    """Triangles of a rows x cols sheet, or of the kept lines of it. (along a row) x (to the next row) points out."""
    r = np.arange(rows) if keep_r is None else np.asarray(keep_r)
    c = np.arange(cols) if keep_c is None else np.asarray(keep_c)
    a = (r[:-1, None] * cols + c[None, :-1]).ravel()
    b = (r[:-1, None] * cols + c[None, 1:]).ravel()
    d = (r[1:, None] * cols + c[None, :-1]).ravel()
    e = (r[1:, None] * cols + c[None, 1:]).ravel()
    t = np.concatenate([np.stack([a, b, e], 1), np.stack([a, e, d], 1)])
    return (t[:, ::-1] if flip else t) + base


def thin(n, step):
    """Every `step`th line, always with the first and the last."""
    k = list(range(0, n, step))
    if k[-1] != n - 1:
        k[-1 if n - 1 - k[-1] < step / 2 and len(k) > 2 else len(k):] = [n - 1]
    return np.array(k)
