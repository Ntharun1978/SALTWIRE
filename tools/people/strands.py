"""Hair as strands: shells that follow the scalp and tapered locks. The shader cuts each strand off where its own length ends."""
import numpy as np
from sdf import *
from head_shape import Head
from part import grid, to_game, tangents
from garment import keep
from people_bones import *

CENTRE = np.array([0, 150, -5], np.float32)
# Face changes that move the skull or the jaw.
CROWN = {'male': dict(male=1), 'child': dict(child=1), 'heavy': dict(heavy=1)}
JAW = {'male': dict(male=1), 'heavy': dict(heavy=1), 'jaw': dict(jaw=1), 'long': dict(long_face=1), 'old': dict(old=1)}
LINE = np.array([(0, 0.47), (0.5, 0.46), (0.85, 0.34), (1.10, 0.0), (1.28, -0.30), (1.50, -0.04), (1.80, -0.20), (2.3, -0.50), (3.1416, -0.60)])


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def aim(az, el):
    return np.stack([np.sin(az) * np.cos(el), np.sin(el) * np.ones_like(az), np.cos(az) * np.cos(el)], -1)


def hairline(az, raise_=0.0, line=LINE):
    from scipy.interpolate import PchipInterpolator
    a = np.abs((az + np.pi) % (2 * np.pi) - np.pi)
    return PchipInterpolator(line[:, 0], line[:, 1])(a) + raise_ * bell(a, 0.62, 0.32)


def slerp(a, b, t):
    dot = np.clip((a * b).sum(-1, keepdims=True), -0.9999, 0.9999)
    th = np.arccos(dot)
    return (np.sin((1 - t) * th) * a + np.sin(t * th) * b) / np.sin(th)


def on_head(d, head):
    s = d.shape
    d = unit(d).reshape(-1, 3).astype(np.float32)
    if hasattr(head, 'cast'):
        return head.cast(CENTRE, d).reshape(s)
    p, _ = march(head, np.tile(CENTRE, (len(d), 1)), d, 170.0, 40)
    return p.reshape(s)


class Hair:
    """Collects shells and locks for one style into a part."""

    def __init__(self, part, base=None, morphs=CROWN, weigh=None, slot='hair', head=None, line=LINE):
        self.part, self.slot = part, slot
        self.base = base or {}
        self.head = Head(False, **self.base) if head is None else head
        self.line = line
        self.others = {k: Head(False, **{**self.base, **g}) for k, g in morphs.items()}
        self.weigh = weigh or (lambda q: (np.tile([HEAD, 0, 0, 0], (len(q), 1)), np.tile([1.0, 0, 0, 0], (len(q), 1))))

    def shell(self, d, lift, cut, uv, tone=1.0, ao=0.8, gloss=0.35, thin=((2, 2), (3, 4)), both=False, lay=None, shapes=True):
        """A sheet along directions `d` (rows run along the strands). `lay` replaces the scalp by its own places."""
        r, c = d.shape[:2]
        put = lambda head: (on_head(d, head) if lay is None else lay(head)) + unit(d) * np.broadcast_to(np.asarray(lift), (r, c))[..., None]
        q = put(self.head)
        self._sheet(q, uv, cut, tone, ao, gloss, {k: put(h) - q for k, h in self.others.items()} if shapes else {}, thin, both, unit(d))

    def _sheet(self, q, uv, cut, tone, ao, gloss, moves, thin, both, look):
        from part import smooth
        r, c = q.shape[:2]
        p = to_game(q.reshape(-1, 3))
        g = grid(r, c)
        f = np.cross(p[g[:, 1]] - p[g[:, 0]], p[g[:, 2]] - p[g[:, 0]])
        w = to_game(look.reshape(-1, 3))
        flip = (f * w[g].mean(1)).sum() < 0
        turn = lambda t: t[:, ::-1] if flip else t
        g = turn(g)
        n = smooth(p, g)
        uv = uv.reshape(-1, 2)
        lods = [turn(grid(r, c, keep(r, a), keep(c, b))) for a, b in thin]
        full = lambda v: np.broadcast_to(np.asarray(v, np.float32), (r, c)).reshape(-1)
        two = lambda t: np.concatenate([t, t[:, ::-1]]) if both else t
        self.part.add(p, two(g), self.slot, 'hair', n=n, t=tangents(p, g, n, uv), uv2=uv, ao=full(ao), gloss=gloss, glow=full(cut), tone=full(tone), weigh=lambda _: self.weigh(q.reshape(-1, 3)), lods=[two(t) for t in lods], morphs={k: to_game(m.reshape(-1, 3)) for k, m in moves.items()})

    def cap(self, knot, lift=5.0, layers=((0.0, 0.0), (2.5, 0.42)), cols=48, rows=10, raise_=0.0, tiles=5.0, span=(0, 2 * np.pi), fall=1.0, wisps=0.03, groove=0.8, low=0.0, stop=1.0, part_side=0):
        """Hair drawn from the hairline to a knot, or lying from the crown to the hairline. With `part_side` only the hair of that
        side is drawn, out of a parting over the middle of the head."""
        az = np.linspace(*span, cols + 1)
        v = np.concatenate([[-wisps], np.linspace(0, 1, rows + 1) ** 1.15 * stop * 0.985])
        A, V = np.meshgrid(az, v)
        edge = aim(A, hairline(A, raise_, self.line) + low)
        if part_side:
            # Half of the columns follow the parting from the brow over the crown to the nape, the rest the hairline.
            u = np.linspace(0, 1, cols + 1)
            over = np.interp(u, [0, 0.45], [hairline(np.array([0.0]), 0.0, self.line)[0], np.pi - hairline(np.array([np.pi]), 0.0, self.line)[0]])
            round_ = np.interp(u, [0.45, 1], [np.pi, 0.0])
            line = np.where((u <= 0.45)[:, None], np.stack([0 * u + part_side * 0.012, np.sin(over), np.cos(over)], 1), aim(part_side * round_, hairline(round_, 0.0, self.line)))
            edge = np.broadcast_to(unit(line), edge.shape)
        k = unit(np.asarray(knot, float))
        d = slerp(edge, np.broadcast_to(k, edge.shape), V[..., None])
        root = self.head
        q = on_head(d, root)
        along = np.concatenate([np.zeros((1, cols + 1)), np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=2), 0)])
        for i, (up, cut) in enumerate(layers):
            h = (lift * np.clip(V / 0.30, 0, 1) ** 0.7 + 0.7 + up * np.clip(V / 0.12, 0, 1)) + groove * lift / 5 * np.sin(A * 17 + 2 * np.sin(A * 3) + i) * step(0.05, 0.3, V) * step(1.0, 0.75, V)
            c = cut + (0.86 - cut) * step(0.085, -wisps, V) + 0.10 * np.sin(A * 23 + i * 2) * step(0.12, 0.02, V)
            uv = np.stack([A / (2 * np.pi) * tiles + 0.31 * i, along / 170.0 + 0.4 * i], -1)
            shade = 0.62 + 0.38 * step(0.0, 0.25, V)
            self.shell(d, h, np.clip(c, 0, 0.97), uv, ao=shade, thin=((2, 2), (4, 4)))

    def locks(self, path, out, width, cut0=0.12, cut1=0.88, tone=None, both=True, move=None, tiles=0.16, camber=0.22, ao=(0.55, 1.0), gloss=0.35, seed=1, slot=None, many=2, slim=False):
        """Strips of hair: path and out are (N, R, 3), width (N, R). Slim ones are flat across, at half the cost."""
        n, r = path.shape[:2]
        rng = np.random.default_rng(seed)
        way = unit(np.gradient(path, axis=1))
        side = unit(np.cross(way, out))
        up = unit(np.cross(side, way))
        q = path[:, :, None] + side[:, :, None] * (np.array([-0.5, 0, 0.5])[None, None, :, None] * width[..., None, None])
        q[:, :, 1] += up * (width * camber)[..., None]
        nn = unit(up[:, :, None] + side[:, :, None] * (np.array([-0.75, 0, 0.75])[None, None, :, None]))
        p = to_game(q.reshape(-1, 3))
        nn = to_game(unit(nn).reshape(-1, 3)) * 1000
        s = np.linspace(0, 1, r)
        u0 = rng.random(n)
        uv = np.zeros((n, r, 3, 2))
        uv[..., 0] = u0[:, None, None] + np.array([0, 0.5, 1.0]) * tiles
        size = np.concatenate([np.zeros((n, 1)), np.cumsum(np.linalg.norm(np.diff(path, axis=1), axis=2), 1)], 1)
        uv[..., 1] = (size / 170.0 + rng.random(n)[:, None])[:, :, None]
        cut = cut0 + (cut1 - cut0) * s ** 2.2
        cut = np.broadcast_to(cut[None, :, None], (n, r, 3)) + np.array([0.12, 0, 0.12])
        tone = np.ones(n) if tone is None else tone
        base = np.arange(n)[:, None] * r * 3

        def strips(rows, cols, who):
            g = grid(r, 3, rows, cols)
            t = (g[None] + base[who][:, :, None]).reshape(-1, 3)
            f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
            t = np.where(((f * nn[t].mean(1)).sum(1) < 0)[:, None], t[:, ::-1], t)
            return np.concatenate([t, t[:, ::-1]]) if both else t
        everyone = np.arange(n)
        near = strips(None, [0, 2] if slim else None, everyone)
        few = [strips(keep(r, 2), [0, 2], everyone), strips(keep(r, 3), [0, 2], everyone[::many])]
        t0 = strips(None, None, everyone)
        uv = uv.reshape(-1, 2)
        shade = np.broadcast_to((ao[0] + (ao[1] - ao[0]) * np.sin(np.pi * np.clip(s * 0.9 + 0.1, 0, 1)))[None, :, None], (n, r, 3)).reshape(-1)
        moves = {}
        for k in self.others:
            m = move[k] if move is not None else np.zeros((n, 3))
            moves[k] = to_game(np.broadcast_to(m[:, None, None], (n, r, 3, 3)).reshape(-1, 3))
        self.part.add(p, near, slot or self.slot, 'hair', n=nn.astype(np.float32), t=tangents(p, t0, nn.astype(np.float32), uv), uv2=uv, ao=shade, gloss=gloss, glow=np.clip(cut, 0, 0.97).reshape(-1),
                      tone=np.repeat(tone, r * 3), weigh=lambda _: self.weigh(q.reshape(-1, 3)), lods=few, morphs=moves, hold=True)

    def shift(self, d):
        """How the scalp under each root moves with the face changes."""
        q = on_head(d, self.head)
        return {k: on_head(d, h) - q for k, h in self.others.items()}


def spread(n, low=-0.6, high=1.0, seed=0):
    """Even directions over a cap of the head."""
    i = np.arange(n) + 0.5
    h = high - (high - low) * i / n
    a = i * 2.39996 + seed
    r = np.sqrt(np.maximum(1 - h * h, 0))
    return np.stack([np.sin(a) * r, h, np.cos(a) * r], 1)


def above_line(d, margin=0.0, raise_=0.0):
    az, el = np.arctan2(d[:, 0], d[:, 2]), np.arcsin(np.clip(d[:, 1], -1, 1))
    return el > hairline(az, raise_) + margin
