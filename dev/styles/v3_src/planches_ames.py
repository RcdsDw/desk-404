# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — les âmes, planches complètes (36 du premier jet, 24 nouvelles, 15 de dossier, yeux animés).
Usage :
    python3 planches_ames.py [toutes | base | nouvelles | speciaux | yeux]
    python3 planches_ames.py test [base|alt|duo] g_nom1 g_nom2 ...    essai dans $DESK404_TMP/test.png
Mêmes toises que build.py (importé en lecture seule). Rendu en mémoire : aucune fenêtre, Godot n'est pas lancé."""
import os, sys
from kit import *
import build
from build import HERE, OUT, TMP, SCALE, header, lineup


def modules():
    import fantomes
    out = [fantomes]
    for name in ("fantomes_b", "speciaux"):
        try:
            out.append(__import__(name))
        except ImportError:
            pass
    return out


def trouve(nom):
    for m in modules():
        if hasattr(m, nom):
            return getattr(m, nom)
    raise SystemExit("âme inconnue : " + nom)


def planche(chars_of, title, sub, name, cols=6):
    """chars_of(S) -> liste de personnages (dicts P). Une toise par rangée."""
    n = len(chars_of(Svg(10, 10)))
    rows = (n + cols - 1) // cols
    S = Svg(60 + cols * 290 + 60, 150 + rows * 418 + 16)
    header(S, title, sub)
    lineup(S, chars_of(S), 60, 150, cols)
    os.makedirs(os.path.join(HERE, "svg"), exist_ok=True)
    render(S.tostring(SCALE), os.path.join(OUT, name + ".png"), svg_out=os.path.join(HERE, "svg", name + ".svg"))
    print(name, "ok")


def do_base():
    build.do_fantomes()            # planches 1 et 2 : les 36 du premier jet (chat roux, badge neutre)
    print("planche_v3_fantomes_1 / _2 ok")


def do_nouvelles():
    import fantomes_b
    betes = [f for f in fantomes_b.NOUVEAUX if f in fantomes_b.BETES]
    gens = [f for f in fantomes_b.NOUVEAUX if f not in fantomes_b.BETES]
    planche(lambda S: [f(S) for f in betes], "Âmes à poil et à plume, la suite",
            "Douze bêtes de plus, de l'escargot à la girafe. Toujours pas deux tailles ni deux couleurs pareilles.",
            "planche_v3_fantomes_3")
    planche(lambda S: [f(S) for f in gens], "Âmes à chapeau, la suite",
            "Douze humains de plus. Coiffes molles, posées sur le crâne, jamais pointues.",
            "planche_v3_fantomes_4")


def do_speciaux():
    import speciaux
    def chars(S):
        out = []
        for f in speciaux.SPECIAUX:
            ch = f(S)
            out.append(dict(ch, emo="%s · %s" % (ch["job"], ch["emo"])))
        return out
    n = len(speciaux.SPECIAUX)
    combien = "Quinze âmes" if n == 15 else "%d âmes sur quinze (les autres restent à dessiner)" % n
    planche(chars, "Les dossiers prioritaires",
            combien + " qui ont une histoire à raconter avant de chercher leur objet. Chacune porte un détail de la sienne.",
            "planche_v3_speciaux", cols=5)


YEUX = ["g_chien", "g_chat", "g_hibou", "g_grenouille", "g_raton", "g_stagiaire",
        "g_pirate", "g_clown", "g_rockeur", "g_savante", "g_d104", "g_d101", "g_d112", "g_d114"]


def do_yeux():
    def chars(S):
        out = []
        for nom in YEUX:
            f = trouve(nom)
            a = f(S)
            b = f(S, yeux="alt")
            out.append(a)
            out.append(dict(b, name=a["name"], emo="l'autre état des yeux"))
        return out
    planche(chars, "Les yeux",
            "Chaque âme a deux états : celui des planches, et l'autre. Qui a les yeux ouverts cligne ; qui sourit les yeux clos les ouvre un instant.",
            "planche_v3_yeux")


def do_test(args):
    mode = "base"
    if args and args[0] in ("base", "alt", "duo"):
        mode, args = args[0], args[1:]
    chars_f = []
    for nom in args:
        f = trouve(nom)
        if mode in ("base", "duo"):
            chars_f.append((f, "base"))
        if mode in ("alt", "duo"):
            chars_f.append((f, "alt"))
    cols = min(6, max(1, len(chars_f)))
    rows = (len(chars_f) + cols - 1) // cols
    S = Svg(60 + cols * 290 + 60, 30 + rows * 418 + 16)
    lineup(S, [f(S, yeux=y) for f, y in chars_f], 60, 30, cols)
    os.makedirs(TMP, exist_ok=True)
    render(S.tostring(1.0), os.path.join(TMP, "test.png"), svg_out=os.path.join(TMP, "test.svg"))
    print("ok", S.w, S.h)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "toutes"
    if what == "test":
        do_test(sys.argv[2:])
    else:
        if what in ("base", "toutes"):
            do_base()
        if what in ("nouvelles", "toutes"):
            do_nouvelles()
        if what in ("speciaux", "toutes"):
            do_speciaux()
        if what in ("yeux", "toutes"):
            do_yeux()
