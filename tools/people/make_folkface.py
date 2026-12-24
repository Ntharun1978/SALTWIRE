"""One face for all townspeople: a shared net that can take the shape of everybody in folk_faces.py ("who_..." and the change of its
light "face_...") and make every movement ("do_...", "turn_..."). Also the five skins they share."""
import json
from multiprocessing.pool import ThreadPool
import numpy as np
import human_net as net
import human_skin as skin
import folk_faces as folk
import iri_hair
import store
from make_face import Frame, at_rest, care, fill, hairline, sheet_of, solid_of
from part import Part
from sdf import step

EVEN = {'african': 1 / 3, 'asian': 1 / 3, 'caucasian': 1 / 3}
# From chin to crown in millimetres, before a person's own height is applied.
TALL = {'child': 208, 'woman': 214, 'old_woman': 214, 'man': 226, 'old_man': 226, 'plain': 219}
SLIM = {'child': 34.0, 'woman': 47.0, 'old_woman': 47.0, 'man': 54.0, 'old_man': 51.0, 'plain': 50.0}


def key(name):
    return name.lower().replace("'", '').replace('’', '').replace(' ', '_')


def seat(v, kind):
    """How this head is set on the neck: its eyes where the skeleton has them, its size by TALL."""
    (a, r), (b, _) = net.balls(v)
    eye = (a + b) / 2
    p = v[np.unique(net.faces('body')[0])]
    mid = p[(np.abs(p[:, 0]) < 0.06) & (p[:, 2] > eye[2] - 0.75) & (p[:, 1] < eye[1] - 0.5)]
    # The chin is the lowest point that still faces forwards.
    chin = mid[mid[:, 2] > mid[:, 2].max() - 0.32][:, 1].min()
    size = TALL[kind] / (p[:, 1].max() - chin)
    size = float(np.clip(size, 92, 114))
    return lambda q: (q - eye) * size + [0, net.EYE_Y, net.EYE_Z]


def plain():
    """The head that hair, hats and beards are made on."""
    v = net.BASE + net.blend(net.person(EVEN, male=0.5, young=0.7, old=0.3))
    does = net.moves(EVEN)
    v = at_rest(v, does)
    return v, does, seat(v, 'plain')


def person(name):
    descent = folk.FOLK[name]['mix']
    v = at_rest(folk.shape(name), net.moves({k: w for k, w in descent.items() if w > 0}))
    kind = folk.kind(name)
    return v, seat(v, kind), SLIM[kind] + 6.0 * max(folk.FOLK[name].get('weight', 0), 0)


def beard_area(p, eye):
    """Where a beard can grow: from the ears along the jaw, round the mouth and under the chin."""
    az = np.abs(np.arctan2(p[..., 0], p[..., 2] - 5))
    e = p[..., 1] - eye[1]
    top = np.interp(az, [0, 0.16, 0.34, 0.55, 0.85, 1.15, 1.35, 1.5], [-44, -45, -50, -62, -56, -36, -5, 22])
    return step(5, -9, e - top) * step(-132, -112, e) * step(1.62, 1.45, az)


BROWS = {
    'woman': dict(many=440, thick=3.7, long=40.0, arch=4.2, tail=17.0, seed=11), 'old_woman': dict(many=260, thick=3.3, long=38.0, arch=3.6, tail=19.0, seed=12),
    'man': dict(many=560, thick=5.6, long=42.0, arch=2.6, tail=16.0, high=20.5, seed=13), 'old_man': dict(many=430, thick=6.4, long=43.0, arch=2.4, tail=20.0, high=20.5, seed=14),
    'child': dict(many=240, thick=3.0, long=35.0, arch=3.6, tail=15.0, high=20.0, seed=15),
}
SKINS = {
    'woman': dict(freckles=0.25, seed=100), 'old_woman': dict(freckles=0.20, age=0.85, seed=200), 'man': dict(freckles=0.12, pores=1.25, age=0.12, beard=beard_area, seed=300),
    'old_man': dict(freckles=0.15, pores=1.3, age=1.0, beard=beard_area, seed=400), 'child': dict(freckles=0.55, pores=0.45, blush=1.35, seed=500),
}


def middle(kind):
    """The average of everybody with this kind of skin."""
    all_ = [person(n) for n in folk.FOLK if folk.kind(n) == kind]
    return sum(place(v) for v, place, _ in all_) / len(all_)


def sheets(kind, frame):
    """Paints the skin of one kind of people."""
    p = middle(kind)
    q, n = frame.skin(p, lambda q: q, SLIM[kind])
    (a, _), _ = net.balls(p)
    px = skin.paint(sheet_of(frame, q, n, solid_of(frame, q)), a, hairline, skin.brows(a, **BROWS[kind]), **SKINS[kind])
    for tag, image in zip('ab', px):
        skin.save(image, store.OUT.parents[1] / 'assets/people' / ('skin_%s_%s.png' % (kind, tag)))


def build():
    v, does, place = plain()
    frame, part = Frame(v, place), Part()
    frame.collar = -12.0
    # Slow work, so the five skins are painted side by side.
    with ThreadPool(3) as pool:
        painted = [pool.apply_async(sheets, (k, frame)) for k in SKINS]
        others = {('do_' + k, 'turn_' + k): (v + d, place, 50.0) for k, d in does.items()}
        others.update({('who_' + key(n), 'face_' + key(n)): person(n) for n in folk.FOLK})
        fill(part, frame, v, others, place, eye=(14, (0, 0.13, 0.27, 0.42, 0.62, 0.90, 1.30)), far_lashes=False)
        for job in painted:
            job.get()
    return {'folk_face': part.done((5200, 1700, 460), True, care)}, []


if __name__ == '__main__':
    print(json.dumps({key(n): folk.kind(n) for n in folk.FOLK}))
