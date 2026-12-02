#!/usr/bin/env python3
"""Turn duel_sim results (duels_*.jsonl) into win-rate tables (Markdown on stdout).

Win rate counts a draw as half a win. The +/- is the 95% margin of error: a build at
54% +/- 3% is clearly above 50%; one at 53% +/- 6% might just be luck.
"""
import glob
import json
import math
import os
import statistics
import sys
from collections import defaultdict

ORDER_NAMES = {"bastion": "Bastion Knight", "blood": "Blood Knight", "constellation": "Constellation Knight",
               "sylph": "Sylph Archer", "outrider": "Outrider", "trickster": "Trickster",
               "necromancer": "Necromancer", "elemental": "Elemental Mage", "chronomancer": "Chronomancer"}
ORDERS = list(ORDER_NAMES)


class Rec:
    def __init__(self):
        self.n = 0
        self.score = 0.0
        self.win_times = []
        self.win_hp = []
        self.draws = 0

    def add(self, result, time, hp_left):
        self.n += 1
        if result == "win":
            self.score += 1
            self.win_times.append(time)
            self.win_hp.append(hp_left)
        elif result == "draw":
            self.score += 0.5
            self.draws += 1

    def rate(self):
        return self.score / self.n if self.n else 0.0

    def margin(self):
        if not self.n:
            return 0.0
        p = self.rate()
        return 1.96 * math.sqrt(max(p * (1 - p), 0.0001) / self.n)


def pct(x):
    return f"{x * 100:.0f}%"


def verdict(r):
    lo, hi = r.rate() - r.margin(), r.rate() + r.margin()
    if r.n < 30:
        return "too few fights"
    if lo > 0.55:
        return "**strong**"
    if hi < 0.45:
        return "**weak**"
    if lo > 0.5:
        return "a bit strong"
    if hi < 0.5:
        return "a bit weak"
    return "fair"


def table(title, recs, label, note=""):
    out = [f"## {title}", ""]
    if note:
        out += [note, ""]
    out += [f"| {label} | fights | win rate | ± | verdict | avg win time | hp left when winning |",
            "|---|---:|---:|---:|---|---:|---:|"]
    for k, r in sorted(recs.items(), key=lambda kv: -kv[1].rate()):
        wt = f"{statistics.mean(r.win_times):.1f}s" if r.win_times else "-"
        wh = pct(statistics.mean(r.win_hp)) if r.win_hp else "-"
        out.append(f"| {k} | {r.n} | {pct(r.rate())} | {r.margin() * 100:.0f}% | {verdict(r)} | {wt} | {wh} |")
    return out + [""]


def matrix(title, keys, cells, note=""):
    out = [f"## {title}", ""]
    if note:
        out += [note, ""]
    out.append("| row beats column → | " + " | ".join(keys) + " |")
    out.append("|---|" + "---:|" * len(keys))
    for a in keys:
        row = []
        for b in keys:
            r = cells.get((a, b))
            row.append(f"{pct(r.rate())} ({r.n})" if r and r.n else "-")
        out.append(f"| **{a}** | " + " | ".join(row) + " |")
    return out + [""]


def main():
    folder = sys.argv[1] if len(sys.argv) > 1 else "build/duels"
    duels = []
    for f in sorted(glob.glob(os.path.join(folder, "duels_*.jsonl"))):
        for line in open(f):
            line = line.strip()
            if line:
                duels.append(json.loads(line))
    if not duels:
        print("no duels found in", folder)
        return

    by = {k: defaultdict(Rec) for k in ["char", "order", "weapon", "build", "skill", "side"]}
    mx_char, mx_order, mx_weapon = defaultdict(Rec), defaultdict(Rec), defaultdict(Rec)
    mirror = Rec()
    skill_casts = defaultdict(list)
    ults = defaultdict(list)
    blood = []
    weapons_used = {}
    elements = defaultdict(Rec)
    times = [d["time"] for d in duels]
    draws = sum(1 for d in duels if d["winner"] == "draw")

    def wname(x):
        return x["main"] + (" + " + x["off"] if x["off"] else "")

    for d in duels:
        for me, foe in (("a", "b"), ("b", "a")):
            x, y = d[me], d[foe]
            res = "draw" if d["winner"] == "draw" else ("win" if d["winner"] == me else "loss")
            t, hp = d["time"], x["hp_left"]
            build = f"{ORDER_NAMES[x['order']]} · {wname(x)}"
            ybuild = f"{ORDER_NAMES[y['order']]} · {wname(y)}"
            if build == ybuild:
                if me == "a":
                    mirror.add("win" if res == "win" else res, t, hp)
                continue   # a build against itself says nothing about its strength
            by["char"][x["char"]].add(res, t, hp)
            by["order"][ORDER_NAMES[x["order"]]].add(res, t, hp)
            by["weapon"][wname(x)].add(res, t, hp)
            by["build"][build].add(res, t, hp)
            by["side"]["defender team" if me == "a" else "raider team"].add(res, t, hp)
            mx_char[(x["char"], y["char"])].add(res, t, hp)
            mx_order[(ORDER_NAMES[x["order"]], ORDER_NAMES[y["order"]])].add(res, t, hp)
            mx_weapon[(wname(x), wname(y))].add(res, t, hp)
            weapons_used[wname(x)] = x["weapon"]
            for s in x["loadout"]:
                if s:
                    by["skill"][s].add(res, t, hp)
                    skill_casts[s].append(x["casts"].get(s, 0))
            ults[ORDER_NAMES[x["order"]]].append(x["ults"])
            if x["order"] == "blood":
                blood.append(x["blood_price"])
            if x["element"]:
                elements[x["element"]].add(res, t, hp)

    L = ["# Core Clash: medieval PvP duel report", ""]
    L += [f"- **{len(duels)} duels**, {draws} draws ({pct(draws / len(duels))}) after the 2-minute limit.",
          f"- Fight length: median **{statistics.median(times):.1f}s**, "
          f"25% of fights end before {sorted(times)[len(times) // 4]:.1f}s, 25% last longer than {sorted(times)[3 * len(times) // 4]:.1f}s.",
          f"- Fairness checks: defender team wins {pct(by['side']['defender team'].rate())}, raider team "
          f"{pct(by['side']['raider team'].rate())} (should be ~50%). Same build vs same build: the first side wins "
          f"{pct(mirror.rate())} of {mirror.n} (should be ~50%).",
          "- Win rate counts a draw as half a win. ± = 95% margin of error. "
          "\"strong\" / \"weak\" = clearly above 55% / below 45% even at the edge of the margin.", ""]
    L += table("Character classes", by["char"], "class")
    L += matrix("Class vs class", ["knight", "archer", "mage"], mx_char, "Win rate of the row class against the column class (fights in brackets).")
    L += table("Sub-classes (orders)", by["order"], "sub-class", "Each sub-class with every weapon of its class, against everything.")
    L += matrix("Sub-class vs sub-class", [ORDER_NAMES[o] for o in ORDERS], mx_order)
    L += table("Weapons", by["weapon"], "weapon (+ off-hand)", "Every sub-class of the class with this weapon. Weapons used: " +
               ", ".join(f"{k}: {v}" for k, v in sorted(weapons_used.items())) + ".")
    L += table("Full builds (sub-class · weapon)", by["build"], "build")
    wkeys = sorted(by["weapon"], key=lambda k: -by["weapon"][k].rate())
    L += matrix("Weapon vs weapon", wkeys, mx_weapon)
    L += ["## Skills", "",
          "Win rate of builds that had this skill on Q/W/E (loadouts are random, so a skill well above its "
          "weapon's win rate is pulling its weight). \"cast per fight\" shows whether the bot could use it at all.", "",
          "| skill | weapon | fights | win rate | ± | cast per fight | never cast |", "|---|---|---:|---:|---:|---:|---:|"]
    import re
    skill_class = {}
    src = open(os.path.join(os.path.dirname(__file__), "..", "scripts", "player", "skills.gd")).read()
    for m in re.finditer(r'"(\w+)": \{"class": "(\w+)"', src):
        skill_class[m.group(1)] = m.group(2)
    for s, r in sorted(by["skill"].items(), key=lambda kv: (skill_class.get(kv[0], ""), -kv[1].rate())):
        c = skill_casts[s]
        never = sum(1 for v in c if v == 0) / len(c)
        L.append(f"| {s} | {skill_class.get(s, '?')} | {r.n} | {pct(r.rate())} | {r.margin() * 100:.0f}% | "
                 f"{statistics.mean(c):.1f} | {pct(never)} |")
    L += ["", "## Ultimates (R) used per fight", "", "| sub-class | avg R casts |", "|---|---:|"]
    for o, v in sorted(ults.items()):
        L.append(f"| {o} | {statistics.mean(v):.1f} |")
    if blood:
        L += ["", f"Blood Knight used Blood Price {statistics.mean(blood):.1f} times per fight."]
    if elements:
        L += ["", "## Elemental Mage by element", ""]
        L += [f"- {k}: {pct(r.rate())} ± {r.margin() * 100:.0f}% ({r.n} fights)" for k, r in sorted(elements.items())]
    print("\n".join(L))


if __name__ == "__main__":
    main()
