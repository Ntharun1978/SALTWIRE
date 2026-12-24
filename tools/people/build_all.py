"""Runs the sculpting groups, keeps their results in build/people, and writes the store and the textures."""
import importlib
import pickle
import sys
import time
from multiprocessing import Pool
import numpy as np
from PIL import Image
import store
from atlas import Canvas, SIZE

ROOT = store.OUT.parents[1]
GROUPS = ['head', 'headmap', 'hands', 'iri', 'gear', 'folk', 'hair', 'grain', 'face']


def run(group):
    t = time.time()
    if group == 'grain':
        import grain
        out = ({}, [], grain.sheet())
    else:
        out = importlib.import_module('make_' + group).build() + (None,)
    store.OUT.mkdir(parents=True, exist_ok=True)
    pickle.dump(out, open(store.OUT / (group + '.pkl'), 'wb'))
    return group, time.time() - t


def main(want):
    names = [g for g in GROUPS if not want or g in want]
    names = [g for g in names if g == 'grain' or (ROOT / 'tools/people' / ('make_%s.py' % g)).exists()]
    with Pool(4) as pool:
        for g, s in pool.imap_unordered(run, names, 1):
            print('%-8s %.0f s' % (g, s), flush=True)
    finish()


def finish():
    parts, canvas = {}, Canvas()
    for g in GROUPS:
        f = store.OUT / (g + '.pkl')
        if not f.exists():
            continue
        got, patches, sheet = pickle.load(open(f, 'rb'))
        parts.update(got)
        for (x, y, w, h), px in patches:
            canvas.px[y:y + h, x:x + w] = px
        if sheet is not None:
            save(sheet, 'grain.png')
    save(canvas.px, 'atlas.png')
    size = store.write(parts)
    tris = {k: [len(t) for t in d['tris']] for k, d in parts.items()}
    for k, d in parts.items():
        print('  %-18s %5d points, triangles %s' % (k, len(d['p']), tris[k]))
    print('%.1f MB before packing' % (size / 1e6))


def save(px, name):
    a = np.clip(np.round(px * 255), 0, 255).astype(np.uint8)
    (ROOT / 'assets/people').mkdir(parents=True, exist_ok=True)
    Image.fromarray(a).save(ROOT / 'assets/people' / name, optimize=True)
