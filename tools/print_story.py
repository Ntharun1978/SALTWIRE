"""Usage: python3 tools/print_story.py [--order DCBA] [--ending C] [--late] [--ui]
Prints the whole story as a script a person can read, in the order it plays.
--order  the order of the four islands. Default ABCD.
--ending A, B or C. Default A.
--late   Iri says "I thought there'd be another boat" instead of apologising.
--ui     also prints objectives, notes, recaps, people, rumours, finds and controls text."""
import argparse, json, pathlib, sys
a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
a.add_argument("--order", default="ABCD"); a.add_argument("--ending", default="A", choices="ABC")
a.add_argument("--late", action="store_true"); a.add_argument("--ui", action="store_true")
o = a.parse_args()
if sorted(o.order) != list("ABCD"): sys.exit("--order needs each of A, B, C and D once")
ROOT = pathlib.Path(__file__).resolve().parent.parent / "data"
def joined(x, y):
    if isinstance(x, list): return x + y
    if isinstance(x, dict): return {**x, **{k: joined(x[k], v) if k in x else v for k, v in y.items()}}
    return y
def load(stem):
    out = None
    for p in sorted(ROOT.glob(stem + "*.json")):
        if p.stem == stem or p.stem[len(stem):-1] == "_r":
            d = json.loads(p.read_text(encoding="utf-8")); out = d if out is None else joined(out, d)
    return out
S = {s["id"]: s for s in load("dialogue")["scenes"]}
T, Q, P, B = load("strings"), load("quests"), load("presentation"), load("bosses")

# What happens, in play order: a scene id, "+quest" when a quest is done, or "=key" for a note or objective.
MAIN = {
 "0": "=q00_goal_1 Q00_SCALE Q00_WHEEL =q00_goal_2 Q00_TAGS =q00_goal_3 Q00_VOICE =q00_goal_4 Q00_CANAL Q00_CROSSED =q00_goal_5 Q00_NIPPER Q00_PULSE =q00_goal_6 Q00_NOTES =q00_goal_7 Q00_SEND +Q_00",
 "A": "=a1_goal_0 A1_ARRIVE =a1_goal_tile =tile_taken =a1_goal_1 A1_DAUGHTER =a1_goal_2 A1_SLUICE +Q_A1 MA_START MA_FREE +B_MA =a2_goal_0 =a2_goal_1 A2_BASKETS =a2_goal_2 =a2_goal_3 A2_NAMES +Q_A2 GA_START GA_HALF GA_FREE +B_GA A3_NOTE A3_HOME +Q_A3",
 "B": "B1_ARRIVE =b1_goal_0 B1_RUMI B1_ROUTES =b1_goal_1 =b1_goal_2 B1_STEAM =b1_goal_3 B1_WINDOW +Q_B1 MB_START MB_HALF MB_FREE +B_MB =b2_goal_0 =b2_goal_1 B2_VIEW B2_CART =b2_goal_2 =bowl_copy =bowl_real =b2_goal_3 B2_BOWL +Q_B2 GB_START GB_HALF GB_FREE +B_GB =b3_goal_0 B3_LAUGH =b3_goal_1 B3_ROLL +Q_B3 B3_AFTER",
 "C": "=c1_goal_0 C1_ARRIVE C1_HANDS C1_PRACTICE =c1_goal_1 C1_SILENCE +Q_C1 MC_START MC_HALF MC_FREE +B_MC =c2_goal_0 C2_SCARF =c2_goal_1 C2_PLAY =c2_goal_2 C2_HORN +Q_C2 GC_START GC_HALF GC_FREE +B_GC C3_SAIL =sailskin_help =c3_goal_0 C3_VOICE +Q_C3 C3_AFTER",
 "D": "D1_ARRIVE D1_SIGN =d1_goal_0 D1_BAR =d1_goal_1 D1_RUSHED D1_GATE =d1_goal_2 D1_TIDE D1_ROOMS D1_PALMS =d1_goal_3 D1_BOUNCE D1_OPEN =d1_goal_4 +Q_D1 MD_START MD_HALF MD_FREE +B_MD =d2_goal_0 =d2_goal_1 D2_WALL =d2_goal_2 D2_LENS +Q_D2 GD_START GD_HALF GD_FREE +B_GD =d3_goal_0 D3_SWITCHES =d3_goal_1 D3_REGISTER =d3_goal_2 D3_HOME +Q_D3",
 "E": "+Q_40 =q41_goal_0 Q41_BUOY Q41_FOG Q41_TOWN =q41_goal_1 Q41_DOCK =q41_goal_2 =crate_taken =q41_goal_3 Q41_NURSE =oar_got +Q_41 Q41_PARCELS Q41_BAKER Q41_CHILD =q42_goal_0 Q42_BRACE =q42_goal_1 Q42_LATE Q42_SORRY %s =q42_goal_2 Q42_TELL +Q_42 =q43_goal_0 Q43_CABLE =q43_goal_1 Q43_FLUE Q43_BELL =q43_goal_3 Q43_ROPE =q43_goal_4 Q43_LAMP =q43_goal_5 Q43_TOP =q43_goal_6 Q43_DOOR +Q_43 =hall_ask BF_START BF_STUCK BF_WRONG BF_SWAP BF_ONE BF_TWO BF_CRACK BF_COPIES BF_FALSE BF_FLOOD_LINE BF_FOUND BF_COPIES_TWO BF_EYE BF_SCAN BF_WAIT BF_CALL_1 BF_EARLY BF_OPEN BF_DONE_1 BF_CALL_2 BF_BARRED BF_NO_MEANS_NO BF_DONE_2 BF_CALL_3 BF_DONE_3 BF_LISTEN BF_OIL +B_BF Q50_DESK" % ("Q42_BOAT" if o.late else "Q42_SEAT"),
}
SIDE = {
 "A": "SA1_START =board_low =board_high SA1_BOARDS =sa1_goal_2 SA1_END +S_A1 SA2_START =sa2_goal_1 SA2_END +S_A2",
 "B": "SB1_START =sb1_goal_1 SB1_GO =sb1_goal_2 SB1_HOT SB1_END +S_B1 SB2_START =sb2_goal_1 =sb2_goal_2 SB2_END +S_B2",
 "C": "SC1_START =sc1_goal_1 SC1_FLAG =sc1_goal_2 =sc1_goal_3 SC1_END +S_C1 SC2_START =sc2_goal_1 SC2_HAT =sc2_goal_2 SC2_END +S_C2",
 "D": "=sd1_goal_0 SD1_START =sd1_goal_1 =sd1_goal_2 SD1_FIT =sd1_goal_3 SD1_END +S_D1 =sd2_goal_0 SD2_START =sd2_goal_1 SD2_LOOP SD2_END +S_D2",
}
done, seen, count = set(), set(), [0, 0]
def name(q): return B[Q[q]["boss"]]["name"] if "boss" in Q[q] else Q[q]["title"]
def head(text): print("\n" + "=" * 78 + "\n" + text + "\n" + "=" * 78)
def scene(i):
    s = S[i]; seen.add(i); count[0] += 1
    bark = "  (called out during play)" if i in P["barks"] else ""
    needs = "".join(", after " + n for n in s["needs"]) + (", %d slips" % s["min_slips"] if "min_slips" in s else "")
    print("\n%s | %s%s%s" % (i, s["when"], needs, bark))
    if any(n not in done for n in s["needs"]) and not i.endswith(("_FREE", "NOTE")): print("  !! PLAYS TOO EARLY HERE")
    for who, line, *only in s["lines"]:
        if only and (only[0].lstrip("!") in done) == only[0].startswith("!"): continue
        count[1] += 1
        print("  %-14s %s" % ("" if who == "Caption" else who.upper() + ":", line))
    if "choice" in s: print("  %-14s %s" % ("[choice]", "  /  ".join(s["choice"]["options"])))
def play(steps):
    for x in steps.split():
        if x[0] == "=": print("    > " + T[x[1:]].replace("%s", "fish"))
        elif x[0] == "+":
            done.add(x[1:]); print("\n    * Delivered: %s.  Recap: %s" % (name(x[1:]), T["events"].get(x[1:], "")))
        else:
            q = next((n for n, d in Q.items() if n not in done and set(d["requires"]) <= done and x in ("MA_START", "GA_START", "MB_START", "GB_START", "MC_START", "GC_START", "MD_START", "GD_START", "BF_START") and d.get("boss") == x[:2]), None)
            if q: print("    > " + Q[q]["next_step"])
            if x[-5:] == "_FREE": done.add("B_" + x[:2])
            scene(x)
head("SPINDLE QUAY"); play(MAIN["0"])
for n, x in enumerate(o.order, 1):
    head("%s  (island %d)" % (T["region_" + x].upper(), n)); play(MAIN[x])
    print("\n    ~ radio"); scene("RADIO_%d" % n)
    print("\n--- side stories"); play(SIDE[x])
head("BELLWAKE"); play(MAIN["E"])
print("\n    > %s" % T["decide_intro"])
for k in "ABC": print("    > %s: %s" % (T["decide_" + k], " ".join(T["decide_%s_lines" % k])))
head("ENDING " + o.ending); done.add("Q_50" + o.ending)
E = P["endings"]; seen.add("END_" + o.ending); count[0] += 1
for beat in E[o.ending]["beats"] + E["dock_early" if o.late else "dock_sorry"]["beats"]:
    if "line" in beat:
        who, line = S["END_" + o.ending]["lines"][beat["line"]][:2]; count[1] += 1; print("  %-14s %s" % (who.upper() + ":", line))
    if "caption" in beat: print("  %-14s %s" % ("", T[beat["caption"]]))
head("CREDITS"); print("\n".join("  " + c for c in T["credits_lines"])); print("\n    > " + T["after_free"])
scene("AFTER_" + o.ending); scene("Q50_AGAIN")
rest = [i for i in S if i not in seen]
print("\nNot in this run: " + ", ".join(rest)); print("%d scenes, %d lines" % tuple(count))
known = {"R1_END", "END_A", "END_B", "END_C", "AFTER_A", "AFTER_B", "AFTER_C", "Q42_SEAT", "Q42_BOAT"}
if set(rest) - known: sys.exit("Scenes this script does not know where to put: " + ", ".join(set(rest) - known))
if o.ui:
    head("LETTERS (title: next step)")
    for i, q in Q.items(): print("  %-6s %s: %s" % (i, name(i), q["next_step"]))
    head("PEOPLE"); print("\n".join("  %s: %s" % p for p in P["people"].items()))
    head("RUMOURS AND POSTS")
    for l in P["landmarks"].values(): print("  %s: %s" % (l["name"], l["rumour"]))
    for p in P["posts"].values(): print("  %s: %s" % (p["name"], p["hint"]))
    head("ALL OTHER TEXT")
    def walk(d, at):
        for k, v in (d.items() if isinstance(d, dict) else enumerate(d)):
            if isinstance(v, str): print("  %-34s %s" % (at + str(k), v))
            else: walk(v, at + str(k) + "/")
    walk(T, "")
