"""The two heads: Iri's own, and the one every townsperson's face is bent from."""
import numpy as np
from atlas import Place
from head_map import *
from head_mesh import HeadPart, MORPHS
from head_shape import EYE, LIP_Y
from sdf import step
import layout

IRI = dict(lips=0.35, cheek=0.5, broad_nose=0.1, nose=-0.15, jaw=-1.15, male=-0.45, chin=-0.3, long_face=-0.3, child=0.36, brow=-0.6, heavy=-0.45)
# More texture for the face than for the back of the head and the neck.
COL_ROOM = [1.0] * 12 + [0.8, 0.7, 0.6, 0.5, 0.45, 0.4, 0.4, 0.4, 0.4, 0.4]
ROW_ROOM = [0.4, 0.4, 0.5, 0.6, 0.9, 1.2, 1.0, 0.9, 0.7, 0.9, 0.1, 0.9, 1.0, 1.0, 0.9, 0.7, 0.8, 1.1, 0.6, 0.6, 0.6, 0.7, 0.9, 1.0, 0.8, 0.8, 0.7, 0.8, 0.8, 0.8]


def place(box):
    c = np.arange(-COLS, COLS + 1)
    return Place(*box, c, np.arange(LAST + 1), COL_ROOM[:COLS][::-1] + COL_ROOM[:COLS], ROW_ROOM[:LAST])


def ear_place():
    return Place(*layout.EAR, [-np.pi, np.pi], [0, 1.0, 1.5], None, [1, 0.25])


def eyes(p):
    """Wider eyes. Lids, lashes and eyeballs grow together."""
    out = np.zeros_like(p)
    for s in (-1, 1):
        o = p - np.array(EYE) * [s, 1, 1]
        out += o * step(37, 15, np.linalg.norm(o * [1, 1, 0.8], axis=1))[:, None] * [0.17, 0.24, 0.10]
    return out


def lower(p):
    """Brows that sit closer to the eyes."""
    y, front = p[:, 1], step(20, 50, p[:, 2])
    return np.stack([0 * y, -4.5 * front * step(132, 143, y) * step(172, 152, y), 0 * y], 1)


def small(p):
    """A narrower mouth."""
    f = step(46, 14, np.linalg.norm((p - [0, LIP_Y, 80]) * [0.8, 1.3, 0.8], axis=1))
    return np.stack([-0.17 * p[:, 0] * f, 0 * f, 0 * f], 1)


WARPS = {'eyes': eyes, 'low': lower, 'small': small}


def build():
    iri = HeadPart(False, place(layout.YOUNG), ear_place(), IRI, []).build().done((6700, 2600, 900), True)
    town = HeadPart(True, place(layout.YOUNG), ear_place(), {}).build().done((3300, 1400, 600), True)
    mm = lambda d: d['p'] * [1000.0, 1000.0, -1000.0]
    m = lambda q: (q * [0.001, 0.001, -0.001]).astype(np.float32)
    iri['p'] = iri['p'] + m(0.9 * eyes(mm(iri)) + 0.7 * lower(mm(iri)) + 0.7 * small(mm(iri)))
    town['morphs'].update({k: m(f(mm(town))) for k, f in WARPS.items()})
    return {'iri_head': iri, 'head': town}, []
