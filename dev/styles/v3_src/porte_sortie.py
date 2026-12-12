# -*- coding: utf-8 -*-
"""Desk 404 · la porte de sortie des âmes (12 déc. 2026, demande de l'utilisateur : « Quand l'âme s'en va, j'aimerais
qu'elle s'en aille [...] vers une porte qu'on mettrait sur la droite, peut-être, derrière le menu »).

Dans le coin que découvre le registre replié, sur le mur du fond (contrat avec le décor : x 985..1135, y 135..440 restent
nus), une porte de la même famille que celle de la salle d'attente (`porte.py`) : même bois peint, même chambranle crème,
même taille (2,06 m), même seuil. C'est son reflet : la porte des âmes est à gauche du point de fuite, gonds côté point de
fuite ; celle-ci est à droite, gonds à gauche. Ouverte, son battant pivote vers l'au-delà et disparaît derrière le
tableau gauche : on ne voit plus que la lumière. Une petite plaque émaillée « SORTIE » sur le battant.

Derrière, pas de salle : « une lumière douce » (le brief). Le seuil de bois et le tableau droit de l'ouverture (on voit
l'épaisseur du mur de ce côté-là, la caméra est à gauche) sont pris dans cette lumière ; au-delà, un sol pâle qui se
perd dans une clarté crème et or, plus blanche au milieu, là où l'âme s'efface. Fermée, un fil de lumière passe sous la
porte ; ouverte, la lumière déborde sur le carrelage devant elle.

Même caméra que le décor (`decor_jeu.CAM`), même échelle, même main (kit.py). Exporté par `export_sortie.py` : le jeu
(`scripts/ui/exit_door.gd`) pose le halo, la lumière, le battant (qu'il fait pivoter) et le chambranle par-dessus.
"""
import math
from kit import *
import decor_jeu as dj
import porte

CAM, ZB = dj.CAM, dj.ZB
P = CAM.p
NAME = "sortie"
# l'ouverture : X 312..402 cm (la porte et son chambranle, X 306..408 : x 1000..1120 à l'écran), 2,06 m comme l'autre
porte.SPOTS[NAME] = dict(x0=312.0, w=90.0, h=206.0, hinge="gauche", poster=False)
SPOT = porte.SPOTS[NAME]

LIGHT_CORE = WHITE                              # le cœur de la lumière, là où l'âme s'efface
LIGHT_WARM = porte.CORR_LIGHT                   # crème chaude (la même que la lumière de la salle d'attente)
LIGHT_EDGE = mix(WHITE, OCRE, 0.36)             # or pâle des bords
LIGHT_GOLD = mix(OCRE, WHITE, 0.42)             # les poussières de lumière
SILL = tint(WOOD, 0.26)                         # le seuil de bois, dans la lumière
JAMB = mix(CREAM, LIGHT_WARM, 0.5)              # le tableau de l'ouverture (le bois du chambranle), éclairé
PLAQUE = (44.0, 13.0, 150.0)                    # la plaque « SORTIE » : largeur, hauteur (cm), hauteur de son milieu (cm)
SPILL_Z = 458.0                                 # la lumière déborde sur le carrelage jusqu'à cette profondeur (cm)
# les poussières de lumière, en part de l'ouverture (x, y), rayon (px)
MOTES = ((0.30, 0.20, 1.6), (0.62, 0.13, 1.2), (0.74, 0.34, 1.8), (0.18, 0.43, 1.2), (0.52, 0.30, 1.0), (0.83, 0.55, 1.3),
         (0.40, 0.08, 1.1))


def opening_rect():
    return porte.opening_rect(NAME)


def frame_rect():
    return porte.frame_rect(NAME)


def k_wall():
    return CAM.s(ZB)


# ------------------------------------------------------------------ fermée : le chambranle, le battant, le fil de lumière
def frame(S):
    """Le chambranle dans le mur du fond (sans le battant) : ombre portée sur le mur, bois crème à moulure, cerne de
    l'ouverture. Comme `porte.door_wall` ; l'ouverture est vidée à l'export (le jeu pose dessous le battant ou la
    lumière)."""
    fx, fy, fw, fh = frame_rect()
    x, y, w, h = opening_rect()
    g = rect(fx + 6, fy + 5, fw, fh, r=2, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    g += vol(S, "M%s %s L%s %s L%s %s L%s %s Z" % (N(fx), N(fy), N(fx + fw), N(fy), N(fx + fw), N(fy + fh), N(fx), N(fy + fh)),
             CREAM, sw=2.4, dx=2, dy=2, t=0.16)
    mx = (x - fx) * 0.45
    g += path("M%s %s L%s %s L%s %s L%s %s" % (N(fx + mx), N(fy + fh), N(fx + mx), N(fy + mx), N(fx + fw - mx), N(fy + mx), N(fx + fw - mx), N(fy + fh)),
              stroke=shade(CREAM, 0.22), sw=1.2, opacity=".8")
    g += rect(x - 0.6, y - 0.6, w + 1.2, h + 1.2, fill=shade(CREAM, 0.3))
    g += rect(x, y, w, h, stroke=INK, sw=2.0)
    return g


def light_line():
    """Le fil de lumière sous la porte fermée (le jour du bas du battant) : (x, y, w, h) à l'écran."""
    x, y, w, h = opening_rect()
    return (x + 2.0, y + h - 2.6, w - 4.0, 1.5)


def plaque(S):
    """La plaque émaillée « SORTIE », vissée sur le panneau du haut du battant, au milieu."""
    x, y, w, h = opening_rect()
    k = k_wall()
    pw, ph = PLAQUE[0] * k, PLAQUE[1] * k
    cx, cy = x + w / 2.0, P(0, PLAQUE[2], ZB)[1]
    px, py = cx - pw / 2.0, cy - ph / 2.0
    g = rect(px + 1.4, py + 1.4, pw, ph, r=2.0, fill=SHADOW, opacity=".22", filter="url(#soft1)")
    g += vol(S, rr_d(px, py, pw, ph, 2.0), CREAM, sw=1.3, dx=1.2, dy=1.0, t=0.14)
    g += rect(px + 2.0, py + 2.0, pw - 4.0, ph - 4.0, r=1.2, stroke=BRICK, sw=0.7, opacity=".75")
    for sx in (px + 4.2, px + pw - 4.2):
        g += circle(sx, cy, 1.0, fill=shade(CREAM, 0.35), stroke=INK, sw=0.6)
    g += text(cx, cy + 3.1, "SORTIE", 8.6, "Special Elite", anchor="middle", letter_spacing="0.7")
    return g


def leaf(S):
    """Le battant vu de face, porte fermée : celui de la porte des âmes (bois peint, deux panneaux, bouton de laiton côté
    libre, gonds à gauche), la plaque « SORTIE » sur son panneau du haut."""
    return porte.leaf_front(S, NAME, poster=False) + plaque(S)


# ------------------------------------------------------------------ ouverte : la lumière
def beyond(S):
    """Ce qu'on voit par la porte ouverte, sans le battant : le seuil de bois, le tableau droit de l'ouverture, et au-delà
    une clarté crème et or, un sol pâle qui s'y perd. Couvre l'ouverture et 1 px autour (sous le cerne du chambranle)."""
    x, y, w, h = opening_rect()
    x0, y0, x1, y1 = x - 1.0, y - 1.0, x + w + 1.0, y + h + 1.0
    zf = ZB + 18.0                                      # l'épaisseur du mur (porte.DEPTH)
    X0, X1 = SPOT["x0"], SPOT["x0"] + SPOT["w"]
    # le fond : or pâle en haut, crème vers le bas
    bg = S.lin(0, y0, 0, y1, [(0, LIGHT_EDGE, 1), (0.55, LIGHT_WARM, 1), (1, LIGHT_WARM, 1)])
    g = rect(x0, y0, x1 - x0, y1 - y0, fill="url(#%s)" % bg)
    # le sol de l'au-delà : un plancher pâle dont les lames fuient vers le point de fuite, et qui se perd dans la
    # lumière en s'éloignant
    zfar = ZB + 760.0
    fq = CAM.quad([(X0 - 200.0, 0.0, zf), (X1 + 200.0, 0.0, zf), (X1 + 200.0, 0.0, zfar), (X0 - 200.0, 0.0, zfar)])
    fa, fb = P(0, 0.0, zf), P(0, 0.0, zfar)
    fg = S.lin(0, fa[1], 0, fb[1], [(0, mix(SILL, LIGHT_EDGE, 0.45), 1), (0.35, mix(LIGHT_EDGE, LIGHT_WARM, 0.5), 1),
                                    (1, LIGHT_WARM, 0)])
    g += path(fq, fill="url(#%s)" % fg)
    lames = ""
    X = X0 - 120.0
    while X < X1 + 120.0:
        a2, b2 = P(X, 0.0, zf), P(X, 0.0, zfar)
        lames += line(a2[0], a2[1], b2[0], b2[1], stroke=shade(SILL, 0.15), sw=0.9)
        X += 21.0
    lg = S.lin(0, fa[1], 0, fb[1], [(0, WHITE, 0.55), (0.7, WHITE, 0)])
    mid = S.uid("m")
    S.defs.append('<mask id="%s"><path d="%s" fill="url(#%s)"/></mask>' % (mid, fq, lg))
    g += group(lames, mask="url(#%s)" % mid)
    # la clarté : un grand halo blanc, plus blanc au milieu, un peu au-dessus du seuil (là où l'âme s'efface)
    cx, cy = x + w * 0.47, y + h * 0.58
    halo = S.rad(0.5, 0.5, 0.5, [(0, LIGHT_CORE, 1), (0.4, LIGHT_CORE, 0.92), (0.75, LIGHT_WARM, 0.45), (1, LIGHT_WARM, 0)],
                 units="objectBoundingBox")
    g += ellipse(cx, cy, w * 0.9, h * 0.62, fill="url(#%s)" % halo)
    # des poussières de lumière en suspens : un cœur blanc dans une lueur d'or pâle
    for fx0, fy0, r in MOTES:
        mx_, my_ = x + w * fx0, y + h * fy0
        g += circle(mx_, my_, r * 2.6, fill=LIGHT_GOLD, opacity=".45", filter="url(#soft1)")
        g += circle(mx_, my_, r * 0.8, fill=LIGHT_CORE)
    # le seuil de bois, de la face du mur à l'au-delà : éclairé par-derrière, son bord du fond plus clair
    sq = [P(X0, 0.0, ZB), P(X1, 0.0, ZB), P(X1, 0.0, zf), P(X0, 0.0, zf)]
    sg = S.lin(0, sq[0][1], 0, sq[2][1], [(0, shade(SILL, 0.08), 1), (1, tint(SILL, 0.5), 1)])
    g += path(poly(sq), fill="url(#%s)" % sg)
    g += line(sq[3][0], sq[3][1], sq[2][0], sq[2][1], stroke=mix(INK, LIGHT_WARM, 0.55), sw=1.1, opacity=".7")
    # le tableau droit de l'ouverture (on voit l'épaisseur du mur de ce côté) : le bois crème du chambranle, plus
    # clair vers la lumière
    jq = [P(X1, SPOT["h"], ZB), P(X1, SPOT["h"], zf), P(X1, 0.0, zf), P(X1, 0.0, ZB)]
    jg = S.lin(jq[0][0], 0, jq[1][0], 0, [(0, shade(JAMB, 0.1), 1), (1, tint(JAMB, 0.45), 1)])
    g += path(poly(jq), fill="url(#%s)" % jg)
    g += line(jq[1][0], jq[1][1], jq[2][0], jq[2][1], stroke=mix(INK, LIGHT_WARM, 0.6), sw=1.0, opacity=".55")
    cid = S.clip(poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)]))
    return group(g, clip_path="url(#%s)" % cid)


def spill(S):
    """La lumière qui déborde de la porte ouverte : sur le carrelage devant elle (une nappe qui fuit vers le point de
    fuite, comme les lignes du sol, et s'éteint à SPILL_Z), et un voile très léger autour du chambranle."""
    X0, X1 = SPOT["x0"], SPOT["x0"] + SPOT["w"]
    fx, fy, fw, fh = frame_rect()
    g = ""
    # le voile autour de la porte (sous le chambranle)
    vx, vy = fx + fw / 2.0, fy + fh * 0.56
    veil = S.rad(0.5, 0.5, 0.5, [(0, LIGHT_WARM, 0.6), (0.55, LIGHT_WARM, 0.26), (1, LIGHT_WARM, 0)], units="objectBoundingBox")
    g += ellipse(vx, vy, fw * 0.75, fh * 0.6, fill="url(#%s)" % veil)
    # la nappe sur le sol : du seuil vers nous, un peu plus large que la porte, de plus en plus pâle
    q = [P(X0 + 1.0, 0.0, ZB), P(X1 - 1.0, 0.0, ZB), P(X1 + 8.0, 0.0, SPILL_Z), P(X0 - 4.0, 0.0, SPILL_Z)]
    a, b = P(0, 0.0, ZB), P(0, 0.0, SPILL_Z)
    sg = S.lin(0, a[1], 0, b[1], [(0, LIGHT_CORE, 1), (0.3, LIGHT_WARM, 0.75), (1, LIGHT_WARM, 0)])
    g += path(poly(q), fill="url(#%s)" % sg, filter="url(#soft3)")
    return g
