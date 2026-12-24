"""Takes the head out of a copy of MakeHuman and keeps it in human.npz: the net of the head, eyes, lashes, teeth and tongue, and every
change of shape the game uses. Needed only to add more of them:
    git clone --depth 1 https://github.com/makehumancommunity/makehuman
    python3 tools/people/human/pick.py makehuman/makehuman/data
"""
import pathlib
import sys
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
GROUPS = {'body': 'body', 'lash': 'eyelashes', 'teeth': 'teeth', 'tongue': 'helper-tongue', 'ball': '-eye'}
FOLDERS = ['cheek', 'chin', 'ears', 'eyebrows', 'eyes', 'forehead', 'head', 'mouth', 'neck', 'nose', 'expression/units/african', 'expression/units/asian', 'expression/units/caucasian']
LOW = 4.6


def main(data):
    v, vt, faces, group = [], [], {}, None
    for line in open(data / '3dobjs/base.obj'):
        p = line.split()
        if not p:
            continue
        if p[0] == 'v':
            v.append([float(x) for x in p[1:4]])
        elif p[0] == 'vt':
            vt.append([float(x) for x in p[1:3]])
        elif p[0] == 'g':
            group = p[1]
        elif p[0] == 'f':
            faces.setdefault(group, []).append([[int(y) - 1 for y in x.split('/')[:2]] for x in p[1:]])
    v, vt = np.array(v), np.array(vt)
    out, used = {}, []
    for name, want in GROUPS.items():
        q = np.array([f for g, fs in faces.items() if g == want or (want != 'body' and g.startswith('helper') and g.endswith(want)) or (name in ('lash', 'teeth') and want in g) for f in fs])
        if name == 'body':
            q = q[(v[q[:, :, 0]][:, :, 1] > LOW + 0.6).all(1) & (np.abs(v[q[:, :, 0]][:, :, 0]) < 1.2).all(1)]
        out[name], used = q, used + [q[:, :, 0].ravel()]
        print(name, len(q))
    keep = np.unique(np.concatenate(used))
    to = np.full(len(v), -1)
    to[keep] = np.arange(len(keep))
    kt = np.unique(np.concatenate([q[:, :, 1].ravel() for q in out.values()]))
    tt = np.full(len(vt), -1)
    tt[kt] = np.arange(len(kt))
    save = {'v': v[keep].astype(np.float32), 'vt': vt[kt].astype(np.float32)}
    for name, q in out.items():
        save['f_' + name] = np.stack([to[q[:, :, 0]], tt[q[:, :, 1]]], 2).astype(np.uint16)
    names, rows, moves, ends = [], [], [], [0]
    files = [f for d in FOLDERS for f in sorted((data / 'targets' / d).glob('*.target'))]
    files += [f for f in sorted((data / 'targets/macrodetails').glob('*.target')) if f.name.split('-')[0] != 'universal' and '-baby' not in f.name]
    files += [f for f in sorted((data / 'targets/macrodetails').glob('universal-*.target')) if '-baby' not in f.name]
    for f in files:
        q = np.array([[float(x) for x in s.split()] for s in open(f) if s.strip() and s[0] != '#'])
        if len(q) == 0:
            continue
        i = to[q[:, 0].astype(int)]
        d = np.round(q[:, 1:] * 5000)[i >= 0].astype(np.int16)
        i = i[i >= 0]
        if len(i) == 0:
            continue
        names.append(str(f.relative_to(data / 'targets'))[:-7])
        rows.append(i.astype(np.uint16))
        moves.append(d)
        ends.append(ends[-1] + len(i))
    save.update(names=np.array(names), rows=np.concatenate(rows), moves=np.concatenate(moves), ends=np.array(ends))
    np.savez_compressed(HERE / 'human.npz', **save)
    print(len(names), 'shapes', len(keep), 'points', (HERE / 'human.npz').stat().st_size / 1e6, 'MB')


if __name__ == '__main__':
    main(pathlib.Path(sys.argv[1]))
