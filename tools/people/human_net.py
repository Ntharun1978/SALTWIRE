"""A real human head as a net of points. It comes from MakeHuman (CC0, see human/LICENSE.md): one net for every sex, age and
descent, whose changes of shape are measured on real people. Points here are in millimetres in the head's frame: y up from the
head bone, z forwards."""
import pathlib
import numpy as np
import scipy.sparse as sp

HERE = pathlib.Path(__file__).resolve().parent / 'human'
_S = dict(np.load(HERE / 'human.npz'))
_AT = {str(n): i for i, n in enumerate(_S['names'])}
BASE = _S['v'].astype(np.float64)
UV = _S['vt'].astype(np.float64)
RACES = ('african', 'asian', 'caucasian')
# A head of 21.7 cm, a little under a seventh of Iri's height. Eyes sit here when the face is the plain mix below.
SIZE, EYE_Y, EYE_Z = 107.0, 117.0, 66.5
_EYE = np.array([0.0, 7.04, 1.093])
BOTH = {'blink': 'eye-%s-closure', 'wide': 'eye-%s-opened-up', 'squint': 'eye-%s-slit', 'raise': 'eyebrows-%s-up', 'worry': 'eyebrows-%s-inner-up',
        'lower': 'eyebrows-%s-down', 'flare': 'nose-%s-dilatation', 'sneer': 'nose-%s-elevation'}
ONE = {'open': 'mouth-open', 'smile': 'mouth-corner-puller', 'lift': 'mouth-elevation', 'frown': 'mouth-depression', 'press': 'mouth-compression',
       'part': 'mouth-parling', 'round': 'mouth-pursing', 'stretch': 'mouth-retraction', 'pout': 'mouth-protusion', 'wrinkle': 'nose-compression'}
# What a face in the game can do, each made of measured movements of single muscles.
MOVES = {
    'blink': {'blink': 1.0}, 'wide': {'wide': 0.8}, 'squint': {'squint': 0.75, 'smile': 0.05},
    'up': {'raise': 0.85}, 'worry': {'worry': 0.95, 'lower': 0.15}, 'stern': {'lower': 1.0, 'wrinkle': 0.30, 'squint': 0.18},
    'smile': {'smile': 0.95, 'lift': 0.18, 'squint': 0.22}, 'frown': {'frown': 0.55, 'press': 0.10}, 'press': {'press': 0.75},
    'open': {'open': 0.62}, 'round': {'round': 0.55, 'open': 0.14}, 'spread': {'stretch': 0.45, 'part': 0.55}, 'sneer': {'sneer': 0.7, 'lift': 0.3},
}


def change(name):
    """One measured change of shape for every point."""
    k = _AT[name]
    a, b = _S['ends'][k], _S['ends'][k + 1]
    out = np.zeros_like(BASE)
    out[_S['rows'][a:b]] = _S['moves'][a:b] / 5000.0
    return out


def blend(parts):
    return sum((change(k) * w for k, w in parts.items()), np.zeros_like(BASE))


def person(descent, male=0.0, young=1.0, old=0.0, child=0.0, weight=0.0, muscle=0.0):
    """The base for a person. `descent` holds the shares of the three measured groups. The other numbers run from 0 to 1."""
    total = sum(descent.values())
    age = {'young': young, 'old': old, 'child': child}
    out = {}
    for race, share in descent.items():
        for a, w in age.items():
            for sex, s in (('female', 1 - male), ('male', male)):
                if share * w * s > 1e-6:
                    out[f'macrodetails/{race}-{sex}-{a}'] = share / total * w * s
    for a, w in age.items():
        for sex, s in (('female', 1 - male), ('male', male)):
            for key, k in ((('averagemuscle', 'maxweight' if weight > 0 else 'minweight'), abs(weight)), (('maxmuscle' if muscle > 0 else 'minmuscle', 'averageweight'), abs(muscle))):
                name = f'macrodetails/universal-{sex}-{a}-{key[0]}-{key[1]}'
                if name in _AT and k * w * s > 1e-6:
                    out[name] = k * w * s
    return out


def sides(name, w):
    """The same change on both halves of the face: sides('eyes/%s-eye-scale-incr', 0.4)."""
    return {name % 'l': w, name % 'r': w}


def moves(descent):
    """The movements of MOVES for a face of this descent, in net units."""
    total = sum(descent.values())
    unit = lambda f: sum(change(f'expression/units/{r}/{f}') * (descent.get(r, 0) / total) for r in RACES if descent.get(r, 0))
    have = {k: unit(f % 'left') + unit(f % 'right') for k, f in BOTH.items()}
    have.update({k: unit(f) for k, f in ONE.items()})
    out = {k: sum(have[a] * w for a, w in q.items()) for k, q in MOVES.items()}
    # The library leaves the tongue where it is. It lies in the lower jaw, so it goes where the lower teeth go.
    teeth, tongue = np.unique(faces('teeth')[0]), np.unique(faces('tongue')[0])
    low = teeth[BASE[teeth, 1] < np.median(BASE[teeth, 1])]
    for d in out.values():
        d[tongue] = d[low].mean(0) + [0, -0.012 * np.linalg.norm(d[low].mean(0)) / 0.1, 0]
    return out


def fit(v):
    return (v - _EYE) * SIZE + [0, EYE_Y, EYE_Z]


def faces(name):
    """(count, 4) points and (count, 4) texture places."""
    q = _S['f_' + name].astype(int)
    return q[:, :, 0], q[:, :, 1]


def normals(p, F):
    t = np.cross(p[F[:, 2]] - p[F[:, 0]], p[F[:, 3]] - p[F[:, 1]])
    n = np.zeros_like(p)
    for i in range(4):
        np.add.at(n, F[:, i], t)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def halve(F, n):
    """One round of Catmull-Clark as a matrix, so that shapes and movements go through it alike, and the finer faces."""
    m = len(F)
    e = np.sort(np.stack([F, np.roll(F, -1, 1)], 2).reshape(-1, 2), 1)
    ue, inv, cnt = np.unique(e, axis=0, return_inverse=True, return_counts=True)
    inv, ne, inner = inv.reshape(-1), len(ue), cnt == 2
    every, corner = np.repeat(np.arange(m), 4), F.reshape(-1)
    face = sp.csr_matrix((np.full(m * 4, 0.25), (every, corner)), (m, n))
    mid = sp.csr_matrix((np.full(ne * 2, 0.5), (np.repeat(np.arange(ne), 2), ue.reshape(-1))), (ne, n))
    near = sp.csr_matrix((np.ones(m * 4), (inv, every)), (ne, m))
    edge = sp.diags(np.where(inner, 0.5, 1.0)) @ mid + sp.diags(np.where(inner, 0.25, 0.0)) @ near @ face
    val = np.bincount(corner, minlength=n)
    vf = sp.csr_matrix((np.ones(m * 4), (corner, every)), (n, m))
    ve = sp.csr_matrix((np.ones(ne * 2), (ue.reshape(-1), np.repeat(np.arange(ne), 2))), (n, ne))
    rim = np.zeros(n, bool)
    rim[ue[~inner].reshape(-1)] = True
    d, free = np.maximum(val, 1), (val > 0) & ~rim
    vert = sp.diags(np.where(free, 1 / d ** 2, 0)) @ vf @ face + sp.diags(np.where(free, 2 / d ** 2, 0)) @ ve @ mid + sp.diags(np.where(free, (d - 3) / d, 1.0))
    E, C = inv.reshape(m, 4) + n, np.arange(m) + n + ne
    fine = np.stack([np.stack([F[:, i], E[:, i], C, E[:, (i + 3) % 4]], 1) for i in range(4)], 1).reshape(-1, 4)
    return sp.vstack([vert, edge, face]).tocsr(), fine


def halve_places(U):
    mid, c = (U + np.roll(U, -1, 1)) / 2, U.mean(1)
    return np.stack([np.stack([U[:, i], mid[:, i], c, mid[:, (i + 3) % 4]], 1) for i in range(4)], 1).reshape(-1, 4, 2)


def balls(v):
    """Centre and radius of the left and the right eyeball."""
    q = np.unique(faces('ball')[0])
    out = []
    for side in (1, -1):
        a = v[q[v[q, 0] * side > 0]]
        out.append(((a.min(0) + a.max(0)) / 2, float((a.max(0) - a.min(0)).max()) / 2))
    return out
