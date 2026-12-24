"""Who has which face. Every townsperson is a mix of measured groups, sex and age, and then gets features of their own.
Strangers are given a face between two of these, see scripts/art/folk_face.gd."""
import human_net as net

# Short names for pairs of changes: the first for numbers below zero, the second for numbers above.
PAIRS = {
    'jaw': ('chin/chin-width-decr', 'chin/chin-width-incr'), 'chin': ('chin/chin-height-decr', 'chin/chin-height-incr'), 'chin_out': ('chin/chin-prominent-decr', 'chin/chin-prominent-incr'),
    'jaw_low': ('chin/chin-jaw-drop-decr', 'chin/chin-jaw-drop-incr'), 'cleft': ('chin/chin-cleft-decr', 'chin/chin-cleft-incr'),
    'nose_wide': ('nose/nose-scale-horiz-decr', 'nose/nose-scale-horiz-incr'), 'nose_long': ('nose/nose-scale-vert-decr', 'nose/nose-scale-vert-incr'), 'nose_out': ('nose/nose-scale-depth-decr', 'nose/nose-scale-depth-incr'),
    'tip': ('nose/nose-point-width-decr', 'nose/nose-point-width-incr'), 'tip_up': ('nose/nose-point-down', 'nose/nose-point-up'), 'wings': ('nose/nose-width3-decr', 'nose/nose-width3-incr'),
    'hump': ('nose/nose-hump-decr', 'nose/nose-hump-incr'), 'bridge': ('nose/nose-width1-decr', 'nose/nose-width1-incr'), 'flare': ('nose/nose-flaring-decr', 'nose/nose-flaring-incr'),
    'mouth': ('mouth/mouth-scale-horiz-decr', 'mouth/mouth-scale-horiz-incr'), 'upper': ('mouth/mouth-upperlip-volume-decr', 'mouth/mouth-upperlip-volume-incr'), 'lower': ('mouth/mouth-lowerlip-volume-decr', 'mouth/mouth-lowerlip-volume-incr'),
    'bow': ('mouth/mouth-cupidsbow-decr', 'mouth/mouth-cupidsbow-incr'), 'corners': ('mouth/mouth-angles-down', 'mouth/mouth-angles-up'),
    'cheeks': ('cheek/%s-cheek-bones-decr', 'cheek/%s-cheek-bones-incr'), 'plump': ('cheek/%s-cheek-volume-decr', 'cheek/%s-cheek-volume-incr'),
    'eyes': ('eyes/%s-eye-scale-decr', 'eyes/%s-eye-scale-incr'), 'slant': ('eyes/%s-eye-corner2-down', 'eyes/%s-eye-corner2-up'), 'apart': ('eyes/%s-eye-trans-in', 'eyes/%s-eye-trans-out'),
    'fold': ('eyes/%s-eye-epicanthus-out', 'eyes/%s-eye-epicanthus-in'), 'bags': ('eyes/%s-eye-bag-decr', 'eyes/%s-eye-bag-incr'), 'lid': ('eyes/%s-eye-eyefold-up', 'eyes/%s-eye-eyefold-down'),
    'brow': ('eyebrows/eyebrows-trans-down', 'eyebrows/eyebrows-trans-up'), 'brow_tilt': ('eyebrows/eyebrows-angle-down', 'eyebrows/eyebrows-angle-up'), 'brow_out': ('eyebrows/eyebrows-trans-backward', 'eyebrows/eyebrows-trans-forward'),
    'wide': ('head/head-scale-horiz-decr', 'head/head-scale-horiz-incr'), 'tall': ('head/head-scale-vert-decr', 'head/head-scale-vert-incr'), 'fat': ('head/head-fat-decr', 'head/head-fat-incr'),
    'forehead': ('forehead/forehead-scale-vert-decr', 'forehead/forehead-scale-vert-incr'), 'temples': ('forehead/forehead-temple-decr', 'forehead/forehead-temple-incr'),
    'ears': ('ears/%s-ear-scale-decr', 'ears/%s-ear-scale-incr'), 'ears_out': ('ears/%s-ear-wing-decr', 'ears/%s-ear-wing-incr'), 'lobes': ('ears/%s-ear-lobe-decr', 'ears/%s-ear-lobe-incr'), 'chins': ('neck/neck-double-decr', 'neck/neck-double-incr'),
}
FORMS = {k: 'head/head-' + v for k, v in dict(oval='oval', round='round', square='square', long='rectangular', diamond='diamond', heart='invertedtriangular', pear='triangular').items()}

AFRICAN, SOUTH, EAST, WEST = {'african': 1.0}, {'african': 0.18, 'asian': 0.22, 'caucasian': 0.60}, {'asian': 1.0}, {'caucasian': 1.0}
ISLES = {'african': 0.15, 'asian': 0.65, 'caucasian': 0.20}
IRI = {'african': 0.62, 'caucasian': 0.22, 'asian': 0.16}


def mix(**parts):
    out = {}
    for k, w in parts.items():
        for r, s in {'african': AFRICAN, 'south': SOUTH, 'east': EAST, 'west': WEST, 'isles': ISLES}[k].items():
            out[r] = out.get(r, 0) + w * s
    return out


FOLK = {
    'Sela': dict(mix=mix(isles=0.7, west=0.3), old=0.75, weight=0.1, long=0.3, cheeks=0.6, jaw=0.15, nose_long=0.2, hump=0.25, upper=-0.5, lower=-0.3, corners=-0.15, brow=-0.1, eyes=0.35, bags=0.3),
    'Teo': dict(mix=IRI, male=0.92, weight=-0.15, oval=0.4, jaw=0.15, chin_out=0.3, nose_wide=-0.3, wings=-0.3, cheeks=0.45, upper=-0.35, lower=-0.35, bow=0.3, eyes=0.7, slant=0.3, brow=-0.1, ears_out=0.3),
    'Fish seller': dict(mix=WEST, weight=0.75, round=0.7, plump=0.7, cheeks=0.3, tip=0.5, tip_up=0.45, nose_long=-0.25, mouth=0.4, eyes=0.3, chins=0.5, jaw=0.25),
    'Lio': dict(mix=mix(south=0.7, west=0.3), male=1.0, old=0.22, long=0.45, nose_long=0.35, hump=0.45, nose_out=0.25, tip=0.2, brow=-0.35, bags=0.5, eyes=0.45, ears=0.3, upper=-0.2),
    'Daughter': dict(mix=mix(south=0.75, west=0.25), child=0.90, round=0.5, eyes=0.35, plump=0.4, nose_long=-0.1, ears_out=0.2),
    'Jaya': dict(mix=mix(south=0.7, african=0.3), oval=0.5, cheeks=0.6, jaw=-0.35, nose_wide=-0.25, tip_up=0.2, eyes=0.95, slant=0.35, upper=0.1, lower=0.15, bow=0.35, mouth=0.2),
    'Gardener': dict(mix=mix(west=0.8, south=0.2), old=0.90, weight=0.45, round=0.5, plump=0.5, tip=0.4, eyes=0.3, bags=0.4, corners=0.35, upper=-0.5, lower=-0.3, chins=0.35, lobes=0.4),
    'Rumi': dict(mix=SOUTH, old=0.16, weight=-0.35, long=0.65, nose_long=0.5, hump=0.45, nose_out=0.3, nose_wide=-0.2, cheeks=0.55, plump=-0.35, eyes=0.6, lid=0.3, brow=-0.15, mouth=-0.1, lower=0.15, corners=-0.1, chin=0.25, jaw=0.05),
    "Rumi's mother": dict(mix=SOUTH, old=0.62, weight=0.2, oval=0.35, plump=0.35, nose_long=0.25, nose_out=0.2, nose_wide=-0.1, cheeks=0.3, eyes=0.75, bags=0.25, corners=0.3, lower=0.05, jaw=-0.1),
    'Dev': dict(mix=mix(african=0.75, south=0.25), male=1.0, weight=0.35, muscle=0.6, square=0.6, jaw=0.5, nose_wide=0.2, bridge=0.2, brow=-0.3, brow_out=0.3, eyes=0.25, ears=-0.2, chin=0.15, lower=-0.1),
    'Nim': dict(mix=mix(east=0.75, west=0.25), male=0.38, weight=-0.35, heart=0.4, jaw=-0.5, eyes=0.7, fold=0.3, slant=0.35, tip_up=0.3, nose_long=-0.2, cheeks=0.4, mouth=0.15, ears_out=0.45),
    'Venn': dict(mix=WEST, male=1.0, old=0.90, weight=-0.45, long=0.6, nose_long=0.5, hump=0.35, nose_out=0.35, tip=-0.2, cheeks=0.5, plump=-0.5, brow_tilt=0.3, ears=0.5, lobes=0.5, upper=-0.4, lower=-0.4, bags=0.4),
    'Una': dict(mix=mix(african=0.9, west=0.1), old=0.10, muscle=0.35, diamond=0.5, cheeks=0.8, jaw=0.1, nose_long=0.15, nose_wide=-0.25, brow=-0.2, brow_tilt=0.25, eyes=0.55, slant=0.35, corners=-0.15, upper=-0.1, lower=-0.15),
    'Omi': dict(mix=EAST, round=0.4, eyes=0.7, fold=0.3, jaw=-0.35, nose_wide=-0.2, tip=-0.2, bow=0.3, mouth=-0.15, plump=0.3, lower=-0.1),
    'Potter': dict(mix=mix(south=0.4, west=0.6), male=1.0, old=0.15, weight=0.45, round=0.5, tip=0.5, nose_wide=0.25, plump=0.4, eyes=0.35, corners=0.25, ears=0.2, brow=0.1),
    'Hat owner': dict(mix=mix(african=0.5, west=0.3, east=0.2), heart=0.45, jaw=-0.5, eyes=1.0, slant=0.2, nose_wide=-0.35, tip_up=0.4, bow=0.4, cheeks=0.45, lower=-0.1, upper=-0.1),
    'Nurse': dict(mix=AFRICAN, old=0.05, weight=0.15, oval=0.55, cheeks=0.45, eyes=0.7, nose_wide=-0.15, jaw=-0.2, bow=0.2, upper=-0.2, lower=-0.15, forehead=-0.2),
    'Porter': dict(mix=WEST, male=1.0, weight=0.5, muscle=0.5, square=0.7, jaw=0.6, cleft=0.5, nose_wide=0.3, bridge=0.3, brow=-0.35, brow_out=0.35, eyes=-0.05, ears=0.2, lower=-0.2),
    'Baker': dict(mix=mix(isles=0.6, south=0.4), old=0.12, weight=0.85, round=0.8, plump=0.8, tip=0.3, eyes=0.35, corners=0.4, chins=0.6, mouth=0.2),
    'Sailor': dict(mix=mix(african=0.9, east=0.1), male=1.0, weight=0.20, muscle=0.5, square=0.5, cheeks=0.35, jaw=0.45, chin=-0.1, eyes=0.35, nose_wide=0.2, tip=0.3, brow=-0.2, brow_out=0.2, ears_out=0.35, bags=0.2),
    'Net mender': dict(mix=WEST, male=1.0, old=1.0, weight=0.1, pear=0.3, tip=0.7, nose_long=0.3, nose_wide=0.35, bags=0.7, ears=0.6, lobes=0.6, brow=-0.3, brow_out=0.3, corners=0.1, lid=0.4),
    "Clerk's customer": dict(mix=AFRICAN, old=0.90, weight=0.05, long=0.25, cheeks=0.5, eyes=0.45, bags=0.4, nose_wide=-0.1, upper=-0.3, lower=-0.25, lobes=0.4, jaw=-0.1),
    'Orchard picker': dict(mix=mix(isles=0.8, west=0.2), diamond=0.35, cheeks=0.6, eyes=0.65, slant=0.3, jaw=-0.25, nose_long=-0.15, tip_up=0.25, mouth=0.25, lower=0.05),
    'Cistern keeper': dict(mix=mix(south=0.8, west=0.2), male=1.0, old=0.70, weight=0.15, long=0.4, hump=0.5, nose_long=0.4, nose_out=0.3, brow=-0.35, brow_out=0.25, bags=0.45, ears=0.4, eyes=0.25),
    'Winder': dict(mix=mix(african=0.7, isles=0.3), old=0.30, weight=0.35, muscle=0.2, square=0.4, jaw=0.25, cheeks=0.4, nose_wide=0.15, tip=0.25, eyes=0.4, lid=0.3, mouth=0.25, corners=0.1, bags=0.3),
    'Bale keeper': dict(mix=mix(west=0.7, isles=0.3), male=1.0, old=0.80, weight=0.65, muscle=0.4, round=0.4, jaw=0.4, tip=0.4, nose_wide=0.2, nose_long=0.1, brow=-0.2, ears=0.4, bags=0.4, corners=0.25, chins=0.4, plump=0.3),
    'Festival child': dict(mix=mix(west=0.85, east=0.15), child=0.85, male=0.5, round=0.4, eyes=0.35, tip_up=0.3, ears_out=0.5, plump=0.3, mouth=0.15),
}


def shape(name):
    """Net points of one person, without the expression at rest."""
    q = dict(FOLK[name])
    descent = q.pop('mix')
    base = {k: q.pop(k) for k in ('male', 'old', 'child', 'weight', 'muscle') if k in q}
    young = 1 - base.get('old', 0) - base.get('child', 0)
    out = net.person(descent, young=young, **base)
    for k, w in q.items():
        t = FORMS[k] if k in FORMS else PAIRS[k][w > 0]
        out.update(net.sides(t, abs(w)) if '%s' in t else {t: abs(w)})
    return net.BASE + net.blend(out)


def kind(name):
    q = FOLK[name]
    if q.get('child', 0) > 0.5:
        return 'child'
    return ('old_' if q.get('old', 0) > 0.5 else '') + ('man' if q.get('male', 0) > 0.6 else 'woman')
