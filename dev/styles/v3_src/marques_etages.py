# -*- coding: utf-8 -*-
"""Desk 404 · les marques des étages dans la pièce du guichet (prototype du 10 déc. 2026, allumées en jeu depuis le 11).

Chaque étage acheté laisse une marque dans le sous-sol, à sa place, et elle grandit à quatre paliers (réglés par étage,
voir MARKS) :
  tri       un aimant en fer à cheval pendu à un clou de la façade du guichet, puis ce qu'il attrape : deux trombones,
            une cuillère et une fourchette, un clou et un écrou
  atelier   sur le plateau, le pot de colle de l'Atelier et sa spatule, puis une tasse recollée à l'or sur sa soucoupe,
            une bobine de fil et son aiguille, un petit vase recollé et sa marguerite
  tubes     le tube de verre d'où tombent les capsules, puis un second tube où passe le courrier des étages, un boîtier
            d'aiguillage, un manomètre et la cloche d'arrivée
  archives  une étagère de classeurs au mur, de plus en plus pleine, puis une seconde planche
  reves     un mobile lune et étoiles pendu au plafond, jusqu'à la planète à anneau
  amours    une lettre au cachet de cœur punaisée sur la façade, puis deux autres en éventail, une rose, un cœur de
            papier dans sa dentelle
  direction le portrait du Directeur (un chapeau, une cravate, personne dedans), dans un cadre de plus en plus doré,
            puis entre deux appliques

Les trois marques du guichet (tri, atelier, amours) ont été redessinées le 11 déc. 2026 ; leurs premiers dessins
restent ici (`tri_1`, `atelier_1`, `amours_1`) : DESK404_MARQUES=1 à l'export les remet.
Même main que le décor (kit.py : aplats, cerne, volume `vol`, grain cuit), même échelle (2 px d'image par px du jeu).
Le coin de la pièce que découvre le registre replié a aussi ses décos d'étages (coin_attente.py : `coin_<étage>_<palier>`).
Sorties :  art/decor/etages/<étage>_<palier>.png  +  scripts/art/floor_marks_data.gd (table GÉNÉRÉE).
Usage :    python3 marques_etages.py        (DESK404_MARQUES=1 python3 marques_etages.py : les premiers dessins)
Aucune fenêtre : rendu en mémoire par librsvg."""
import math, os, sys
from kit import *
import export_decor as ed

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "decor", "etages")
DATA_GD = os.path.join(REPO, "scripts", "art", "floor_marks_data.gd")
K = ed.K

BRASS = "#d2ae62"
GLASS = "#e4eef0"
GOLD = "#dcb765"
PINK = "#e3a39b"


def sh(x, y, rx, ry, op=0.24):
    """Ombre douce posée (sur le plateau, sur le mur)."""
    return ellipse(x, y, rx, ry, fill=SHADOW, opacity=N(op), filter="url(#soft3)")


# ------------------------------------------------------------------ Tri Magnétique : l'aimant de la façade
# (premiers dessins, du 10 déc. 2026 : DESK404_MARQUES=1 à l'export ; les dessins redessinés sont plus bas, `tri_2`)
def tri_1(S, tier):
    cx, top = 128.0, 456.0
    g = ""
    # la potence vissée à la façade et la ficelle
    g += sh(cx + 5, top + 8, 20, 5, 0.2)
    g += vol(S, rr_d(cx - 17, top, 34, 9, 3), WOOD_D, sw=2.0, dx=2, dy=2)
    g += circle(cx - 11, top + 4.5, 1.5, fill=INK) + circle(cx + 11, top + 4.5, 1.5, fill=INK)
    g += line(cx, top + 9, cx, top + 24, stroke=INK, sw=1.6)
    # le fer à cheval, ouvert vers le tapis ; ombre portée sur le bois
    def horse(x, y, s=1.0):
        d = ("M%s %s L%s %s A%s %s 0 0 1 %s %s L%s %s L%s %s L%s %s A%s %s 0 0 0 %s %s L%s %s Z" % (
            N(x - 20 * s), N(y + 44 * s), N(x - 20 * s), N(y + 20 * s), N(20 * s), N(20 * s), N(x + 20 * s), N(y + 20 * s),
            N(x + 20 * s), N(y + 44 * s), N(x + 8 * s), N(y + 44 * s), N(x + 8 * s), N(y + 20 * s),
            N(8 * s), N(8 * s), N(x - 8 * s), N(y + 20 * s), N(x - 8 * s), N(y + 44 * s)))
        o = path(d, fill=SHADOW, opacity=".2", transform="translate(4 3)", filter="url(#soft3)")
        tips = rect(x - 22 * s, y + 33 * s, 16 * s, 13 * s, fill=CREAM) + rect(x + 6 * s, y + 33 * s, 16 * s, 13 * s, fill=CREAM)
        o += vol(S, d, BRICK, sw=2.3, dx=3, dy=2.5, t=0.22, extra=tips)
        o += line(x - 20 * s, y + 33 * s, x - 8 * s, y + 33 * s, stroke=INK, sw=1.6) + line(x + 8 * s, y + 33 * s, x + 20 * s, y + 33 * s, stroke=INK, sw=1.6)
        o += path("M%s %s A%s %s 0 0 1 %s %s" % (N(x - 14 * s), N(y + 17 * s), N(14 * s), N(14 * s), N(x - 2 * s), N(y + 5.5 * s)), stroke=WHITE, sw=2.0, opacity=".5")
        return o
    g += horse(cx, top + 22)
    by = top + 22 + 44          # bas des pôles
    def clip(x, y, r, c=INK_SOFT):
        d = "M0 -7 L0 5 A3 3 0 0 0 6 5 L6 -5 A2 2 0 0 0 2 -5 L2 4"
        return at(path(d, stroke=c, sw=1.5), x, y, 1.0, rot=r)
    def key(x, y, r):
        k = circle(0, 0, 4.2, fill="none", stroke=INK, sw=4.2) + circle(0, 0, 4.2, fill="none", stroke=BRASS, sw=2.0)
        k += line(0, 5, 0, 17, stroke=INK, sw=4.0) + line(0, 5, 0, 17, stroke=BRASS, sw=1.8)
        k += line(0, 12, 4, 12, stroke=INK, sw=3.4) + line(0, 12, 4, 12, stroke=BRASS, sw=1.4)
        k += line(0, 16.5, 4, 16.5, stroke=INK, sw=3.4) + line(0, 16.5, 4, 16.5, stroke=BRASS, sw=1.4)
        return at(k, x, y, 1.0, rot=r)
    if tier >= 2:
        g += clip(cx - 17, by + 8, -8) + clip(cx + 11, by + 8, 12)
    if tier >= 3:
        g += key(cx - 8, by + 5.5, 18)
        g += clip(cx + 18, by + 7, -24, "#7d8c9c")
        # une petite cuillère collée de travers sur le flanc
        sp = ellipse(0, 0, 4.2, 5.6, fill="#c9ced6", stroke=INK, sw=1.6) + line(0, 5.6, 0, 19, stroke=INK, sw=3.6) + line(0, 5.6, 0, 19, stroke="#c9ced6", sw=1.6)
        g += at(sp, cx + 27, by - 22, 1.0, rot=-30)
        # un écrou
        g += at(path(poly([(-4.5, 0), (-2.2, -4), (2.2, -4), (4.5, 0), (2.2, 4), (-2.2, 4)]), fill="#aeb4be", stroke=INK, sw=1.5) + circle(0, 0, 1.5, fill=INK), cx - 25, by - 14)
    if tier >= 4:
        # il ne lâche plus rien : une fourchette collée en travers, une chaîne de trombones, une étoile de fer-blanc
        fd = "M0 2 L0 17 M-3.6 -8 L-3.6 -1 Q-3.6 2 0 2 Q3.6 2 3.6 -1 L3.6 -8 M0 -8 L0 1"
        g += at(path(fd, stroke=INK, sw=3.8) + path(fd, stroke="#c9ced6", sw=1.6), cx - 31, by - 1, 1.0, rot=62)
        g += clip(cx + 12, by + 19, 5, "#7d8c9c") + clip(cx - 18, by + 19, -4)
        g += path(star5(cx, top + 28.5, 5.2, 2.5), fill="#dfe3e8", stroke=INK, sw=1.3, stroke_linejoin="round")
    return g


INK_SOFT = "#6a5f62"


# ------------------------------------------------------------------ Atelier : le pot de colle astrale sur le plateau
# (premiers dessins : DESK404_MARQUES=1 ; leur tube et leur godet passaient sous le bord avant du plateau)
def atelier_1(S, tier):
    x, y = 381.0, 424.0          # milieu de la base du pot
    return at(at(_atelier(S, tier, x, y), -x, -y), x, y, 1.12)


def _atelier(S, tier, x, y):
    g = sh(x + 4, y + 1, 18, 3.6)
    # le pinceau planté dedans, penché à gauche
    g += line(x - 2, y - 26, x - 13, y - 47, stroke=INK, sw=4.6) + line(x - 2, y - 26, x - 13, y - 47, stroke=WOOD, sw=2.4)
    body = "M%s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s %s Z" % (
        N(x - 12), N(y - 24), N(x - 11), N(y - 3), N(x - 11), N(y), N(x - 8), N(y), N(x + 8), N(y), N(x + 11), N(y), N(x + 11), N(y - 3), N(x + 12), N(y - 24))
    glue = rect(x - 14, y - 19, 28, 20, fill=LILAC, opacity=".9") + ellipse(x - 4, y - 12, 3, 5, fill=WHITE, opacity=".45")
    g += vol(S, body, GLASS, sw=2.2, dx=3, dy=2, t=0.16, extra=glue)
    g += ellipse(x, y - 24, 12, 3.6, fill=tint(LILAC, 0.35), stroke=INK, sw=2.0)
    # une petite étoile dans la colle : elle est astrale
    g += path(star5(x + 4, y - 11, 3.6), fill=WHITE, opacity=".9")
    # étiquette nue (aucun mot) et goutte qui déborde
    g += rect(x - 7, y - 9, 10, 6, r=1.5, fill=CREAM, stroke=INK, sw=1.2)
    g += path("M%s %s q-1.5 6 1.2 8 q2.6 -2 1 -8 Z" % (N(x + 9.5), N(y - 23)), fill=LILAC, stroke=INK, sw=1.3)
    if tier >= 2:
        # un tube de colle entamé, couché devant le pot
        tx, ty = x - 22.0, y + 6.0
        g += sh(tx + 2, ty + 1, 14, 2.8, 0.2)
        d = "M%s %s L%s %s L%s %s L%s %s Z" % (N(tx - 13), N(ty - 9), N(tx + 8), N(ty - 7.5), N(tx + 8), N(ty - 1.5), N(tx - 13), N(ty))
        g += vol(S, d, CREAM, sw=1.8, dx=2, dy=2, t=0.2, extra=rect(tx - 6, ty - 10, 7, 11, fill=LILAC, opacity=".8"))
        g += rect(tx + 8, ty - 6.3, 4.5, 3.6, r=1, fill=BRICK, stroke=INK, sw=1.4)
        g += circle(tx + 15.5, ty - 2.4, 1.8, fill=LILAC, stroke=INK, sw=1.0)
    if tier >= 3:
        # une tasse recollée à l'or, fière, à droite du pot
        cx, cy = x + 27.0, y + 1.0
        g += sh(cx + 3, cy + 1, 12, 2.8, 0.2)
        h = "M%s %s C%s %s %s %s %s %s" % (N(cx + 7.5), N(cy - 12), N(cx + 15), N(cy - 13), N(cx + 15), N(cy - 3.5), N(cx + 7), N(cy - 4.5))
        g += path(h, stroke=INK, sw=4.4) + path(h, stroke=tint(BLUE, 0.35), sw=2.0)
        cup = "M%s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s %s Z" % (
            N(cx - 8.5), N(cy - 16), N(cx - 7.6), N(cy - 2), N(cx - 7.4), N(cy), N(cx - 5.5), N(cy), N(cx + 5.5), N(cy), N(cx + 7.4), N(cy), N(cx + 7.6), N(cy - 2), N(cx + 8.5), N(cy - 16))
        seams = path("M%s %s l3.5 5 l-3 4 l4.5 6" % (N(cx - 3), N(cy - 16)), stroke=GOLD, sw=1.6) + path("M%s %s l3.5 -3 l3 2.5" % (N(cx + 0.5), N(cy - 11)), stroke=GOLD, sw=1.4)
        g += vol(S, cup, tint(BLUE, 0.45), sw=1.9, dx=2.4, dy=2, t=0.2, extra=seams)
        g += ellipse(cx, cy - 16, 8.5, 2.6, fill=WHITE, stroke=INK, sw=1.6)
        g += path(star5(cx - 13, cy - 21, 3.2), fill=GOLD, stroke=INK, sw=0.9)
    if tier >= 4:
        # une petite tasse rose recollée, empilée de travers sur la première ; devant le pot, le godet d'or qui a servi.
        # Rien ne monte plus haut : la jauge de l'âme est juste au-dessus.
        sx, sy = x + 26.5, y - 15.5
        cup2 = "M%s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s %s Z" % (
            N(sx - 6.5), N(sy - 11), N(sx - 5.6), N(sy - 1.5), N(sx - 5.4), N(sy), N(sx - 4), N(sy), N(sx + 4), N(sy), N(sx + 5.4), N(sy), N(sx + 5.6), N(sy - 1.5), N(sx + 6.5), N(sy - 11))
        seam2 = path("M%s %s l-2.5 4 l3 3 l-2 4" % (N(sx + 1.5), N(sy - 11)), stroke=GOLD, sw=1.4)
        c2 = vol(S, cup2, tint(PINK, 0.45), sw=1.7, dx=2, dy=1.8, t=0.2, extra=seam2) + ellipse(sx, sy - 11, 6.5, 2.0, fill=WHITE, stroke=INK, sw=1.4)
        g += at(at(c2, -sx, -sy), sx, sy, 1.0, rot=-7)
        gx, gy = x + 2.0, y + 9.5
        g += sh(gx + 2, gy + 0.5, 8, 2.0, 0.2)
        g += vol(S, rr_d(gx - 5.5, gy - 8, 11, 8, 2.2), GOLD, sw=1.6, dx=1.6, dy=1.4, t=0.22)
        g += ellipse(gx, gy - 8, 5.5, 1.8, fill=tint(GOLD, 0.5), stroke=INK, sw=1.3)
        g += path(star5(x + 15.5, y - 27.5, 2.8, 1.2), fill=GOLD, stroke=INK, sw=0.8)   # (rien à droite : la pile de feuilles du guichet est là)
    return g


# ------------------------------------------------------------------ Tubes Pneumatiques : les tubes du plafond
def _glass(d, w=11.0):
    """Un tube de verre : cerne, verre pâle qui laisse voir à travers, reflet."""
    return (path(d, stroke=INK, sw=w + 4.4, stroke_linecap="butt") + path(d, stroke=GLASS, sw=w, stroke_linecap="butt")
            + path(d, stroke=WHITE, sw=2.0, stroke_linecap="butt", opacity=".7", transform="translate(0 -2.6)"))


def _ring(x, y, w=5.0, h=17.0, vert=False):
    if vert:
        w, h = h, w
    return rect(x - w / 2, y - h / 2, w, h, r=1.6, fill=BRASS, stroke=INK, sw=1.8) + rect(x - w / 2 + 1.2, y - h / 2 + 1.2, w - 2.4, 1.6, fill=WHITE, opacity=".45")


TUBE_B_Y = 37.0       # le second tube (palier 2) : celui où passe le courrier des étages
TUBE_B_X0 = 664.0     # début de sa partie droite (après le coude qui monte au plafond)
TUBE_A_Y = 57.0
MOUTH = (811.0, 92.0)  # la bouche du premier tube : les capsules de remerciement tombent d'ici (Counter.CAPSULE_REST.x)


def tubes(S, tier, part="tout"):
    """`part` « devant » : seulement ce qui passe devant la capsule du second tube (bagues, reflet, boîtier)."""
    g = ""
    mx, my = MOUTH
    if part == "devant":
        # (palier 4 : rien de plus devant la capsule, la cloche et le manomètre sont sous le premier tube)
        g += path("M880 %s L%s %s" % (N(TUBE_B_Y - 2.6), N(TUBE_B_X0), N(TUBE_B_Y - 2.6)), stroke=WHITE, sw=2.0, opacity=".7", stroke_linecap="butt")
        g += path("M880 %s L%s %s" % (N(TUBE_B_Y), N(TUBE_B_X0), N(TUBE_B_Y)), stroke=WHITE, sw=11, opacity=".22", stroke_linecap="butt")
        g += _ring(TUBE_B_X0 + 6, TUBE_B_Y) + _ring(750, TUBE_B_Y) + _ring(845, TUBE_B_Y)
        if tier >= 3:
            g += _box(S) + _ring(797, TUBE_B_Y)
        return g
    # premier tube : il arrive de la droite, plonge, et s'ouvre au-dessus du bout du guichet
    dA = "M886 %s L%s %s Q%s %s %s %s L%s %s" % (N(TUBE_A_Y), N(mx + 14), N(TUBE_A_Y), N(mx), N(TUBE_A_Y), N(mx), N(TUBE_A_Y + 14), N(mx), N(my - 5))
    g += path(dA, stroke=SHADOW, sw=10, opacity=".15", filter="url(#soft3)", transform="translate(5 8)")
    g += _glass(dA)
    g += _ring(866, TUBE_A_Y) + _ring(mx + 17, TUBE_A_Y)
    # la bouche : une bague de laiton évasée
    g += path("M%s %s L%s %s L%s %s L%s %s Z" % (N(mx - 8), N(my - 9), N(mx + 8), N(my - 9), N(mx + 10.5), N(my), N(mx - 10.5), N(my)), fill=BRASS, stroke=INK, sw=2.0)
    g += ellipse(mx, my, 10.5, 2.6, fill=shade(BRASS, 0.5), stroke=INK, sw=1.6)
    if tier >= 2:
        dB = "M886 %s L%s %s Q%s %s %s %s L%s 24" % (N(TUBE_B_Y), N(TUBE_B_X0), N(TUBE_B_Y), N(TUBE_B_X0 - 12), N(TUBE_B_Y), N(TUBE_B_X0 - 12), N(TUBE_B_Y - 10), N(TUBE_B_X0 - 12))
        g += path("M880 %s L%s %s" % (N(TUBE_B_Y + 10), N(TUBE_B_X0 - 6), N(TUBE_B_Y + 10)), stroke=SHADOW, sw=8, opacity=".14", filter="url(#soft3)")
        g += _glass(dB)
        g += _ring(TUBE_B_X0 + 6, TUBE_B_Y) + _ring(750, TUBE_B_Y) + _ring(845, TUBE_B_Y)
        g += rect(TUBE_B_X0 - 21, 21, 18, 5, r=1.6, fill=BRASS, stroke=INK, sw=1.8)
    if tier >= 3:
        g += _box(S) + _ring(797, TUBE_B_Y)
    if tier >= 4:
        # sous le premier tube : un manomètre, et la cloche d'arrivée du courrier
        mx2, my2 = 846.0, TUBE_A_Y + 21.0
        g += line(mx2, TUBE_A_Y + 7, mx2, my2 - 7, stroke=INK, sw=4.2) + line(mx2, TUBE_A_Y + 7, mx2, my2 - 7, stroke=BRASS, sw=2.0)
        g += circle(mx2 + 2, my2 + 2.5, 8.2, fill=SHADOW, opacity=".2", filter="url(#soft3)")
        g += circle(mx2, my2, 8.0, fill=BRASS, stroke=INK, sw=1.9) + circle(mx2, my2, 5.4, fill=CREAM, stroke=INK, sw=1.1)
        g += line(mx2, my2, mx2 + 3.2, my2 - 2.6, stroke=BRICK, sw=1.4) + circle(mx2, my2, 1.0, fill=INK)
        bx2, by2 = 868.0, TUBE_A_Y + 8.0
        g += line(bx2, by2 - 1, bx2, by2 + 5, stroke=INK, sw=1.6)
        bell = "M%s %s Q%s %s %s %s Q%s %s %s %s L%s %s L%s %s Z" % (N(bx2 - 6.5), N(by2 + 17), N(bx2 - 6.5), N(by2 + 6), N(bx2), N(by2 + 5), N(bx2 + 6.5), N(by2 + 6), N(bx2 + 6.5), N(by2 + 17),
                                                                 N(bx2 + 8.5), N(by2 + 20), N(bx2 - 8.5), N(by2 + 20))
        g += circle(bx2, by2 + 22, 2.3, fill=shade(BRASS, 0.35), stroke=INK, sw=1.2)
        g += vol(S, bell, BRASS, sw=1.9, dx=2.2, dy=2, t=0.24)
        g += path("M%s %s Q%s %s %s %s" % (N(bx2 - 3.6), N(by2 + 15), N(bx2 - 3.8), N(by2 + 9), N(bx2 - 1), N(by2 + 7.5)), stroke=WHITE, sw=1.5, opacity=".55")
    return g


def _box(S):
    """Un boîtier d'aiguillage en laiton sur le second tube, son cadran et son voyant."""
    bx = 706.0
    g = vol(S, rr_d(bx - 15, TUBE_B_Y - 13, 30, 26, 4), BRASS, sw=2.2, dx=3, dy=2.5, t=0.24)
    g += circle(bx - 3, TUBE_B_Y, 6.5, fill=CREAM, stroke=INK, sw=1.6) + line(bx - 3, TUBE_B_Y, bx + 0.5, TUBE_B_Y - 3.6, stroke=BRICK, sw=1.5)
    g += circle(bx + 9, TUBE_B_Y - 6.5, 2.4, fill=GREEN, stroke=INK, sw=1.2)
    return g


def capsule(S):
    """La petite capsule qui passe dans le second tube, (0, 0) en son milieu."""
    body = rr_d(-10, -4, 20, 8, 4)
    caps = rect(-11, -5, 5.5, 10, fill=BRICK) + rect(5.5, -5, 5.5, 10, fill=BRICK)
    return vol(S, body, CREAM, sw=1.6, dx=1.5, dy=1.5, t=0.2, extra=caps)


# ------------------------------------------------------------------ Archives : l'étagère de classeurs
def archives(S, tier):
    x0, x1, y = 668.0, 796.0, 104.0
    g = path("M%s %s L%s %s" % (N(x0 + 6), N(y + 9), N(x1 + 6), N(y + 9)), stroke=SHADOW, sw=7, opacity=".16", filter="url(#soft3)")
    # équerres puis planche
    for bx in (x0 + 16, x1 - 16):
        g += path("M%s %s L%s %s L%s %s Z" % (N(bx - 2), N(y + 4), N(bx - 2), N(y + 16), N(bx + 9), N(y + 4)), fill=WOOD_D, stroke=INK, sw=1.8)
    cols = [BLUE, TEAL, OCRE, LILAC, BRICK, "#8dbb97", BLUE, WOOD, TEAL, LILAC]
    hs = [36, 33, 37, 34, 36, 32, 35, 37, 33, 36]
    n = {1: 3, 2: 6, 3: 10, 4: 10}[tier]
    xs = x0 + 9.0
    for i in range(n):
        w = 11.0 if i % 3 else 12.5
        h = float(hs[i])
        c = mix(cols[i], CREAM, 0.12)
        lean = tier == 1 and i == 2
        b = vol(S, rr_d(0, -h, w, h, 1.6), c, sw=1.9, dx=2, dy=2, t=0.22)
        b += rect(2.2, -h + 6, w - 4.4, 9, r=1, fill=CREAM, stroke=INK, sw=1.0)
        b += circle(w / 2, -7, 2.0, fill="none", stroke=INK, sw=1.2)
        # l'étagère se remplit de la droite vers la gauche : sa moitié droite reste visible quand une note de service
        # tombe du plafond (MemoSlip, x 470 à 730), ce qui arrive justement à l'ouverture de l'étage
        mx = x0 + x1 - xs - w
        if lean:
            g += at(at(b, -w, 0), mx + w - 4, y, 1.0, rot=-9)     # le dernier penche vers la gauche, autour de son coin bas droit
        else:
            g += at(b, mx, y)
        xs += w + (0.6 if i != 5 else 3.0)
    if tier == 2:
        # un carton d'archives au bout
        bx = x0 + x1 - (xs + 6) - 30
        g += vol(S, rr_d(bx, y - 24, 30, 24, 2), WOOD, sw=1.9, dx=2.5, dy=2, t=0.2)
        g += rect(bx - 1.5, y - 27, 33, 7, r=1.5, fill=shade(WOOD, 0.1), stroke=INK, sw=1.7)
        g += rect(bx + 9, y - 14, 12, 7, r=1, fill=CREAM, stroke=INK, sw=1.0)
    if tier >= 3:
        # deux dossiers couchés sur les classeurs, une feuille qui dépasse
        g += rect(x0 + 16, y - 43.5, 34, 4.6, r=1, fill=CREAM, stroke=INK, sw=1.3)
        g += rect(x0 + 13, y - 39.5, 40, 4.4, r=1, fill=mix(OCRE, CREAM, 0.25), stroke=INK, sw=1.4)
        g += path("M%s %s l6 -7 l5 5" % (N(x0 + 84), N(y - 36)), fill=WHITE, stroke=INK, sw=1.2)
    if tier >= 4:
        # plus de place : une seconde planche, plus courte, sous la première (à droite, hors de la note de service et
        # du chemin des capsules) ; deux boîtes d'archives, un classeur couché dessus
        p0, p1, py = x1 - 64.0, x1 - 1.0, y + 50.0
        g += path("M%s %s L%s %s" % (N(p0 + 6), N(py + 8), N(p1 + 5), N(py + 8)), stroke=SHADOW, sw=6, opacity=".16", filter="url(#soft3)")
        g += path("M%s %s L%s %s L%s %s Z" % (N(p1 - 14), N(py + 4), N(p1 - 14), N(py + 14), N(p1 - 4), N(py + 4)), fill=WOOD_D, stroke=INK, sw=1.7)
        g += path("M%s %s L%s %s L%s %s Z" % (N(p0 + 12), N(py + 4), N(p0 + 12), N(py + 14), N(p0 + 22), N(py + 4)), fill=WOOD_D, stroke=INK, sw=1.7)
        for bx, bw, bh, bc in ((p0 + 4.0, 27.0, 21.0, WOOD), (p0 + 33.0, 25.0, 18.0, mix(BLUE, CREAM, 0.2))):
            g += vol(S, rr_d(bx, py - bh, bw, bh, 2), bc, sw=1.8, dx=2.2, dy=2, t=0.2)
            g += rect(bx - 1.3, py - bh - 2.5, bw + 2.6, 6.5, r=1.5, fill=shade(bc, 0.1), stroke=INK, sw=1.6)
            g += rect(bx + bw / 2 - 5.5, py - bh + 8, 11, 6, r=1, fill=CREAM, stroke=INK, sw=1.0)
        g += rect(p0 + 34.5, py - 25.5, 22, 4.6, r=1, fill=mix(LILAC, CREAM, 0.15), stroke=INK, sw=1.3)
        g += vol(S, rr_d(p0, py, p1 - p0, 5.8, 2), WOOD, sw=1.9, dx=2, dy=1.5, t=0.22)
    g += vol(S, rr_d(x0, y, x1 - x0, 6.5, 2), WOOD, sw=2.0, dx=2, dy=1.5, t=0.22)
    return g


# ------------------------------------------------------------------ Rêves : le mobile lune et étoiles
MOBILE_PIVOT = (344.0, 0.0)


def reves(S, tier):
    px = MOBILE_PIVOT[0]
    g = line(px, -4, px, 26, stroke=INK, sw=1.5)
    bar = "M%s 30 Q%s 23 %s 30" % (N(px - 27), N(px), N(px + 27))
    g += path(bar, stroke=INK, sw=4.6) + path(bar, stroke=WOOD, sw=2.4)
    def hang(x, y0, y1):
        return line(x, y0, x, y1, stroke=INK, sw=1.2, opacity=".85")
    def star(x, y, r, c=OCRE):
        return path(star5(x, y, r, r * 0.5), fill=tint(c, 0.3), stroke=INK, sw=1.6, stroke_linejoin="round")
    def moon(x, y, r):
        d = "M%s %s A%s %s 0 1 0 %s %s A%s %s 0 1 1 %s %s Z" % (N(x + r * 0.35), N(y - r * 0.95), N(r), N(r), N(x + r * 0.35), N(y + r * 0.95),
                                                             N(r * 0.72), N(r * 0.72), N(x + r * 0.35), N(y - r * 0.95))
        return vol(S, d, "#efdfae", sw=1.8, dx=2, dy=2, t=0.18)
    g += hang(px - 22, 28, 50) + moon(px - 22, 62, 12.5)
    g += hang(px + 22, 28, 43) + star(px + 22, 51, 8.5)
    if tier >= 2:
        # un nuage de coton au milieu, une petite étoile lilas
        g += hang(px, 26, 58)
        cl = "M-13 5 Q-17 5 -16 0 Q-15 -5 -9 -4 Q-7 -10 0 -8 Q7 -11 10 -4 Q16 -4 16 1 Q16 5 12 5 Z"
        g += at(vol(S, cl, WHITE, sw=1.7, dx=2, dy=2, t=0.12), px, 64)
        g += hang(px + 11, 27, 68) + star(px + 11, 74, 5.2, LILAC)
    if tier >= 3:
        g += hang(px - 9, 27, 36) + star(px - 9, 42, 5.6, BLUSH)
        g += hang(px + 30, 30, 70) + star(px + 30, 76, 5.0)
        g += hang(px - 31, 30, 80) + path(star5(px - 31, 85, 4.4, 2.2), fill=tint(BLUE, 0.3), stroke=INK, sw=1.4)
    if tier >= 4:
        # sous le nuage, une planète à anneau ; sous la lune, une dernière petite étoile
        qx, qy = px + 1.0, 92.0
        g += hang(qx, 69, qy - 6)
        g += ellipse(qx, qy, 11.5, 3.4, rot=-16, stroke=INK, sw=3.4) + ellipse(qx, qy, 11.5, 3.4, rot=-16, stroke="#efdfae", sw=1.5)
        g += vol(S, ell_d(qx, qy, 6.6, 6.6), tint(BRICK, 0.4), sw=1.7, dx=2, dy=2, t=0.2)
        g += path("M%s %s Q%s %s %s %s" % (N(qx - 10.6), N(qy + 4.2), N(qx), N(qy + 5.6), N(qx + 10.2), N(qy - 1.4)), stroke=INK, sw=3.4)
        g += path("M%s %s Q%s %s %s %s" % (N(qx - 10.6), N(qy + 4.2), N(qx), N(qy + 5.6), N(qx + 10.2), N(qy - 1.4)), stroke="#efdfae", sw=1.5)
        g += hang(px - 20, 74, 88) + star(px - 20, 93, 4.6, GREEN)
    return g


# ------------------------------------------------------------------ Amours : les lettres punaisées sur la façade
# (premiers dessins : DESK404_MARQUES=1)
def amours_1(S, tier):
    cx, cy = 232.0, 498.0
    def env(x, y, r, c=CREAM, seal=True, w=42.0, h=28.0):
        e = rect(-w / 2 + 2.5, -h / 2 + 3, w, h, r=2, fill=SHADOW, opacity=".2", filter="url(#soft3)")
        flap = path("M%s %s L0 %s L%s %s" % (N(-w / 2), N(-h / 2), N(1.5), N(w / 2), N(-h / 2)), stroke=INK, sw=1.4, fill=shade(c, 0.06))
        e += vol(S, rr_d(-w / 2, -h / 2, w, h, 2), c, sw=2.0, dx=2.5, dy=2, t=0.16, extra=flap)
        if seal:
            hd = "M0 6.5 C-9 0 -6.5 -6 -2.6 -5.2 C-1 -4.9 0 -3.6 0 -2.6 C0 -3.6 1 -4.9 2.6 -5.2 C6.5 -6 9 0 0 6.5 Z"
            e += at(path(hd, fill=BRICK, stroke=INK, sw=1.3), 0, 2.5, 0.9)
        return at(e, x, y, 1.0, rot=r)
    def pin(x, y, c=BRICK):
        return circle(x + 0.8, y + 1.2, 3.0, fill=SHADOW, opacity=".3") + circle(x, y, 3.0, fill=c, stroke=INK, sw=1.2) + circle(x - 0.9, y - 0.9, 0.9, fill=WHITE, opacity=".8")
    g = ""
    if tier >= 4:
        g += env(cx - 27, cy + 32, 8, tint(OCRE, 0.62), seal=False, w=36.0, h=24.0)
    if tier >= 3:
        g += env(cx + 20, cy + 22, 10, tint(BLUE, 0.6), seal=False, w=38.0, h=25.0)
    if tier >= 2:
        g += env(cx - 20, cy + 15, -13, tint(PINK, 0.55), seal=False)
        g += env(cx + 16, cy - 15, 9, tint(LILAC, 0.6), seal=False, w=38.0, h=25.0)
    g += env(cx, cy, -5)
    g += pin(cx - 1, cy - 12.5)
    if tier >= 2:
        g += pin(cx + 17, cy - 27, OCRE)
        # un ruban noué autour de la liasse
        g += at(bow(0, 0, 0.3, PINK, 1.3), cx - 22, cy + 3)
    if tier >= 3:
        # une petite rose séchée, tête en bas, punaisée à côté
        rx, ry = cx - 38.0, cy - 30.0
        g += path("M%s %s q-2 14 1 26" % (N(rx), N(ry)), stroke=INK, sw=3.0) + path("M%s %s q-2 14 1 26" % (N(rx), N(ry)), stroke="#8dab8a", sw=1.3)
        g += at(path("M0 0 q7 -2 9 4 q-6 3 -9 -4 Z", fill="#9cbb96", stroke=INK, sw=1.1), rx - 0.5, ry + 10, 1.0, rot=20)
        g += at(vol(S, "M-6 0 Q-7.5 8 0 11 Q7.5 8 6 0 Q3 2.5 0 0 Q-3 2.5 -6 0 Z", PINK, sw=1.5, dx=1.5, dy=1.5, t=0.2), rx + 1, ry + 25)
        g += pin(rx, ry, LILAC)
    if tier >= 4:
        # un grand cœur de papier plié, punaisé au-dessus de la liasse
        hx, hy = cx - 17.0, cy - 30.0
        hd = "M0 6.5 C-9 0 -6.5 -6 -2.6 -5.2 C-1 -4.9 0 -3.6 0 -2.6 C0 -3.6 1 -4.9 2.6 -5.2 C6.5 -6 9 0 0 6.5 Z"
        fold = path("M0 -2.6 L0 6.5", stroke=INK, sw=0.6, opacity=".55") + path("M-6.6 -2.4 L0 0.6 L6.6 -2.4", stroke=INK, sw=0.5, opacity=".4")
        g += at(path(hd, fill=SHADOW, opacity=".22", filter="url(#soft3)"), hx + 2.5, hy + 3, 1.75, rot=-9)
        g += at(vol(S, hd, tint(BRICK, 0.28), sw=1.15, dx=1.2, dy=1.0, t=0.2, extra=fold), hx, hy, 1.75, rot=-9)
        g += pin(hx - 0.5, hy - 5.5, OCRE)
    return g


# ------------------------------------------------------------------ Direction : le portrait du Directeur
def direction(S, tier):
    cx, cy = 579.0, 66.0
    w, h = (40.0, 48.0) if tier == 1 else (46.0, 54.0)
    fw = 4.0 if tier == 1 else 5.5
    col = WOOD_D if tier == 1 else GOLD
    g = rect(cx - w / 2 + 5, cy - h / 2 + 5, w, h, r=3, fill=SHADOW, opacity=".24", filter="url(#soft3)")
    g += line(cx, cy - h / 2 - 7, cx, cy - h / 2, stroke=INK, sw=1.4) + circle(cx, cy - h / 2 - 8, 1.8, fill=INK)
    g += vol(S, rr_d(cx - w / 2, cy - h / 2, w, h, 3), col, sw=2.2, dx=2.5, dy=2.5, t=0.24)
    iw, ih = w - 2 * fw, h - 2 * fw
    inner = rr_d(cx - iw / 2, cy - ih / 2, iw, ih, 1.5)
    cid = S.clip(inner)
    bg = mix(LILAC, SHADOW, 0.42)
    p = rect(cx - iw / 2, cy - ih / 2, iw, ih, fill=bg) + ellipse(cx - 3, cy - 4, iw * 0.5, ih * 0.42, fill=tint(bg, 0.22), opacity=".8", filter="url(#soft3)")
    # personne : un col blanc, une cravate, et un chapeau mou qui tient tout seul au-dessus
    by = cy + ih / 2
    p += path("M%s %s Q%s %s %s %s Q%s %s %s %s L%s %s L%s %s Z" % (N(cx - 15), N(by + 2), N(cx - 14), N(by - 9), N(cx - 5), N(by - 11), N(cx), N(by - 6), N(cx + 5), N(by - 11),
                                                                N(cx + 14), N(by - 9), N(cx + 15), N(by + 2)), fill=SLATE, stroke=INK, sw=1.5)
    p += path("M%s %s L%s %s L%s %s Z" % (N(cx - 5.5), N(by - 11.5), N(cx), N(by - 5), N(cx - 1), N(by - 12.5)), fill=WHITE, stroke=INK, sw=1.1)
    p += path("M%s %s L%s %s L%s %s Z" % (N(cx + 5.5), N(by - 11.5), N(cx), N(by - 5), N(cx + 1), N(by - 12.5)), fill=WHITE, stroke=INK, sw=1.1)
    p += path("M%s %s l2.6 4 l-2.6 8 l-2.6 -8 Z" % (N(cx), N(by - 7.5)), fill=BRICK, stroke=INK, sw=1.0)
    hy = cy - ih / 2 + 13.5
    p += ellipse(cx, hy + 5, 12.5, 3.2, fill=SLATE, stroke=INK, sw=1.5)
    p += path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (N(cx - 7.5), N(hy + 4.5), N(cx - 8.5), N(hy - 6), N(cx - 2), N(hy - 6.5), N(cx), N(hy - 5), N(cx + 2), N(hy - 6.5),
                                                               N(cx + 8.5), N(hy - 6), N(cx + 7.5), N(hy + 4.5)), fill=SLATE, stroke=INK, sw=1.5)
    p += path("M%s %s Q%s %s %s %s" % (N(cx - 7.3), N(hy + 2), N(cx), N(hy + 4.4), N(cx + 7.3), N(hy + 2)), stroke=BRICK, sw=2.2)
    g += group(p, clip_path="url(#%s)" % cid) + path(inner, stroke=INK, sw=1.6)
    if tier >= 2:
        # cadre doré : quatre coins ouvragés
        for sx in (-1, 1):
            for sy in (-1, 1):
                g += circle(cx + sx * (w / 2 - 2.6), cy + sy * (h / 2 - 2.6), 2.6, fill=tint(GOLD, 0.3), stroke=INK, sw=1.1)
    if tier >= 3:
        # une applique de tableau en laiton au-dessus, et une cocarde au coin
        ly = cy - h / 2 - 5
        g += line(cx, ly, cx, ly + 4, stroke=INK, sw=3.2) + rect(cx - 13, ly - 5, 26, 6, r=3, fill=BRASS, stroke=INK, sw=1.7)
        g += path("M%s %s L%s %s L%s %s Z" % (N(cx - 10), N(ly + 1.5), N(cx + 10), N(ly + 1.5), N(cx), N(ly + 13)), fill=WHITE, opacity=".22")
        qx, qy = cx + w / 2 - 1, cy + h / 2 - 3
        g += path("M%s %s l-3 11 l3.5 -2.5 l3.5 2.5 l-3 -11 Z" % (N(qx), N(qy)), fill=BRICK, stroke=INK, sw=1.2)
        g += circle(qx, qy, 5.6, fill=BRICK, stroke=INK, sw=1.4) + circle(qx, qy, 2.4, fill=GOLD, stroke=INK, sw=0.9)
    if tier >= 4:
        # deux appliques à globe de part et d'autre, et une plaque de laiton (nue : aucun mot) au bas du cadre
        for sx in (-1, 1):
            ax, ay = cx + sx * (w / 2 + 12.5), cy - 1.0
            g += circle(ax, ay - 5, 10.5, fill="#ffe9a8", opacity=".4", filter="url(#soft3)")
            g += rect(ax - 2.8, ay + 3, 5.6, 12, r=2, fill=BRASS, stroke=INK, sw=1.4)
            g += path("M%s %s L%s %s L%s %s L%s %s Z" % (N(ax - 5.4), N(ay + 0.5), N(ax + 5.4), N(ay + 0.5), N(ax + 3.2), N(ay + 5), N(ax - 3.2), N(ay + 5)), fill=BRASS, stroke=INK, sw=1.3)
            g += circle(ax, ay - 5, 5.8, fill="#fbf3d4", stroke=INK, sw=1.5) + circle(ax - 1.8, ay - 6.8, 1.5, fill=WHITE, opacity=".85")
        g += rect(cx - 9.5, cy + h / 2 - 4.6, 19, 5.6, r=1.6, fill=tint(GOLD, 0.4), stroke=INK, sw=1.1)
        g += circle(cx - 7, cy + h / 2 - 1.8, 0.7, fill=INK) + circle(cx + 7, cy + h / 2 - 1.8, 0.7, fill=INK)
    return g


# ====================================================================================================================
# Les marques du guichet redessinées (11 déc. 2026, « refais les déco sur le bureau dans des dessins qu'on comprend ») :
# moins de choses, plus grandes, chacune un objet qu'on nomme au premier coup d'œil, posées en perspective sur le
# plateau ou à plat sur la façade. Rien ne passe sous le bord avant du plateau (y 431,5) ni hors de la façade.
# ====================================================================================================================
STEEL = "#cfd6df"        # l'acier : pôles de l'aimant, trombones, couverts, clous
STEEL_D = "#8f99a8"      # l'acier dans l'ombre
ROSE = "#da7d78"         # la rose, le cœur de papier
# Le guichet (mesuré sur le décor, pixels du jeu), repris dans la table pour etages_marques_test :
DESK_EDGE = 431.5        # le bord avant du dessus du plateau (son trait) : ce qu'on pose dessus reste au-dessus
FACADE = (57.0, 448.0, 823.0, 555.0)   # la façade, sous le plateau jusqu'au tapis (BELT_CLIP) : x0, y0, x1, y1


def contact(x, y, rx, ry, op=0.3):
    """Ombre de contact d'un objet posé sur le plateau : serrée (flou de 1,2 px), pour ne pas déborder du bord."""
    return ellipse(x, y, rx, ry, fill=SHADOW, opacity=N(op), filter="url(#soft1)")


def _wire(d, col=STEEL, w=1.5, out=3.0):
    """Un fil d'acier cerné (trombone) : le cerne, puis le métal, puis un reflet."""
    return path(d, stroke=INK, sw=out) + path(d, stroke=col, sw=w)


def nail_head(x, y, r=2.8):
    """La tête d'un clou planté dans la façade, et son ombre."""
    return (circle(x + 1.0, y + 1.3, r + 0.3, fill=SHADOW, opacity=".32", filter="url(#soft1)")
            + circle(x, y, r, fill=BRASS, stroke=INK, sw=1.3) + circle(x - 0.8, y - 0.8, r * 0.34, fill=WHITE, opacity=".85"))


# ------------------------------------------------------------------ Tri Magnétique, redessiné
def paper_clip(x, y, s=1.0, rot=0.0):
    """Un trombone pendu, (x, y) en haut de sa grande boucle (le point qui touche l'aimant) : 9 × 21, trois brins
    assez écartés pour rester distincts à la taille du jeu."""
    d = "M-4.5 15 L-4.5 4.5 A4.5 4.5 0 0 1 4.5 4.5 L4.5 17.5 A3.4 3.4 0 0 1 -2.3 17.5 L-2.3 7 A2.3 2.3 0 0 1 2.3 7 L2.3 14"
    return at(_wire(d, w=1.1, out=2.4), x, y, s, rot=rot)


def nut(x, y, s=1.0, rot=0.0):
    """Un écrou, (x, y) en son milieu."""
    g = path(poly([(-5.0, 0), (-2.5, -4.3), (2.5, -4.3), (5.0, 0), (2.5, 4.3), (-2.5, 4.3)]), fill=STEEL, stroke=INK, sw=1.3)
    g += circle(0, 0, 2.0, fill=shade(WOOD, 0.3), stroke=INK, sw=1.0) + path("M-3.4 -2.2 L-1.6 -3.4", stroke=WHITE, sw=1.0, opacity=".8")
    return at(g, x, y, s, rot=rot)


def fork(x, y, s=1.0, rot=0.0):
    """Une fourchette, (x, y) au bout du manche, dents vers le bas."""
    g = path("M0 0 L0 15", stroke=INK, sw=5.0) + path("M0 0 L0 15", stroke=STEEL, sw=2.6)
    head = "M-1.6 14 Q-4.6 16 -4.6 20 L-4.6 28.5 L4.6 28.5 L4.6 20 Q4.6 16 1.6 14 Z"
    g += path(head, fill=STEEL, stroke=INK, sw=1.4)
    for tx in (-1.55, 1.55):
        g += path("M%s 22 L%s 28.8" % (N(tx), N(tx)), stroke=INK, sw=1.2)
    g += path("M-4.2 28.5 L4.2 28.5", stroke=STEEL, sw=1.0)
    g += path("M-0.8 1 L-0.8 13", stroke=WHITE, sw=0.9, opacity=".8")
    return at(g, x, y, s, rot=rot)


def spoon(x, y, s=1.0, rot=0.0):
    """Une petite cuillère, (x, y) au bout du manche, cuilleron vers le bas."""
    g = path("M0 0 L0 13", stroke=INK, sw=4.6) + path("M0 0 L0 13", stroke=STEEL, sw=2.2)
    g += ellipse(0, 18.5, 4.4, 6.2, fill=STEEL, stroke=INK, sw=1.4)
    g += ellipse(-1.2, 17.2, 1.5, 3.0, fill=WHITE, opacity=".8")
    return at(g, x, y, s, rot=rot)


def nail(x, y, s=1.0, rot=0.0):
    """Un clou, (x, y) au milieu de sa tête, pointe vers le bas."""
    g = path("M0 1 L0 12 L0.01 14", stroke=INK, sw=2.7) + path("M0 1 L0 12", stroke=STEEL, sw=1.5)
    g += path("M-1 12 L0 15 L1 12 Z", fill=STEEL_D, stroke=INK, sw=0.8)
    g += rect(-3.4, -1.0, 6.8, 2.6, r=1.0, fill=STEEL, stroke=INK, sw=1.0)
    return at(g, x, y, s, rot=rot)


TRI_NAIL = (302.0, 452.0)      # le clou de la façade où pend l'aimant (le point d'où la marque grandit)
# 12 déc. 2026 (« le bureau allégé ») : l'aimant quitte le coin gauche de la façade (la commande et la carte de pointage
# de l'agent papiers y sont) pour la place de l'ancienne carte postale, entre les lettres des Amours (x ≤ 268) et
# l'enseigne (x 340), un peu réduit autour de son clou : au palier 4, il s'arrête au-dessus du tampon d'Affinité
# (x ≥ 315, y ≥ 528,5).
TRI_S = 0.78


def tri_2(S, tier):
    """L'aimant en fer à cheval pendu à un clou de la façade, rouge aux pôles d'acier, puis ce qu'il attrape : un
    trombone à chaque pôle (palier 2), une cuillère et une fourchette collées à ses branches (3), un clou et un écrou
    pendus aux trombones (4)."""
    cx, ny = TRI_NAIL
    R, r, L = 20.0, 8.0, 24.0          # rayon extérieur, rayon intérieur, longueur des branches sous l'arc
    cy = ny + 33.0                     # centre de l'arc
    by = cy + L                        # bas des pôles
    g = ""
    # la ficelle : de la tête du clou aux épaules de l'aimant (elle passe derrière lui)
    sy = cy - math.sqrt(R * R - 9.0 * 9.0)
    for sx in (-9.0, 9.0):
        g += path("M%s %s L%s %s" % (N(cx), N(ny), N(cx + sx), N(sy + 2)), stroke=INK, sw=2.8) + path("M%s %s L%s %s" % (N(cx), N(ny), N(cx + sx), N(sy + 2)), stroke=tint(WOOD, 0.35), sw=1.3)
    # l'aimant : ombre sur le bois, fer à cheval rouge, pôles d'acier
    d = ("M%s %s L%s %s A%s %s 0 0 1 %s %s L%s %s L%s %s L%s %s A%s %s 0 0 0 %s %s L%s %s Z" % (
        N(cx - R), N(by), N(cx - R), N(cy), N(R), N(R), N(cx + R), N(cy), N(cx + R), N(by), N(cx + r), N(by), N(cx + r), N(cy),
        N(r), N(r), N(cx - r), N(cy), N(cx - r), N(by)))
    g += path(d, fill=SHADOW, opacity=".26", transform="translate(3.5 3)", filter="url(#soft1)")
    tip = 10.5
    poles = rect(cx - R - 3, by - tip, R - r + 3, tip + 3, fill=STEEL) + rect(cx + r, by - tip, R - r + 3, tip + 3, fill=STEEL)
    g += vol(S, d, "#d0675d", sw=2.4, dx=3, dy=2.5, t=0.22, extra=poles)
    g += line(cx - R, by - tip, cx - r, by - tip, stroke=INK, sw=1.6) + line(cx + r, by - tip, cx + R, by - tip, stroke=INK, sw=1.6)
    g += path("M%s %s A%s %s 0 0 1 %s %s" % (N(cx - R + 4.5), N(cy + 1), N(R - 4.5), N(R - 4.5), N(cx - 3), N(cy - R + 4.6)), stroke=WHITE, sw=2.2, opacity=".55")
    g += line(cx - R + 4.5, cy + 3, cx - R + 4.5, by - tip - 2.5, stroke=WHITE, sw=2.0, opacity=".4")
    g += nail_head(cx, ny)
    lx, rx = cx - (R + r) / 2.0, cx + (R + r) / 2.0     # milieu des pôles
    if tier >= 3:
        # une cuillère collée contre la branche gauche, une fourchette contre la droite, de biais
        g += spoon(cx - R - 1.0, cy - 2.0, 0.95, rot=32)
        g += fork(cx + R + 1.0, cy - 4.0, 0.9, rot=-30)
    if tier >= 4:
        # il ne lâche plus rien : un clou pendu au trombone de gauche, un écrou à celui de droite
        g += nail(lx + 0.4, by + 19.5, 1.3, rot=-6)
        g += nut(rx + 0.6, by + 25.0, 1.25, rot=8)
    if tier >= 2:
        # un trombone à chaque pôle
        g += paper_clip(lx, by - 0.6, 1.0, rot=4) + paper_clip(rx, by - 0.6, 1.0, rot=-5)
    # réduit autour du clou (TRI_S ; l'échelle écrite en entier : `at` l'arrondirait au dixième)
    return '<g transform="translate(%.2f %.2f) scale(%.4f) translate(%.2f %.2f)">%s</g>' % (cx, ny, TRI_S, -cx, -ny, g)


# ------------------------------------------------------------------ Atelier, redessiné
JAR = (358.0, 423.0)           # le pot de colle : milieu de sa base (le point d'où la marque grandit)
GLUE = "#a99fcb"               # la colle astrale (lilas), comme à l'Atelier


def glue_jar(S, x, y):
    """Le pot de colle de l'Atelier (le même que sur l'établi), en petit : bocal de verre, colle lilas, étiquette crème
    à trait brique, spatule de bois plantée dedans, une coulure sur le bord. (x, y) au milieu de la base."""
    w, h, rx, ry = 24.0, 22.0, 12.0, 4.6
    top = y - h
    verre = tint(TEAL, 0.78)
    g = contact(x + 3.0, y + 0.6, 14.0, 2.6, 0.34)
    # la spatule : son bout est dans la colle, derrière le verre (on la voit au travers)
    sd = "M%s %s L%s %s" % (N(x - 2.0), N(y - 5.0), N(x + 7.5), N(top - 15.0))
    body = ("M%s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s %s Z" % (
        N(x - w / 2), N(top), N(x - w / 2), N(y - 3.0), N(x - w / 2), N(y), N(x - w / 2 + 3.0), N(y),
        N(x + w / 2 - 3.0), N(y), N(x + w / 2), N(y), N(x + w / 2), N(y - 3.0), N(x + w / 2), N(top)))
    inside = path(sd, stroke=shade(WOOD, 0.2), sw=3.6, opacity=".5")
    inside += path("M%s %s Q%s %s %s %s L%s %s L%s %s Z" % (N(x - w / 2 - 2), N(top + 8.0), N(x), N(top + 10.4), N(x + w / 2 + 2), N(top + 8.0),
                                                        N(x + w / 2 + 2), N(y + 2), N(x - w / 2 - 2), N(y + 2)), fill=GLUE, opacity=".92")
    inside += path("M%s %s Q%s %s %s %s" % (N(x - w / 2 + 1), N(top + 8.4), N(x), N(top + 10.8), N(x + w / 2 - 1), N(top + 8.4)), stroke=tint(GLUE, 0.6), sw=1.3)
    g += vol(S, body, verre, sw=2.1, dx=3.0, dy=2.4, t=0.16, extra=inside)
    # reflets du verre, à gauche, dans le vide comme sur la colle
    g += line(x - w / 2 + 3.2, top + 3.6, x - w / 2 + 3.2, y - 4.0, stroke=WHITE, sw=1.9, opacity=".75")
    g += line(x - w / 2 + 6.2, top + 3.6, x - w / 2 + 6.2, top + 6.0, stroke=WHITE, sw=1.2, opacity=".6")
    # l'étiquette crème, son trait brique et deux lignes (aucun mot)
    g += rect(x - 7.5, y - 12.5, 15.0, 8.6, r=1.4, fill=CREAM, stroke=INK, sw=1.2)
    g += line(x - 4.8, y - 9.7, x + 4.8, y - 9.7, stroke=BRICK, sw=1.6)
    g += line(x - 4.4, y - 6.6, x + 3.6, y - 6.6, stroke=INK, sw=0.9, opacity=".5")
    # le col : l'ouverture (on voit la colle au fond), la spatule qui en sort, le bord avant repasse devant elle
    g += ellipse(x, top, rx, ry, fill=tint(verre, 0.35), stroke=INK, sw=1.8)
    g += ellipse(x + 0.6, top + 1.4, rx - 2.6, ry - 1.9, fill=shade(GLUE, 0.12))
    g += path(sd, stroke=INK, sw=4.8) + path(sd, stroke=tint(WOOD, 0.3), sw=2.8)
    g += path("M%s %s L%s %s" % (N(x - 2.4), N(y - 6.0), N(x + 6.6), N(top - 14.2)), stroke=WHITE, sw=0.9, opacity=".5")
    g += path("M%s %s A%s %s 0 0 0 %s %s" % (N(x - rx), N(top), N(rx), N(ry), N(x + rx), N(top)), stroke=INK, sw=1.8)
    # la coulure de colle sur le bord, à droite
    g += path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
        N(x + 4.0), N(top + 3.2), N(x + 4.6), N(top + 9.0), N(x + 6.4), N(top + 9.6), N(x + 8.2), N(top + 9.0), N(x + 8.4), N(top + 2.4),
        N(x + 6.0), N(top + 3.6), N(x + 4.0), N(top + 3.2)), fill=GLUE, stroke=INK, sw=1.1)
    g += circle(x + 5.6, top + 7.0, 0.8, fill=WHITE, opacity=".8")
    return g


def gold_seam(d, sw=1.6):
    """Une cassure recollée à l'or (comme à l'Atelier) : un trait d'or cerné d'un fil sombre."""
    return path(d, stroke=shade(GOLD, 0.45), sw=sw + 1.0) + path(d, stroke=GOLD, sw=sw) + path(d, stroke="#f6e3a6", sw=sw * 0.4, opacity=".8")


def mended_cup(S, x, y):
    """Une tasse à thé recollée à l'or, sur sa soucoupe : (x, y) au milieu du dessous de la soucoupe."""
    col = mix(PINK, CREAM, 0.38)
    g = contact(x + 3.0, y + 0.3, 17.0, 2.6, 0.32)
    # la soucoupe : son bord, son creux
    g += ellipse(x, y - 1.4, 16.0, 4.8, fill=shade(col, 0.18), stroke=INK, sw=1.6)
    g += ellipse(x, y - 2.6, 16.0, 4.8, fill=col, stroke=INK, sw=1.6)
    g += ellipse(x - 0.5, y - 2.8, 9.0, 2.6, fill=shade(col, 0.1))
    g += gold_seam("M%s %s l2.6 1.6 l-1 1.8 l2.4 1.2" % (N(x + 8.0), N(y - 6.6)), 1.2)
    # l'anse, à droite
    hd = "M%s %s C%s %s %s %s %s %s" % (N(x + 7.0), N(y - 13.5), N(x + 14.5), N(y - 15.0), N(x + 14.5), N(y - 5.5), N(x + 6.0), N(y - 6.5))
    g += path(hd, stroke=INK, sw=4.6) + path(hd, stroke=col, sw=2.2)
    # le corps de la tasse, évasé, sur un petit pied
    ty, bw, tw = y - 17.0, 6.2, 9.8
    cup = "M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (
        N(x - tw), N(ty), N(x - tw + 0.4), N(y - 7.0), N(x - bw), N(y - 4.0), N(x + bw), N(y - 4.0), N(x + tw - 0.4), N(y - 7.0), N(x + tw), N(ty))
    band = path("M%s %s L%s %s" % (N(x - tw), N(ty + 3.4), N(x + tw), N(ty + 3.4)), stroke=tint(BLUE, 0.3), sw=1.6)
    seams = gold_seam("M%s %s l2.2 3.4 l-2.0 2.6 l2.6 3.4 l-1.0 3.0" % (N(x - 2.4), N(ty + 0.6)))
    seams += gold_seam("M%s %s l2.6 -1.6 l2.4 1.8" % (N(x + 0.6), N(ty + 8.0)), 1.3)
    g += vol(S, cup, col, sw=1.8, dx=2.6, dy=2.0, t=0.2, extra=band + seams)
    # l'ouverture : on voit l'intérieur, vide et propre
    g += ellipse(x, ty, tw, 3.4, fill=tint(col, 0.5), stroke=INK, sw=1.6)
    g += ellipse(x + 0.6, ty + 0.7, tw - 2.6, 2.0, fill=shade(col, 0.12))
    g += path("M%s %s Q%s %s %s %s" % (N(x - tw + 2.4), N(ty + 6.0), N(x - tw + 2.2), N(ty + 10.0), N(x - bw + 1.2), N(y - 6.0)), stroke=WHITE, sw=1.3, opacity=".7")
    return g


def thread_spool(S, x, y):
    """Une bobine de fil (celle de l'Atelier, fil brique) et son aiguille piquée dedans : (x, y) au milieu de la base."""
    fw, cw, ry, th, H = 8.0, 5.6, 2.8, 2.4, 18.0   # flasques (demi-largeur), fil (demi-largeur), ovale, épaisseur, hauteur
    wood = tint(WOOD, 0.2)
    g = contact(x + 2.6, y + 0.3, 10.5, 2.2, 0.3)

    def flange(yb):
        """Une flasque de bois : sa tranche, puis son dessus."""
        d = "M%s %s L%s %s A%s %s 0 0 0 %s %s L%s %s" % (N(x - fw), N(yb - th), N(x - fw), N(yb), N(fw), N(ry), N(x + fw), N(yb), N(x + fw), N(yb - th))
        return path(d + " Z", fill=shade(wood, 0.22), stroke=INK, sw=1.3) + ellipse(x, yb - th, fw, ry, fill=wood, stroke=INK, sw=1.3)
    g += flange(y)
    # le fil enroulé, entre les deux flasques
    y0, y1 = y - H + th, y - th - 0.4
    core = "M%s %s L%s %s L%s %s L%s %s Z" % (N(x - cw), N(y0), N(x - cw), N(y1), N(x + cw), N(y1), N(x + cw), N(y0))
    turns = "".join(path("M%s %s Q%s %s %s %s" % (N(x - cw), N(y0 + 2.2 + 2.3 * k), N(x), N(y0 + 3.6 + 2.3 * k), N(x + cw), N(y0 + 2.2 + 2.3 * k)),
                         stroke=shade(BRICK, 0.35), sw=0.8, opacity=".75") for k in range(6))
    g += vol(S, core, BRICK, sw=1.4, dx=1.8, dy=1.0, t=0.26, extra=turns)
    g += flange(y - H + th)
    g += ellipse(x, y - H, 1.7, 0.8, fill=INK, opacity=".7")
    # l'aiguille, piquée de biais dans le fil, chas en haut ; le bout de fil qui pend devant
    nd = "M%s %s L%s %s" % (N(x - 1.5), N(y - 7.5), N(x + 5.6), N(y - H - 3.6))
    g += path(nd, stroke=INK, sw=2.6) + path(nd, stroke=STEEL, sw=1.1)
    g += path("M%s %s Q%s %s %s %s" % (N(x + 2.5), N(y - 9.0), N(x + 4.8), N(y - 4.5), N(x + 2.6), N(y - 1.0)), stroke=shade(BRICK, 0.1), sw=1.1)
    return g


def mended_vase(S, x, y):
    """Un petit vase recollé à l'or et sa marguerite : (x, y) au milieu de la base."""
    col = mix(GREEN, CREAM, 0.3)
    g = contact(x + 2.6, y + 0.4, 8.5, 2.0, 0.3)
    # la tige et la fleur (derrière le col)
    g += path("M%s %s Q%s %s %s %s" % (N(x), N(y - 18.0), N(x - 1.0), N(y - 26.0), N(x + 1.5), N(y - 33.0)), stroke=INK, sw=2.6) + path(
        "M%s %s Q%s %s %s %s" % (N(x), N(y - 18.0), N(x - 1.0), N(y - 26.0), N(x + 1.5), N(y - 33.0)), stroke="#86ad7c", sw=1.2)
    g += at(path("M0 0 q5 -3 8 1 q-5 3 -8 -1 Z", fill="#9cbb96", stroke=INK, sw=1.0), x - 0.5, y - 25.0, 1.0, rot=-30)
    g += daisy(x + 1.6, y - 35.0, 6.2, petal=WHITE, heart=OCRE)
    body = blob([(x - 2.6, y - 18.5), (x - 3.0, y - 15.5), (x - 7.4, y - 9.0), (x - 6.6, y - 1.6), (x - 3.6, y), (x + 3.6, y), (x + 6.6, y - 1.6),
                 (x + 7.4, y - 9.0), (x + 3.0, y - 15.5), (x + 2.6, y - 18.5)])
    seams = gold_seam("M%s %s l2.4 3.2 l-2.4 3.0 l2.0 3.6" % (N(x - 1.0), N(y - 15.0)), 1.3)
    g += vol(S, body, col, sw=1.6, dx=2.2, dy=1.8, t=0.22, extra=seams)
    g += ellipse(x, y - 18.5, 3.0, 1.2, fill=shade(col, 0.3), stroke=INK, sw=1.2)
    return g


def atelier_2(S, tier):
    """Le coin de l'Atelier sur le plateau, entre la fiche de l'âme et la pile de papiers : le pot de colle de l'Atelier
    (palier 1), une tasse recollée à l'or sur sa soucoupe (2), la bobine de fil et son aiguille (3), un petit vase
    recollé et sa marguerite (4). Tout repose sur le plateau, au-dessus de son bord avant ; rien ne monte au-dessus de
    la jauge de l'âme (y 388 à droite de x 387)."""
    x, y = JAR
    g = ""
    if tier >= 3:
        g += thread_spool(S, 407.0, 412.0)
    if tier >= 4:
        g += mended_vase(S, 377.0, 413.0)
    g += glue_jar(S, x, y)
    if tier >= 2:
        g += mended_cup(S, 393.0, 426.5)
    return g


# ------------------------------------------------------------------ Amours, redessiné
LOVE_PIN = (232.0, 480.0)      # la punaise des lettres (le point d'où la marque grandit)


def heart_d(s=1.0):
    """Un cœur, (0, 0) en son milieu, 2·8 de large pour s = 1."""
    return ("M0 %s C%s %s %s %s %s %s C%s %s 0 %s 0 %s C0 %s %s %s %s %s C%s %s %s %s 0 %s Z" % (
        N(7.0 * s), N(-7.0 * s), N(2.0 * s), N(-9.0 * s), N(-3.0 * s), N(-5.6 * s), N(-6.6 * s), N(-3.0 * s), N(-7.6 * s), N(-5.2 * s),
        N(-3.6 * s), N(-5.2 * s), N(3.0 * s), N(-7.6 * s), N(5.6 * s), N(-6.6 * s), N(9.0 * s), N(-3.0 * s), N(7.0 * s), N(2.0 * s), N(7.0 * s)))


def pushpin(x, y, col=BRICK):
    """Une punaise vue de face : sa tête ronde, son ombre sur le bois."""
    return (circle(x + 1.0, y + 1.4, 3.4, fill=SHADOW, opacity=".3", filter="url(#soft1)")
            + circle(x, y, 3.3, fill=col, stroke=INK, sw=1.3) + circle(x - 1.0, y - 1.0, 1.0, fill=WHITE, opacity=".85"))


def envelope(S, x, y, w, h, col, rot=0.0, seal=False):
    """Une enveloppe vue de dos (rabat en pointe), (x, y) en son milieu ; `seal` : un cachet de cire en cœur."""
    e = rect(-w / 2 + 2.4, -h / 2 + 2.8, w, h, r=1.8, fill=SHADOW, opacity=".24", filter="url(#soft1)")
    flap = path("M%s %s L0 %s L%s %s" % (N(-w / 2 + 0.6), N(-h / 2 + 0.6), N(h * 0.12), N(w / 2 - 0.6), N(-h / 2 + 0.6)), fill=shade(col, 0.07), stroke=INK, sw=1.3)
    flap += path("M%s %s L%s %s M%s %s L%s %s" % (N(-w / 2), N(h / 2), N(-w * 0.12), N(h * 0.02), N(w / 2), N(h / 2), N(w * 0.12), N(h * 0.02)), stroke=INK, sw=0.9, opacity=".45")
    e += vol(S, rr_d(-w / 2, -h / 2, w, h, 1.8), col, sw=1.8, dx=2.2, dy=1.8, t=0.16, extra=flap)
    if seal:
        e += at(path(heart_d(), fill=BRICK, stroke=INK, sw=1.2), 0, h * 0.12 + 0.5, 0.78)
        e += circle(-1.6, h * 0.12 - 1.4, 0.9, fill=WHITE, opacity=".7")
    return at(e, x, y, 1.0, rot=rot)


def rose(S, x, y, s=1.0, rot=0.0):
    """Une rose rouge, (x, y) au bas de la tige, la fleur en haut ; deux feuilles."""
    g = path("M0 0 Q-1.5 -12 0 -24", stroke=INK, sw=3.0) + path("M0 0 Q-1.5 -12 0 -24", stroke="#86ad7c", sw=1.4)
    g += at(path("M0 0 q6 -3 9 1 q-6 3 -9 -1 Z", fill="#9cbb96", stroke=INK, sw=1.0), -0.6, -10.0, 1.0, rot=-24)
    g += at(path("M0 0 q-6 -3 -9 1 q6 3 9 -1 Z", fill="#9cbb96", stroke=INK, sw=1.0), -0.9, -15.5, 1.0, rot=20)
    # le calice, puis la fleur : un bouton ouvert, ses pétales enroulés
    g += path("M-3.4 -24.5 L0 -21.5 L3.4 -24.5", stroke="#86ad7c", sw=1.6)
    bud = "M-5.6 -27.5 Q-6.4 -33.5 -2.6 -35.5 Q0 -37.2 2.6 -35.5 Q6.4 -33.5 5.6 -27.5 Q3.6 -23.6 0 -23.6 Q-3.6 -23.6 -5.6 -27.5 Z"
    g += vol(S, bud, ROSE, sw=1.4, dx=1.6, dy=1.3, t=0.25)
    g += path("M-3.4 -30.5 Q0 -27.0 3.4 -30.5", stroke=shade(ROSE, 0.45), sw=1.0)
    g += path("M-1.6 -33.8 Q1.6 -34.6 2.2 -31.2", stroke=shade(ROSE, 0.45), sw=1.0)
    return at(g, x, y, s, rot=rot)


def amours_2(S, tier):
    """Une lettre d'amour punaisée sur la façade, son cachet de cire en cœur (palier 1) ; puis deux lettres de plus,
    en éventail sous la même punaise (2) ; une rose rouge glissée contre elles (3) ; un grand cœur de papier à liseré
    de dentelle, punaisé au-dessus (4)."""
    px, py = LOVE_PIN
    cx, cy = px, py + 16.0             # milieu de la lettre du dessus
    g = ""
    if tier >= 4:
        hx, hy = 199.0, 472.0
        g += at(path(heart_d(1.9), fill=SHADOW, opacity=".24", filter="url(#soft1)"), hx + 2.4, hy + 2.8, 1.0, rot=-10)
        g += at(path(heart_d(1.9), fill=WHITE, stroke=INK, sw=1.3, stroke_dasharray="1.7 1.3"), hx, hy, 1.0, rot=-10)
        g += at(vol(S, heart_d(1.5), ROSE, sw=1.3, dx=1.6, dy=1.4, t=0.22), hx, hy, 1.0, rot=-10)
        g += pushpin(hx - 1.5, hy - 7.5, OCRE)
    if tier >= 2:
        g += envelope(S, cx + 9.0, cy + 5.0, 42.0, 28.0, tint(LILAC, 0.45), rot=10.0)
        g += envelope(S, cx - 9.0, cy + 6.0, 42.0, 28.0, CREAM, rot=-11.0)
    g += envelope(S, cx, cy, 44.0, 29.0, tint(PINK, 0.42), rot=-3.0, seal=True)
    g += pushpin(px, py)
    if tier >= 3:
        g += rose(S, 216.0, 536.0, 1.15, rot=-36.0)
    return g


# ------------------------------------------------------------------ export
# étage (indice du jeu), nom, fonction, plan (« fond » : au mur, derrière l'âme ; « devant » : sur le guichet), ancre de
# l'arrivée (le point d'où la marque grandit quand elle apparaît), paliers
# Les paliers sont PAR ÉTAGE (niveaux où la marque apparaît, puis grandit trois fois) : dans une première vie, le Tri
# monte au niveau 60 à 118 selon la façon de jouer, les Amours à 16 à 28, la Direction ouvre tout à la fin. Réglés sur
# douze parties simulées (10 déc. 2026) pour que chaque marque grandisse à des moments espacés et soit complète à la
# première réincarnation, quelle que soit la façon de jouer (sauf la Direction, qui ouvre trop tard), avec quelques
# niveaux de marge sous le plus petit niveau mesuré.
# Les trois marques du guichet (aimant, coin de l'Atelier, lettres) : redessinées le 11 déc. 2026 (« 2 », par défaut) ;
# DESK404_MARQUES=1 à l'export rend les premiers dessins (et leurs ancres).
MARQUES = os.environ.get("DESK404_MARQUES", "2")
if MARQUES == "1":
    tri, atelier, amours = tri_1, atelier_1, amours_1
    TRI_ANCHOR, ATELIER_ANCHOR, AMOURS_ANCHOR = (128.0, 456.0), (381.0, 424.0), (231.0, 485.5)
    GLUE_GLOW = ((381.0, 408.0), 46.0)      # la lueur de nuit de la colle astrale : centre, rayon
else:
    tri, atelier, amours = tri_2, atelier_2, amours_2
    TRI_ANCHOR, ATELIER_ANCHOR, AMOURS_ANCHOR = TRI_NAIL, JAR, LOVE_PIN
    GLUE_GLOW = ((JAR[0], JAR[1] - 10.0), 34.0)
MARKS = (
    (1, "tri", tri, "devant", TRI_ANCHOR, (1, 15, 35, 55)),
    (2, "atelier", atelier, "devant", ATELIER_ANCHOR, (1, 15, 30, 50)),
    (3, "tubes", tubes, "fond", (880.0, 57.0), (1, 10, 25, 40)),
    (4, "archives", archives, "fond", (732.0, 108.0), (1, 10, 20, 35)),
    (5, "reves", reves, "fond", MOBILE_PIVOT, (1, 8, 16, 28)),
    (6, "amours", amours, "devant", AMOURS_ANCHOR, (1, 5, 10, 15)),
    (7, "direction", direction, "fond", (579.0, 34.0), (1, 3, 6, 10)),
)
NT = 4      # dessins par marque
SEEDS = {"tri": 7100, "atelier": 7200, "tubes": 7300, "archives": 7400, "reves": 7500, "amours": 7600, "direction": 7700}
CORNER_SEEDS = {"coin_tubes": 7800, "coin_accueil": 7810, "coin_atelier": 7820, "coin_reves": 7830, "coin_amours": 7840,
                "coin_direction": 7850, "coin_archives": 7860, "coin_tri": 7870}


def render(fn, w=ed.W, h=ed.H, oy=0.0):
    S = Svg(w, h, bg="none")
    S.add(at(fn(S), 0, oy))
    return ed.rasterize(S.tostring(K))


def export():
    os.makedirs(OUT, exist_ok=True)
    table = {}
    PAD = 20.0      # marge en haut de la toile : le mobile et les tubes touchent le plafond
    for idx, name, fn, plane, anchor, tiers in MARKS:
        rects = []
        for t in range(1, NT + 1):
            im = render(lambda S, t=t: fn(S, t), ed.W, ed.H + 40, PAD)
            bb = ed.bbox(im)
            box = ed.snap(bb)
            crop = ed.grain(im.crop(box), SEEDS[name] + t)
            crop.save(os.path.join(OUT, "%s_%d.png" % (name, t)), optimize=True)
            rects.append((box[0] / K, box[1] / K - PAD, (box[2] - box[0]) / K, (box[3] - box[1]) / K))
        table[name] = dict(index=idx, plane=plane, anchor=anchor, rects=rects, tiers=tiers)
    # les décos du coin de la pièce (coin_attente.py) : une image par palier, sur une toile de 1280 px
    import coin_attente as ca
    corner = {}
    for m in ca.MARKS_COIN:
        rects = []
        for t in range(1, len(m["tiers"]) + 1):
            im = render(lambda S, t=t, m=m: ca.clip_corner(S, m["fn"](S, t)), int(ca.W), ed.H + 40, PAD)
            box = ed.snap(ed.bbox(im))
            if box[0] < ca.X0 * K:
                sys.exit("marques_etages : %s déborde à gauche du coin (x %s)." % (m["name"], box[0] / K))
            ed.grain(im.crop(box), CORNER_SEEDS[m["name"]] + t).save(os.path.join(OUT, "%s_%d.png" % (m["name"], t)), optimize=True)
            rects.append((box[0] / K, box[1] / K - PAD, (box[2] - box[0]) / K, (box[3] - box[1]) / K))
        corner[m["name"]] = rects
    # ce qui passe devant la capsule du second tube (paliers 2 à 4)
    fronts = []
    for t in range(2, NT + 1):
        im = render(lambda S, t=t: tubes(S, t, "devant"), ed.W, ed.H + 40, PAD)
        box = ed.snap(ed.bbox(im))
        ed.grain(im.crop(box), 7350 + t).save(os.path.join(OUT, "tubes_devant_%d.png" % t), optimize=True)
        fronts.append((box[0] / K, box[1] / K - PAD, (box[2] - box[0]) / K, (box[3] - box[1]) / K))
    # la capsule qui passe
    im = render(lambda S: at(capsule(S), 30, 30), 60, 60)
    box = ed.snap(ed.bbox(im))
    ed.grain(im.crop(box), 7390).save(os.path.join(OUT, "capsule_passe.png"), optimize=True)
    cap = ((box[2] - box[0]) / K, (box[3] - box[1]) / K)
    L = ["class_name FloorMarksData", "extends RefCounted",
         "## GÉNÉRÉ par `dev/styles/v3_src/marques_etages.py` : ne pas modifier à la main, relancer l'export.",
         "## Les marques des étages dans la pièce du guichet (prototype du 10 déc. 2026) : une image par étage et par palier,",
         "## au double de la taille du jeu ; leur place dans la scène (pixels du jeu).", "",
         'const DIR := "res://art/decor/etages/"',
         "## Dessins par marque.",
         "const TIER_COUNT := %d" % NT,
         "## Par marque : étage (indice de Game.levels), plan (« fond » : au mur, derrière l'âme ; « devant » : sur le guichet),",
         "## ancre (le point d'où elle grandit à son arrivée), paliers (niveaux de l'étage où elle apparaît, puis grandit :",
         "## réglés par étage, sur des parties mesurées), place de l'image de chaque palier.",
         "const MARKS := {"]
    for name in [m[1] for m in MARKS]:
        e = table[name]
        L.append('\t"%s": {"index": %d, "plane": "%s", "anchor": Vector2(%s, %s), "tiers": [%s], "rects": [%s]},' % (
            name, e["index"], e["plane"], N(e["anchor"][0]), N(e["anchor"][1]), ", ".join(str(v) for v in e["tiers"]),
            ", ".join("Rect2(%s, %s, %s, %s)" % tuple(N(v) for v in r) for r in e["rects"])))
    L += ["}",
          "## Le guichet, où se posent les marques « devant » : le bord avant du dessus du plateau (ce qui est posé dessus",
          "## reste au-dessus) et la façade, sous le plateau jusqu'au tapis (ce qui y est accroché reste dedans).",
          "const DESK_EDGE := %s" % N(DESK_EDGE),
          "const FACADE := Rect2(%s, %s, %s, %s)" % (N(FACADE[0]), N(FACADE[1]), N(FACADE[2] - FACADE[0]), N(FACADE[3] - FACADE[1])),
          "## La capsule qui passe dans le second tube : taille de son image, hauteur du tube, trajet (x de départ, x d'arrivée).",
          "const CAPSULE_SIZE := Vector2(%s, %s)" % (N(cap[0]), N(cap[1])),
          "const CAPSULE_Y := %s" % N(TUBE_B_Y),
          "const CAPSULE_RUN := Vector2(900.0, %s)" % N(TUBE_B_X0 + 4),
          "## Ce qui passe devant la capsule du second tube (bagues, reflet, boîtier) : place de l'image aux paliers 2 à 4.",
          "const TUBES_FRONT := [%s]" % ", ".join("Rect2(%s, %s, %s, %s)" % tuple(N(v) for v in r) for r in fronts),
          "## Le mobile des Rêves se balance autour de ce point (son attache au plafond).",
          "const MOBILE_PIVOT := Vector2(%s, %s)" % (N(MOBILE_PIVOT[0]), N(MOBILE_PIVOT[1])),
          "## La bouche du premier tube : les capsules de remerciement en tombent.",
          "const MOUTH := Vector2(%s, %s)" % (N(MOUTH[0]), N(MOUTH[1])),
          "## Lueurs de nuit [centre, rayon, couleur] : la colle astrale, la lune du mobile.",
          'const GLOWS := {"atelier": [Vector2(%.1f, %.1f), %.1f, Color(0.76, 0.68, 0.95)], "reves": [Vector2(322.0, 62.0), 40.0, Color(1.0, 0.92, 0.66)]}' % (
              GLUE_GLOW[0][0], GLUE_GLOW[0][1], GLUE_GLOW[1]),
          "",
          "## Le coin de la pièce que découvre le registre replié (coin_attente.py, 11 déc. 2026) : à chaque étage acheté, une",
          "## déco de plus dans le coin d'attente (plan « coin », de x = 880 au bord droit). Par déco : étage, ancre, paliers,",
          "## place de l'image de chaque palier, et comment les stagiaires la posent : « nacelle » (au mur ou au plafond : `at`,",
          "## le milieu du dessus de la planche) ou « pied » (ils entrent par la droite, devant le paillasson : `at`, les pieds de",
          "## celui qui pose), tournés vers `face` (1 : la droite), leur geste (`pose`), combien ils sont (`crew`). Du fond vers",
          "## l'avant : le jeu les pose dans cet ordre, les unes sur les autres.",
          "const CORNER := {"]
    for m in ca.MARKS_COIN:
        L.append('\t"%s": {"index": %d, "plane": "coin", "anchor": Vector2(%s, %s), "tiers": [%s], "rects": [%s], "show": "%s", '
                 '"at": Vector2(%s, %s), "face": %s, "pose": "%s", "crew": %d},' % (
                     m["name"], m["index"], N(m["anchor"][0]), N(m["anchor"][1]), ", ".join(str(v) for v in m["tiers"]),
                     ", ".join("Rect2(%s, %s, %s, %s)" % tuple(N(v) for v in r) for r in corner[m["name"]]), m["show"],
                     N(m["at"][0]), N(m["at"][1]), "%.1f" % m["face"], m["pose"], m["crew"]))
    L += ["}",
          "## Lueurs de nuit des décos du coin [centre, rayon, couleur] : le voyant du distributeur, le coussin lune.",
          "const CORNER_GLOWS := {%s}" % ", ".join('"%s": [Vector2(%.1f, %.1f), %.1f, Color(%.2f, %.2f, %.2f)]' % (
              k, v[0][0], v[0][1], v[1], v[2][0], v[2][1], v[2][2]) for k, v in ca.GLOWS.items()),
          "## À pied, dans le coin : les stagiaires entrent et sortent par la droite (x), devant le paillasson, au-dessus de la",
          "## trappe (y) : on les voit en entier.",
          "const CORNER_DOOR := Vector2(%s, %s)" % (N(ca.DOOR_X), N(ca.LANE_Y)),
          ""]
    with open(DATA_GD, "w") as fh:
        fh.write("\n".join(L))
    print("marques : %d images dans %s ; table %s" % (len(MARKS) * NT + NT + sum(len(v) for v in corner.values()), OUT, DATA_GD))
    for k, e in table.items():
        print(" ", k, e["rects"])
    for k, r in corner.items():
        print(" ", k, r)


if __name__ == "__main__":
    export()
