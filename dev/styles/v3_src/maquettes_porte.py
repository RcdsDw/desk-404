# -*- coding: utf-8 -*-
"""Desk 404 · maquettes d'emplacement de la porte (11 déc. 2026). Pour chaque emplacement de `porte.SPOTS`, deux variantes
du haut du fond du décor (fond_haut) : porte fermée, porte ouverte sur la file d'attente. Le jeu les pose à la place du
vrai fond pour des captures (scène de capture de l'agent, hors dépôt).

Usage : python3 maquettes_porte.py <dossier de sortie>
"""
import math, os, sys
from kit import *
import decor_jeu as dj
import export_decor as ed
from export_porte import solve_perspective
import porte

K = ed.K


def fond(S):
    """Le fond du décor (comme export_decor) : `decor_jeu.room` peint la porte à l'emplacement `porte.SPOT_NAME`."""
    return (dj.room(S, "cadre") + dj.desk(S) + dj.deco_under(S) + dj.desk_things(S) + dj.deco_over(S)
            + dj.belt(S, False) + dj.button_mount(S))


def open_leaf(theta):
    """Le battant ouvert de `theta` degrés : l'image du battant de face, déformée en perspective, assombrie (il se
    détourne de la lumière de la pièce), rognée à l'ouverture. Image pleine scène (2x)."""
    from PIL import Image, ImageDraw
    x, y, w, h = porte.opening_rect()
    front = ed.grain(ed.draw(lambda S: porte.leaf_front(S)), 707)
    box = (int(x * K), int(y * K), int(math.ceil((x + w) * K)), int(math.ceil((y + h) * K)))
    tex = front.crop(box)
    tw, th = tex.size
    s = porte.spot()
    if s["hinge"] == "droite":
        src = [(tw, 0), (0, 0), (0, th), (tw, th)]
    else:
        src = [(0, 0), (tw, 0), (tw, th), (0, th)]
    dst = [(px * K, py * K) for px, py in porte.leaf_corners(theta)]
    coeffs = solve_perspective(dst, src)
    out = tex.transform((ed.W * K, ed.H * K), Image.PERSPECTIVE, coeffs, Image.BICUBIC)
    dark = 1.0 - 0.22 * math.sin(math.radians(theta))
    r, g, b, a = out.split()
    r, g, b = (c.point(lambda v: int(v * dark)) for c in (r, g, b))
    out = Image.merge("RGBA", (r, g, b, a))
    mask = Image.new("L", out.size, 0)
    ImageDraw.Draw(mask).rectangle(box, fill=255)
    clipped = Image.new("RGBA", out.size)
    clipped.paste(out, (0, 0), Image.composite(a, Image.new("L", out.size, 0), mask))
    return clipped


def main(outdir):
    from PIL import Image
    os.makedirs(outdir, exist_ok=True)
    for name in ("affiche", "fond", "gauche"):
        porte.SPOT_NAME = name
        full = ed.grain(ed.draw(fond), 4040, opaque=True).convert("RGBA")
        closed = full.crop((0, 0, ed.W * K, ed.CUT * K))
        closed.save(os.path.join(outdir, "%s_fermee.png" % name))
        inside = ed.grain(ed.draw(lambda S: porte.corridor(S) + porte.queue(S)), 708)
        opened = full.copy()
        opened.alpha_composite(inside)
        opened.alpha_composite(open_leaf(porte.OPEN_DEG))
        opened.crop((0, 0, ed.W * K, ed.CUT * K)).save(os.path.join(outdir, "%s_ouverte.png" % name))
        print(name, "porte", [round(v, 1) for v in porte.frame_rect()], "ouverture", [round(v, 1) for v in porte.opening_rect()])


if __name__ == "__main__":
    main(sys.argv[1])
