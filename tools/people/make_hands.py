"""Hands for townspeople, one for each side, and the shared texture of a hand. Iri's hands are in make_iri.py."""
import numpy as np
from atlas import Canvas
from hand_mesh import add_hand, bake
from part import Part
from people_bones import *
import layout


def build():
    out = {}
    for s, tag in ((-1, 'l'), (1, 'r')):
        p = Part()
        add_hand(p, s, True, 'hand', rest()[HAND[s]])
        out['hand_' + tag] = p.done((440, 130, 44))
        p = Part()
        add_hand(p, s, True, 'hand', rest()[HAND[s]], 1.06, 'leather')
        out['glove_' + tag] = p.done((440, 130, 44))
    c = Canvas()
    bake(c)
    x, y, w, h = layout.HAND
    return out, [(layout.HAND, c.px[y:y + h, x:x + w].copy())]
