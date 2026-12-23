"""The two heads: Iri's own, and the one every townsperson's face is bent from."""
import numpy as np
from atlas import Place
from head_map import *
from head_mesh import HeadPart, MORPHS
import layout

IRI = dict(lips=0.35, cheek=0.5, broad_nose=0.1, nose=-0.15, jaw=-0.95, male=-0.45, chin=-0.3, long_face=-0.3, child=0.36, brow=-0.6)
# More texture for the face than for the back of the head and the neck.
COL_ROOM = [1.0] * 12 + [0.8, 0.7, 0.6, 0.5, 0.45, 0.4, 0.4, 0.4, 0.4, 0.4]
ROW_ROOM = [0.4, 0.4, 0.5, 0.6, 0.9, 1.2, 1.0, 0.9, 0.7, 0.9, 0.1, 0.9, 1.0, 1.0, 0.9, 0.7, 0.8, 1.1, 0.6, 0.6, 0.6, 0.7, 0.9, 1.0, 0.8, 0.8, 0.7, 0.8, 0.8, 0.8]


def place(box):
    c = np.arange(-COLS, COLS + 1)
    return Place(*box, c, np.arange(LAST + 1), COL_ROOM[:COLS][::-1] + COL_ROOM[:COLS], ROW_ROOM[:LAST])


def ear_place():
    return Place(*layout.EAR, [-np.pi, np.pi], [0, 1.0, 1.5], None, [1, 0.25])


def build():
    iri = HeadPart(False, place(layout.YOUNG), ear_place(), IRI, []).build().done((6700, 2600, 800))
    town = HeadPart(True, place(layout.YOUNG), ear_place(), {}).build().done((3300, 1400, 460))
    return {'iri_head': iri, 'head': town}, []
