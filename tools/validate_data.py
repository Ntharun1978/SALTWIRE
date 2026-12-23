"""Usage: python3 tools/validate_data.py   (exit code 0 means every check passed)"""
import itertools, json, math, pathlib, sys
def once(pairs):
    keys = [k for k, _ in pairs]
    twice = {k for k in keys if keys.count(k) > 1}
    if twice: raise SystemExit("A key appears twice: " + ", ".join(sorted(twice)))
    return dict(pairs)
D = {p.stem: json.loads(p.read_text(encoding="utf-8"), object_pairs_hook=once) for p in pathlib.Path("data").glob("*.json")}
def joined(a, b):
    if isinstance(a, list): return a + b
    if isinstance(a, dict): return {**a, **{k: joined(a[k], v) if k in a else v for k, v in b.items()}}
    return b
late = [(k, t) for f in sorted(D) if f.startswith("strings_r") for k, t in D[f].items() if isinstance(t, str)]
for key in sorted({k for k, _ in late}):  # the last file wins, so a shared key would silently change an earlier island's words
    if len({t for k, t in late if k == key}) > 1: raise SystemExit("Two islands use the text key " + key)
who = [n for f in sorted(D) if f.startswith("presentation_r") for n in D[f].get("people", {})]
if len(who) > len(set(who)): raise SystemExit("A person is described twice: " + ", ".join(sorted({n for n in who if who.count(n) > 1})))
for k in sorted(k for k in D if k[-3:-1] == "_r" and k[-1] in "23456789"):  # layout_r2.json adds to layout_r1.json
    base = k[:-3] + "_r1" if k[:-3] + "_r1" in D else k[:-3]
    D[base] = joined(D[base], D.pop(k))
T, Q, B, errors = D["tuning"], D["quests"], D["bosses"], []
def need(ok, msg):
    if not ok: errors.append(msg)

# 1. Quests: every requirement exists, everything can be reached
for qid, q in Q.items():
    for r in q["requires"]: need(r in Q, f"{qid}: unknown requirement {r}")
    need(q["next_step"].endswith("."), f"{qid}: next_step must be a sentence")
    if "boss" in q: need(q["boss"] in B, f"{qid}: unknown boss")
def closure(done, allowed):
    done = set(done)
    while True:
        slips = sum(g.startswith("slip_") for d in done for g in Q[d]["grants"])
        new = {i for i, q in Q.items() if i not in done and allowed(i, q)
               and set(q["requires"]) <= done and slips >= q.get("requires_slips", 0)}
        if not new: return done
        done |= new
r1 = {i for i, q in Q.items() if q["release"] == 1}
need(closure([], lambda i, q: q["release"] == 1) == r1, "Release 1 cannot be completed")
need(closure([], lambda i, q: True) == set(Q), "Some quests can never be reached")
if errors: sys.exit("\n".join("FAIL " + e for e in errors))  # the checks below need a sound quest list

# 2. All 24 island orders: one slip and 10 health each, channel only after the fourth
main = lambda x: [f"Q_{x}1", f"B_M{x}", f"Q_{x}2", f"B_G{x}", f"Q_{x}3"]
for order in itertools.permutations("ABCD"):
    done = {"Q_00"}
    for n, x in enumerate(order, 1):
        need("Q_40" not in closure(done, lambda i, q: i[0] == "Q" and i[2] == "4"), f"{order}: channel opens early")
        for step in main(x):
            need(set(Q[step]["requires"]) <= done, f"{order}: {step} blocked"); done.add(step)
        grants = [g for d in done for g in Q[d]["grants"]]
        need(sum(g.startswith("slip_") for g in grants) == n, f"{order}: wrong slip count")
        hp = T["player"]["health"] + grants.count("max_health_10") * T["player"]["health_per_guardian"]
        need(hp == 100 + 10 * n, f"{order}: wrong health")
    need("Q_40" in closure(done, lambda i, q: i == "Q_40"), f"{order}: channel stays shut")

# 3. Mystery: a scene may not show a fact before its slip count
def ancestors(q):
    out = {q}
    for r in Q[q]["requires"]: out |= ancestors(r)
    return out
seen = set()
for s in D["dialogue"]["scenes"]:
    need(s["id"] not in seen, f"duplicate scene {s['id']}"); seen.add(s["id"])
    for n in s["needs"]: need(n in Q, f"{s['id']}: unknown quest {n}")
    held = set().union(*(ancestors(n) for n in s["needs"])) if s["needs"] else set()
    earliest = max(s.get("min_slips", 0), sum(g.startswith("slip_") for h in held for g in Q[h]["grants"]))
    for f in s.get("facts", []):
        need(earliest >= D["dialogue"]["facts"][f], f"{s['id']} reveals {f} too early")
    for who, line, *only in s["lines"]:
        need(all(o.lstrip("!") in Q for o in only), f"{s['id']}: unknown quest in {only}")
        need(len(line) <= D["dialogue"]["max_chars"], f"{s['id']}: line too long: {line[:30]}")

# 4. Bosses: a player who starts 1.5 s late can still fill an opening's limit
hits, dmg = T["strike"]["hit_at_s"], T["strike"]["damage"]
def damage_in(seconds):
    total, chain = 0, 0
    while True:
        for t, d in zip(hits, dmg):
            if chain * hits[-1] + t > seconds + 1e-9: return total
            total += d
        chain += 1
for bid, b in B.items():
    if b["kind"] == "final": continue
    share = b["health"] / 2 / T["boss"][b["kind"] + "_openings_per_half"]
    for half in ("half_one", "half_two"):
        need(damage_in(b[half]["open_s"] - 1.5) >= share, f"{bid} {half}: opening too short")
        for a in b[half]["attacks"]: need(a["tell_s"] >= 1.0, f"{bid} {a['id']}: tell too short")
for eid, e in D["enemies"].items(): need(len(e["tells"]) >= 2, f"{eid}: needs two visual tells")

# 5. Layout: every thread pair is in range, and Rootline pairs really need Rootline
L = D["layout_r1"]
for area, a, b, kind in L["thread_pairs"]:
    d = math.dist(L[area][a], L[area][b])
    if kind in ("base", "shade"): need(d <= T["thread"]["range_m"], f"{a}-{b}: {d:.1f} m is too far")
    else: need(T["thread"]["range_m"] < d <= T["thread"]["range_rootline_m"], f"{a}-{b}: {d:.1f} m")

# 6. Touch buttons: size, gaps and screen edges
H = D["hud"]
for w, h in H["test_screens_dp"]:
    inset = H["test_inset_dp"]
    pos = {k: (inset + (w - 2 * inset) * c["x"] / 100, h * c["y"] / 100, c["d"]) for k, c in H["controls"].items()}
    for (n1, p), (n2, q) in itertools.combinations(pos.items(), 2):
        need(math.dist(p[:2], q[:2]) - (p[2] + q[2]) / 2 >= H["min_gap_dp"], f"{w}x{h}: {n1} is too close to {n2}")
    for n, (x, y, d) in pos.items():
        need(d >= H["min_hit_dp"] and x - d/2 >= 0 and x + d/2 <= w and y + d/2 <= h, f"{w}x{h}: {n} size or edge")

# 7. Reserved colours stay distinct in normal, red-weak and green-weak vision
VISION = {"normal": ((1,0,0),(0,1,0),(0,0,1)),
  "red-weak": ((.152286,1.052583,-.204868),(.114503,.786281,.099216),(-.003882,-.048116,1.051998)),
  "green-weak": ((.367322,.860646,-.227968),(.280085,.672501,.047413),(-.01182,.04294,.968881))}
def lab(code, m):
    v = [int(code[i:i+2], 16) / 255 for i in (1, 3, 5)]
    v = [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in v]
    v = [min(1, max(0, sum(a * b for a, b in zip(r, v)))) for r in m]
    rows = ((.4124,.3576,.1805,.9505), (.2126,.7152,.0722,1), (.0193,.1192,.9505,1.089))
    f = [sum(a * b for a, b in zip(r, v)) / r[3] for r in rows]
    f = [t ** (1/3) if t > .008856 else 7.787 * t + 16/116 for t in f]
    return 116 * f[1] - 16, 500 * (f[0] - f[1]), 200 * (f[1] - f[2])
def ciede2000(p, q):
    (l1, a1, b1), (l2, a2, b2), rad = p, q, math.radians
    c = (math.hypot(a1, b1) + math.hypot(a2, b2)) / 2
    g = .5 * (1 - math.sqrt(c**7 / (c**7 + 25**7)))
    a1, a2 = a1 * (1 + g), a2 * (1 + g)
    c1, c2 = math.hypot(a1, b1), math.hypot(a2, b2)
    h1, h2 = math.degrees(math.atan2(b1, a1)) % 360, math.degrees(math.atan2(b2, a2)) % 360
    dh = (h2 - h1 + 180) % 360 - 180
    hm, lm, cm = (h1 + dh / 2) % 360, (l1 + l2) / 2, (c1 + c2) / 2
    dhh = 2 * math.sqrt(c1 * c2) * math.sin(rad(dh / 2))
    t = 1 - .17*math.cos(rad(hm-30)) + .24*math.cos(rad(2*hm)) + .32*math.cos(rad(3*hm+6)) - .2*math.cos(rad(4*hm-63))
    sl, sc, sh = 1 + .015*(lm-50)**2 / math.sqrt(20+(lm-50)**2), 1 + .045*cm, 1 + .015*cm*t
    rt = -2 * math.sqrt(cm**7 / (cm**7 + 25**7)) * math.sin(rad(60 * math.exp(-((hm-275)/25)**2)))
    x, y, z = (l2-l1)/sl, (c2-c1)/sc, dhh/sh
    return math.sqrt(x*x + y*y + z*z + rt*y*z)
P, worst = D["palette"], 999
for (rn, rc), (sn, scol), (vn, m) in itertools.product(P["reserved"].items(), P["scenery"].items(), VISION.items()):
    d = ciede2000(lab(rc, m), lab(scol, m)); worst = min(worst, d)
    need(d >= P["min_delta_e"], f"{rn} vs {sn} in {vn} vision: {d:.1f}")

# 8. Upgrades and the example save
seals = sum(q["grants"].count("seal") for q in Q.values())
need(seals == sum(u["cost"] for u in D["upgrades"].values()), "seals earned and seals spent differ")
S = D["save_example"]
need(S["schema"] == T["save"]["schema"], "save schema differs from tuning")
for i in S["quests_done"] + S["claimed"]: need(i in Q, f"save: unknown quest {i}")
for i in S["scenes_heard"]: need(i in seen, f"save: unknown scene {i}")

print(f"{len(Q)} quests, {len(seen)} scenes, {len(B)} bosses, closest reserved colour {worst:.1f}")
print("\n".join("FAIL " + e for e in errors) or "ALL CHECKS PASSED")
sys.exit(bool(errors))
