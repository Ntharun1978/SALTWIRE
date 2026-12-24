"""Writes finished parts for tools/pack_people.gd."""
import json
import pathlib
import numpy as np

OUT = pathlib.Path(__file__).resolve().parents[2] / 'build/people'


def write(parts):
    OUT.mkdir(parents=True, exist_ok=True)
    blob, at, index = [], 0, {}

    def put(kind, a):
        nonlocal at
        b = a.tobytes()
        blob.append(b)
        at += len(b)
        return [kind, at - len(b), len(b)]

    q = lambda a, s: (np.round(np.asarray(a, np.float64) * s) / s).astype(np.float32)
    for name, d in parts.items():
        c = np.concatenate([d['tone'], d['ao'][:, None]], 1)
        e = {
            'p': put('v3', q(d['p'], 16384)), 'n': put('v3', q(d['n'], 128)), 't': put('f1', q(d['t'], 64)),
            'uv': put('v2', q(d['uv'], 4096)), 'uv2': put('v2', q(d['uv2'], 256)), 'c': put('c4', q(c, 128)),
            'info': put('u1', np.clip(np.round(d['info'] * 255), 0, 255).astype(np.uint8)), 'slot': put('u1', d['slot'].astype(np.uint8)),
            'b': put('i4', d['bones'].astype(np.int32)), 'w': put('f1', q(d['weights'], 256)), 'slots': d['slots'],
        }
        for i, t in enumerate(d['tris']):
            # Godot draws clockwise faces.
            e['i%d' % i] = put('i4', t[:, ::-1].astype(np.int32))
        e['morphs'] = {k: put('v3', q(v, 8192)) for k, v in d['morphs'].items() if np.abs(v).max() > 1e-5}
        if 'near' in d:
            e['near'], e['share'] = put('i4', d['near'].astype(np.int32)), put('f1', q(d['share'], 1024))
        index[name] = e
    (OUT / 'parts.bin').write_bytes(b''.join(blob))
    (OUT / 'parts.json').write_text(json.dumps(index))
    return at
