# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — les quinze âmes des dossiers prioritaires (ids 100 à 114 du jeu, fonctions g_d100 à g_d114).
Ce sont les vedettes : plus travaillées que les âmes ordinaires, chacune porte un détail de son histoire
(scripts/data/dossiers_data.gd). Aucune ne porte son objet perdu : c'est justement lui qu'elle vient chercher.

Mêmes conventions que fantomes.py : repère local (x = 0 au centre de la tête, y = 0 au sommet du crâne),
g_dNNN(S, yeux="base" | "alt") renvoie un dict name, emo, svg, body, top, float, plus « job » (le métier).
Entre les deux états, seuls les yeux changent.

ÉTAT : les quinze sont dessinées (g_d110 à g_d114 ajoutées en décembre : clown d'hôpital, photographe, musicien de rue,
jeune marié, veilleur de nuit). Le veilleur (114) est le joueur avant la révélation : son dessin ne doit rien en dire
(ni « 404 », ni insigne, ni lampe, ni seconde tasse).

PAS DE BRAS (décision de l'utilisateur, 11 déc. 2026 : « pour les âmes spéciales, je n'aime pas l'idée de rajouter des
bras ») : une âme de dossier se reconnaît à sa silhouette, sa tête, sa couleur et un accessoire porté sans mains.
Seul Barnabé (102), un chien, pose une patte sur son ventre, comme depuis la planche V3 du 7 déc. 2026."""
import os
from kit import *
from fantomes import P, yx, clos, ouverts, clos_rond, fiers
from fantomes_b import cils, boudin, arc_sag, perles

FADE = (0.64, 0.30)        # l'ourlet se dissout un peu plus bas : ces âmes portent des détails sur le ventre
# Rosa (108) : « bandeau » (bandeau et serviette au cou : choix de l'utilisateur du 11 déc. 2026, celui du jeu) ou
# « casque » (le casque d'entraînement à oreillettes, gardé en variante : DESK404_ROSA=casque). Relancer
# export_fantomes.py d108, puis export_fache.export_fache(<dossier>, ["d108"]) pour son état fâché, après un changement.
ROSA = os.environ.get("DESK404_ROSA", "bandeau")


def D(name, job, emo, svg, body, top=0, flo=22):
    d = P(name, emo, svg, body, top, flo)
    d["job"] = job
    return d


def sourcil(x, y, sg, white, pente=16.0, rx=11.5, ry=4.6):
    """Sourcil broussailleux blanc. pente > 0 : pointe intérieure relevée (triste) ; < 0 : pointe intérieure basse (ferme)."""
    return ellipse(x, y, rx, ry, rot=sg * pente, fill=white, stroke=INK, sw=2.2)


def manteau(y, col, creux=10.0):
    """Vêtement qui couvre le corps à partir de la hauteur y (couche « mid », rognée par le corps)."""
    return path("M-140 %s Q0 %s 140 %s L140 300 L-140 300 Z" % (N(y), N(y - creux), N(y)), fill=col)


def pastille(x, y, r, col, sw=1.8):
    return circle(x, y, r, fill=col, stroke=INK, sw=sw) + circle(x - r * 0.3, y - r * 0.3, r * 0.28, fill=WHITE, opacity=".75")


# ------------------------------------------------------------------ 100 · Arthur Pendelton, horloger
def g_d100(S, yeux="base"):
    b = Body(wh=50, hh=54, H=178, keys=[(108, 56), (178, 68)], k=2.3, lean=11, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, white, vest, dark = "#d9d3c1", "#f6f2ea", "#6f8f86", "#4f4960"
    back = ""
    for sg in (-1, 1):                                                                       # couronne de cheveux blancs
        tufts = [(sg * 49, 40, 13), (sg * 55, 58, 12), (sg * 49, 74, 10)]
        back += "".join(circle(x, y, r, fill=white, stroke=INK, sw=6) for x, y, r in tufts) + "".join(circle(x, y, r, fill=white) for x, y, r in tufts)
        back += "".join(path("M%s %s q5 -6 10 0" % (N(x - 5), N(y + 1)), stroke=shade(white, 0.3), sw=1.8, opacity=".7") for x, y, r in tufts)
    mid = manteau(116, vest)                                                                 # le gilet
    cx = b.dx(140)
    mid += path("M%s 104 L%s 146 L%s 104 Z" % (N(cx - 22), N(cx), N(cx + 22)), fill=white)
    mid += path("M%s 104 L%s 146 L%s 104" % (N(cx - 22), N(cx), N(cx + 22)), stroke=INK, sw=2.2) + path("M%s 146 L%s 262" % (N(cx), N(cx + 6)), stroke=INK, sw=2.2)
    mid += "".join(pastille(cx + 1 + i * 1.2, 156 + i * 17, 4.2, OCRE) for i in range(3))
    mid += path("M%s 150 L%s 148" % (N(cx + 22), N(cx + 44)), stroke=INK, sw=2.4)                     # le gousset, vide
    # la loupe d'horloger, relevée sur le front
    loupe = path("M%s 30 Q0 20 %s 26" % (N(b.xl(30) - 1), N(b.xr(26) + 1)), stroke=INK, sw=5.6) + path("M%s 30 Q0 20 %s 26" % (N(b.xl(30) - 1), N(b.xr(26) + 1)), stroke=dark, sw=2.6)
    lens = circle(3.5, 0, 9.5, fill=shade(dark, 0.25), stroke=INK, sw=2.4) + path("M-5 -6 L-1 3 M10 -9 L13 -1", stroke=INK, sw=2)   # le tube, vu de biais
    lens += circle(0, -5, 9.5, fill=dark, stroke=INK, sw=2.6) + circle(0, -5, 6.4, fill=tint(BLUE, 0.55), stroke=INK, sw=1.6)
    lens += path("M-3.6 -7.6 q2.4 -2.6 6 -2", stroke=WHITE, sw=1.6, opacity=".9")
    loupe += at(lens, 17, 22, rot=14)
    face = sourcil(-19, 56, -1, white, 16, 10.5, 4.2) + sourcil(19, 56, 1, white, 16, 10.5, 4.2)
    face += yx(yeux, eyes("dot", 0, 70, 36, 0.82, look=(0.6, 1.2)), clos(0, 70, 36, 0.85)) + glasses(0, 71, 36, 12.5, sw=2.4)
    for sg in (-1, 1):                                                                       # moustache en dix heures dix
        face += path(blob([(0, 89), (sg * 10, 84), (sg * 22, 88), (sg * 31, 83), (sg * 36, 74), (sg * 39, 84), (sg * 31, 95), (sg * 16, 97), (sg * 5, 94)]),
                     fill=white, stroke=INK, sw=2.4)
    face += mouth("frown", 0, 102, 0.5, sw=2.4) + cheeks(0, 86, 74, 0.8, op=0.4) + bow(cx - 1, 118, 0.62, col=dark, sw=2.2)
    # la chaîne de montre : elle part du gilet et ne retient plus rien
    ch = "M%s 158 Q%s 186 %s 182" % (N(cx + 3), N(cx + 10), N(cx + 30))
    chain = path(ch, stroke=INK, sw=5.4, stroke_dasharray="0.1 6.2") + path(ch, stroke=OCRE, sw=3, stroke_dasharray="0.1 6.2")
    chain += circle(cx + 35, 184, 5.5, stroke=INK, sw=5) + circle(cx + 35, 184, 5.5, stroke=OCRE, sw=2.4)
    if yeux == "fache":       # il boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 70, 36, 103, 0.82, ms=0.55, cheek=(86, 74, 0.8), brow=False)
        face += sourcil(-19, 58, -1, white, -16, 10.5, 4.2) + sourcil(19, 58, 1, white, -16, 10.5, 4.2) + glasses(0, 71, 36, 12.5, sw=2.4)
        for sg in (-1, 1):
            face += path(blob([(0, 89), (sg * 10, 84), (sg * 22, 88), (sg * 31, 83), (sg * 36, 74), (sg * 39, 84), (sg * 31, 95), (sg * 16, 97), (sg * 5, 94)]),
                         fill=white, stroke=INK, sw=2.4)
        face += bow(cx - 1, 118, 0.62, col=dark, sw=2.2)
    svg = ghost(S, b, col, back=back, mid=mid, front=loupe + face + chain, fade=FADE)
    return D("Arthur Pendelton", "Horloger", "regret", svg, b, top=4, flo=20)


# ------------------------------------------------------------------ 101 · Elena Rostova, pianiste
def g_d101(S, yeux="base"):
    b = Body(wh=44, hh=50, H=206, keys=[(100, 40), (150, 46), (206, 60)], k=2.2, lean=-5, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hair, silver, dress = "#dcd6ec", "#4e4560", "#dedbe6", "#5d5472"
    d, edge, L, R = skullcap(b, 46, 46, grow=2.5, lift=4, front=[(-35, 42), (-27, 23), (-9, 15), (9, 20), (26, 23), (35, 42)])
    streak = path("M-9 15 Q-4 2 8 -6 Q18 -10 26 -8", stroke=silver, sw=5.5, opacity=".9") + path("M9 20 Q16 8 30 6", stroke=tint(hair, 0.3), sw=2, opacity=".6")
    bun = vol(S, ell_d(20, -4, 17, 15), hair, sw=3, dx=3, dy=3, extra=path("M8 -8 Q20 -18 32 -8", stroke=silver, sw=4.5, opacity=".9"))
    bun += line(2, -16, 38, 6, stroke=INK, sw=4.6) + line(2, -16, 38, 6, stroke=OCRE, sw=2.2) + pastille(2, -16, 3.4, OCRE, 1.6)
    hairs = bun + vol(S, d, hair, sw=3, dx=4, dy=3, extra=streak)
    mid = contact(d, 5, 0.2) + manteau(120, dress, 14)                                        # la robe de concert
    mid += path("M-22 104 Q0 134 22 104 L22 96 L-22 96 Z", fill=col) + path("M-22 106 Q0 136 22 106", stroke=INK, sw=2.2)
    mid += path("M-30 150 Q-36 200 -30 250", stroke=tint(dress, 0.3), sw=7, opacity=".35")
    # l'étole en touches de piano
    def touches(x0, y0, y1, w):
        g = ""
        for i, yy in enumerate(range(int(y0) + 7, int(y1), 7)):
            g += line(x0 - w, yy, x0 + w, yy, stroke=INK, sw=1.2)
            if i % 7 not in (2, 6):
                g += rect(x0 - w, yy - 2.3, w * 1.25, 4.6, fill=SLATE)
        return g
    def pan(x, y0, y1, w, a):
        dd = "M%s %s L%s %s L%s %s L%s %s Z" % (N(-w / 2.0), N(y0), N(w / 2.0), N(y0), N(w / 2.0 + 1), N(y1), N(-w / 2.0 - 1), N(y1))
        g = vol(S, dd, WHITE, sw=2.4, dx=3, dy=2, t=0.16, extra=touches(0, y0, y1, w))
        g += "".join(line(-w / 2.0 + 2 + k * 3.6, y1, -w / 2.0 + 1.5 + k * 3.6, y1 + 6, stroke=INK, sw=1.3) for k in range(int(w / 3.6)))
        return at(g, x, 0, rot=a)
    keys_h = "".join(line(x, 90, x, 132, stroke=INK, sw=1.2) for x in range(-70, 74, 7))
    keys_h += "".join(rect(x - 2.3, 96, 4.6, 8.5, fill=SLATE) for i, x in enumerate(range(-70, 74, 7)) if i % 7 not in (2, 6))
    stole = pan(-17, 112, 178, 17, 5) + pan(15, 112, 164, 17, -4) + scarf(S, b, 110, 15, WHITE, sag=7, grow=2, extra=keys_h)
    ear = "".join(perles([(sg * 43, 76)], 4.2) for sg in (-1, 1))
    ey = yx(yeux, eyes("calm", 0, 62, 34, 0.9) + cils(-17, 61, -1, bas=True) + cils(17, 61, 1, bas=True),
            ouverts(0, 62, 34, 0.85, look=(0, 1)) + cils(-17, 62, -1, 5.2) + cils(17, 62, 1, 5.2))
    face = brows("sad", 0, 50, 34, 0.8, sw=2.4) + ey + mouth("soft", 0, 79, 0.7, sw=2.6) + cheeks(0, 76, 56, 0.75, op=0.45)
    leafb = leaf(27, 152, 17, 8.5, 28, GREEN, 2) + line(27, 152, 24, 158, stroke=shade(GREEN, 0.35), sw=2)        # un ficus à la boutonnière
    last = ellipse(58, -2, 6.2, 4.6, rot=-20, fill=col, stroke=INK, sw=2.2) + line(63.3, -3.4, 63.3, -25, stroke=INK, sw=2.2)   # la dernière note, pas encore jouée
    if yeux == "fache":       # elle boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 62, 34, 80, 0.85, ms=0.7, cheek=(76, 56, 0.75)) + cils(-17, 62, -1, 5.2) + cils(17, 62, 1, 5.2)
    svg = ghost(S, b, col, mid=mid, front=hairs + ear + face + stole + leafb + last)
    return D("Elena Rostova", "Pianiste", "regret", svg, b, top=26, flo=18)


# ------------------------------------------------------------------ 102 · Barnabé, chien de quartier
def g_d102(S, yeux="base"):
    b = Body(wh=58, hh=54, H=150, keys=[(100, 66), (150, 68)], k=2.3, lean=4, hem=[(1, 13), (1.1, 15), (1, 13), (1.1, 15)])
    col, patch, cream, pink = "#b9a895", "#7f6b5f", "#f6ead5", "#e9a3a5"
    back = ear_tri(-35, 18, 36, 50, -11, col, pink)                                          # une oreille dressée : il guette la porte
    back += taper([(46, 136), (72, 130), (90, 110), (94, 88)], 16, 9, col, INK, 3.2)
    back += path("M104 78 q9 8 6 20 M112 66 q14 13 9 32", stroke=INK, sw=1.8, opacity=".45")
    for sg in (-1, 1):                                                                       # poil en bataille
        back += path(blob([(sg * 50, 58), (sg * 66, 60), (sg * 71, 70), (sg * 64, 76), (sg * 73, 84), (sg * 69, 95), (sg * 52, 96)]), fill=col, stroke=INK, sw=3)
    back += taper([(-8, 6), (-16, -8), (-26, -10)], 10, 5, col, INK, 2.8) + taper([(-1, 4), (-2, -12), (-9, -19)], 10, 5, col, INK, 2.8) + taper([(6, 6), (12, -7), (22, -9)], 10, 5, col, INK, 2.8)
    earR = vol(S, blob([(26, 8), (50, 2), (72, 22), (79, 56), (69, 80), (55, 76), (51, 48), (40, 26)]), patch, sw=3.2, dx=4, dy=3)   # l'autre retombe
    mid = ellipse(-25, 63, 21, 23, rot=-10, fill=patch, opacity=".92") + ellipse(0, 92, 31, 24, fill=cream) + ellipse(2, 152, 40, 40, fill=cream, opacity=".5")
    face = taper([(-36, 46), (-26, 41), (-14, 45)], 7, 5, cream, INK, 2.2) + taper([(36, 46), (26, 41), (14, 45)], 7, 5, cream, INK, 2.2)
    face += yx(yeux, eyes("big", 0, 64, 48, 1.05, look=(0, -2)), clos(0, 64, 48, 1.1, col=INK))
    face += path("M-15 93 Q0 111 15 93", stroke=INK, sw=2.8)
    face += path(blob([(-7, 99), (7, 99), (8, 112), (0, 118), (-8, 112)]), fill=pink, stroke=INK, sw=2.2) + line(0, 102, 0, 112, stroke=mix(pink, INK, 0.35), sw=1.6)
    face += ellipse(0, 83, 9.5, 6.8, fill=INK) + circle(-3, 81, 2, fill=WHITE, opacity=".8") + path("M0 90 L0 94", stroke=INK, sw=2.4)
    face += "".join(circle(x, y, r, fill="#d9a05b", stroke=INK, sw=1) for x, y, r in ((19, 88, 2.2), (24, 94, 1.7), (-20, 91, 1.9)))    # miettes de brioche
    face += cheeks(0, 80, 92, 1.0, op=0.45)
    fur = [(-29, 104), (-25, 113), (-17, 115), (-13, 124), (-5, 118), (0, 128), (5, 118), (13, 124), (17, 115), (25, 113), (29, 104)]
    mid += path(poly(fur + [(0, 96)]), fill=cream) + path(poly(fur, closed=False), stroke=shade(cream, 0.3), sw=2, stroke_linejoin="round")   # barbiche hirsute
    paw = vol(S, ell_d(-24, 132, 12, 9, -16), col, sw=2.8, dx=3, dy=2) + "".join(line(-24 + k * 5, 135, -24.6 + k * 5, 139.5, stroke=INK, sw=1.5) for k in (-1, 0, 1))
    if yeux == "fache":       # il boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 65, 48, 97, 1.05, ms=0.9, cheek=(80, 92, 1.0))
        face += ellipse(0, 83, 9.5, 6.8, fill=INK) + circle(-3, 81, 2, fill=WHITE, opacity=".8") + path("M0 90 L0 93", stroke=INK, sw=2.4)
        face += "".join(circle(x, y, r, fill="#d9a05b", stroke=INK, sw=1) for x, y, r in ((19, 88, 2.2), (24, 94, 1.7), (-20, 91, 1.9)))
    svg = ghost(S, b, col, back=back, mid=mid, front=earR + face + paw + sparkle(62, -22, 6.5))
    return D("Barnabé", "Chien de quartier", "espoir", svg, b, top=36, flo=24)


# ------------------------------------------------------------------ 103 · Octave Marlin, marin
def g_d103(S, yeux="base"):
    b = Body(wh=62, hh=56, H=178, keys=[(112, 82), (178, 86)], k=2.5, hem=[(1, 14), (1, 15), (1, 14), (1, 15), (1, 14)])
    col, navy, white, sick = "#c6dcc0", "#55648f", "#fffaf0", "#9cc48d"
    y = 25
    w = b._w(y, 1) + 3
    iry = w * 0.17
    band_d = "M%s %s L%s %s L%s %s L%s %s A%s %s 0 0 1 %s %s Z" % (N(-w), N(y), N(-w - 1), N(y - 16), N(w + 1), N(y - 16), N(w), N(y), N(w), N(iry), N(-w), N(y))
    top_d = blob([(-w - 7, y - 14), (-w - 14, y - 29), (-w + 4, y - 41), (0, y - 45), (w - 4, y - 41), (w + 14, y - 29), (w + 7, y - 14), (0, y - 7)])
    visor = blob([(-w + 8, y + 1), (0, y + 7), (w - 8, y + 1), (w - 16, y + 14), (0, y + 20), (-w + 16, y + 14)])
    anchor = circle(0, y - 13.5, 2.3, stroke=OCRE, sw=2) + path("M0 %s L0 %s M-4 %s L4 %s M-6.5 %s Q-5.5 %s 0 %s Q5.5 %s 6.5 %s" % (
        y - 11, y - 1.5, y - 8.5, y - 8.5, y - 5.5, y - 1, y - 1, y - 1, y - 5.5), stroke=OCRE, sw=2.2)
    gold = path("M%s %s A%s %s 0 0 0 %s %s" % (N(-w - 2), N(y - 2.5), N(w + 2), N(iry), N(w + 2), N(y - 2.5)), stroke=OCRE, sw=3, stroke_linecap="butt")
    cap = vol(S, visor, shade(navy, 0.25), sw=2.8, dx=3, dy=2) + vol(S, top_d, white, sw=3, dx=6, dy=5, t=0.2) + vol(S, band_d, navy, sw=3, dx=4, dy=3, extra=gold) + anchor
    # une mouette, venue pour le buffet
    gull = ellipse(0, 0, 12, 8, rot=-8, fill=WHITE, stroke=INK, sw=2.4) + path(blob([(-11, -1), (-3, -6), (6, -3), (2, 3), (-7, 4)]), fill="#b9c2cf", stroke=INK, sw=1.8)
    gull += circle(10, -8, 6, fill=WHITE, stroke=INK, sw=2.4) + path("M15 -9 L23 -7 L15 -5 Z", fill=OCRE, stroke=INK, sw=1.6) + circle(11.5, -9.5, 1.3, fill=INK)
    gull += line(-3, 7, -3, 12, stroke=mix(OCRE, BRICK, 0.4), sw=2) + line(3, 7, 3, 12, stroke=mix(OCRE, BRICK, 0.4), sw=2)
    cap += at(gull, 20, y - 55, rot=-4)
    mid = contact(visor, 6, 0.24, tr="rotate(6 0 %s)" % y) + manteau(124, navy, 12)                  # le caban
    for sg in (-1, 1):
        mid += path(poly([(sg * 20, 112), (sg * 54, 120), (sg * 40, 142), (sg * 46, 150), (sg * 6, 172)]), fill=tint(navy, 0.14), stroke=INK, sw=2.2)
        mid += "".join(pastille(sg * 19, yy, 4.6, OCRE) for yy in (178, 198))
        xs = b.xr(128) if sg > 0 else b.xl(128)
        mid += rect(xs - (20 if sg > 0 else 0), 124, 20, 9, r=2, fill=OCRE, stroke=INK, sw=2)
    beard = blob([(-47, 78), (-29, 91), (0, 87), (29, 91), (47, 78), (57, 104), (50, 132), (34, 148), (16, 152), (0, 160), (-16, 152), (-34, 148), (-50, 132), (-57, 104)])
    strands = path("M-30 104 Q-27 118 -31 128 M-12 100 Q-9 122 -13 140 M10 100 Q8 122 12 140 M30 104 Q27 118 31 128", stroke=shade(white, 0.3), sw=2, opacity=".7")
    face = cheeks(0, 76, 84, 1.05, col=sick, op=0.75) + vol(S, beard, white, sw=3, dx=5, dy=4, t=0.18, extra=strands)
    for sg in (-1, 1):
        face += path(blob([(0, 88), (sg * 13, 81), (sg * 31, 87), (sg * 17, 97)]), fill=white, stroke=INK, sw=2.4)
        face += sourcil(sg * 23, 59, sg, white, -13, 12, 4.8)
    face += yx(yeux, eyes("calm", 0, 71, 46, 1.0), ouverts(0, 71, 46, 0.95))
    if yeux == "fache":       # il boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = cheeks(0, 76, 84, 1.05, col=sick, op=0.75) + vol(S, beard, white, sw=3, dx=5, dy=4, t=0.18, extra=strands)
        face += fache(0, 71, 46, 0, 1.0, mouth_=False, brow=False)
        for sg in (-1, 1):
            face += path(blob([(0, 88), (sg * 13, 81), (sg * 31, 87), (sg * 17, 97)]), fill=white, stroke=INK, sw=2.4)
            face += sourcil(sg * 23, 61, sg, white, -24, 12, 4.8)
    svg = ghost(S, b, col, mid=mid, front=rot(cap, 6, 0, y) + face, fade=FADE)
    return D("Octave Marlin", "Marin", "fierté", svg, b, top=48, flo=18)


# ------------------------------------------------------------------ 104 · Léo, vieux monsieur (97 ans, revenu à ses neuf ans)
def g_d104(S, yeux="base"):
    b = Body(wh=46, hh=44, H=106, keys=[(74, 48), (106, 52)], k=2.3, lean=-5, hem=[(1, 10), (1, 12), (1, 10), (1, 12)])
    col, hair, choc = "#fdeebd", "#a9683f", "#8a5a44"
    back = taper([(-16, 4), (-9, -14), (6, -24)], 13, 6.5, hair, INK, 2.8) + taper([(-4, 0), (12, -15), (32, -19)], 14, 6.5, hair, INK, 2.8)
    back += taper([(8, 2), (26, -7), (42, -4)], 13, 6.5, hair, INK, 2.8)                              # les cheveux dans le vent
    d, edge, L, R = skullcap(b, 31, 25, grow=2.5, lift=4, front=[(-33, 27), (-20, 12), (-4, 21), (12, 10), (28, 19)])
    hairs = vol(S, d, hair, sw=3, dx=4, dy=4) + path("M-22 6 Q-6 -6 14 -4 M-4 12 Q8 2 24 4", stroke=tint(hair, 0.4), sw=2, opacity=".6")
    mid = contact(d, 5, 0.2) + manteau(90, WHITE, 6)                                                  # le maillot rayé
    mid += "".join(path("M-100 %s Q0 %s 100 %s" % (yy, yy + 8, yy), stroke=TEAL, sw=6.5) for yy in (95, 109, 123))
    mid += path("M-20 86 Q0 98 20 86", stroke=INK, sw=2.2)
    face = brows("up", 0, 45, 36, 0.8, sw=2.4) + yx(yeux, eyes("big", 0, 57, 36, 0.98, look=(0.5, -1.5)), clos(0, 57, 36, 1.0)) + freckles(0, 66, 50)
    face += mouth("grin", 0, 67, 0.9, sw=2.6) + rect(-7.2, 67.8, 5.6, 4.6, r=1, fill=WHITE) + rect(1.6, 67.8, 5.6, 4.6, r=1, fill=WHITE)   # il lui manque une dent
    face += cheeks(0, 70, 62, 0.85, op=0.5) + ellipse(14.5, 76, 4.6, 3, rot=-22, fill=choc, opacity=".85") + circle(19, 71, 1.5, fill=choc, opacity=".8")
    if yeux == "fache":       # il boude, le chocolat au coin de la bouche (planche du 9 déc. 2026)
        face = fache(0, 58, 36, 70, 0.98, ms=0.7, cheek=(70, 62, 0.85)) + freckles(0, 66, 50)
        face += ellipse(14.5, 76, 4.6, 3, rot=-22, fill=choc, opacity=".85") + circle(19, 71, 1.5, fill=choc, opacity=".8")
    face += at(rect(-8.5, -3.6, 17, 7.2, r=3.4, fill="#f3cfa6", stroke=INK, sw=1.6) + rect(-2.6, -3.6, 5.2, 7.2, fill="#e9b98f", opacity=".8"), -27, 49, rot=-24)
    wind = path("M-84 14 q14 -9 27 0 q8 7 -1 11 M-78 40 q12 -6 22 1", stroke=mix(INK, PAPER, 0.5), sw=2.2) + leaf(-66, 66, 12, 6.5, 76, OCRE, 1.8)
    svg = ghost(S, b, col, back=back, mid=mid, front=hairs + face + wind + sparkle(54, -20, 7.5) + sparkle(66, 12, 4.5) + sparkle(-50, -12, 5), halo=1.5)
    return D("Léo", "Vieux monsieur", "joie", svg, b, top=32, flo=42)


# ------------------------------------------------------------------ 105 · Ines Valcourt, poétesse
def ecriture(x0, x1, y0, n, pas, amp=1.6):
    """Lignes manuscrites (des vers), illisibles : n lignes ondulées de x0 à x1 à partir de y0."""
    g = ""
    for k in range(n):
        yy = y0 + k * pas
        fin = x1 - (9 if k % 3 == 2 else 0) - (5 if k == n - 1 else 0)
        pts = [(x0 + i * 4.6, yy + (amp if i % 2 else -amp) * (0.5 + 0.5 * ((i * 7 + k * 3) % 5) / 4.0)) for i in range(max(2, int((fin - x0) / 4.6) + 1))]
        g += path(spline(pts), stroke=INK, sw=1.1, opacity=".6")
    return g


def g_d105(S, yeux="base"):
    b = Body(wh=48, hh=52, H=182, keys=[(108, 50), (182, 62)], k=2.3, lean=6, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hair, beret, sc = "#e3d0e0", "#55465c", "#8f6a9a", "#f6eedb"
    d, edge, L, R = skullcap(b, 98, 104, grow=5, lift=4,
                             front=[(-49, 102), (-39, 92), (-38, 46), (-25, 31), (-2, 27), (20, 35), (36, 48), (38, 98), (50, 112)])
    hairs = vol(S, d, hair, sw=3, dx=5, dy=4) + path("M-2 27 Q6 12 20 4 M-30 36 Q-42 60 -44 92 M36 50 Q44 70 44 96", stroke=tint(hair, 0.35), sw=2, opacity=".6")
    y = 22
    W = b._w(y, 1)
    ber = blob([(-W - 12, y + 2), (-W - 24, y - 14), (-W - 12, y - 34), (-22, y - 44), (12, y - 44), (W - 2, y - 34), (W + 12, y - 14), (W + 3, y), (20, y + 5), (-22, y + 5)])
    bandd = "M%s %s Q0 %s %s %s" % (N(-W - 6), N(y + 1), N(y + 12), N(W + 3), N(y))
    ticket = at(rect(-10, -6.5, 20, 13, r=1.5, fill="#f3e6b6", stroke=INK, sw=1.6) + rect(-10, -1.6, 20, 3.6, fill="#8a6249", opacity=".85")
                + line(-6, 4, 3, 4, stroke=INK, sw=1, opacity=".6"), 26, y - 7, rot=-16)                       # un ticket de métro, glissé dans le béret
    hat = taper([(2, y - 43), (0, y - 52), (-6, y - 56)], 6, 4, beret, INK, 2.4) + vol(S, ber, beret, sw=3, dx=6, dy=5) + ticket
    hat += path(bandd, stroke=INK, sw=9) + path(bandd, stroke=shade(beret, 0.3), sw=4.5)
    pencil = rot(rect(-24, -3, 38, 6, r=1.5, fill=OCRE, stroke=INK, sw=1.8) + path("M14 -3 L22 0 L14 3 Z", fill=CREAM, stroke=INK, sw=1.8)
                 + rect(-29, -3, 6, 6, r=2, fill=BLUSH, stroke=INK, sw=1.8), -62, 0, 0)
    mid = contact(ber, 7, 0.22, tr="rotate(7 0 %s)" % y) + manteau(130, tint(beret, 0.4), 10)
    cx = b.dx(150)
    mid += path("M%s 126 L%s 262" % (N(cx - 2), N(cx + 6)), stroke=INK, sw=2.2) + "".join(pastille(cx + 9 + i, 146 + i * 20, 4.4, tint(beret, 0.7)) for i in range(2))
    sy = 113
    band = scarf(S, b, sy, 23, sc, sag=7, grow=4, extra=ecriture(-84, 84, sy - 5, 4, 6.4))
    tl, tw = 56, 22
    td = "M%s 0 L%s %s Q0 %s %s %s L%s 0 Z" % (N(-tw / 2.0), N(-tw / 2.0 - 1), N(tl), N(tl + 5), N(tw / 2.0 + 1), N(tl), N(tw / 2.0))
    tail = at(vol(S, td, sc, sw=2.6, dx=3, dy=2, extra=ecriture(-8, 8.5, 9, 7, 6.4, 1.2))
              + "".join(line(-9 + k * 4.5, tl + 2, -9.5 + k * 4.5, tl + 9, stroke=INK, sw=1.4) for k in range(5)), 21, sy + 7, rot=-8)
    face = brows("sad", 0, 55, 38, 0.85, sw=2.4) + yx(yeux, eyes("dot", 0, 68, 38, 0.95, look=(0.8, -1.2)), clos(0, 68, 38, 0.95))
    face += ellipse(0, 78, 3.4, 2.7, fill="#e58f93", opacity=".9") + mouth("wobble", 0, 88, 0.65, sw=2.4) + cheeks(0, 81, 58, 0.8, op=0.5)
    face += path(blob([(-29, 85.5), (-25.5, 84.5), (-23.5, 87.5), (-25, 91), (-29.5, 90.5), (-31, 88)]), fill=mix(BLUE, INK, 0.45), opacity=".8")   # une tache d'encre
    face += circle(-33.5, 92.5, 1.2, fill=mix(BLUE, INK, 0.45), opacity=".8") + circle(-21, 92, 0.9, fill=mix(BLUE, INK, 0.45), opacity=".7")
    dots = "".join(circle(x, yy, r, fill=INK, opacity=".75") for x, yy, r in ((64, 28, 3.3), (75, 21, 2.7), (85, 16, 2.1)))   # le mot qui manque
    if yeux == "fache":       # elle boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 68, 38, 88, 0.95, ms=0.65, cheek=(81, 58, 0.8)) + ellipse(0, 78, 3.4, 2.7, fill="#e58f93", opacity=".9")
        face += path(blob([(-29, 85.5), (-25.5, 84.5), (-23.5, 87.5), (-25, 91), (-29.5, 90.5), (-31, 88)]), fill=mix(BLUE, INK, 0.45), opacity=".8")
        face += circle(-33.5, 92.5, 1.2, fill=mix(BLUE, INK, 0.45), opacity=".8") + circle(-21, 92, 0.9, fill=mix(BLUE, INK, 0.45), opacity=".7")
    svg = ghost(S, b, col, mid=mid, front=hairs + rot(hat, 7, 0, y) + at(pencil, 46, 54) + face + tail + band + dots, fade=FADE)
    return D("Ines Valcourt", "Poétesse", "regret", svg, b, top=38, flo=20)


# ------------------------------------------------------------------ 106 · Hugo Sérieys, astronome amateur
def g_d106(S, yeux="base"):
    b = Body(wh=54, hh=54, H=168, keys=[(108, 62), (168, 72)], k=2.3, lean=-7, hem=[(1, 13), (1, 14), (1, 13), (1, 14)])
    col, hatc, fleece, coat, white = "#a3aed6", "#a9785a", "#f6ecd8", "#5c6796", "#f6f2ea"
    d, edge, L, R = skullcap(b, 30, 30, grow=4, lift=6, sag=4)
    W = b._w(30, 1) + 4
    flaps = ""
    for sg in (-1, 1):                                                                       # chapka : les nuits sont fraîches sur le toit
        fl = blob([(sg * (W - 6), 26), (sg * (W + 6), 30), (sg * (W + 13), 52), (sg * (W + 10), 78), (sg * (W - 1), 90), (sg * (W - 11), 78), (sg * (W - 12), 40)])
        flaps += vol(S, fl, hatc, sw=3, dx=3, dy=3) + path(blob([(sg * (W - 9), 46), (sg * (W - 2), 50), (sg * (W + 2), 74), (sg * (W - 2), 84), (sg * (W - 9), 74)]), fill=fleece, opacity=".9")
        flaps += path("M%s 90 q%s 12 %s 21" % (N(sg * (W - 1)), N(sg * 3), N(sg * -2)), stroke=INK, sw=1.8) + pastille(sg * (W - 3), 113, 3.2, OCRE, 1.5)
    seams = path("M0 -8 L0 26 M-30 -2 Q-34 14 -36 28 M30 -2 Q34 14 36 28", stroke=shade(hatc, 0.35), sw=2, opacity=".6")
    hat = flaps + vol(S, d, hatc, sw=3, dx=5, dy=4, extra=seams) + tube(edge, 12, fleece, INK, 2.6)
    mid = contact(d, 6, 0.22) + manteau(126, coat, 12)
    stars = [(-44, 144), (-26, 154), (-33, 172), (-10, 166), (10, 150), (31, 156), (44, 138)]                # sa constellation, cousue sur le manteau
    mid += path(poly(stars, closed=False), stroke=fleece, sw=1.5, opacity=".75") + "".join(sparkle(x, yy, 4.4, tint(OCRE, 0.35)) for x, yy in stars)
    face = sourcil(-20, 49, -1, white, 7, 10.5, 4.2) + sourcil(20, 49, 1, white, 7, 10.5, 4.2)
    face += yx(yeux, eyes("dot", 0, 64, 40, 0.92, look=(0, -1.8)), clos(0, 66, 40, 0.92))
    face += glasses(0, 66, 40, 14.5, sw=2.6) + sparkle(-27, 60, 4.2, WHITE) + sparkle(13, 60, 4.2, WHITE)        # des étoiles plein les lunettes
    face += mouth("smile", 0, 86, 0.8, sw=2.6) + cheeks(0, 84, 74, 0.9, op=0.5)
    stripes = "".join(line(x, 80, x - 10, 150, stroke=tint(BRICK, 0.55), sw=4.5) for x in range(-90, 110, 18))
    sc = scarf(S, b, 109, 25, BRICK, sag=6, grow=5, tail=(-24, 44, 19, 9), extra=stripes)                    # l'écharpe monte haut : torticolis
    sc += path("M%s 107 Q0 121 %s 107" % (N(b.xl(107) - 5), N(b.xr(107) + 5)), stroke=shade(BRICK, 0.4), sw=2, opacity=".6")
    comet = path("M68 -12 Q88 -24 110 -24 M70 -5 Q90 -13 106 -9 M64 -16 Q82 -32 100 -36", stroke=tint(OCRE, 0.2), sw=3.2, opacity=".9") + sparkle(63, -9, 9.5, WHITE)
    if yeux == "fache":       # il boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 65, 40, 86, 0.92, ms=0.75, cheek=(84, 74, 0.9), brow=False)
        face += sourcil(-20, 52, -1, white, -16, 10.5, 4.2) + sourcil(20, 52, 1, white, -16, 10.5, 4.2) + glasses(0, 66, 40, 14.5, sw=2.6)
    svg = ghost(S, b, col, mid=mid, front=hat + face + sc + comet, fade=FADE)
    return D("Hugo Sérieys", "Astronome amateur", "espoir", svg, b, top=38, flo=22)


# ------------------------------------------------------------------ 107 · Mireille Aubrac, jardinière
def g_d107(S, yeux="base"):
    b = Body(wh=56, hh=50, H=126, keys=[(86, 68), (126, 74)], k=2.4, hem=[(1, 12), (1, 13), (1, 12), (1, 13), (1, 12)])
    col, fichu, tomato, white, apron = "#f4b9a7", "#fbf3df", "#d8604f", "#f6f2ea", "#a9c79a"
    d, edge, L, R = skullcap(b, 80, 80, grow=3.5, lift=5, front=[(-45, 78), (-43, 46), (-27, 27), (0, 21), (27, 27), (43, 46), (45, 78)])
    toms = ""
    for x, y_ in ((-36, 6), (-13, -5), (13, -1), (37, 9), (-56, 36), (56, 40), (-59, 66), (59, 68), (-24, 17), (26, 19)):      # le fichu aux tomates
        toms += circle(x, y_, 4.4, fill=tomato) + path("M%s %s l-3 -2.5 M%s %s l3 -2.5 M%s %s l0 -3.4" % (x, N(y_ - 3.4), x, N(y_ - 3.4), x, N(y_ - 3.4)),
                                                       stroke=shade(GREEN, 0.4), sw=1.5)
    curls = "".join(circle(x, yy, 8.5, fill=white, stroke=INK, sw=2.4) for x, yy in ((-17, 29), (0, 25), (17, 29)))
    straps = tube("M-47 74 Q-32 95 -6 100", 9, fichu, INK, 2.4) + tube("M47 74 Q32 95 6 100", 9, fichu, INK, 2.4)
    knot = vol(S, blob([(-3, 101), (-16, 105), (-22, 119), (-10, 115), (-2, 107)]), fichu, sw=2.4, dx=2, dy=2)
    knot += vol(S, blob([(3, 101), (16, 105), (22, 119), (10, 115), (2, 107)]), fichu, sw=2.4, dx=2, dy=2) + vol(S, ell_d(0, 101, 8.5, 7), fichu, sw=2.4, dx=2, dy=2)
    mid = contact(d, 5, 0.2)
    mid += path("M-44 112 Q0 118 44 112 L50 230 L-50 230 Z", fill=apron, stroke=INK, sw=2.4)                  # le tablier
    mid += rect(-17, 117, 13, 17, r=1.5, fill=CREAM, stroke=INK, sw=1.6) + circle(-10.5, 124, 3, fill=tomato) + rect(4, 119, 13, 15, r=1.5, fill=tint(OCRE, 0.5), stroke=INK, sw=1.6)
    mid += leaf(10.5, 130, 8, 4.5, 0, GREEN, 1.3)
    mid += path("M-23 129 L23 129 L21 148 Q0 153 -21 148 Z", fill=tint(apron, 0.3), stroke=INK, sw=2.2)
    face = yx(yeux, eyes("happy", 0, 60, 40, 1.0), ouverts(0, 61, 40, 0.9)) + glasses(0, 61, 40, 13.5, sw=2.4)
    face += mouth("smile", 0, 78, 0.95) + cheeks(0, 77, 76, 1.05, op=0.65)
    face += path("M-37 55 q-4 3 -5 8 M37 55 q4 3 5 8", stroke=INK, sw=1.4, opacity=".5")
    bee = path("M-20 12 q-10 13 -23 3 q-9 -9 5 -13", stroke=INK, sw=1.3, stroke_dasharray="1 4.5", opacity=".7")           # l'abeille qu'elle avait invitée
    bee += ellipse(-5, -6, 6, 4, rot=-30, fill=WHITE, fill_opacity=".8", stroke=INK, sw=1.4) + ellipse(3, -7, 6, 4, rot=30, fill=WHITE, fill_opacity=".8", stroke=INK, sw=1.4)
    bee += ellipse(0, 0, 8, 5.8, fill=OCRE, stroke=INK, sw=1.8) + line(-2, -5, -2, 5, stroke=INK, sw=2.2) + line(3, -4.6, 3, 4.6, stroke=INK, sw=2.2) + circle(-6, -1, 1, fill=INK)
    slug = path(blob([(-15, 3), (-11, -5), (0, -8), (10, -5), (16, 0), (10, 4), (-8, 5)]), fill="#c9b48f", stroke=INK, sw=2.2)   # et une limace : la guerre est finie
    slug += line(9, -5, 12, -13, stroke=INK, sw=1.8) + line(13, -3, 18, -10, stroke=INK, sw=1.8) + circle(12, -14, 2, fill=INK) + circle(18.5, -11, 2, fill=INK)
    slug += path("M4 -1 q3 2.5 6 0", stroke=INK, sw=1.4)
    if yeux == "fache":       # elle boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 61, 40, 79, 0.95, ms=0.85, cheek=(77, 76, 1.05)) + glasses(0, 61, 40, 13.5, sw=2.4)
        face += path("M-37 55 q-4 3 -5 8 M37 55 q4 3 5 8", stroke=INK, sw=1.4, opacity=".5")
    svg = ghost(S, b, col, mid=mid, front=curls + vol(S, d, fichu, sw=3, dx=5, dy=4, extra=toms) + straps + knot + face + at(bee, 78, 8, rot=-10) + at(slug, -24, -5, rot=-10), fade=FADE)
    return D("Mireille Aubrac", "Jardinière", "joie", svg, b, top=24, flo=26)


# ------------------------------------------------------------------ 108 · Rosa « Marteau » Lenoir, boxeuse
def bande(pts, w):
    """Bande de largeur constante le long d'une ligne de points (serviette, ruban), bouts coupés droit : chemin fermé."""
    Lp, Rp = [], []
    for i, p in enumerate(pts):
        a, c = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        dx, dy = c[0] - a[0], c[1] - a[1]
        l = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / l * w / 2.0, dx / l * w / 2.0
        Lp.append((p[0] + nx, p[1] + ny))
        Rp.append((p[0] - nx, p[1] - ny))
    return spline(Lp) + " L" + pt(Rp[-1]) + " " + spline_seg(Rp[::-1]) + " Z"


def g_d108(S, yeux="base"):
    # Elle vient chercher son gant gauche (le droit attendait au vestiaire) : elle n'en porte aucun, et pas de bras
    # (11 déc. 2026). La boxeuse se lit à son bandeau rouge (elle s'entraînait à cinq heures), à la queue de cheval qui
    # rebondit, à la serviette autour du cou, aux épaules carrées dans le peignoir de ring satiné, au pansement au front
    # (elle se relevait toujours avant huit) et au marteau brodé : c'est sa tête du jeu (choix de l'utilisateur du
    # 11 déc. 2026 : le bandeau, plus le casque de boxe). Variante ROSA = « casque » : le casque d'entraînement rouge à
    # oreillettes, la queue de cheval qui en sort, le pansement sur la pommette.
    b = Body(wh=49, hh=50, H=164, keys=[(82, 50), (106, 72), (140, 62), (164, 68)], k=2.5, lean=-5, hem=[(1, 13), (1, 15), (1, 13), (1, 15)])
    col, hair, robe, towel = "#e2b294", "#4a4258", "#5f8fb5", "#fffaf0"
    sash = shade(robe, 0.18)
    mid = manteau(98, robe, 14)                                                                               # le peignoir de ring, satiné
    mid += path("M-24 89 Q-6 122 1 150 Q8 122 26 89 Z", fill=WHITE) + path("M-24 92 Q-6 122 1 150 Q8 122 26 92", stroke=INK, sw=2.2)   # le débardeur (bord haut sous la ligne du peignoir)
    for sg in (-1, 1):                                                                                       # le col châle, plus clair
        mid += path(blob([(sg * 22, 90), (sg * 36, 94), (sg * 26, 126), (sg * 6, 152), (sg * 1, 150), (sg * 12, 124)]), fill=tint(robe, 0.55), stroke=INK, sw=2.2)
    mid += path("M-64 118 Q-68 160 -62 214 M60 122 Q64 160 58 214", stroke=tint(robe, 0.55), sw=7, opacity=".45")
    mid += path("M-50 124 Q-54 150 -50 178 M44 128 Q47 150 44 176", stroke=WHITE, sw=2.6, opacity=".38")      # reflets du satin
    belt = scarf(S, b, 142, 12, sash, sag=4, grow=2)
    belt += vol(S, "M10 146 L2 170 L14 166 Z", sash, sw=2.2, dx=2, dy=2) + vol(S, "M16 146 L26 168 L15 166 Z", sash, sw=2.2, dx=2, dy=2)
    belt += vol(S, ell_d(13, 147, 8, 6.5), sash, sw=2.4, dx=2, dy=2)
    belt += at(rect(-1.8, -4, 3.6, 17, r=1.2, fill=OCRE, stroke=INK, sw=1.5) + rect(-8.5, -11.5, 17, 9, r=2.2, fill=OCRE, stroke=INK, sw=1.7), -42, 124, rot=-20)   # « Marteau », brodé
    plaster = rect(-7, -3, 14, 6, r=2.8, fill="#f6e3c8", stroke=INK, sw=1.5) + rect(-2.2, -3, 4.4, 6, fill="#e9c9a0", opacity=".9")
    if ROSA == "bandeau":
        d, edge, L, R = skullcap(b, 42, 42, grow=3, lift=4, front=[(-48, 40), (-40, 27), (-22, 23), (-6, 29), (10, 22), (28, 26), (41, 27), (48, 40)])
        tail = taper([(-72, 30), (-80, 46), (-78, 58)], 8, 4, hair, INK, 2.6)                                  # la queue de cheval, qui rebondit
        tail += taper([(-34, 14), (-54, 9), (-70, 17), (-79, 34), (-80, 50)], 18, 9, hair, INK, 2.8)
        tail += path("M-56 12 Q-66 15 -71 26 M-62 22 Q-70 30 -72 42", stroke=tint(hair, 0.35), sw=2, opacity=".6")
        tail += at(rect(-4, -8, 8, 16, r=3, fill=BRICK, stroke=INK, sw=2), -42, 12, rot=-8)
        head = vol(S, d, hair, sw=3, dx=4, dy=3) + path("M-30 6 Q-14 -2 2 -1 M12 4 Q24 6 32 14", stroke=tint(hair, 0.3), sw=2, opacity=".55")
        head += tube("M%s 30 Q0 42 %s 30" % (N(b.xl(30) - 1), N(b.xr(30) + 1)), 10, BRICK, INK, 2.6)              # le bandeau
        head += path("M%s 28 Q0 40 %s 28" % (N(b.xl(30) + 5), N(b.xr(30) - 5)), stroke=tint(BRICK, 0.45), sw=2, opacity=".7")
        neck = "M-40 92 Q0 104 40 92"                                                                        # la serviette autour du cou
        tw = path(neck, stroke=INK, sw=15) + path(neck, stroke=towel, sw=10)
        for sg, ln in ((-1, 150), (1, 140)):
            stripes = path("M%s %s L%s %s" % (N(sg * 18), N(ln - 12), N(sg * 44), N(ln - 12)), stroke=robe, sw=4)
            stripes += path("M%s %s L%s %s" % (N(sg * 18), N(ln - 5.5), N(sg * 44), N(ln - 5.5)), stroke=robe, sw=2.2)
            tw += vol(S, bande([(sg * 36, 90), (sg * 33, 104), (sg * 31, 124), (sg * 30, ln)], 17), towel, sw=2.4, dx=3, dy=2, t=0.16, extra=stripes)
            tw += "".join(line(sg * 30 - 6 + k * 4, ln + 1, sg * 30 - 6.5 + k * 4, ln + 6, stroke=INK, sw=1.3) for k in range(4))
        face = brows("firm", 0, 53, 44, 0.95) + yx(yeux, eyes("dot", 0, 65, 44, 1.0, look=(0, -0.8)), clos(0, 65, 44, 1.0))
        face += mouth("smirk", 1, 80, 0.9, sw=2.8) + cheeks(0, 77, 74, 0.85, op=0.4)
        if yeux == "fache":       # elle boude (lot 1 des âmes fâchées, 9 déc. 2026)
            face = fache(0, 65, 44, 81, 1.0, ms=0.85, cheek=(77, 74, 0.85))
        face += at(plaster, 26, 50, s=1.2, rot=-18)
        front = head + face + belt + tw
    else:
        gear = BRICK
        tail = taper([(-72, 34), (-80, 50), (-78, 62)], 8, 4, hair, INK, 2.6)                                  # la queue de cheval sort du casque
        tail += taper([(-40, 20), (-58, 14), (-72, 22), (-80, 38), (-80, 54)], 18, 9, hair, INK, 2.8)
        tail += path("M-60 18 Q-68 21 -72 30 M-64 28 Q-71 36 -73 46", stroke=tint(hair, 0.35), sw=2, opacity=".6")
        d, edge, L, R = skullcap(b, 94, 94, grow=6, lift=7,                                                    # le casque, ouvert sur le visage
                                 front=[(-50, 96), (-40, 92), (-35, 72), (-34, 54), (-22, 47), (0, 45), (22, 47), (34, 54), (35, 72), (40, 92), (50, 96)])
        pads = path("M-36 54 Q0 30 36 54", stroke=shade(gear, 0.35), sw=2.2, opacity=".8")                   # le front rembourré
        pads += path("M-30 6 Q0 -6 30 6", stroke=tint(gear, 0.4), sw=3, opacity=".55")
        pads += path("M-44 60 Q-50 76 -44 90 M44 60 Q50 76 44 90", stroke=shade(gear, 0.3), sw=2, opacity=".7")   # les joues
        pads += path("M0 -6 Q2 14 0 34", stroke=shade(gear, 0.3), sw=2, opacity=".8")                         # la couture du dessus
        pads += path("M-3 -4 Q-1 14 -3 32", stroke=tint(gear, 0.45), sw=1.4, opacity=".7", stroke_dasharray="2.5 3")
        head = vol(S, d, gear, sw=3, dx=5, dy=4, extra=pads)
        for sg in (-1, 1):                                                                                   # les oreillettes
            head += vol(S, ell_d(sg * 52, 70, 10, 13), shade(gear, 0.08), sw=2.6, dx=2, dy=2) + circle(sg * 52, 70, 3.2, fill=shade(gear, 0.35))
        strap = "M-40 94 Q0 112 40 94"                                                                       # la jugulaire
        head += path(strap, stroke=INK, sw=7) + path(strap, stroke=shade(gear, 0.2), sw=3.4)
        face = brows("firm", 0, 60, 40, 0.9) + yx(yeux, eyes("dot", 0, 70, 40, 0.95, look=(0, -0.8)), clos(0, 70, 40, 0.95))
        face += mouth("smirk", 1, 85, 0.85, sw=2.6) + cheeks(0, 82, 62, 0.75, op=0.4)
        if yeux == "fache":       # elle boude (lot 1 des âmes fâchées, 9 déc. 2026)
            face = fache(0, 70, 40, 86, 0.95, ms=0.8, cheek=(82, 62, 0.75))
        face += at(plaster, 22, 78, rot=-22)
        front = head + face + belt
    svg = ghost(S, b, col, back=tail, mid=contact(d, 5, 0.2) + mid, front=front, fade=FADE)
    return D("Rosa « Marteau » Lenoir", "Boxeuse", "fierté", svg, b, top=24, flo=22)


# ------------------------------------------------------------------ 109 · Adèle Fontanel, couturière
def tomate(S, x, y, s=1.0):
    """La pelote à épingles en tomate, piquée d'épingles à tête de couleur."""
    g = vol(S, ell_d(0, 0, 11, 9), mix(BRICK, "#e07a6a", 0.4), sw=2.2, dx=2, dy=2,
            extra=path("M-5 -8 Q-7 0 -5 8 M5 -8 Q7 0 5 8", stroke=shade(BRICK, 0.3), sw=1.4, opacity=".7"))
    g += path("M-6 -8 L0 -5 L6 -8 L3 -11 L0 -9 L-3 -11 Z", fill=GREEN, stroke=INK, sw=1.4)
    for x0, y0, x1, y1, c in ((-6, -3, -12, -13, TEAL), (2, -4, 4, -16, OCRE), (7, -1, 15, -9, BLUE)):
        g += line(x0, y0, x1, y1, stroke=INK, sw=1.4) + circle(x1, y1, 2.4, fill=c, stroke=INK, sw=1.1)
    return at(g, x, y, s)


def dentelle(S, b, y, col, n=7, drop=17.0, grow=7.0):
    """Col de dentelle arrondi, plus large que les épaules : bord festonné, jours brodés."""
    xl_, xr_ = b.xl(y) - grow, b.xr(y) + grow
    w = (xr_ - xl_) / float(n)
    def dip(x):
        t = (x - xl_) / (xr_ - xl_)
        return drop * (0.55 + 0.45 * 4 * t * (1 - t))
    d = "M%s %s Q0 %s %s %s" % (N(xl_ + 4), N(y - 6), N(y + 6), N(xr_ - 4), N(y - 6))
    d += " Q%s %s %s %s" % (N(xr_ + 3), N(y + 2), N(xr_), N(y + drop * 0.55))
    cur = xr_
    for i in range(n):
        nx = xr_ - (i + 1) * w
        d += " Q%s %s %s %s" % (N((cur + nx) / 2.0), N(y + dip(nx) + 9), N(nx), N(y + dip(nx)))
        cur = nx
    d += " Q%s %s %s %s Z" % (N(xl_ - 3), N(y + 2), N(xl_ + 4), N(y - 6))
    holes = "".join(circle(xl_ + (i + 0.5) * w, y + dip(xl_ + (i + 0.5) * w) - 4, 1.9, stroke=shade(col, 0.3), sw=1.1) for i in range(n))
    return vol(S, d, col, sw=2.2, dx=2, dy=2, t=0.12, extra=holes)


def g_d109(S, yeux="base"):
    # Elle vient chercher son dé à coudre : elle n'en porte pas. Pas de bras (11 déc. 2026) : la couturière se lit au mètre
    # ruban autour du cou, au col de dentelle cousu main, à la pelote en tomate épinglée au col, où trône, fière, l'aiguille
    # enfilée du premier coup (le fil retombe en boucle), au chignon de côté piqué d'épingles ; sans lunettes (ses
    # demi-lunes sont remontées sur ses cheveux), robe de chambre repassée au pli net. Petite, des rides de rire.
    b = Body(wh=45, hh=46, H=146, keys=[(76, 45), (98, 53), (124, 55), (146, 59)], k=2.2, lean=-4, hem=[(1, 12), (1, 13), (1, 12), (1, 13)])
    col, hair, tape, gown, steel = "#e9c4c4", "#f6f2ea", "#f0cf73", "#b9a3c9", "#b9bcc9"
    d, edge, L, R = skullcap(b, 40, 40, grow=3, lift=4, front=[(-40, 34), (-30, 20), (-16, 24), (-4, 17), (9, 23), (22, 17), (33, 22), (40, 34)])
    curls = path("M-30 8 q6 -6 12 0 M-10 2 q6 -6 12 0 M10 3 q6 -6 12 0 M-38 24 q5 -6 10 -1 M28 12 q6 -5 11 1", stroke=shade(hair, 0.3), sw=2, opacity=".75")
    bun = vol(S, ell_d(-40, 15, 17, 16), hair, sw=3, dx=3, dy=3, t=0.2,                                       # le chignon, de côté
              extra=path("M-51 11 Q-42 5 -32 11 M-49 20 Q-41 15 -32 20", stroke=shade(hair, 0.35), sw=2))
    pins = line(-47, 4, -55, -7, stroke=INK, sw=1.8) + pastille(-56, -8.5, 3.4, TEAL, 1.5) + line(-38, 1, -39, -12, stroke=INK, sw=1.8) + pastille(-39, -13.5, 3.4, OCRE, 1.5)
    hairs = vol(S, d, hair, sw=3, dx=4, dy=3, t=0.2, extra=curls)
    specs = path("M-26 9 L-38 13 M30 9 L41 13", stroke=INK, sw=2)                          # les demi-lunes, remontées sur les cheveux
    for sg in (-1, 1):
        x = sg * 14 + 2
        specs += path("M%s 4 L%s 4 Q%s 14 %s 14 Q%s 14 %s 4 Z" % (N(x - 9.5), N(x + 9.5), N(x + 9.5), N(x), N(x - 9.5), N(x - 9.5)), fill=WHITE, fill_opacity=".55", stroke=INK, sw=2.2)
        specs += path("M%s 6.5 L%s 6.5" % (N(x - 5), N(x + 2)), stroke=WHITE, sw=1.6, opacity=".85")
    specs += path("M-2.5 5 Q2 2 6.5 5", stroke=INK, sw=2)
    specs = rot(specs, -6, 2, 10)
    mid = contact(d, 5, 0.2) + manteau(100, gown, 8)                                                           # la robe de chambre, repassée
    mid += path("M-36 150 L-38 214 M36 146 L39 214", stroke=tint(gown, 0.5), sw=3) + path("M-33 150 L-35 214 M39 146 L42 214", stroke=shade(gown, 0.2), sw=1.6, opacity=".8")   # les plis repassés
    mid += path("M2 104 L4 214", stroke=INK, sw=2) + pastille(-8, 134, 4.4, OCRE) + pastille(-7, 152, 4, TEAL)
    collar = dentelle(S, b, 98, WHITE)                                                                        # le col de dentelle, cousu main
    # la pelote en tomate, épinglée au col : l'aiguille enfilée du premier coup y trône, le fil retombe en boucle
    px, py = 38, 122
    needle = line(px + 1, py - 3, px + 17, py - 40, stroke=INK, sw=4.4) + line(px + 1, py - 3, px + 17, py - 40, stroke=steel, sw=2)
    needle += ellipse(px + 15.8, py - 37, 1.1, 2.8, rot=23, fill=INK)
    thread = path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s" % (N(px + 15.8), N(py - 37), N(px + 32), N(py - 40), N(px + 31), N(py - 22),
                                                                      N(px + 30), N(py - 8), N(px + 20), N(py - 4), N(px + 12), N(py), N(px + 16), N(py + 9)), stroke=BRICK, sw=2)
    pelote = needle + thread + tomate(S, px, py, 1.05) + sparkle(px + 26, py - 50, 5.5)
    def metre(x0, y0, x1, y1, w=9.5):
        dx, dy = x1 - x0, y1 - y0
        l = math.hypot(dx, dy)
        ux, uy = dx / l, dy / l
        nx, ny = -uy * w / 2.0, ux * w / 2.0
        dd = poly([(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)])
        ticks, k, t = "", 0, 5.0
        while t < l - 2:
            f = 0.85 if k % 5 == 4 else 0.42
            ticks += line(x0 + ux * t + nx, y0 + uy * t + ny, x0 + ux * t + nx * (1 - 2 * f), y0 + uy * t + ny * (1 - 2 * f), stroke=INK, sw=1.1)
            k, t = k + 1, t + 4.6
        return vol(S, dd, tape, sw=2.2, dx=2, dy=2, t=0.16, extra=ticks) + rect(x1 - 5.5, y1 - 1, 11, 5, r=1, fill=steel, stroke=INK, sw=1.5)
    xa, xb = b.xl(97) - 2, b.xr(97) + 2
    tk = ""
    for i, x in enumerate(range(int(xa) + 4, int(xb), 5)):
        t = (x - xa) / (xb - xa)
        yt = 92.5 + 26 * t * (1 - t)
        tk += line(x, yt - 2, x, yt + (7 if i % 5 == 4 else 3.6), stroke=INK, sw=1.1)
    tapes = scarf(S, b, 97, 9.5, tape, sag=6.5, grow=2, extra=tk) + metre(-24, 103, -28, 146) + metre(23, 103, 26, 128)    # le mètre ruban autour du cou
    lines = path("M-28 60 l-5 -2 M-28 64 l-5 1 M28 60 l5 -2 M28 64 l5 1", stroke=shade(col, 0.35), sw=1.6)      # pattes-d'oie
    lines += path("M-15 76 Q-18 82 -14 87 M15 76 Q18 82 14 87", stroke=shade(col, 0.3), sw=1.6, opacity=".8")
    nose = path("M-3 72 Q0 75 3 72", stroke=shade(col, 0.45), sw=2)
    face = brows("up", 0, 51, 34, 0.8, sw=2.4) + yx(yeux, fiers(0, 62, 34, 0.85, lid=0.16, look=(1.0, -0.8)), clos(0, 61, 34, 0.88))
    face += lines + nose + mouth("smile", 0, 81, 0.68, sw=2.6) + cheeks(0, 77, 64, 0.85)
    if yeux == "fache":       # elle boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 62, 34, 82, 0.88, ms=0.62, cheek=(77, 64, 0.85)) + nose
    # robe plus longue et fondu plus bas que les autres dossiers : sans bras, la robe de chambre doit se voir
    svg = ghost(S, b, col, back=pins + bun, mid=mid, front=hairs + specs + face + collar + tapes + pelote, fade=(0.74, 0.32))
    return D("Adèle Fontanel", "Couturière", "fierté", svg, b, top=44, flo=24)


# ------------------------------------------------------------------ 110 · Gaspard Pimprenelle, clown d'hôpital
def g_d110(S, yeux="base"):
    # Il vient chercher son nez rouge : il n'en porte donc pas. Le reste dit « faux médecin » : calot de bloc à pois,
    # blouse trop grande rapiécée de couleurs, stéthoscope en jouet, et le foulard du seul tour qu'il connaisse.
    b = Body(wh=56, hh=54, H=174, keys=[(104, 68), (174, 82)], k=2.3, lean=-4, hem=[(1, 13), (1, 15), (1, 13), (1, 15), (1, 13)])
    col, capc, hair, coat = "#cfe8df", "#f0cf73", "#d98b52", "#fffaf0"
    d, edge, L, R = skullcap(b, 34, 30, grow=3.5, lift=6, sag=5)
    spots = ((-40, 22), (-22, 4), (-4, 18), (14, -1), (32, 14), (48, 26), (-10, -6), (-50, 34), (24, 28))
    dots = "".join(circle(x, yy, 3.6, fill=(BRICK, TEAL, BLUE)[i % 3]) for i, (x, yy) in enumerate(spots))
    ties = taper([(R[0] - 6, R[1] - 1), (R[0] + 9, R[1] + 10), (R[0] + 12, R[1] + 26)], 8, 5, capc, INK, 2.4)
    ties += taper([(R[0] - 7, R[1] + 1), (R[0] + 2, R[1] + 16), (R[0] - 1, R[1] + 30)], 8, 5, capc, INK, 2.4)
    cap = vol(S, d, capc, sw=3, dx=5, dy=4, extra=dots) + path(edge, stroke=shade(capc, 0.35), sw=2, opacity=".6", transform="translate(0 -6)")
    curls = ""
    for sg in (-1, 1):                                                                       # boucles rousses qui dépassent du calot
        tufts = [(sg * 54, 39, 11.5), (sg * 59, 55, 10.5), (sg * 54, 70, 8.5)]
        curls += "".join(circle(x, y_, r, fill=hair, stroke=INK, sw=5.6) for x, y_, r in tufts) + "".join(circle(x, y_, r, fill=hair) for x, y_, r in tufts)
        curls += "".join(path("M%s %s q4 -5 8 0" % (N(x - 4), N(y_ + 1)), stroke=shade(hair, 0.35), sw=1.6, opacity=".7") for x, y_, r in tufts)
    mid = contact(d, 6, 0.22) + manteau(116, coat, 12)                                     # la blouse, deux tailles au-dessus
    cx = b.dx(150)
    mid += path("M-24 104 L%s 150 L26 104 Z" % N(cx), fill=col)
    for sg in (-1, 1):
        mid += path(poly([(sg * 24, 104), (sg * 58, 114), (sg * 44, 134), (cx + sg * 6, 156)]), fill=tint(coat, 0.2), stroke=INK, sw=2.2)
    mid += path("M%s 156 L%s 262" % (N(cx), N(cx + 4)), stroke=INK, sw=2.2) + "".join(pastille(cx + 9 + i * 0.6, 166 + i * 17, 4, tint(BRICK, 0.3)) for i in range(2))
    tie = bow(0, 113, 0.88, col=capc, sw=2.4) + "".join(circle(x, yy, 2.2, fill=c) for x, yy, c in ((-13, 109, BRICK), (-9, 118, TEAL), (13, 109, BLUE), (10, 118, BRICK)))
    # stéthoscope en jouet : le pavillon est une fleur, les embouts rentrent dans la poche
    steth = tube("M-27 106 Q-36 128 -28 146", 3.4, BRICK, INK, 2.2) + daisy(-28, 154, 10, CREAM, OCRE) + tube("M27 106 Q35 122 39 134", 3.4, BRICK, INK, 2.2)
    steel = "#b9bcc9"
    ears = path("M39 134 Q33 138 32 146 M39 134 Q45 137 46 146", stroke=INK, sw=5.4) + path("M39 134 Q33 138 32 146 M39 134 Q45 137 46 146", stroke=steel, sw=2.4)
    pk = ears + vol(S, rr_d(26, 142, 28, 26, 3), coat, sw=2.2, dx=2, dy=2, t=0.12)        # la poche de poitrine…
    pk += path("M27 149 L53 149", stroke=INK, sw=1.8, opacity=".8")
    pk = at(rect(-3, -14, 6, 18, r=2, fill=BRICK, stroke=INK, sw=1.6) + rect(-3, -16, 6, 5, r=1.5, fill=shade(BRICK, 0.3), stroke=INK, sw=1.4), 30, 146, rot=-14) + pk   # … son feutre à plâtres
    hank = ""                                                                                # … et le foulard du seul tour, qui dépasse : on le voyait
    for i, (x, y_, c, a) in enumerate(((47, 139, OCRE, 30), (56, 147, TEAL, 52), (60, 159, BRICK, 70), (59, 172, BLUE, 84))):
        hank += at(vol(S, "M-6.5 -6.5 L6.5 -6.5 L6.5 6.5 L-6.5 6.5 Z", c, sw=2, dx=1.5, dy=1.5), x, y_, rot=a)
    face = brows("up", 0, 51, 42, 1.05, col=BRICK, sw=3) + yx(yeux, eyes("happy", 0, 64, 42, 1.05), ouverts(0, 64, 42, 0.95))
    face += mouth("grin", 0, 80, 0.95, sw=2.6) + cheeks(0, 80, 78, 1.15, op=0.75)
    if yeux == "fache":       # il boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 64, 42, 82, 1.05, ms=0.9, cheek=(80, 78, 1.15))
    svg = ghost(S, b, col, back=ties + curls, mid=mid, front=cap + face + tie + steth + hank + pk + sparkle(-74, 12, 6.5) + sparkle(70, -12, 7.5), fade=FADE)
    return D("Gaspard Pimprenelle", "Clown d'hôpital", "joie", svg, b, top=20, flo=24)


# ------------------------------------------------------------------ 111 · Simone Achard, photographe
def g_d111(S, yeux="base"):
    # Elle vient chercher son appareil à soufflet : elle n'en porte pas. Il lui reste sa pellicule, portée en écharpe (la
    # dernière vue, au bout, est encore vierge), le gilet à poches du métier, et le regard posé à côté de l'objectif.
    b = Body(wh=46, hh=50, H=152, keys=[(98, 52), (152, 60)], k=2.2, lean=5, hem=[(1, 11), (1, 13), (1, 11), (1, 13)])
    col, hair, film, frame, vest = "#ecdcd0", "#dcd8da", "#5a4d5e", "#a596ad", "#b9aa84"
    d, edge, L, R = skullcap(b, 84, 84, grow=5, lift=5,                                      # carré gris, la frange balayée sur le côté
                             front=[(-47, 92), (-39, 84), (-38, 52), (-31, 42), (-12, 37), (8, 41), (24, 49), (36, 58), (39, 84), (47, 92)])
    strands = path("M-30 42 Q-27 20 -12 6 M-12 37 Q-6 16 8 4 M8 41 Q14 22 28 12 M30 52 Q40 40 38 24", stroke=shade(hair, 0.4), sw=2, opacity=".7")
    strands += path("M-44 58 Q-46 72 -43 86 M44 62 Q46 74 43 86 M-38 70 Q-38 80 -35 88 M38 72 Q38 82 35 88", stroke=shade(hair, 0.4), sw=2, opacity=".7")
    clip = at(rect(-11, -3.2, 22, 6.4, r=3.2, fill=OCRE, stroke=INK, sw=2) + line(-6, -1, 5, -1, stroke=WHITE, sw=1.4, opacity=".7"), -27, 34, rot=-28)   # recoiffée, « on ne sait jamais »
    hairs = vol(S, d, hair, sw=3, dx=5, dy=4, t=0.2, extra=strands) + clip
    mid = contact(d, 6, 0.2) + manteau(118, vest, 10)                                         # le gilet à poches
    for sg in (-1, 1):
        x = sg * 30 + 4
        mid += rect(x - 13, 140, 26, 22, r=3, fill=tint(vest, 0.25), stroke=INK, sw=2.2) + path("M%s 140 L%s 146 L%s 146 L%s 140" % (x - 13, x - 13, x + 13, x + 13), stroke=INK, sw=2)
        mid += circle(x, 145, 2.4, fill=OCRE, stroke=INK, sw=1.3)
    mid += path("M4 120 L6 262", stroke=INK, sw=2)
    # la pellicule en écharpe : perforations sur les deux bords, des vues entre elles
    sy, sh, sag = 108, 21, 6
    xa, xb = b.xl(sy) - 4, b.xr(sy) + 4
    tex = ""
    x = xa + 2
    while x < xb:
        t = (x - xa) / (xb - xa)
        yc = sy + 4 * sag * t * (1 - t)
        a = math.degrees(math.atan(4 * sag * (1 - 2 * t) / (xb - xa)))
        tex += at(rect(-1.7, -sh / 2.0 + 2.2, 3.4, 3, r=0.8, fill=CREAM) + rect(-1.7, sh / 2.0 - 5.2, 3.4, 3, r=0.8, fill=CREAM), x, yc, rot=a)
        if int((x - xa) / 6.4) % 3 == 1:
            tex += at(rect(-7, -sh / 2.0 + 6.4, 14, sh - 12.8, r=1, fill=frame), x + 3.2, yc, rot=a)
        x += 6.4
    band = scarf(S, b, sy, sh, film, sag=sag, grow=4, extra=tex)
    tl, tw = 64, 21
    strip = ""
    for k in range(int(tl / 6.4)):
        strip += rect(-tw / 2.0 + 2.2, 3 + k * 6.4, 3, 3.4, r=0.8, fill=CREAM) + rect(tw / 2.0 - 5.2, 3 + k * 6.4, 3, 3.4, r=0.8, fill=CREAM)
    for k in range(3):
        strip += rect(-tw / 2.0 + 6.4, 5 + k * 19.5, tw - 12.8, 15.5, r=1, fill=frame if k < 2 else WHITE)   # la dernière vue : vierge
    tail = at(vol(S, "M%s 0 L%s %s L%s %s L%s 0 Z" % (N(-tw / 2.0), N(-tw / 2.0), tl, N(tw / 2.0), tl, N(tw / 2.0)), film, sw=2.4, dx=2, dy=2, extra=strip), 19, sy + 4, rot=-7)
    face = brows("sad", 0, 57, 36, 0.85, sw=2.6) + yx(yeux, eyes("dot", 0, 68, 36, 0.92, look=(1.6, -0.6)), clos(0, 68, 36, 0.92))
    face += mouth("flat", 0, 85, 0.75, sw=2.6) + cheeks(0, 81, 58, 0.85, op=0.5)
    if yeux == "fache":       # elle boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 68, 36, 85, 0.92, ms=0.75, cheek=(81, 58, 0.85))
    svg = ghost(S, b, col, mid=mid, front=hairs + face + tail + band, fade=FADE)
    return D("Simone Achard", "Photographe", "regret", svg, b, top=7, flo=22)


# ------------------------------------------------------------------ 112 · Tobias « Biscotte » Marek, musicien de rue
def g_d112(S, yeux="base"):
    # Il vient chercher son harmonica : en attendant, il siffle et ondule en mesure (« par politesse envers le tempo »).
    # Pas de casquette (elle est restée retournée devant le métro) : une tignasse en bataille qui grisonne aux tempes, le
    # bandana imprimé de notes, la veste en velours, et une biscotte dans la poche de poitrine.
    # (11 déc. 2026 : avant, une cloche coiffée à plat. Pas de bras, décision du même jour : plus de main qui claque des
    # doigts ; il ondule, deux traits de mouvement de chaque côté. Pas de porte-harmonica vide non plus : à hauteur de
    # bouche, il se lirait comme l'harmonica qu'il vient justement chercher.)
    b = Body(wh=47, hh=50, H=176, keys=[(84, 45), (112, 55), (150, 54), (176, 61)], k=2.3, lean=12, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hair, grey, jacket, shirt, wool = "#d5e0ef", "#5b4636", "#c9c0b8", "#b0684c", "#f6f2ea", "#e3b04b"
    mop = [(-49, 58), (-56, 49), (-54, 39), (-60, 28), (-52, 17), (-54, 4), (-43, -4), (-37, -13), (-25, -11), (-15, -19), (-2, -13),
           (10, -20), (20, -12), (32, -15), (40, -4), (51, 0), (52, 12), (59, 22), (54, 32), (57, 43), (50, 55)]
    tign = path("M-56 47 Q-58 36 -53 29 M-55 21 Q-53 12 -47 6 M56 42 Q58 32 53 26 M55 18 Q51 8 45 4", stroke=grey, sw=3, opacity=".95")   # les tempes grisonnent
    tign += path("M-36 -8 Q-28 -12 -20 -10 M14 -14 Q24 -12 32 -10", stroke=tint(hair, 0.3), sw=2, opacity=".6")
    back = vol(S, blob(mop), hair, sw=3, dx=4, dy=3, extra=tign)                                # la tignasse, qui déborde du crâne
    # il ondule en mesure : deux traits de mouvement de chaque côté, au plus près du corps (la place du guichet est comptée)
    back += path("M-64 118 Q-71 132 -65 146 M-74 110 Q-83 132 -76 154", stroke=mix(INK, PAPER, 0.45), sw=2.4)
    back += path("M74 128 Q81 141 76 155 M84 120 Q94 141 87 162", stroke=mix(INK, PAPER, 0.45), sw=2.4)
    d, edge, L, R = skullcap(b, 44, 44, grow=3, lift=5,
                             front=[(-46, 42), (-40, 32), (-30, 36), (-21, 28), (-10, 34), (0, 27), (12, 33), (22, 27), (32, 34), (40, 30), (46, 42)])
    tufts = taper([(-6, 0), (-13, -12), (-5, -24)], 10, 4, hair, INK, 2.6) + taper([(8, 0), (17, -11), (30, -14)], 9, 4, hair, INK, 2.6)
    streaks = path("M-22 20 Q-10 6 4 1 M10 20 Q20 8 30 7", stroke=tint(hair, 0.3), sw=2, opacity=".6")
    streaks += path("M-48 38 Q-46 26 -38 20 M48 38 Q46 26 38 20", stroke=grey, sw=2.6, opacity=".9")
    hairs = tufts + vol(S, d, hair, sw=3, dx=4, dy=3, extra=streaks)
    mid = contact(d, 5, 0.2) + manteau(114, jacket, 12)                                         # la veste en velours
    mid += "".join(line(x, 110, x + 3, 262, stroke=shade(jacket, 0.16), sw=2.2, opacity=".7") for x in range(-70, 84, 8))
    mid += path("M-16 108 L4 144 L22 108 Z", fill=shirt)
    mid += path("M-17 109 L-36 128 L-7 148 L4 144 Z", fill=tint(jacket, 0.16), stroke=INK, sw=2.2) + path("M23 109 L43 128 L14 148 L4 144 Z", fill=tint(jacket, 0.16), stroke=INK, sw=2.2)
    mid += path("M4 144 L10 262", stroke=INK, sw=2)
    rusk = at(rect(-12, -8, 24, 16, r=3.5, fill="#e7b866", stroke=INK, sw=2)                 # la biscotte, dans la poche
              + rect(-8.5, -4.5, 17, 9, r=2, fill="#f6dc9c")
              + "".join(circle(x, y_, 0.9, fill=shade("#e7b866", 0.3)) for x, y_ in ((-5, -2), (0, 1), (5, -2), (-3, 2.5), (3.5, 2.5))), -28, 137, rot=-14)
    pocket = path("M-44 141 L-13 141 L-14 161 L-43 161 Z", fill=tint(jacket, 0.1), stroke=INK, sw=2.2) + path("M-44 146 L-13 146", stroke=shade(jacket, 0.25), sw=1.8)
    mid += rusk + pocket
    nts = "".join(note(x, y_, s, shade(BRICK, 0.05)) for x, y_, s in ((-13, 118, 0.45), (9, 120, 0.45), (-2, 134, 0.42), (20, 110, 0.4)))
    neck = scarf(S, b, 100, 10, wool, sag=6, grow=2)                                           # le bandana noué au cou, imprimé de notes
    neck += vol(S, "M-28 101 Q2 115 32 101 Q20 121 3 140 Q-14 121 -28 101 Z", wool, sw=2.6, dx=3, dy=3, extra=nts)
    neck += path("M-11 109 Q0 117 15 110", stroke=shade(wool, 0.3), sw=1.8, opacity=".7")
    face = brows("up", 0, 51, 42, 1.0) + yx(yeux, eyes("happy", 0, 64, 42, 1.0), ouverts(0, 64, 42, 0.95))
    face += ellipse(3, 83, 5.8, 6.6, fill=tint(BRICK, 0.5), stroke=INK, sw=2.4) + ellipse(3, 83.6, 2.5, 3.1, fill=mix(BRICK, INK, 0.55))   # il siffle
    face += cheeks(0, 78, 70, 1.15, op=0.72)
    # (les notes restent près de lui : au guichet, la bulle de dialogue commence à 80 px à droite de l'axe de l'âme)
    notes = note(67, 76, 0.8, INK) + note(71, 46, 0.95, shade(TEAL, 0.3)) + rot(note(62, 12, 1.05, mix(BRICK, INK, 0.2)), 14, 62, 12)
    if yeux == "fache":       # il boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 64, 42, 84, 1.0, ms=0.85, cheek=(78, 70, 1.15))
    svg = ghost(S, b, col, back=back, mid=mid, front=hairs + face + neck + notes, fade=FADE)
    return D("Tobias « Biscotte » Marek", "Musicien de rue", "joie", svg, b, top=26, flo=24)


# ------------------------------------------------------------------ 113 · Mathis Quéré, jeune marié
def g_d113(S, yeux="base"):
    # Il vient chercher sa bague : pas d'alliance, donc. Le reste, c'est la noce : costume, nœud papillon, une fleur à la
    # boutonnière, des confettis encore dans les cheveux, et les quatre pages du discours qui dépassent de la poche.
    b = Body(wh=48, hh=52, H=196, keys=[(112, 50), (196, 64)], k=2.3, lean=-6, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hair, suit, shirt, tie = "#f4e8d4", "#b98a52", "#4f5b86", "#fffaf0", "#3f3a4f"
    d, edge, L, R = skullcap(b, 40, 36, grow=3, lift=5,                                      # raie sur le côté, bien peignée
                             front=[(-43, 36), (-36, 22), (-22, 13), (-6, 17), (10, 22), (26, 26), (38, 28), (44, 36)])
    comb = path("M-20 13 Q-24 2 -14 -4 M-6 16 Q-2 4 10 -2 M12 21 Q18 10 28 6", stroke=tint(hair, 0.35), sw=2, opacity=".6")
    lock = taper([(-16, 1), (-21, -11), (-12, -18)], 8, 3, hair, INK, 2.4)                    # l'épi qui résiste au peigne
    hairs = lock + vol(S, d, hair, sw=3, dx=4, dy=3, extra=comb)
    mid = contact(d, 5, 0.2) + manteau(114, suit, 12)                                          # le costume
    mid += path("M-17 108 L2 150 L21 108 Z", fill=shirt)
    mid += path("M-18 109 L-38 128 L-7 154 L2 150 Z", fill=tint(suit, 0.14), stroke=INK, sw=2.2) + path("M22 109 L42 128 L11 154 L2 150 Z", fill=tint(suit, 0.14), stroke=INK, sw=2.2)
    mid += path("M2 150 L5 262", stroke=INK, sw=2) + "".join(pastille(4 + i * 0.4, 166 + i * 16, 3.6, tint(suit, 0.3), sw=1.6) for i in range(2))
    # le discours : quatre pages pliées, en éventail dans la poche de poitrine
    speech = ""
    for i, a in enumerate((-16, -7, 3, 12)):
        pg = rect(-8, -26, 16, 30, r=1.5, fill=WHITE if i % 2 else "#f8f3e6", stroke=INK, sw=1.6)
        pg += "".join(line(-4.5, -21 + k * 4.5, 4.5 - (k % 2) * 3, -21 + k * 4.5, stroke=SLATE, sw=1.2, opacity=".7") for k in range(4))
        speech += at(pg, 26 + i * 2.2, 140, rot=a)
    pocket = path("M12 138 L42 135 L43 156 L13 158 Z", fill=tint(suit, 0.08), stroke=INK, sw=2.2)
    flower = leaf(-30, 132, 13, 6.5, rot=-130, col=TEAL, sw=1.8) + daisy(-27, 128, 8.5, petal=WHITE, heart=OCRE)   # la boutonnière
    confetti = ""
    for i, (x, y_, a) in enumerate(((-30, 8, 20), (-12, -6, -35), (14, 2, 50), (30, 14, -15), (-40, 26, 70), (36, 106, 30), (-36, 108, -40), (60, 20, 10), (-62, 44, -60), (56, 74, 35))):
        c = (BRICK, TEAL, OCRE, BLUE, BLUSH)[i % 5]
        confetti += at(rect(-3, -2, 6, 4, r=0.8, fill=c, stroke=mix(c, INK, 0.4), sw=0.9) if i % 3 else circle(0, 0, 2.6, fill=c, stroke=mix(c, INK, 0.4), sw=0.9), x, y_, rot=a)
    face = brows("up", 0, 52, 40, 0.95) + yx(yeux, eyes("big", 0, 66, 40, 0.88, look=(0.4, -1.4)), clos(0, 66, 40, 0.95))
    face += mouth("smile", 0, 84, 0.75, sw=2.6) + cheeks(0, 80, 68, 1.0, op=0.75)
    if yeux == "fache":       # il boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 66, 40, 84, 0.9, ms=0.75, cheek=(80, 68, 1.0))
    svg = ghost(S, b, col, mid=mid + speech + pocket, front=hairs + face + bow(1, 112, 0.72, col=tie, sw=2.2) + flower + confetti, fade=FADE)
    return D("Mathis Quéré", "Jeune marié", "espoir", svg, b, top=22, flo=22)


# ------------------------------------------------------------------ 114 · « Anonyme », veilleur de nuit
def g_d114(S, yeux="base"):
    # Il vient chercher sa lampe de poche : il n'en porte pas. Un veilleur ordinaire, qu'on ne remarque pas : bonnet de
    # laine, pull de ronde aux épaules renforcées, moustache grise, et le trousseau de clés de la ronde. Rien de plus :
    # ni numéro, ni insigne, ni lampe, ni tasse (son dossier ne doit rien dévoiler avant la fin).
    b = Body(wh=56, hh=56, H=182, keys=[(112, 66), (182, 76)], k=2.4, lean=5, hem=[(1, 13), (1, 15), (1, 13), (1, 15), (1, 13)])
    col, capc, white, wool, shirt, steel = "#ecdcc4", "#b05a4c", "#f3f0ea", "#5a688c", "#bcd0e2", "#c3c6d0"
    d, edge, L, R = skullcap(b, 36, 36, grow=3.5, lift=6, sag=4)
    back = ""
    for sg in (-1, 1):                                                                       # cheveux blancs sous le bonnet
        tufts = [(sg * 52, 46, 9), (sg * 55, 59, 8)]
        back += "".join(circle(x, y_, r, fill=white, stroke=INK, sw=6) for x, y_, r in tufts) + "".join(circle(x, y_, r, fill=white) for x, y_, r in tufts)
        back += "".join(path("M%s %s q4 -5 8 0" % (N(x - 4), N(y_ + 1)), stroke=shade(white, 0.3), sw=1.8, opacity=".7") for x, y_, r in tufts)
    ribs = "".join(path("M%s 36 Q%s 10 %s -8" % (x, N(x * 0.85), N(x * 0.35)), stroke=shade(capc, 0.3), sw=2, opacity=".55") for x in (-36, -24, -12, 0, 12, 24, 36))
    beanie = vol(S, d, capc, sw=3, dx=4, dy=4, extra=ribs) + tube(edge, 12, tint(capc, 0.12), INK, 2.6)
    mid = contact(d, 6, 0.22) + manteau(116, wool, 10)                                         # le pull de ronde
    for sg in (-1, 1):
        mid += path("M%s 113 L%s 112 L%s 138 L%s 140 Z" % (N(sg * 28), N(sg * 90), N(sg * 90), N(sg * 30)), fill=shade(wool, 0.3))
        mid += path("M%s 139 L%s 137" % (N(sg * 30), N(sg * 90)), stroke=tint(wool, 0.45), sw=1.6, stroke_dasharray="3 3")
    mid += path("M-30 115 Q2 128 34 115", stroke=shade(wool, 0.15), sw=8) + path("M-30 115 Q2 128 34 115", stroke=tint(wool, 0.25), sw=1.4, stroke_dasharray="1.5 3")
    collar = path("M-12 114 L-3 127 L2 120 Z", fill=shirt, stroke=INK, sw=1.8) + path("M16 114 L7 127 L2 120 Z", fill=shirt, stroke=INK, sw=1.8)
    # le trousseau de la ronde, accroché à la ceinture
    def cle(rot_, long_, col_):
        k = circle(0, 5, 4.4, fill=col_, stroke=INK, sw=1.6) + circle(0, 5, 1.4, fill=col) + rect(-1.7, 9, 3.4, long_, r=1, fill=col_, stroke=INK, sw=1.4)
        k += path("M1.7 %s l3.5 0 l0 2.5 l-3.5 0 M1.7 %s l2.5 0 l0 2.5 l-2.5 0" % (N(9 + long_ - 6), N(9 + long_ - 11)), fill=col_, stroke=INK, sw=1.2)
        return rot(k, rot_, 0, 0)
    keys = rect(-4, -10, 8, 12, r=2, fill=shade(wool, 0.1), stroke=INK, sw=1.8)
    keys += at(cle(28, 12, steel) + cle(-6, 15, OCRE) + cle(-34, 11, steel), 0, 6)
    keys += circle(0, 8, 7.5, stroke=INK, sw=4.4) + circle(0, 8, 7.5, stroke=steel, sw=2)
    face = sourcil(-19, 54, -1, white, 8, 10, 4.2) + sourcil(19, 54, 1, white, 8, 10, 4.2)
    face += yx(yeux, eyes("dot", 0, 67, 38, 0.86, look=(0.3, -1.3)), clos(0, 67, 38, 0.9))
    face += "".join(path("M%s 63 l%s -3 M%s 68 l%s 0.5" % (N(sg * 29), N(sg * 5), N(sg * 30), N(sg * 5.5)), stroke=INK, sw=1.5, opacity=".55") for sg in (-1, 1))
    face += cheeks(0, 80, 70, 0.9, op=0.5) + mouth("smile", 0, 94, 0.55, sw=2.4)
    face += path(blob([(0, 85), (-8, 80.5), (-19, 81), (-28, 86), (-26, 92.5), (-15, 92), (-6, 90.5), (0, 88.5), (6, 90.5), (15, 92), (26, 92.5), (28, 86), (19, 81), (8, 80.5)]),
                 fill=white, stroke=INK, sw=2.4)                                              # la moustache grise
    face += path("M-14 85 q4 -2 8 0 M6 85 q4 -2 8 0", stroke=shade(white, 0.3), sw=1.6, opacity=".7")
    if yeux == "fache":       # il boude (lot 1 des âmes fâchées, 9 déc. 2026)
        face = fache(0, 67, 38, 96, 0.86, ms=0.55, cheek=(80, 70, 0.9), brow=False)
        face += sourcil(-19, 57, -1, white, -16, 10, 4.2) + sourcil(19, 57, 1, white, -16, 10, 4.2)
        face += "".join(path("M%s 63 l%s -3 M%s 68 l%s 0.5" % (N(sg * 29), N(sg * 5), N(sg * 30), N(sg * 5.5)), stroke=INK, sw=1.5, opacity=".55") for sg in (-1, 1))
        face += path(blob([(0, 85), (-8, 80.5), (-19, 81), (-28, 86), (-26, 92.5), (-15, 92), (-6, 90.5), (0, 88.5), (6, 90.5), (15, 92), (26, 92.5), (28, 86), (19, 81), (8, 80.5)]),
                     fill=white, stroke=INK, sw=2.4)
        face += path("M-14 85 q4 -2 8 0 M6 85 q4 -2 8 0", stroke=shade(white, 0.3), sw=1.6, opacity=".7")
    svg = ghost(S, b, col, back=back, mid=mid, front=beanie + face + collar + at(keys, 44, 142, rot=-6) + sparkle(-74, 8, 6) + sparkle(70, -6, 5), fade=FADE)
    return D("Anonyme", "Veilleur de nuit", "espoir", svg, b, top=12, flo=22)


SPECIAUX = [g_d100, g_d101, g_d102, g_d103, g_d104, g_d105, g_d106, g_d107, g_d108, g_d109, g_d110, g_d111, g_d112, g_d113, g_d114]
