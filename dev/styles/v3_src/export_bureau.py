# -*- coding: utf-8 -*-
"""Desk 404 · les stagiaires squelettes dans le bureau du guichet -> images du jeu (art/bureau/) et table
`scripts/art/office_crew_data.gd`. Rendu librsvg en mémoire : aucune fenêtre, Godot n'est pas lancé.

Usage :
    python3 export_bureau.py             écrit les images et la table
    python3 export_bureau.py --check     n'écrit rien : liste ce qui serait exporté

Les mêmes stagiaires que ceux de l'Atelier (squelettes.py), démontés pour marcher et travailler dans la pièce :
    torse_<id>          bassin, côtes et ce qu'il porte (squelettes.torse) ; pivot : le milieu des pieds
    jambe_g, jambe_d    une jambe entière, raide ; pivot : la hanche
    bras_brassard       le bras au brassard rouge de la déléguée ; pivot : l'épaule
    avant_bras_nu       l'avant-bras et la main, sans pinceau ; pivot : le coude
et leurs accessoires (accessoires_bureau.py) : marteau, plumeau, arrosoir, balai, chiffon, carton, escabeau, nacelle,
corde, nuage de poussière, éclat, goutte. Les têtes, le bras et l'ombre sont ceux de art/atelier/ (export_squelettes.py).
Même échelle que les stagiaires de l'Atelier (2 unités de dessin = 1 px = 2 px d'image) : le jeu les réduit dans la pièce.
"""
import os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *                    # noqa: E402,F401
import squelettes as sq              # noqa: E402
import accessoires_bureau as ab      # noqa: E402
import export_squelettes as ex       # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "art", "bureau")
DATA_GD = os.path.join(ROOT, "scripts", "art", "office_crew_data.gd")
U = 0.5                              # px logiques par unité de dessin
HANCHE = (7.4, -38.5)                # la hanche droite de l'image (celle de squelettes.jambes), depuis le milieu des pieds


def p_jambe(sg):
    """Une jambe de squelettes.jambes(), dans le repère de sa hanche."""
    def build(S):
        o = sq.Os()
        hip, knee, ankle = (0.0, 0.0), (sg * 1.2, 14.0), (sg * 2.0, 29.0)
        o.shaft(hip, knee, 6.2).shaft(knee, ankle, 6.2).knob(knee, 4.3)
        o.oval((sg * 5.8, 33.3), 8.8, 5.0, rot=sg * 4)
        return o.svg()
    return build


def p_torse(ident):
    """Le tronc d'un stagiaire : bassin, côtes, et ce qu'il porte sur lui (squelettes.torse, comme dans l'Atelier)."""
    def build(S):
        return sq.torse(S, ident)
    return build


def p_bras_brassard(S):
    """Le bras de la déléguée : l'épaule en (0, 0), le coude en (0, L1), le brassard rouge enfilé dessus."""
    return sq.Os().shaft((0, 0), (0, sq.L1), 6.0).knob((0, 0), 4.9).svg() + sq.brassard((0, 0), (0, sq.L1))


def collect():
    """Les cinq premiers torses, puis les accessoires, puis les cinq derniers torses : chaque image garde son rang (donc
    la graine de son grain) d'un export à l'autre ; on ajoute toujours à la fin."""
    parts = [("jambe_g", p_jambe(-1)), ("jambe_d", p_jambe(1)), ("bras_brassard", p_bras_brassard)]
    torses = []
    for f in sq.STAGIAIRES:
        ident = f(Svg(10, 10), "repos")["id"]
        torses.append(("torse_" + ident, p_torse(ident)))
    return parts + torses[:5] + list(ab.ACCESSOIRES) + torses[5:]


def write_data(table):
    out = ['class_name OfficeCrewData', 'extends RefCounted',
           '## GÉNÉRÉ par `dev/styles/v3_src/export_bureau.py` : ne pas modifier à la main, relancer l\'export.',
           '## Les stagiaires squelettes dans le bureau du guichet : pièces du pantin qui marche et accessoires, images de',
           '## `res://art/bureau/` au double de la taille logique, à l\'échelle des stagiaires de l\'Atelier (le jeu les réduit).',
           '## PARTS : par image, sa taille et la position de son pivot dans l\'image, en px logiques.',
           '',
           'const DIR := "res://art/bureau/"',
           'const HIP := %s   # la hanche droite de l\'image, depuis le milieu des pieds (la gauche : x opposé)' % ex.vec((HANCHE[0] * U, HANCHE[1] * U)),
           'const HAND := %s   # la main, depuis le coude, avant-bras à 0°' % ex.vec((0.0, sq.L2 * U)),
           'const SPOUT := %s   # arrosoir : le bout du bec, depuis le poing' % ex.vec((ab.BEC[0] * U, ab.BEC[1] * U)),
           'const STEPS := [%s]   # escabeau : hauteur des marches puis de la tablette, depuis le sol' % ", ".join(ex.flt(-v * U) for v in ab.MARCHES),
           'const ROPE_LEN := %s   # longueur d\'un tronçon de corde' % ex.flt(128 * U),
           '',
           'const PARTS := {']
    for name, (size, origin) in table.items():
        out.append('\t"%s": {"size": %s, "origin": %s},' % (name, ex.vec(size), ex.vec(origin)))
    out += ['}', '']
    with open(DATA_GD, "w", encoding="utf-8") as fh:
        fh.write("\n".join(out))


def export(write=True):
    if write:
        os.makedirs(OUT, exist_ok=True)
    table = {}
    for n, (name, build) in enumerate(collect()):
        im, size, origin, _hull = ex.piece(build, 1.0, True, 5050 + n)
        table[name] = (size, origin)
        if write:
            im.save(os.path.join(OUT, name + ".png"), optimize=True)
        print("%-16s %3d × %-3d px   pivot %5.1f, %-5.1f" % (name, im.size[0], im.size[1], origin[0], origin[1]))
    if write:
        write_data(table)
        print("%d image(s) dans %s, table %s" % (len(table), os.path.relpath(OUT, ROOT), os.path.relpath(DATA_GD, ROOT)))


if __name__ == "__main__":
    export(write="--check" not in sys.argv[1:])
