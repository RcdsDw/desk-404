# -*- coding: utf-8 -*-
"""Desk 404 · maquettes d'emplacement de la porte (11 déc. 2026). Pour chaque emplacement de `porte.SPOTS`, deux variantes
du haut du fond du décor (fond_haut) : porte fermée, porte ouverte sur la file d'attente. Le jeu les pose à la place du
vrai fond pour des captures (scène de capture de l'agent, hors dépôt).

Usage : python3 maquettes_porte.py <dossier de sortie>
"""
import math, os, sys
from kit import *
import decor
import decor_jeu as dj
import export_decor as ed
import porte

K = ed.K


def room_with_door(S, sky=True):
    """La pièce de `decor_jeu.room`, la porte peinte dans le mur du fond (l'affiche va sur le battant si l'emplacement
    le veut)."""
    g = decor.room(S, dj.CAM, dj.ZB, dj.XL, dj.XR, dj.WALL, mix(dj.WALL, SHADOW, 0.14), tint(dj.WALL, 0.3), dj.WAINS,
                   dj.RAIL, dj.FAR, pipe=False)
    g += dj.floor(S) + dj.pipe(S) + dj.window(S, sky)
    g += porte.door_wall(S)
    if not porte.spot()["poster"]:
        g += at(decor.poster_perdu(S), dj.POSTER[0], dj.POSTER[1], 1.0, rot=2)
    g += dj.cabinets(S)
    return g


def fond(S):
    return (room_with_door(S, "cadre") + dj.desk(S) + dj.deco_under(S) + dj.desk_things(S) + dj.deco_over(S)
            + dj.belt(S, False) + dj.button_mount(S))


def solve_perspective(dst, src):
    """Coefficients PIL (PERSPECTIVE) qui envoient chaque point de `dst` (sortie) sur le point de `src` (entrée)."""
    A, B = [], []
    for (x, y), (u, v) in zip(dst, src):
        A.append([x, y, 1, 0, 0, 0, -u * x, -u * y]); B.append(u)
        A.append([0, 0, 0, x, y, 1, -v * x, -v * y]); B.append(v)
    n = 8
    M = [row[:] + [b] for row, b in zip(A, B)]
    for c in range(n):
        p = max(range(c, n), key=lambda r: abs(M[r][c]))
        M[c], M[p] = M[p], M[c]
        for r in range(n):
            if r != c:
                f = M[r][c] / M[c][c]
                M[r] = [a - f * b for a, b in zip(M[r], M[c])]
    return [M[i][n] / M[i][i] for i in range(n)]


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
