# -*- coding: utf-8 -*-
"""Desk 404 · V3 — les accessoires des stagiaires : outils tenus à la main, carton, escabeau, nacelle et petits effets.

Même main que squelettes.py : cerne INK épais, aplat, ombre à droite et en bas (vol), un petit reflet clair.
Unités : celles de squelettes.py (2 unités = 1 px du jeu), y vers le bas. Chaque pièce est dessinée dans SON repère ;
le point (0, 0) est donné dans la docstring de chaque fonction : le jeu fait pivoter la pièce autour de lui.
Toutes les fonctions reçoivent S (le Svg du kit, nécessaire à vol) et renvoient une chaîne SVG.
"""
from kit import *
import squelettes as sq
import math

METAL = "#a29cb8"                # le métal : gris-violet, jamais noir
METAL_D = mix(METAL, SHADOW, 0.34)
KRAFT = tint(WOOD, 0.24)         # le carton des cartons du décor
PAILLE = mix(OCRE, CREAM, 0.12)  # la paille du balai
EAU = tint(BLUE, 0.42)           # l'eau : bleu passé
OW = 3.2                         # cerne des objets tenus (1,6 px en jeu)

BEC = (-35.0, 1.0)               # arrosoir : le bout du bec (le milieu de la pomme), depuis le poing
MARCHES = [-30, -60, -90, -120, -150]   # escabeau : le dessus des quatre marches puis de la tablette, depuis le sol


# ------------------------------------------------------------------ petites aides
def manche(S, y0, y1, w=5.0, col=WOOD, sw=3.0):
    """Un manche en bois vertical, de y0 (en haut) à y1 (en bas), centré sur x = 0, bouts arrondis."""
    d = rr_d(-w / 2.0, y0, w, y1 - y0, min(w / 2.0 - 0.2, 2.2))
    g = vol(S, d, col, sw=sw, dx=1.7, dy=1.3, t=0.27, soft=False)
    return g + line(-w / 2.0 + 1.4, y0 + 3.5, -w / 2.0 + 1.4, y1 - 5, stroke=tint(col, 0.5), sw=1.2, opacity=".8")


def _feuille(base, ang, ln, w):
    """Contour d'une plume : part de base, monte de ln dans la direction ang (0 = vers le haut, positif = vers la droite)."""
    P = [(0, 0), (w * 0.40, -ln * 0.22), (w * 0.52, -ln * 0.58), (w * 0.34, -ln * 0.88), (0, -ln),
         (-w * 0.34, -ln * 0.88), (-w * 0.52, -ln * 0.58), (-w * 0.40, -ln * 0.22)]
    out = []
    for p in P:
        x, y = rot_pt(p, ang)
        out.append((base[0] + x, base[1] + y))
    return out


# ------------------------------------------------------------------ outils tenus à la main
def p_marteau(S):
    """Le marteau de menuisier. (0, 0) = le poing. Manche de y = +8 à y = -30, tête au sommet, la table vers +x."""
    dm = "M-2.4 -31 L2.4 -31 L3.1 5.4 Q3.1 8 0 8 Q-3.1 8 -3.1 5.4 Z"
    g = vol(S, dm, WOOD, sw=3.0, dx=1.7, dy=1.3, t=0.27, soft=False)
    g += line(-1.2, -24, -1.6, 3.5, stroke=tint(WOOD, 0.5), sw=1.2, opacity=".8")
    # la tête : la table (à droite), le corps, la panne en coin (à gauche)
    T = [(11, -41), (11, -29), (6.6, -29), (5.4, -30.6), (-3.6, -30.6), (-11, -33.6), (-11, -36.4), (-3.6, -39.4),
         (5.4, -39.4), (6.6, -41)]
    ex = line(6.2, -42, 6.2, -28, stroke=METAL_D, sw=1.3, opacity=".7")
    g += vol(S, poly(T), METAL, sw=OW, dx=2.4, dy=2.4, t=0.30, extra=ex, soft=False)
    g += line(-3.2, -37.2, 3.4, -37.2, stroke=WHITE, sw=1.4, opacity=".7")
    g += line(8.2, -38.6, 8.2, -35.4, stroke=WHITE, sw=1.3, opacity=".6")
    return g


def p_plumeau(S):
    """Le plumeau. (0, 0) = le poing. Manche de y = +6 à y = -22, puis le toupet de plumes (24 × 28)."""
    base = (0.0, -20.5)
    rose = mix(BLUSH, CREAM, 0.22)
    P = [(-30, 20.5, 9.6, rose), (30, 20.5, 9.6, rose), (-17, 26.0, 9.8, CREAM), (17, 26.0, 9.8, CREAM),
         (0, 29.5, 9.6, OCRE)]
    o = f = ""
    for ang, ln, w, col in P:
        pts = _feuille(base, ang, ln, w)
        d = blob(pts)
        o += path(d, fill=INK, stroke=INK, sw=2 * OW)
        tip = pts[4]
        rib = line(base[0] + (tip[0] - base[0]) * 0.30, base[1] + (tip[1] - base[1]) * 0.30,
                   base[0] + (tip[0] - base[0]) * 0.80, base[1] + (tip[1] - base[1]) * 0.80,
                   stroke=mix(col, INK, 0.42), sw=1.2, opacity=".8")
        f += vol(S, d, col, sw=1.5, dx=1.9, dy=1.2, t=0.25, extra=rib, soft=False)
    g = manche(S, -22.5, 6, w=4.6) + o + f
    # la virole qui serre les plumes
    g += rect(-3.9, -24.6, 7.8, 5.2, r=1.4, fill=shade(BRICK, 0.24), stroke=INK, sw=2.6)
    g += rect(-3.9, -24.6, 5.6, 3.8, r=1.2, fill=BRICK)
    return g


def p_arrosoir(S):
    """L'arrosoir. (0, 0) = le poing, sur l'anse du dessus. Le corps pend dessous (30 × 24, de y = 11 à y = 35), le bec
    monte vers la gauche et finit par sa pomme : BEC est le milieu de la pomme."""
    # l'anse du dessus
    da = "M-10.5 12 C-10.5 -3.6 10.5 -3.6 10.5 12"
    g = tube(da, 3.2, shade(TEAL, 0.20), ow=2.7)
    g += path(da, stroke=tint(TEAL, 0.25), sw=1.3, transform="translate(-0.7 -0.7)")
    # le bec, de la panse à la pomme
    p0 = (-10.0, 28.0)
    ux, uy = BEC[0] - p0[0], BEC[1] - p0[1]
    ln = math.hypot(ux, uy)
    ux, uy = ux / ln, uy / ln
    nx, ny = -uy, ux                                # vers le haut et la droite
    p1 = (BEC[0] - ux * 7.6, BEC[1] - uy * 7.6)     # le col, sous la pomme
    c = (BEC[0] - ux * 2.0, BEC[1] - uy * 2.0)      # le milieu de la pomme
    bec = [(p0[0] + nx * 4.3, p0[1] + ny * 4.3), (p1[0] + nx * 2.3, p1[1] + ny * 2.3),
           (p1[0] - nx * 2.3, p1[1] - ny * 2.3), (p0[0] - nx * 4.3, p0[1] - ny * 4.3)]
    g += vol(S, poly(bec), TEAL, sw=OW, dx=1.8, dy=1.8, t=0.26, soft=False)
    cone = [(p1[0] + nx * 2.3, p1[1] + ny * 2.3), (c[0] + nx * 6.0, c[1] + ny * 6.0),
            (c[0] - nx * 6.0, c[1] - ny * 6.0), (p1[0] - nx * 2.3, p1[1] - ny * 2.3)]
    g += path(poly(cone), fill=shade(TEAL, 0.26), stroke=INK, sw=3.0)
    ang = math.degrees(math.atan2(uy, ux))
    g += ellipse(c[0], c[1], 2.3, 6.0, rot=ang, fill=tint(TEAL, 0.5), stroke=INK, sw=2.6)
    for k in (-3.0, 0.0, 3.0):
        g += circle(c[0] + nx * k - ux * 0.2, c[1] + ny * k - uy * 0.2, 0.75, fill=INK)
    # la panse
    d = "M-15 11 L15 11 L13.6 32.5 Q13.6 35 11 35 L-11 35 Q-13.6 35 -13.6 32.5 Z"
    ex = rect(-16, 26.6, 32, 3.2, fill=tint(TEAL, 0.32), opacity=".85")
    ex += ellipse(-8.6, 18.8, 1.7, 4.4, rot=6, fill=WHITE, opacity=".5")
    g += vol(S, d, TEAL, sw=3.4, dx=4.5, dy=3.5, t=0.26, extra=ex)
    # l'ouverture : on voit l'eau
    g += path(ell_d(0, 10.6, 15.8, 3.5), fill=tint(BLUE, 0.30), stroke=INK, sw=3.0)
    g += path("M-8.5 9.6 Q0 7.6 8.5 9.6", stroke=WHITE, sw=1.5, opacity=".8")
    return g


def p_balai(S):
    """Le balai de paille. (0, 0) = le poing. Manche de y = -36 à y = +54, puis les brins (28 de large) jusqu'à y = +72."""
    g = manche(S, -36, 56, w=5.0)
    d = "M-5.6 52 L5.6 52 Q9.4 52.6 10.6 57.5 L14 69.6 Q14.4 72 12.2 72 L-12.2 72 Q-14.4 72 -14 69.6 L-10.6 57.5 Q-9.4 52.6 -5.6 52 Z"
    ex = ""
    for x in (-7.0, -2.4, 2.4, 7.0):
        ex += line(x * 0.62, 60.5, x * 1.22, 73, stroke=mix(PAILLE, INK, 0.36), sw=1.3, opacity=".85")
    ex += rect(-15, 56.2, 30, 3.4, fill=BRICK) + rect(-15, 59.0, 30, 1.0, fill=shade(BRICK, 0.3), opacity=".7")
    g += vol(S, d, PAILLE, sw=OW, dx=3.2, dy=2.2, t=0.26, extra=ex, soft=False)
    return g


def p_chiffon(S):
    """Le chiffon froissé (20 × 15). (0, 0) = le poing, au centre."""
    R = [(-10, -6.6), (-0.5, -5.6), (9.4, -7.5), (8.4, -0.4), (10, 6.6), (0.6, 5.8), (-9.2, 7.5), (-8.6, 0.6)]
    d = blob(R)
    bleu = tint(BLUE, 0.20)
    # deux rayures de torchon, puis le pli : un pan dans l'ombre
    ex = path("M3.6 -9 L4.6 9", stroke=bleu, sw=1.8) + path("M6.8 -9 L7.8 9", stroke=bleu, sw=1.8)
    ex += path("M-12 -8 L-6.4 -8 Q-2.6 -1 -5.6 9 L-12 9 Z", fill=shade(CREAM, 0.22), opacity=".75")
    g = vol(S, d, CREAM, sw=3.0, dx=2.6, dy=2.2, t=0.24, extra=ex, soft=False)
    g += path("M-5.8 -5.2 Q-3 -0.6 -5.2 5.2", stroke=mix(INK, CREAM, 0.2), sw=1.5)
    return g


# ------------------------------------------------------------------ carton, escabeau, nacelle, corde
def p_carton(S):
    """Le carton de déménagement fermé (46 × 34). (0, 0) = milieu du bas. On voit un peu du dessus (4,5 unités)."""
    scotch = tint(OCRE, 0.52)
    top = poly([(-23, -29.5), (-20, -34), (20, -34), (23, -29.5)])
    g = path(top, fill=tint(KRAFT, 0.34), stroke=INK, sw=3.4)
    g += path(poly([(-4.6, -29.5), (-4.0, -34), (4.0, -34), (4.6, -29.5)]), fill=tint(scotch, 0.35))
    g += line(-18.5, -34, 18.5, -34, stroke=INK, sw=3.4)
    ex = rect(-4.6, -31, 9.2, 13.4, fill=scotch)
    ex += line(-4.6, -31, -4.6, -17.6, stroke=mix(scotch, INK, 0.4), sw=1.1) + line(4.6, -31, 4.6, -17.6, stroke=mix(scotch, INK, 0.4), sw=1.1)
    ex += line(-4.6, -17.6, 4.6, -17.6, stroke=mix(scotch, INK, 0.4), sw=1.1)
    # l'étiquette crème
    ex += rect(8.4, -14.6, 10.4, 7.8, r=1.2, fill=CREAM, stroke=mix(INK, CREAM, 0.35), sw=1.2)
    ex += line(10.4, -11.8, 16.6, -11.8, stroke=mix(INK, CREAM, 0.4), sw=1.3)
    ex += line(10.4, -9.2, 14.6, -9.2, stroke=mix(INK, CREAM, 0.55), sw=1.2)
    g += vol(S, rr_d(-23, -29.5, 46, 29.5, 1.4), KRAFT, sw=3.4, dx=5, dy=4, t=0.26, extra=ex)
    return g


def p_escabeau(S):
    """L'escabeau en bois, de face. (0, 0) = milieu du bas, au sol. 150 de haut, 66 de large au sol, 34 en haut.
    Le dessus des marches et de la tablette est donné par MARCHES."""
    H, RW = 150.0, 6.6

    def xo(y):                                       # bord extérieur d'un montant de devant à la hauteur y
        return 33.0 + y * (33.0 - 15.4) / H

    fonce = shade(WOOD_D, 0.24)
    g = ""
    # derrière : les deux pieds arrière, plus sombres, puis le compas qui les retient aux montants
    for sg in (-1, 1):
        d = poly([(sg * 3.6, -146), (sg * 8.6, -146), (sg * 18.4, -8.5), (sg * 13.0, -8.5)])
        g += vol(S, d, fonce, sw=3.0, dx=1.5, dy=1.2, t=0.26, soft=False)
    for sg in (-1, 1):
        a, b = (sg * (xo(-79) - RW / 2.0), -79.0), (sg * 10.8, -69.5)
        g += tube("M%s L%s" % (pt(a), pt(b)), 2.3, METAL, ow=2.2)
        g += circle(b[0], b[1], 1.1, fill=METAL_D)
    # les quatre marches : le dessus (clair) et le chant
    for y in MARCHES[:4]:
        hw = xo(y) - 2.5
        g += rect(-hw, y, 2 * hw, 6.2, fill=shade(WOOD, 0.16), stroke=INK, sw=3.0)
        g += rect(-hw, y, 2 * hw, 2.7, fill=tint(WOOD, 0.34))
        g += rect(-hw, y, 2 * hw, 6.2, stroke=INK, sw=3.0)
    # devant : les deux montants
    for sg in (-1, 1):
        d = poly([(sg * xo(0), 0), (sg * (xo(0) - RW), 0), (sg * (xo(-147) - RW), -147), (sg * xo(-147), -147)])
        g += vol(S, d, WOOD, sw=OW, dx=1.9, dy=1.2, t=0.27, soft=False)
    # la tablette du sommet
    y = MARCHES[4]
    g += rect(-17, y, 34, 7.0, r=1.2, fill=shade(WOOD, 0.16), stroke=INK, sw=OW)
    g += rect(-17, y, 34, 3.0, r=1.0, fill=tint(WOOD, 0.34))
    g += rect(-17, y, 34, 7.0, r=1.2, stroke=INK, sw=OW)
    return g


def p_nacelle(S, w):
    """La nacelle : une planche d'échafaudage suspendue. (0, 0) = milieu du DESSUS de la planche. Largeur w, épaisseur 9.
    À chaque bout, en x = ±(w/2 - 9), un étrier de métal monte de 20 et finit par un anneau centré en y = -24."""
    hw = w / 2.0
    veines = ""
    n = int(w // 38)
    for i in range(n):
        x = -hw + 26 + i * (w - 52) / max(1, n - 1) if n > 1 else 0.0
        y = 3.4 if i % 2 == 0 else 6.2
        veines += line(x - 8, y, x + 8, y, stroke=shade(WOOD, 0.34), sw=1.2, opacity=".6")
    g = ""
    # les deux brins de l'étrier et l'anneau, derrière la planche
    for sg in (-1, 1):
        xc = sg * (hw - 9)
        g += tube("M%s 1 L%s -19.6 L%s 1" % (N(xc - 5.2), N(xc), N(xc + 5.2)), 2.5, METAL, ow=2.5, stroke_linejoin="miter")
        g += circle(xc, -24, 4.1, stroke=INK, sw=2.4 + 2 * 1.9) + circle(xc, -24, 4.1, stroke=METAL, sw=2.4)
        g += path("M%s -26.6 A4.1 4.1 0 0 1 %s -27.9" % (N(xc - 3.2), N(xc + 0.6)), stroke=WHITE, sw=1.1, opacity=".65")
    g += vol(S, rr_d(-hw, 0, w, 9, 1.8), WOOD, sw=3.4, dx=4, dy=3, t=0.27, extra=veines)
    # la bande de l'étrier, qui passe sous la planche
    for sg in (-1, 1):
        xc = sg * (hw - 9)
        g += vol(S, rr_d(xc - 6.6, -1.6, 13.2, 12.2, 1.6), METAL, sw=2.8, dx=2.2, dy=2.2, t=0.30, soft=False)
        g += circle(xc, 4.5, 1.2, fill=METAL_D)
    return g


def p_corde(S):
    """Un tronçon de corde vertical, de (0, 0) à (0, 128) : 5 d'épaisseur, torsadé au pas de 16. Les bouts sont coupés
    nets et le motif est périodique : on peut en empiler autant qu'on veut."""
    col = tint(OCRE, 0.58)
    cid = S.clip("M-2.5 0 L2.5 0 L2.5 128 L-2.5 128 Z")
    s = rect(-2.5, 0, 5, 128, fill=col) + rect(1.0, 0, 1.5, 128, fill=shade(col, 0.24))
    for k in range(8):
        y = 16.0 * k
        s += line(-3.5, y + 10.0, 3.5, y + 3.0, stroke=tint(col, 0.6), sw=2.2, stroke_linecap="butt", opacity=".8")
        s += line(-3.5, y + 12.4, 3.5, y + 5.4, stroke=mix(INK, OCRE, 0.38), sw=1.5, stroke_linecap="butt")
    g = group(s, clip_path="url(#%s)" % cid)
    for sg in (-1, 1):
        g += line(sg * 3.5, 0, sg * 3.5, 128, stroke=INK, sw=2.0, stroke_linecap="butt")
    return g


# ------------------------------------------------------------------ petits effets
def p_pouf(S):
    """Un petit nuage de poussière (32 × 24). (0, 0) = centre."""
    col = mix(CREAM, WHITE, 0.6)
    cerne = mix(INK, WHITE, 0.5)
    ombre = mix(col, LILAC, 0.34)
    L = [(-8.5, 3.2, 7.5), (-1.6, -3.8, 8.2), (8.3, 1.9, 7.7), (0.6, 6.3, 5.7)]
    o = "".join(circle(x, y, r + 0.8, fill=cerne) for x, y, r in L)
    f = "".join(circle(x, y, r - 0.8, fill=ombre, stroke=ombre, sw=1.6) for x, y, r in L)
    l = "".join(circle(x - 1.4, y - 1.4, r - 1.6, fill=col) for x, y, r in L)
    g = o + f + l
    g += path("M-4.4 5.6 Q-2.4 3.2 -4.2 0.6", stroke=ombre, sw=1.3) + path("M4.6 5.2 Q2.8 2.4 4.8 -0.4", stroke=ombre, sw=1.3)
    return g


def p_eclat(S):
    """Un éclat de propreté : une étoile à quatre branches fines (18 de haut, 14 de large). (0, 0) = centre."""
    def etoile(rx, ry, k):
        return "M0 %s Q%s %s %s 0 Q%s %s 0 %s Q%s %s %s 0 Q%s %s 0 %s Z" % (
            N(-ry), N(rx * k), N(-ry * k), N(rx), N(rx * k), N(ry * k), N(ry), N(-rx * k), N(ry * k), N(-rx),
            N(-rx * k), N(-ry * k), N(-ry))
    g = path(etoile(7.0, 9.0, 0.16), fill=CREAM, stroke=mix(INK, OCRE, 0.45), sw=1.4)
    g += path(etoile(3.0, 3.9, 0.30), fill=tint(OCRE, 0.55))
    g += circle(-0.6, -0.8, 0.9, fill=WHITE, opacity=".9")
    return g


def p_goutte(S):
    """Une goutte d'eau (7 × 10). (0, 0) = centre."""
    d = "M0 -5 C1.1 -2.6 3.5 -0.6 3.5 1.7 C3.5 3.7 1.9 5 0 5 C-1.9 5 -3.5 3.7 -3.5 1.7 C-3.5 -0.6 -1.1 -2.6 0 -5 Z"
    g = path(d, fill=shade(EAU, 0.14), stroke=INK, sw=1.6)
    g += path(d, fill=EAU, transform="translate(-0.5 -0.4) scale(0.80)")
    g += circle(-1.0, 1.5, 0.85, fill=WHITE, opacity=".9")
    return g


def p_avant_bras_nu(S=None):
    """L'avant-bras et la main d'un stagiaire, sans pinceau : le coude est en (0, 0), la main en (0, sq.L2)."""
    o = sq.Os().shaft((0, 0), (0, sq.L2), 5.6).knob((0, 0), 4.0)
    return o.svg() + sq.Os().knob((0, sq.L2), 4.9).svg()


ACCESSOIRES = [("marteau", p_marteau), ("plumeau", p_plumeau), ("arrosoir", p_arrosoir), ("balai", p_balai),
               ("chiffon", p_chiffon), ("carton", p_carton), ("escabeau", p_escabeau),
               ("nacelle_1", lambda S: p_nacelle(S, 110)), ("nacelle_2", lambda S: p_nacelle(S, 190)),
               ("nacelle_3", lambda S: p_nacelle(S, 270)), ("corde", p_corde), ("pouf", p_pouf), ("eclat", p_eclat),
               ("goutte", p_goutte), ("avant_bras_nu", p_avant_bras_nu)]
