"""The two heads: Iri's own, and the one every townsperson's face is bent from."""
import numpy as np
from atlas import Place
from head_map import *
from head_mesh import HeadPart, MORPHS
from head_shape import EYE, LIP_Y
from sdf import step
import layout

IRI = dict(lips=0.60, cheek=0.25, broad_nose=-0.20, nose=-0.40, jaw=-1.0, chin=-0.4, child=0.5, brow=-0.5, heavy=0.10)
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
        out += o * step(37, 15, np.linalg.norm(o * [1, 1, 0.8], axis=1))[:, None] * [0.17, 0.24, 0.03]
    return out


def lower(p):
    """Brows that sit closer to the eyes."""
    y, front = p[:, 1], step(20, 50, p[:, 2])
    return np.stack([0 * y, -4.5 * front * step(133, 144, y) * step(175, 156, y), 0 * y], 1)


def near_mouth(p, wide=46):
    return step(wide, 14, np.linalg.norm((p - [0, LIP_Y, 80]) * [0.8, 1.3, 0.8], axis=1))


def small(p):
    """A narrower mouth."""
    f = near_mouth(p)
    return np.stack([-0.17 * p[:, 0] * f, 0 * f, 0 * f], 1)


def full(p):
    """Higher lips."""
    f = near_mouth(p, 30) * step(26, 12, np.abs(p[:, 0]))
    return np.stack([0 * f, 0.20 * (p[:, 1] - LIP_Y) * f, 0 * f], 1)


def smile(p):
    """Corners of the mouth drawn up and out a little, and the cheeks with them."""
    x, y = np.abs(p[:, 0]), p[:, 1]
    f = step(20, 45, p[:, 2]) * step(5, 26, x) * step(48, 27, x) * step(38, 58, y) * step(86, 63, y)
    return np.stack([0.6 * np.sign(p[:, 0]) * f, 2.0 * f, -0.7 * f], 1)


def tilt(p):
    """Outer corners of the eyes set higher."""
    x, y = np.abs(p[:, 0]), p[:, 1]
    f = step(20, 45, p[:, 2]) * step(36, 14, np.hypot(x - 32, y - 125))
    return np.stack([0 * f, 0.10 * (x - 30) * f, 0 * f], 1)


def hood(p):
    """An upper lid that covers more of the eye."""
    x, y = np.abs(p[:, 0]), p[:, 1]
    f = step(40, 60, p[:, 2]) * step(16, 21, x) * step(48, 41, x) * step(125.0, 128.5, y) * step(141, 131, y)
    return np.stack([0 * f, -1.5 * f, 0 * f], 1)


WARPS = {'eyes': eyes, 'low': lower, 'small': small, 'smile': smile, 'tilt': tilt, 'hood': hood}


def care(p):
    """Eyes, nose and mouth keep their points. The scalp lies under hair and the neck in a collar."""
    x, y, z = np.abs(p[:, 0]) * 1000, p[:, 1] * 1000, -p[:, 2] * 1000
    face = step(25, 48, z) * step(18, 36, y) * step(158, 148, y)
    middle = face * step(54, 44, x) * np.maximum(step(100, 106, y), step(36, 28, x))
    hidden = np.maximum(step(168, 182, y), step(5, -12, y))
    return 1 + 2.0 * face + 7.0 * middle - 0.75 * hidden


def build():
    iri = HeadPart(False, place(layout.YOUNG), ear_place(), IRI, []).build().done((6300, 2400, 800), True, care)
    town = HeadPart(False, place(layout.YOUNG), ear_place(), dict(neck=1.0)).build().done((2900, 940, 310), True, care)
    mm = lambda d: d['p'] * [1000.0, 1000.0, -1000.0]
    m = lambda q: (q * [0.001, 0.001, -0.001]).astype(np.float32)
    iri['p'] = iri['p'] + m(0.85 * eyes(mm(iri)) + 1.0 * smile(mm(iri)) + 0.5 * tilt(mm(iri)) + 0.6 * full(mm(iri)))
    town['morphs']['lips'] = town['morphs']['lips'] + m(full(mm(town)))
    # Inside a collar every neck is slim.
    inside = step(-60, -32, mm(town)[:, 1])
    for k in ('male', 'heavy'):
        town['morphs'][k] = (town['morphs'][k] * inside[:, None]).astype(np.float32)
    # The nape draws in below the collar, so that it never shows through the back of a shirt.
    q = mm(town)
    pull = step(-40, -58, q[:, 1]) * step(-15, -40, q[:, 2])
    town['p'] = town['p'] + m(np.stack([-0.12 * q[:, 0] * pull, 0 * pull, 15.0 * pull], 1))
    town['morphs'].update({k: m(f(mm(town))) for k, f in WARPS.items()})
    return {'iri_head': iri, 'head': town}, []
