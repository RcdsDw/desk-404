#!/usr/bin/env python3
"""Lance le joueur virtuel (dev/econ_bot) sur plusieurs graines et plusieurs façons de jouer, et résume (WSL, headless).

    python3 dev/econ_runs.py [--seeds 1,2,3,4,5] [--mix "" "10,10" "2,18"] [--hours 6] [--out runs.json] [--godot CHEMIN]

Chaque passage écrit une ligne « RESUME {json} » ; ce script les rassemble (--out) et imprime, par façon de jouer :
les jalons (premier achat de chaque étage, coffre), l'attente avant chaque étage, la plus longue attente entre deux achats
utiles par demi-heure de jeu, et le temps où le guichet reste arrêté en ton absence (jeu mixte).
À lancer depuis la racine d'une copie importée du jeu ; un seul Godot à la fois dans une copie.
"""
import argparse
import json
import os
import statistics
import subprocess
import sys

FLOORS = ["Sous-sol", "Tri", "Atelier", "Tubes", "Archives", "Rêves", "Amours", "Direction"]
SLICES = [(0, 30), (30, 60), (60, 90), (90, 120), (120, 150), (150, 180)]


def run(godot, seed, mix, hours):
    env = dict(os.environ, ECON_SEED=str(seed), ECON_MIX=mix, ECON_HOURS=str(hours))
    out = subprocess.run([godot, "--headless", "--audio-driver", "Dummy", "--path", ".", "res://dev/econ_bot.tscn"],
                         env=env, capture_output=True, text=True, timeout=1800).stdout
    for line in out.splitlines():
        if line.startswith("RESUME "):
            return json.loads(line[7:])
    sys.exit("pas de RESUME (graine %d, jeu %r) :\n%s" % (seed, mix, out[-3000:]))


def gaps_by_slice(useful, end_s):
    """Plus longue attente (min) entre deux achats utiles, rangée dans la demi-heure où elle se termine (jusqu'au coffre)."""
    pts = [0.0] + sorted(t for t in useful if t <= end_s) + [end_s]
    best = [0.0] * len(SLICES)
    for a, b in zip(pts, pts[1:]):
        for k, (lo, hi) in enumerate(SLICES):
            if lo * 60 < b <= hi * 60:
                best[k] = max(best[k], (b - a) / 60.0)
    return best


def summary(rows):
    def m(vals):
        vals = [v for v in vals if v is not None and v >= 0]
        return (statistics.mean(vals), min(vals), max(vals)) if vals else (float("nan"),) * 3

    print("  jalons (min) : moyenne [plus tôt, plus tard]")
    for i, name in enumerate(FLOORS):
        a, lo, hi = m([r["floors"][i] / 60.0 if r["floors"][i] >= 0 else None for r in rows])
        print("    %-10s %6.1f  [%6.1f, %6.1f]" % (name, a, lo, hi))
    for key, name in (("dossier15", "15e dossier"), ("vault", "coffre")):
        a, lo, hi = m([r[key] / 60.0 if r[key] >= 0 else None for r in rows])
        print("    %-10s %6.1f  [%6.1f, %6.1f]" % (name, a, lo, hi))
    print("  attente avant chaque étage (min)")
    for i in range(1, len(FLOORS)):
        a, lo, hi = m([(r["floors"][i] - r["floors"][i - 1]) / 60.0 if r["floors"][i] >= 0 else None for r in rows])
        print("    %-10s %6.1f  [%6.1f, %6.1f]" % (FLOORS[i], a, lo, hi))
    print("  plus longue attente sans achat utile, par demi-heure (min, jusqu'au coffre)")
    per = [gaps_by_slice(r["useful"], r["vault"] if r["vault"] > 0 else r["hours"] * 3600) for r in rows]
    for k, (lo_s, hi_s) in enumerate(SLICES):
        a, lo, hi = m([p[k] for p in per])
        print("    %3d-%3d    %6.1f  [%6.1f, %6.1f]" % (lo_s, hi_s, a, lo, hi))
    st = [sum(r["stall"].values()) / 60.0 for r in rows]
    if any(r["mix"][1] > 0 for r in rows):
        a, lo, hi = m(st)
        print("  guichet arrêté en ton absence (min) : %.1f [%.1f, %.1f] (récit %.1f, assemblage %.1f, Poussière %.1f)" % (
            a, lo, hi, statistics.mean(r["stall"]["recit"] / 60 for r in rows),
            statistics.mean(r["stall"]["assemblage"] / 60 for r in rows), statistics.mean(r["stall"]["poussiere"] / 60 for r in rows)))
    print("  achats : %.0f, paliers atteints : %.0f, âmes : %.0f" % (statistics.mean(r["purchases"] for r in rows),
                                                                     statistics.mean(r["tiers_hit"] for r in rows),
                                                                     statistics.mean(r["souls"] for r in rows)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seeds", default="1,2,3,4,5")
    ap.add_argument("--mix", nargs="*", default=["", "10,10", "2,18"])
    ap.add_argument("--hours", type=float, default=6.0)
    ap.add_argument("--out", default="")
    ap.add_argument("--godot", default=os.path.expanduser("~/godot/Godot_v4.7.2-stable_linux.x86_64"))
    a = ap.parse_args()
    seeds = [int(s) for s in a.seeds.split(",") if s]
    allrows = {}
    for mix in a.mix:
        rows = [run(a.godot, s, mix, a.hours) for s in seeds]
        allrows[mix] = rows
        print("=== jeu %s (%d graines)" % ("mixte %s min présent / absent" % mix if mix else "à la main", len(rows)))
        summary(rows)
    if "" in allrows:
        base = statistics.mean(r["vault"] for r in allrows[""] if r["vault"] > 0)
        for mix, rows in allrows.items():
            if mix:
                v = [r["vault"] for r in rows if r["vault"] > 0]
                if v:
                    print("coffre, jeu %s / à la main : ×%.2f" % (mix, statistics.mean(v) / base))
    if a.out:
        with open(a.out, "w") as f:
            json.dump(allrows, f)


if __name__ == "__main__":
    main()
