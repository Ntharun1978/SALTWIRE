"""Takes triangles out of a finished part where they do not show: quadric edge collapse onto points that already exist
(Garland and Heckbert), measured on place, normal, texture places, shade and bone weights together."""
import heapq
import numpy as np
from scipy.spatial import cKDTree

# How many millimetres of error a change of one in each quantity counts as.
NORMAL, ATLAS, GRAIN, SHADE, CUT, WEIGHT, BLOOD, MOVED = 5.0, 500.0, 12.0, 4.0, 30.0, 8.0, 8.0, 0.5


def space(d):
    """Every vertex as a point in one space, in millimetres."""
    rng = np.random.default_rng(1)
    spin = rng.normal(0, 1, (64, 3))
    spin /= np.linalg.norm(spin, axis=1, keepdims=True)
    pull = (spin[d['bones']] * d['weights'][..., None]).sum(1)
    # A head must also keep its shape when it is bent into a man's or a child's.
    more = [d['morphs'][k] * 1000.0 * MOVED for k in ('male', 'child') if 'iris' in d['slots'] and k in d['morphs']]
    return np.concatenate([d['p'] * 1000.0, d['n'] * NORMAL, d['uv'] * ATLAS, d['uv2'] * GRAIN, d['ao'][:, None] * SHADE, d['info'][:, 2:3] * CUT, d['info'][:, 3:4] * BLOOD, pull * WEIGHT] + more, 1).astype(np.float64)


def lighten(d, tris, goals, seams=False, care=None):
    """Returns one index list per goal, each made out of the one before it. With `seams` points that share a place all stay,
    so that sheets which part in motion, such as lips, meet without a gap. The lightest list may lose them. `care` says how much
    an error matters at each point."""
    x = space(d)
    n, m = x.shape
    tris = np.asarray(tris)
    if not seams:
        # A pole, such as the tip of a boot, is one point, so that the ring around it cannot open.
        _, first, same, many = np.unique(np.round(d['p'] * 20000).astype(np.int64), axis=0, return_index=True, return_inverse=True, return_counts=True)
        same = same.reshape(-1)
        tris = np.where(many[same] >= 6, first[same], np.arange(n))[tris]
        tris = tris[(tris[:, 0] != tris[:, 1]) & (tris[:, 1] != tris[:, 2]) & (tris[:, 0] != tris[:, 2])]
    tris = [tuple(int(k) for k in t) for t in tris]
    # Sheets drawn from both sides keep one copy here and get the other back at the end.
    seen, one, two = {}, [], set()
    for t in tris:
        key = tuple(sorted(t))
        if key in seen:
            two.add(seen[key])
        else:
            seen[key] = len(one)
            one.append(list(t))
    f = np.array(one)
    A, b, c = np.zeros((n, m, m)), np.zeros((n, m)), np.zeros(n)

    def planes(p, q, r, weight):
        e1 = q - p
        e1 /= np.maximum(np.linalg.norm(e1, axis=1, keepdims=True), 1e-9)
        e2 = r - p
        e2 = e2 - e1 * (e1 * e2).sum(1, keepdims=True)
        e2 /= np.maximum(np.linalg.norm(e2, axis=1, keepdims=True), 1e-9)
        pa, pb = (p * e1).sum(1), (p * e2).sum(1)
        a = np.eye(m)[None] - e1[:, :, None] * e1[:, None] - e2[:, :, None] * e2[:, None]
        return a * weight[:, None, None], (e1 * pa[:, None] + e2 * pb[:, None] - p) * weight[:, None], ((p * p).sum(1) - pa ** 2 - pb ** 2) * weight
    P = x[:, :3]
    care = np.ones(n) if care is None else care
    area = np.linalg.norm(np.cross(P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]]), axis=1) / 2
    qa, qb, qc = planes(x[f[:, 0]], x[f[:, 1]], x[f[:, 2]], area * care[f].mean(1))
    for k in range(3):
        np.add.at(A, f[:, k], qa)
        np.add.at(b, f[:, k], qb)
        np.add.at(c, f[:, k], qc)
    around = [set() for _ in range(n)]
    edges = {}
    for i, t in enumerate(one):
        for k in range(3):
            around[t[k]].add(i)
            e = (min(t[k], t[(k + 1) % 3]), max(t[k], t[(k + 1) % 3]))
            edges[e] = edges.get(e, 0) + 1
    rim = np.zeros(n, bool)
    lines = [e for e, k in edges.items() if k == 1]
    for u, v in lines:
        rim[u] = rim[v] = True
    if lines:
        # The rim holds on to its own line.
        l = np.array(lines)
        for u, v in ((l[:, 0], l[:, 1]), (l[:, 1], l[:, 0])):
            w = x[v] - x[u]
            size = np.linalg.norm(w[:, :3], axis=1)
            w = w / np.maximum(np.linalg.norm(w, axis=1, keepdims=True), 1e-9)
            pa = (x[u] * w).sum(1)
            weight = size * 12.0
            np.add.at(A, u, (np.eye(m)[None] - w[:, :, None] * w[:, None]) * weight[:, None, None])
            np.add.at(b, u, (w * pa[:, None] - x[u]) * weight[:, None])
            np.add.at(c, u, ((x[u] ** 2).sum(1) - pa ** 2) * weight)
    stay = np.zeros(n, bool)
    if seams:
        stay = np.array([len(q) > 1 for q in cKDTree(P).query_ball_point(P, 0.06)])
    # Where a tube is sewn together two points share a place. Both sides lose the same points, so that no crack opens.
    twin = np.full(n, -1)
    if not seams:
        edge = np.flatnonzero(rim)
        if len(edge):
            for u, near in zip(edge, cKDTree(P[edge]).query_ball_point(P[edge], 0.06)):
                near = [int(edge[k]) for k in near if edge[k] != u]
                if len(near) == 1:
                    twin[u] = near[0]
    alive = np.ones(len(one), bool)
    stamp = np.zeros(n, int)
    heap = []

    def others(u):
        s = set()
        for i in around[u]:
            s.update(one[i])
        s.discard(u)
        return s

    def best(u):
        if stay[u]:
            return
        s = others(u)
        if rim[u]:
            count = {}
            for i in around[u]:
                for v in one[i]:
                    if v != u:
                        count[v] = count.get(v, 0) + 1
            s = [v for v in s if count[v] == 1 and rim[v]]
        if not s:
            return
        s = np.array(list(s))
        y = x[s]
        cost = np.einsum('ij,jk,ik->i', y, A[u], y) + 2 * y @ b[u] + c[u]
        # A small price on length stops long thin faces on flat ground.
        cost = np.maximum(cost, 0) + 1e-3 * ((y[:, :3] - P[u]) ** 2).sum(1)
        for k in np.argsort(cost)[:3]:
            heapq.heappush(heap, (float(cost[k]), stamp[u], u, int(s[k])))

    def turns(u, v):
        for i in around[u]:
            t = one[i]
            if v in t:
                continue
            old = np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]])
            q = [P[v] if k == u else P[k] for k in t]
            new = np.cross(q[1] - q[0], q[2] - q[0])
            size = np.sqrt((old @ old) * (new @ new))
            if new @ new < 1e-8 or old @ new < 0.35 * size:
                return True
        return False
    for u in range(n):
        if around[u]:
            best(u)
    size = lambda i: 2 if i in two else 1
    left = sum(size(i) for i in range(len(one)))
    out = []

    def now():
        k = [one[i] for i in np.flatnonzero(alive)]
        k += [one[i][::-1] for i in np.flatnonzero(alive) if i in two]
        return np.array(k, np.int32).reshape(-1, 3)

    def may(u, v):
        if u == v or not around[u] or not around[v]:
            return False
        shared = around[u] & around[v]
        return bool(shared) and len(others(u) & others(v)) == len(shared) and not turns(u, v)

    def merge(u, v):
        nonlocal left
        shared = around[u] & around[v]
        for i in shared:
            alive[i] = False
            left -= size(i)
            for k in one[i]:
                around[k].discard(i)
        for i in list(around[u]):
            one[i] = [v if k == u else k for k in one[i]]
            around[v].add(i)
        around[u] = set()
        A[v] += A[u]
        b[v] += b[u]
        c[v] += c[u]
        for k in others(v) | {v}:
            stamp[k] += 1
            best(k)

    for k, goal in enumerate(goals):
        if k == 2 and stay.any():
            free = np.flatnonzero(stay)
            stay[:] = False
            for u in free:
                if around[u]:
                    stamp[u] += 1
                    best(u)
        while left > goal and heap:
            _, s, u, v = heapq.heappop(heap)
            if s != stamp[u] or not around[u] or not around[v]:
                continue
            if not may(u, v):
                continue
            if twin[u] >= 0:
                if twin[v] < 0 or not may(twin[u], twin[v]):
                    continue
                merge(twin[u], twin[v])
            merge(u, v)
        out.append(now())
    return out
