# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — planches des objets ajoutés : les 32 objets ordinaires qui manquaient (objets_b.py),
les 15 objets de dossier (objets_dossier.py), et les 75 objets à la taille du tapis roulant.

Usage : python3 planches_objets.py [nouveaux|dossier|petits|all]
        DESK404_TMP=/un/dossier python3 planches_objets.py test [o_nom ...]     (essais, rien n'est écrit dans le dépôt)

Rendu hors écran (librsvg + Pillow) : aucune fenêtre, Godot n'est pas lancé."""
import os, sys
from kit import *
from build import HERE, OUT, TMP, SCALE, header, tag
import objets, objets_b, objets_dossier

BELT = "#7b788e"            # le caoutchouc du tapis roulant (decor.py)
CASE = 128                  # case d'un objet dans le jeu
PETIT = 96                  # largeur d'un objet sur le tapis roulant
EMOS = ("joie", "regret", "fierté", "espoir")
ANGLES = (-2.5, 1.5, -1, 2.5, -1.5, 1, -2)


# ------------------------------------------------------------------ mesures
def rgba(svg_str):
    """SVG -> image RGBA (fond transparent conservé)."""
    load_fonts()
    import gi
    gi.require_version('Rsvg', '2.0')
    from gi.repository import Rsvg
    from PIL import Image
    pb = Rsvg.Handle.new_from_data(svg_str.encode("utf-8")).get_pixbuf()
    mode = "RGBA" if pb.get_has_alpha() else "RGB"
    return Image.frombuffer(mode, (pb.get_width(), pb.get_height()), pb.get_pixels(), "raw", mode, pb.get_rowstride(), 1).convert("RGBA")


def boite(func):
    """Boîte englobante réelle d'un dessin, dans son repère (x0, y0, x1, y1), mesurée sur un rendu transparent."""
    k, ox, oy = 2, 150, 230
    S = Svg(300, 260, bg="none")
    S.add(at(func(S)["svg"], ox, oy))
    bb = rgba(S.tostring(k)).getchannel("A").getbbox()
    return (bb[0] / k - ox, bb[1] / k - oy, bb[2] / k - ox, bb[3] / k - oy)


def petit(S, func, cx, base, taille=PETIT):
    """Pose un objet comme sur le tapis du jeu : la case de 128 du jeu réduite à `taille` px, et l'objet à l'échelle de
    son image exportée (export_objets.fit : au plus 100 x 92 dans la case, jamais grossi au-delà de S_MAX). Un objet
    dessiné petit reste petit, comme en jeu. Centré en x, posé sur la ligne `base`."""
    import export_objets
    box = export_objets.solid_bbox(func)
    s = export_objets.fit(box)[0] * taille / export_objets.CELL
    o = func(S)
    return at(o["svg"], cx - s * (box[0] + box[2]) / 2.0, base - s * box[3], s=s), s


def par_emotion(*listes):
    """Regroupe des listes [(émotion, [fonctions])] en un dictionnaire émotion -> [fonctions]."""
    out = dict((e, []) for e in EMOS)
    for l in listes:
        for emo, funcs in l:
            out[emo] += list(funcs)
    return out


# ------------------------------------------------------------------ étagères (les mêmes que build.planche_objets)
def etageres(S, rows, cols, cw, x0=62, y0=150, zone=206, rh=304, sous=None):
    """rows : [(émotion, [fonctions])]. Une étagère par émotion, une étiquette kraft par objet.
    sous(objet) -> ligne écrite sous l'étiquette (le propriétaire, pour les objets de dossier)."""
    W = x0 * 2 + cols * cw
    for r, (emo, funcs) in enumerate(rows):
        ry = y0 + r * rh
        ys = ry + zone
        back = mix(WALL, EMO[emo], 0.16)
        sh = S.lin(0, ry, 0, ry + 46, [(0, SHADOW, 0.16), (1, SHADOW, 0)])
        S.add(rect(x0, ry, W - 2 * x0, zone, r=14, fill=back) + rect(x0, ry, W - 2 * x0, 46, r=14, fill="url(#%s)" % sh))
        S.add(rect(x0, ry, W - 2 * x0, zone, r=14, stroke=INK, sw=3))
        S.add(path("M%s %s L%s %s L%s %s L%s %s Z" % (N(x0 + 12), N(ys - 16), N(W - x0 - 12), N(ys - 16), N(W - x0 + 8), N(ys), N(x0 - 8), N(ys)),
                   fill=tint(WOOD, 0.22), stroke=INK, sw=3))
        objs = [f(S) for f in funcs]
        dec = (cols - len(objs)) / 2.0                     # une rangée incomplète est centrée
        xs = [x0 + (c + dec) * cw + cw / 2.0 for c in range(len(objs))]
        for cx, o in zip(xs, objs):
            S.add(ellipse(cx + 5, ys - 7, o["w"] * 0.95, 5.5, fill=SHADOW, opacity=".28", filter="url(#soft3)"))
            S.add(at(cast(o["svg"]), cx, ys - 9))
        n = int((W - 2 * x0) / 157)
        grain = "".join(line(x0 + 20 + i * 157, ys + 5 + (i % 3) * 5, x0 + 90 + i * 157, ys + 5 + (i % 3) * 5, stroke=shade(WOOD, 0.3), sw=1.6, opacity=".5") for i in range(n))
        S.add(vol(S, rr_d(x0 - 8, ys, W - 2 * x0 + 16, 24, 5), WOOD, sw=3, dx=4, dy=4, extra=grain))
        for c, (cx, o) in enumerate(zip(xs, objs)):
            tag(S, cx, ys + 22, o["name"], ANGLES[c % len(ANGLES)])
            if sous:
                S.add(text(cx, ys + 92, sous(o), 23, "Caveat", fill=mix(INK, PAPER, 0.2), anchor="middle"))
        lab = rect(0, 0, 118, 36, r=5, fill=CREAM, stroke=INK, sw=2.2) + circle(19, 18, 8, fill=EMO[emo], stroke=INK, sw=2)
        lab += text(36, 25, emo.capitalize(), 21, "Special Elite") + circle(59, 0, 4.5, fill=BRICK, stroke=INK, sw=1.8)
        S.add(at(lab, x0 + 16, ry + 13, rot=-2))
    return W, y0 + len(rows) * rh


def planche_nouveaux():
    cols, cw = 8, 248
    S = Svg(62 * 2 + cols * cw, 150 + 4 * 304 + 6)
    header(S, "Objets trouvés, la suite",
           "Les trente-deux objets qui manquaient. Avec les vingt-huit premiers, les soixante objets du tapis sont dessinés.")
    etageres(S, objets_b.OBJETS_B, cols, cw)
    render(S.tostring(SCALE), os.path.join(OUT, "planche_v3_objets_2.png"), svg_out=os.path.join(HERE, "svg", "planche_v3_objets_2.svg"))


def planche_dossier():
    cols, cw, rh = 4, 380, 334
    S = Svg(62 * 2 + cols * cw, 150 + 4 * rh + 6)
    header(S, "Objets de dossier",
           "Les quinze objets des dossiers, un peu plus travaillés : chacun porte le détail de son histoire.")
    def sous(o):
        num, nom, metier = objets_dossier.DOSSIERS[o["name"]]
        return "%s, %s" % (nom, metier)
    etageres(S, objets_dossier.OBJETS_DOSSIER, cols, cw, rh=rh, sous=sous)
    render(S.tostring(SCALE), os.path.join(OUT, "planche_v3_objets_dossier.png"), svg_out=os.path.join(HERE, "svg", "planche_v3_objets_dossier.svg"))


# ------------------------------------------------------------------ les 75 à la taille du tapis
def couper(nom, n=17):
    """Coupe un nom en lignes d'au plus n caractères (aux espaces)."""
    out, cur = [], ""
    for mot in nom.split(" "):
        if cur and len(cur) + 1 + len(mot) > n:
            out.append(cur)
            cur = mot
        else:
            cur = (cur + " " + mot) if cur else mot
    return out + [cur]


def planche_petits():
    ordin = par_emotion(objets.OBJETS, objets_b.OBJETS_B)
    doss = par_emotion(objets_dossier.OBJETS_DOSSIER)
    cw, x0, y0, bh, rh, gap = 112, 60, 150, 124, 204, 26
    ncol = max(len(ordin[e]) + len(doss[e]) for e in EMOS)
    W = x0 * 2 + ncol * cw + gap
    S = Svg(W, y0 + 4 * rh + 40)
    header(S, "À la taille du tapis",
           "Les soixante-quinze objets comme en jeu : la case de 128 du tapis réduite à 96 px, chaque objet à la taille de son image. Rien n'est agrandi.")
    for r, emo in enumerate(EMOS):
        ry = y0 + r * rh
        base = ry + bh - 12
        S.add(rect(x0, ry, W - 2 * x0, bh, r=12, fill=BELT, stroke=INK, sw=3))
        S.add(line(x0 + 4, ry + bh - 7, W - x0 - 4, ry + bh - 7, stroke=shade(BELT, 0.35), sw=6, opacity=".55"))
        funcs = [(f, False) for f in ordin[emo]] + [(f, True) for f in doss[emo]]
        nb = len(ordin[emo])
        for c, (f, d) in enumerate(funcs):
            cx = x0 + c * cw + cw / 2.0 + (gap if d else 0)
            g, s = petit(S, f, cx, base)
            S.add(ellipse(cx + 3, base + 1, 30, 4, fill=SHADOW, opacity=".32", filter="url(#soft3)"))
            S.add(g)
            for i, ln in enumerate(couper(f(Svg(8, 8))["name"])):
                S.add(text(cx, ry + bh + 20 + i * 16, ln, 15, "Patrick Hand", fill=mix(INK, PAPER, 0.1), anchor="middle"))
        if doss[emo]:
            xs = x0 + nb * cw + gap / 2.0
            S.add(line(xs, ry + 10, xs, ry + bh - 10, stroke=CREAM, sw=2, stroke_dasharray="3 7", opacity=".7"))
            S.add(text(xs + 12, ry + 19, "dossiers", 14, "Special Elite", fill=CREAM, opacity=".85"))
        lab = rect(0, 0, 118, 36, r=5, fill=CREAM, stroke=INK, sw=2.2) + circle(19, 18, 8, fill=EMO[emo], stroke=INK, sw=2)
        lab += text(36, 25, emo.capitalize(), 21, "Special Elite")
        S.add(at(lab, x0 - 12, ry - 16, rot=-2))
    render(S.tostring(1.0), os.path.join(OUT, "planche_v3_objets_petits.png"), svg_out=os.path.join(HERE, "svg", "planche_v3_objets_petits.svg"))


# ------------------------------------------------------------------ essais
def trouver(nom):
    for m in (objets_b, objets_dossier, objets):
        if hasattr(m, nom):
            return getattr(m, nom)
    raise SystemExit("objet inconnu : " + nom)


def planche_test(noms, zoom=2.5, sortie="objets_test"):
    """Quelques objets en grand (avec leur case de 128 x 128 en pointillé), puis à 96 px sur le tapis et sur le mur."""
    funcs = [trouver(n) for n in noms]
    cw = 142 * zoom
    W = int(len(funcs) * cw + 30)
    ys = 16 + 136 * zoom
    S = Svg(W, int(ys + 44 + 250))
    emo = funcs[0](Svg(8, 8))["emo"]
    S.add(rect(8, 8, W - 16, ys - 8, r=10, fill=mix(WALL, EMO[emo], 0.16)))
    S.add(rect(8, ys, W - 16, 14, fill=tint(WOOD, 0.22), stroke=INK, sw=2))
    y2 = ys + 44
    S.add(rect(8, y2, W - 16, 112, r=8, fill=BELT))
    S.add(rect(8, y2 + 122, W - 16, 112, r=8, fill=mix(WALL, EMO[emo], 0.16)))
    for i, f in enumerate(funcs):
        cx = 15 + i * cw + cw / 2.0
        o = f(S)
        x0, y0, x1, y1 = boite(f)
        ok = x1 - x0 <= CASE + 0.5 and y1 - y0 <= CASE + 0.5 and y1 <= 2.5
        print("%-26s %-34s x %6.1f..%5.1f  y %7.1f..%5.1f  %3.0f x %3.0f %s" % (
            noms[i], o["name"], x0, x1, y0, y1, x1 - x0, y1 - y0, "" if ok else "  <-- sort de la case"))
        S.add(rect(cx - 64 * zoom, ys - 128 * zoom, 128 * zoom, 128 * zoom, stroke=mix(INK, WALL, 0.55), sw=1.2, stroke_dasharray="6 6"))
        S.add(ellipse(cx + 5 * zoom, ys + 2 * zoom, o["w"] * 0.95 * zoom, 5.5 * zoom, fill=SHADOW, opacity=".28", filter="url(#soft3)"))
        S.add(at(cast(o["svg"]), cx, ys, s=zoom))
        S.add(text(cx, ys + 34, o["name"], 20, "Patrick Hand", anchor="middle"))
        for k, yb in enumerate((y2 + 104, y2 + 122 + 104)):
            for j, t in enumerate((PETIT, 64)):
                g, s = petit(S, f, cx - 60 + j * 110, yb, t)
                S.add(g)
    os.makedirs(TMP, exist_ok=True)
    out = os.path.join(TMP, sortie + ".png")
    render(S.tostring(1.0), out, svg_out=os.path.join(TMP, sortie + ".svg"))
    print("->", out, S.w, S.h)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    os.makedirs(os.path.join(HERE, "svg"), exist_ok=True)
    if what == "test":
        noms = sys.argv[2:] or [f.__name__ for f in objets_b.TOUS_B + objets_dossier.TOUS_DOSSIER]
        for k in range(0, len(noms), 4):
            planche_test(noms[k:k + 4], sortie="objets_test" if len(noms) <= 4 else "objets_test_%02d" % (k // 4))
    if what in ("nouveaux", "all"):
        planche_nouveaux()
        print("nouveaux ok")
    if what in ("dossier", "all"):
        planche_dossier()
        print("dossier ok")
    if what in ("petits", "all"):
        planche_petits()
        print("petits ok")
