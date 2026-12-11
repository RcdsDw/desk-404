# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — les 32 objets ordinaires qui manquaient à objets.py (avec ses 28, cela fait les 60 du jeu).

Même convention que objets.py : chaque fonction o_xxx(S) dessine un objet posé sur une étagère (x = 0 au centre,
y = 0 à la surface de la planche, l'objet monte vers les y négatifs, lumière en haut à gauche) et renvoie
O(nom, émotion, svg, demi-largeur). Le nom est EXACTEMENT celui du jeu (ItemsData.ITEMS[i]["name"]).
Chaque dessin tient dans une case de 128 x 128 (x de -64 à 64, y de -128 à 0).

OBJETS_B a la même forme que objets.OBJETS : [(émotion, [fonctions]), ...].
TOUS_B est la même chose à plat : [fonction, ...]."""
from kit import *
from objets import O, hl, BACK, STEEL, LEAF, LEAF_D, TERRA

BRASS = OCRE
RUST = "#b9785c"                       # fer rouillé
IRON = mix(SLATE, STEEL, 0.42)         # fer sombre, jamais noir
FELT = "#aaa3b6"                       # feutre gris (gris violacé, jamais neutre)
PINK = "#e89492"                       # le rose du ballon
SNOW = "#fbf7ee"


def flat(d, col, sw=2.2, **kw):
    """Aplat cerné, sans ombre : pour les petits éléments."""
    return path(d, fill=col, stroke=INK, sw=sw, **kw)


def cord(d, w, col, ow=2.2, **kw):
    """Cordon, ficelle, chaîne pleine : trait épais cerné."""
    return tube(d, w, col, INK, ow, **kw)


def beads(d, col, w=3.6, gap=8.5):
    """Chaînette : des perles le long d'un chemin (comme la chaîne de la montre à gousset)."""
    dash = "0.1 %s" % N(gap)
    return path(d, stroke=INK, sw=w + 2.9, stroke_dasharray=dash) + path(d, stroke=col, sw=w, stroke_dasharray=dash)


def heart_d(x, y, s=1.0):
    """Cœur dont la pointe est en (x, y), haut de 30 s environ."""
    return "M%s %s C%s %s %s %s %s %s C%s %s %s %s %s %s C%s %s %s %s %s %s C%s %s %s %s %s %s Z" % (
        N(x), N(y),
        N(x - 20 * s), N(y - 11 * s), N(x - 19 * s), N(y - 30 * s), N(x - 8 * s), N(y - 29 * s),
        N(x - 3 * s), N(y - 28.5 * s), N(x), N(y - 25 * s), N(x), N(y - 21 * s),
        N(x), N(y - 25 * s), N(x + 3 * s), N(y - 28.5 * s), N(x + 8 * s), N(y - 29 * s),
        N(x + 19 * s), N(y - 30 * s), N(x + 20 * s), N(y - 11 * s), N(x), N(y))


def capsule(x0, y0, x1, y1, r):
    """Barre à bouts ronds entre deux points (bras, manche, tige), en chemin pour vol()."""
    dx, dy = x1 - x0, y1 - y0
    l = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / l * r, dx / l * r
    return "M%s %s L%s %s A%s %s 0 0 0 %s %s L%s %s A%s %s 0 0 0 %s %s Z" % (
        N(x0 + nx), N(y0 + ny), N(x1 + nx), N(y1 + ny), N(r), N(r), N(x1 - nx), N(y1 - ny),
        N(x0 - nx), N(y0 - ny), N(r), N(r), N(x0 + nx), N(y0 + ny))


def suit(kind, x, y, s=1.0):
    """Enseigne de carte à jouer centrée en (x, y), haute de 20 s environ. Rouge brique ou ardoise, jamais noir."""
    if kind == "coeur":
        return path(heart_d(x, y + 9.5 * s, 0.66 * s), fill=BRICK)
    if kind == "carreau":
        return path("M%s %s L%s %s L%s %s L%s %s Z" % (N(x), N(y - 10.5 * s), N(x + 7.5 * s), N(y), N(x), N(y + 10.5 * s), N(x - 7.5 * s), N(y)), fill=BRICK)
    stem = "M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (
        N(x), N(y + 1 * s), N(x + 0.5 * s), N(y + 7 * s), N(x + 5 * s), N(y + 10.5 * s), N(x - 5 * s), N(y + 10.5 * s),
        N(x - 0.5 * s), N(y + 7 * s), N(x), N(y + 1 * s))
    if kind == "pique":
        d = "M%s %s C%s %s %s %s %s %s C%s %s %s %s %s %s C%s %s %s %s %s %s C%s %s %s %s %s %s Z" % (
            N(x), N(y - 10.5 * s),
            N(x + 12.5 * s), N(y - 1 * s), N(x + 12 * s), N(y + 7.5 * s), N(x + 5.5 * s), N(y + 7.5 * s),
            N(x + 2.5 * s), N(y + 7.5 * s), N(x + 0.5 * s), N(y + 5.5 * s), N(x), N(y + 3 * s),
            N(x - 0.5 * s), N(y + 5.5 * s), N(x - 2.5 * s), N(y + 7.5 * s), N(x - 5.5 * s), N(y + 7.5 * s),
            N(x - 12 * s), N(y + 7.5 * s), N(x - 12.5 * s), N(y - 1 * s), N(x), N(y - 10.5 * s))
        return path(d, fill=SLATE) + path(stem, fill=SLATE)
    if kind == "trefle":
        return (circle(x, y - 5 * s, 4.9 * s, fill=SLATE) + circle(x - 5.2 * s, y + 2.4 * s, 4.9 * s, fill=SLATE)
                + circle(x + 5.2 * s, y + 2.4 * s, 4.9 * s, fill=SLATE) + path(stem, fill=SLATE))
    return ""


# ============================================================ joie
def o_tire_bouchon(S):
    m = STEEL
    pts = []
    for i in range(41):                                   # la vis : une hélice qui se resserre vers la pointe
        t = i / 40.0
        pts.append((math.sin(t * math.pi * 4.5) * 10.5 * (1 - 0.55 * t), -45 + 41 * t))
    worm = spline(pts)
    g = path(worm, stroke=INK, sw=7.2) + path(worm, stroke=m, sw=3.2) + path(worm, stroke=WHITE, sw=1.1, opacity=".5")
    for sg in (-1, 1):                                    # les deux bras, écartés
        g += vol(S, capsule(sg * 11, -62, sg * 40, -97, 5.2), m, sw=2.6, dx=2, dy=2)
        g += vol(S, ell_d(sg * 42, -100, 8.5, 8.5), m, sw=2.6, dx=2.5, dy=2.5)
        g += hl("M%s -68 L%s -90" % (N(sg * 13 - 2.5), N(sg * 32 - 2.5)), 1.8, 0.6)
    g += vol(S, rr_d(-3.8, -108, 7.6, 40, 2), m, sw=2.4, dx=1.5, dy=1.5)
    g += "".join(line(-3, y, 3, y, stroke=INK, sw=1.4, opacity=".55") for y in (-101, -95, -89, -83))
    g += vol(S, "M-10 -54 L-15 -44 L15 -44 L10 -54 Z", m, sw=2.6, dx=2, dy=2)
    g += vol(S, rr_d(-14, -76, 28, 24, 7), m, sw=2.8, dx=4, dy=3)
    for sg in (-1, 1):
        g += circle(sg * 8.5, -64, 3.2, fill=tint(m, 0.5), stroke=INK, sw=1.8)
    g += vol(S, ring_d(0, -115, 13, 11.5, 6, 4.8), m, sw=2.6, dx=2.5, dy=2.5)
    g += hl("M-9 -70 L-9 -60", 2.4, 0.6) + path("M-9 -120 A10 9 0 0 1 2 -124", stroke=WHITE, sw=2, opacity=".7")
    return O("Tire-bouchon", "joie", rot(g, 5, 0, 0), 22)


def o_singe(S):
    fur, light = "#b58562", "#ecd2ad"
    tail = "M-18 -12 C-38 -2 -57 -8 -55 -24 C-54 -33 -44 -33 -45 -25"
    g = path(tail, stroke=INK, sw=9.4) + path(tail, stroke=fur, sw=4.6)
    g += path("M18 -30 L40 -23", stroke=INK, sw=7.4) + path("M18 -30 L40 -23", stroke=STEEL, sw=3)       # clé dans le dos
    g += vol(S, ring_d(48, -21, 9, 11.5, 4, 6), STEEL, sw=2.4, dx=2, dy=2)
    for sg in (-1, 1):
        g += vol(S, ell_d(sg * 16, -9, 15, 9, sg * 8), fur, sw=3, dx=3, dy=2.5) + ellipse(sg * 17.5, -8, 8.5, 4.8, rot=sg * 8, fill=light)
    vest = ""
    for sg in (-1, 1):
        vest += path("M%s -74 L%s -74 L%s -18 L%s -8 Z" % (N(sg * 34), N(sg * 5), N(sg * 12), N(sg * 34)), fill=BRICK)
        vest += line(sg * 5, -74, sg * 12, -18, stroke=INK, sw=2)
        vest += circle(sg * 13.5, -40, 2.2, fill=OCRE, stroke=INK, sw=1.2)
    belly = ellipse(0, -34, 13, 20, fill=light, opacity=".85")
    g += vol(S, ell_d(0, -38, 25, 31), fur, sw=3, dx=6, dy=5, extra=belly + vest)
    for sg in (-1, 1):
        g += vol(S, capsule(sg * 18, -57, sg * 37, -60, 6.2), fur, sw=2.8, dx=2, dy=2)
    for sg in (-1, 1):
        g += vol(S, ell_d(sg * 27, -95, 9.5, 10.5), fur, sw=3, dx=2.5, dy=2.5) + circle(sg * 27.5, -94.5, 4.8, fill=light)
    g += vol(S, ell_d(0, -92, 25, 22), fur, sw=3, dx=6, dy=5)
    g += path("M0 -105 C-11 -112 -21 -103 -17 -93 C-22 -83 -13 -73 0 -73 C13 -73 22 -83 17 -93 C21 -103 11 -112 0 -105 Z", fill=light)
    for sg in (-1, 1):
        g += circle(sg * 8, -96, 5.4, fill=WHITE, stroke=INK, sw=1.8) + circle(sg * 8, -96, 2.5, fill=INK) + circle(sg * 8 - 1, -97.2, 0.9, fill=WHITE)
    g += path("M-2.5 -88 L-1.5 -87 M2.5 -88 L1.5 -87", stroke=INK, sw=1.8)
    g += path("M-11 -84 Q0 -81 11 -84 Q0 -70 -11 -84 Z", fill=WHITE, stroke=INK, sw=1.8)
    g += path("M-4 -82.5 L-4 -77 M0 -82 L0 -76 M4 -82.5 L4 -77", stroke=INK, sw=1.1, opacity=".7")
    for sg in (-1, 1):                                    # les deux cymbales de laiton
        g += vol(S, ell_d(sg * 43, -62, 14, 21, sg * 9), BRASS, sw=2.8, dx=4, dy=3.5)
        g += ellipse(sg * 43, -62, 9, 14.5, rot=sg * 9, stroke=shade(BRASS, 0.4), sw=1.6, opacity=".7")
        g += ellipse(sg * 43, -62, 3.6, 5, rot=sg * 9, fill=tint(BRASS, 0.5), stroke=INK, sw=1.6)
        g += hl("M%s -74 Q%s -79 %s -80" % (N(sg * 43 - 9), N(sg * 43 - 6), N(sg * 43 - 1)), 2.2, 0.75)
    return O("Singe à cymbales", "joie", g, 46)


def o_sifflet(S):
    lace = "M-45 -36 C-60 -32 -64 -12 -50 -6 C-30 1 10 -7 30 -5 C48 -3 60 -12 55 -23 C51 -32 37 -30 35 -20 C33 -10 46 -6 60 -9"
    g = cord(lace, 3.8, BRICK, 2.2)
    g += circle(-45, -37, 6, stroke=INK, sw=6.4) + circle(-45, -37, 6, stroke=STEEL, sw=2.6)
    body = "M-14 -60 L50 -60 Q57 -60 57 -53 L57 -48 Q57 -41 50 -41 L13.9 -41 A30 30 0 1 1 -14 -60 Z"
    b = vol(S, body, BRASS, sw=3, dx=6, dy=5, extra=line(43, -64, 43, -38, stroke=shade(BRASS, 0.4), sw=2, opacity=".7"))
    b += rect(-3, -62.5, 15, 8, r=2, fill=mix(INK, BRASS, 0.3), stroke=INK, sw=2)
    b += circle(-14, -30, 13, fill=shade(BRASS, 0.55), stroke=INK, sw=2.2)
    b += circle(-10, -25.5, 6.8, fill=tint(WOOD, 0.4), stroke=INK, sw=1.8) + gloss(-12, -28, 1.8, 1.2, -30, 0.8)
    b += hl("M-38 -40 Q-35 -52 -24 -56", 2.6, 0.8) + hl("M20 -55 L37 -55", 2.2, 0.7)
    g += rot(b, -9, -14, -30)
    return O("Sifflet", "joie", g, 52)


def o_chapeau_fete(S):
    c = OCRE
    cone = "M-42 -9 C-31 -44 -14 -82 0 -103 Q9 -117 20 -113 Q29 -108 25 -96 C22 -84 31 -71 27 -57 C24 -46 36 -31 42 -9 Q0 8 -42 -9 Z"
    ex = path("M-42 -9 Q0 8 42 -9", stroke=BRICK, sw=13)
    for x, y, col, r in ((-22, -28, TEAL, 4.2), (-4, -44, CREAM, 3.6), (14, -26, BLUE, 4.2), (-10, -68, BRICK, 3.8), (8, -84, TEAL, 3.2),
                         (24, -44, CREAM, 3.4), (-26, -48, CREAM, 3), (4, -18, PINK, 3.6), (14, -62, CREAM, 3)):
        ex += circle(x, y, r, fill=col, stroke=INK, sw=1.2)
    ex += path(star5(-8, -22, 5.5), fill=WHITE, opacity=".9") + path(star5(18, -98, 4), fill=WHITE, opacity=".9")
    ex += path("M27 -57 Q16 -60 12 -52", stroke=shade(c, 0.45), sw=2, opacity=".7")           # le creux de la bosse
    g = path("M40 -10 C54 -18 64 -10 58 -4 C52 1 36 -3 26 -1", stroke=INK, sw=1.8)             # l'élastique
    g += vol(S, cone, c, sw=3, dx=7, dy=5, extra=ex)
    g += hl("M-27 -40 Q-16 -68 -5 -88", 3.4, 0.6)
    tuft = blob([(18, -112), (22, -122), (30, -121), (37, -116), (36, -107), (30, -101), (22, -103)])
    g += vol(S, tuft, CREAM, sw=2.4, dx=2.5, dy=2.5, t=0.2)
    g += path("M24 -116 l2 4 M30 -117 l0 5 M33 -111 l-3 3", stroke=shade(CREAM, 0.4), sw=1.3, opacity=".8")
    return O("Chapeau de fête", "joie", at(g, -9, 0), 44)


def o_marionnette(S):
    wood_l = tint(WOOD, 0.5)
    cx, cy = 0, -115
    strings = ""
    for x0, y0, x1, y1 in ((-40, cy, -35, -53), (40, cy, 35, -53), (-21, cy - 7.6, -9, -97), (21, cy + 7.6, 9, -97)):
        strings += line(x0, y0, x1, y1, stroke=INK, sw=1.3, opacity=".75")
    g = strings
    g += vol(S, capsule(-21, cy - 7.6, 21, cy + 7.6, 3.6), WOOD_D, sw=2.4, dx=1.5, dy=1.5)       # la croix de bois
    g += vol(S, capsule(-42, cy, 42, cy, 4), WOOD, sw=2.6, dx=2, dy=2)
    for sg, kx in ((-1, -8), (1, -5)):                    # les jambes pendent
        d = "M%s -36 Q%s -24 %s -9" % (N(sg * 6), N(sg * 6 + kx), N(sg * 9))
        g += path(d, stroke=INK, sw=11.4) + path(d, stroke=BLUE, sw=6.4)
        g += vol(S, ell_d(sg * 11.5, -5.5, 8.5, 5), WOOD_D, sw=2.4, dx=2, dy=1.5)
    for sg in (-1, 1):                                    # les bras, tenus par les fils
        d = "M%s -62 Q%s -47 %s -52" % (N(sg * 10), N(sg * 25), N(sg * 34))
        g += path(d, stroke=INK, sw=11) + path(d, stroke=BRICK, sw=6)
        g += circle(sg * 35, -52.5, 5, fill=wood_l, stroke=INK, sw=2.2)
    dots = "".join(circle(x, y, 2.2, fill=CREAM, opacity=".9") for x, y in ((-7, -54), (5, -47), (-3, -41), (9, -58), (10, -37), (-10, -36)))
    g += vol(S, "M-11 -67 Q0 -71 11 -67 L16 -35 Q0 -28 -16 -35 Z", BRICK, sw=2.8, dx=4, dy=3, extra=dots)
    g += flat("M-14 -66 Q-10 -59 -6 -65 Q-3 -58 0 -64 Q3 -58 6 -65 Q10 -59 14 -66 Q0 -74 -14 -66 Z", CREAM, 2)   # collerette
    g += vol(S, ell_d(0, -82, 15, 14.5), wood_l, sw=2.8, dx=4, dy=3.5)
    g += ellipse(-8.5, -79, 3.4, 2.4, fill=BLUSH, opacity=".8") + ellipse(8.5, -79, 3.4, 2.4, fill=BLUSH, opacity=".8")
    g += circle(-5.5, -84, 1.9, fill=INK) + circle(5.5, -84, 1.9, fill=INK) + circle(0, -80.5, 2.2, fill=BRICK)
    g += path("M-5 -76.5 Q0 -72.5 5 -76.5", stroke=INK, sw=1.8)
    hat = blob([(-17, -90), (-15, -100), (-4, -105), (10, -104), (19, -97), (17, -89), (4, -92), (-8, -91)])
    g += vol(S, hat, TEAL, sw=2.6, dx=3, dy=2.5) + circle(3, -105, 2.6, fill=TEAL, stroke=INK, sw=1.8)
    return O("Marionnette", "joie", g, 30)


def o_boule_neige(S):
    base = "M-30 -30 L30 -30 Q36 -30 38 -23 L42 -7 Q43 0 36 0 L-36 0 Q-43 0 -42 -7 L-38 -23 Q-36 -30 -30 -30 Z"
    g = vol(S, base, BRICK, sw=3, dx=5, dy=4, extra=path("M-44 -7 L44 -7", stroke=shade(BRICK, 0.3), sw=2, opacity=".6"))
    g += rect(-15, -22, 30, 11, r=3, fill=OCRE, stroke=INK, sw=1.8) + line(-9, -16.5, 9, -16.5, stroke=INK, sw=1.4, opacity=".6")
    sc = path("M-50 -47 Q-22 -58 0 -51 Q24 -45 50 -55 L50 -20 L-50 -20 Z", fill=SNOW)
    sc += path("M-50 -47 Q-22 -58 0 -51 Q24 -45 50 -55", stroke=shade(SNOW, 0.3), sw=1.6, opacity=".7")
    sc += rect(-13, -70, 24, 20, fill=tint(WOOD, 0.35), stroke=INK, sw=1.8)                    # le chalet
    sc += rect(-4, -62, 7, 12, fill=WOOD_D, stroke=INK, sw=1.4) + rect(4.5, -65, 4.5, 4.5, fill=OCRE, stroke=INK, sw=1.1)
    sc += path("M-19 -69 L-1 -88 L17 -69 Z", fill=BRICK, stroke=INK, sw=1.8)
    sc += path("M-19 -69 L-1 -88 L17 -69 L12.5 -70.5 L-1 -82 L-14.5 -70.5 Z", fill=SNOW, stroke=INK, sw=1.2)
    fir = "#7fae8c"
    sc += path("M28 -90 L36 -76 L32 -76 L39 -63 L34 -63 L40 -51 L16 -51 L22 -63 L17 -63 L24 -76 L20 -76 Z", fill=fir, stroke=INK, sw=1.6)   # le sapin
    sc += path("M22 -76 Q28 -72 34 -76 M19 -63 Q28 -58 37 -63", stroke=SNOW, sw=2.4)
    sc += circle(-28, -55, 7.5, fill=SNOW, stroke=INK, sw=1.6) + circle(-28, -66.5, 5.2, fill=SNOW, stroke=INK, sw=1.6)      # le bonhomme
    sc += circle(-30, -67.5, 0.9, fill=INK) + circle(-26.5, -67.5, 0.9, fill=INK) + path("M-28 -65.5 L-23.5 -64.5", stroke=BRICK, sw=1.8)
    for x, y, r in ((-24, -92, 2), (-8, -104, 1.7), (10, -98, 2.1), (26, -102, 1.6), (-34, -78, 1.6), (0, -94, 1.4), (-16, -82, 1.5),
                    (16, -110, 1.8), (36, -84, 1.5), (-6, -112, 1.4), (8, -78, 1.3), (-30, -100, 1.3), (30, -70, 1.3)):
        sc += circle(x, y, r, fill=WHITE)
    g += vol(S, ell_d(0, -74, 46, 46), tint(BLUE, 0.62), sw=3, dx=8, dy=7, t=0.2, extra=sc)
    g += hl("M-36 -90 Q-30 -108 -13 -115", 3.4, 0.85) + gloss(-33, -80, 2.4, 4, 15, 0.6)
    g += path("M30 -46 Q40 -56 43 -70", stroke=WHITE, sw=2.4, opacity=".45")
    g += path("M-31 -33 Q0 -24 31 -33", stroke=INK, sw=2.6)
    return O("Boule à neige", "joie", g, 44)


def o_moulin(S):
    cx, cy, R = -2.0, -80.0, 44.0
    g = vol(S, capsule(cx + 1, cy + 4, cx + 9, -3, 3), WOOD, sw=2.4, dx=1.5, dy=1.5)             # le bâton
    for k, col in enumerate((BLUE, PINK, OCRE, "#8dbb97")):
        a = math.radians(k * 90 + 20)
        T = (cx + R * math.cos(a), cy + R * math.sin(a))
        B = (cx + R * 0.72 * math.cos(a + math.radians(57)), cy + R * 0.72 * math.sin(a + math.radians(57)))
        K = (cx + R * 0.60 * math.cos(a - math.radians(27)), cy + R * 0.60 * math.sin(a - math.radians(27)))
        g += vol(S, "M%s %s L%s %s L%s %s Z" % (N(cx), N(cy), N(T[0]), N(T[1]), N(B[0]), N(B[1])), col, sw=2.6, dx=3, dy=3)
        g += flat("M%s %s Q%s %s %s %s Z" % (N(cx), N(cy), N(K[0]), N(K[1]), N(T[0]), N(T[1])), tint(col, 0.5), 2.4)    # le pli
    g += circle(cx, cy, 5, fill=OCRE, stroke=INK, sw=2.2) + gloss(cx - 1.5, cy - 1.5, 1.6, 1.1, -30, 0.85)
    return O("Moulin à vent en papier", "joie", g, 16)


def o_cartes(S):
    def card(ang, letter, kind, big=False):
        col = BRICK if kind in ("coeur", "carreau") else SLATE
        inner = text(-15.5, -70.5, letter, 13.5, "Special Elite", fill=col, anchor="middle") + suit(kind, -15.5, -62, 0.42)
        if big:
            inner += suit(kind, 0, -51, 1.55) + suit(kind, 15.5, -27, 0.42)
        return rot(vol(S, rr_d(-23, -86, 46, 70, 5), CREAM, sw=2.6, dx=3, dy=3, t=0.17) + inner, ang, 0, -2)
    g = card(-30, "R", "coeur") + card(-10, "D", "trefle") + card(10, "V", "carreau") + card(30, "A", "pique", True)
    return O("Cartes à jouer", "joie", g, 40)


# ============================================================ regret
def trou(cx, cy, rx, ry=None, n=12):
    """Sous-chemin d'un vrai trou (tourne à l'envers) : à ajouter au chemin d'une forme passée à vol()."""
    ry = rx if ry is None else ry
    return " " + blob(arc_pts(cx, cy, rx, ry, 0, 360.0 * (n - 1) / n, n - 1)[::-1])


def wedge(cx, cy, r, a0, a1):
    p0 = (cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0)))
    p1 = (cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1)))
    return "M%s %s L%s %s A%s %s 0 0 1 %s %s Z" % (N(cx), N(cy), N(p0[0]), N(p0[1]), N(r), N(r), N(p1[0]), N(p1[1]))


def o_disque(S):
    c, cx, cy, r = SLATE, 0.0, -57.0, 56.0
    ex = path(wedge(cx, cy, 70, 196, 232), fill=WHITE, opacity=".13") + path(wedge(cx, cy, 70, 16, 52), fill=WHITE, opacity=".10")
    ex += "".join(circle(cx, cy, rr, stroke=tint(c, 0.3), sw=1.2, opacity=".55") for rr in (25, 30.5, 36, 41.5, 47, 51.5))
    ex += path("M15 -70 L25 -82 L22 -85 L33 -97 L31 -100 L41 -110", stroke=tint(c, 0.8), sw=2.6)          # la rayure
    ex += path("M19 -68 L27 -78", stroke=tint(c, 0.6), sw=1.2, opacity=".8")
    g = vol(S, ell_d(cx, cy, r, r) + trou(cx, cy, 3), c, sw=3, dx=8, dy=7, extra=ex)
    lab = circle(cx, cy, 13.5, stroke=CREAM, sw=1.6, opacity=".8") + path("M-9 -51 L9 -51 M-6 -46.5 L6 -46.5", stroke=CREAM, sw=1.5, opacity=".8")
    g += vol(S, ell_d(cx, cy, 19, 19) + trou(cx, cy, 3), BLUE, sw=2.4, dx=3, dy=3, extra=lab)
    g += circle(cx, cy, 3, stroke=INK, sw=1.8)
    g += hl("M-45 -76 Q-38 -96 -19 -105", 3, 0.45)
    return O("Disque rayé", "regret", g, 40)


def o_billet_train(S):
    card = tint(OCRE, 0.5)
    d = rr_d(-54, -62, 108, 62, 5) + trou(35, -17, 5.2) + " M-22 0 L-17 -8 L-12 0 Z"
    ex = rect(-60, -66, 120, 17, fill=BLUE) + line(-60, -49, 60, -49, stroke=INK, sw=2)
    ex += line(0, -49, 0, 4, stroke=shade(card, 0.4), sw=1.8, opacity=".6", stroke_dasharray="1 5")           # plié en deux
    ex += text(-47, -52.5, "ALLER SIMPLE", 9.5, "Special Elite", fill=CREAM)
    loco = rect(-46, -36, 18, 11, r=2, fill=SLATE) + rect(-32, -43, 9, 18, r=1.5, fill=SLATE) + rect(-44, -42, 4.5, 7, fill=SLATE)
    loco += circle(-42, -23, 3.6, fill=SLATE) + circle(-33.5, -23, 3.6, fill=SLATE) + circle(-26, -23, 3.6, fill=SLATE)
    loco += path("M-42 -45 q-3 -4 1 -6", stroke=SLATE, sw=1.6)
    ex += loco + text(-14, -30, "DÉPART 8h", 12.5, "Special Elite", fill=INK)
    ex += line(-14, -22, 26, -22, stroke=INK, sw=1.5, opacity=".55") + line(-14, -15, 14, -15, stroke=INK, sw=1.5, opacity=".55")
    ex += line(-46, -8, -30, -8, stroke=INK, sw=1.5, opacity=".55")
    g = vol(S, d, card, sw=3, dx=5, dy=4, t=0.2, extra=ex)
    g += circle(35, -17, 5.2, stroke=INK, sw=2) + path("M-22 0 L-17 -8 L-12 0", stroke=INK, sw=2.4)
    return O("Billet de train", "regret", at(rot(g, -8, 0, -31), 0, -8), 52)


def o_bouquet(S):
    straw, tea, rose, mauve = "#d8cda4", "#c9a27e", "#d6b0a0", "#b08a70"
    def stem(d, w=2.4):
        return path(d, stroke=INK, sw=w + 2.6) + path(d, stroke=straw, sw=w)
    def head(x, y, r, col, a=0.0):
        pts = []
        for i in range(14):
            t = 2 * math.pi * i / 14 + a
            rr = r * (1.08 if i % 2 else 0.93)
            pts.append((x + math.cos(t) * rr, y + math.sin(t) * rr))
        h = vol(S, blob(pts), col, sw=2.4, dx=3, dy=3)
        h += path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s" % (
            N(x - r * 0.55), N(y + r * 0.1), N(x - r * 0.3), N(y - r * 0.6), N(x + r * 0.3), N(y - r * 0.3),
            N(x + r * 0.6), N(y + r * 0.2), N(x), N(y + r * 0.4), N(x - r * 0.25), N(y + r * 0.3), N(x - r * 0.05), N(y - r * 0.05)),
            stroke=shade(col, 0.5), sw=1.5, opacity=".7")
        return h
    g = ellipse(40, -3.5, 5.5, 2.6, rot=-12, fill=tea, stroke=INK, sw=1.6) + ellipse(-34, -3, 4.5, 2.4, rot=20, fill=rose, stroke=INK, sw=1.6)
    for x in (-13, -6, 1, 8, 14):
        g += stem("M%s -46 L%s -3" % (N(x * 0.3), N(x)))
    for x, y in ((-27, -112), (20, -118), (38, -92)):                      # brins secs
        g += path("M0 -46 L%s %s" % (N(x), N(y)), stroke=INK, sw=1.5, opacity=".8")
        for dx_, dy_ in ((0, 0), (-5, 5), (5, 3)):
            g += circle(x + dx_, y + dy_, 2.5, fill=CREAM, stroke=INK, sw=1.2)
    tops = ((-37, -84, 12, rose, 0.3), (-18, -104, 13.5, tea, 1.0), (7, -108, 13, rose, 0.5), (29, -100, 11.5, mauve, 0.0), (-6, -82, 12, mauve, 0.8), (17, -80, 12.5, tea, 0.2))
    for x, y, r, col, a in tops:
        g += stem("M0 -46 Q%s %s %s %s" % (N(x * 0.3), N((y - 46) / 2.0 - 6), N(x), N(y + r - 2)))
    g += stem("M2 -46 C16 -64 34 -76 46 -68 C52 -63 52 -57 50 -52")                      # celle qui penche
    g += leaf(-9, -56, 22, 8.5, -58, "#b9b08a", 2) + leaf(8, -58, 20, 8, 62, "#b9b08a", 2)
    for x, y, r, col, a in tops:
        g += head(x, y, r, col, a)
    g += head(50, -45, 10, rose, 0.6)
    rib = tint(BLUE, 0.5)
    g += vol(S, "M-4 -44 L-14 -17 L-7 -20 L-3 -13 L3 -42 Z", rib, sw=2.2, dx=2, dy=2) + vol(S, "M2 -44 L10 -19 L15 -25 L21 -22 L8 -46 Z", rib, sw=2.2, dx=2, dy=2)
    g += bow(0, -46, 0.72, rib, 2.2)
    return O("Bouquet séché", "regret", at(g, -5, 0), 30)


def o_gant(S):
    c = "#8fb39a"
    hand = ("M-30 -28 L-30 -91.5 Q-30 -98 -23.5 -98 Q-17 -98 -17 -91.5 L-17 -80 Q-16.2 -77.5 -15.5 -80 "
            "L-15.5 -108.5 Q-15.5 -115 -8.75 -115 Q-2 -115 -2 -108.5 L-2 -80 Q-1.2 -77.5 -0.5 -80 "
            "L-0.5 -115 Q-0.5 -122 6.5 -122 Q13.5 -122 13.5 -115 L13.5 -80 Q14.2 -77.5 15 -80 "
            "L15 -105.5 Q15 -112 21.75 -112 Q28.5 -112 28.5 -105.5 L28.5 -76 C29 -70 33 -70 37 -76 "
            "L43.5 -86 Q47.5 -92 53.5 -88 Q59 -83.5 55.5 -77 L41 -52 Q36 -44 30 -42 L30 -28 Z")
    kn = ""
    for i, (x, y) in enumerate(((-22, -70), (-10, -66), (4, -72), (16, -66), (-18, -54), (-4, -56), (10, -52), (22, -56), (-12, -42), (2, -40), (16, -40),
                                (-24, -86), (-9, -96), (6, -102), (21, -94), (44, -76), (-24, -40))):
        kn += path("M%s %s l3 4 l3 -4" % (N(x), N(y)), stroke=shade(c, 0.4), sw=1.4, opacity=".55")
    g = path("M24 -8 C36 -3 42 -12 36 -16 C32 -19 28 -14 32 -11", stroke=INK, sw=1.6)                   # un fil qui pend
    g += vol(S, hand, c, sw=3, dx=6, dy=5, extra=kn)
    ribs = "".join(line(x, -30, x, 0, stroke=shade(CREAM, 0.4), sw=1.8, opacity=".7") for x in range(-27, 32, 7))
    ribs += rect(-40, -19, 80, 6, fill=BRICK, opacity=".85")
    g += vol(S, rr_d(-33, -31, 66, 31, 6), CREAM, sw=3, dx=5, dy=4, t=0.2, extra=ribs)
    g += hl("M-25 -84 L-25 -44", 2.6, 0.45)
    return O("Gant dépareillé", "regret", at(rot(g, -5, 0, 0), -10, -4), 34)


def o_pipe(S):
    wood = "#a8745a"
    stem_pts = [(-16, -19), (-28, -21), (-39, -31), (-47, -48), (-54, -63), (-62, -71)]
    g = vol(S, taper_d(stem_pts, 12, 6.5), SLATE, sw=2.8, dx=2, dy=2.5)                                   # le tuyau, mordillé
    # les traces de dents, en travers du bout du tuyau (elles dépassaient à côté : avec le liseré, on lisait une fourche)
    g += path("M-60.1 -65.7 l3.4 -3.4 M-57.3 -62.9 l3.4 -3.4", stroke=tint(SLATE, 0.45), sw=1.5)
    g += vol(S, capsule(18, -17, -12, -19, 8), wood, sw=2.8, dx=2, dy=2.5)                                # la tige de bois
    g += vol(S, rr_d(-19, -29, 8, 19, 2.5), BRASS, sw=2.2, dx=1.5, dy=1.5)
    bowl = "M8 -60 Q5 -62 9 -64 L49 -64 Q53 -62 50 -60 Q55 -38 48 -19 Q42 -2 29 -2 Q16 -2 10 -19 Q3 -38 8 -60 Z"
    char = ellipse(29, -68, 32, 17, fill=SLATE, opacity=".55", filter="url(#soft6)")
    char += path("M16 -40 Q14 -27 19 -15 M41 -44 Q44 -30 39 -16", stroke=shade(wood, 0.45), sw=1.6, opacity=".55")
    g += vol(S, bowl, wood, sw=3, dx=6, dy=5, extra=char)
    g += ellipse(29, -63, 21.5, 6, fill=mix(wood, SLATE, 0.65), stroke=INK, sw=2.8)                       # le fourneau noirci
    g += ellipse(29.5, -62, 15, 3.6, fill=FELT)                                                           # la cendre froide
    g += "".join(circle(x, y, 1.1, fill=shade(FELT, 0.5)) for x, y in ((21, -62), (27, -60.8), (33, -63), (38, -61.6), (25, -63.2)))
    g += hl("M12 -50 Q9 -36 14 -22", 3, 0.5)
    return O("Pipe éteinte", "regret", at(g, 6, 0), 40)


def o_journal(S):
    pk = "#e6afad"
    g = vol(S, rr_d(-33, -106, 77, 106, 5), tint(OCRE, 0.3), sw=2.6, dx=3, dy=3)                          # la tranche dorée
    g += "".join(line(39, y, 42.5, y, stroke=shade(OCRE, 0.35), sw=1.1, opacity=".7") for y in range(-98, -6, 7))
    ex = rect(-44, -116, 17, 120, fill=shade(pk, 0.2)) + line(-27, -116, -27, 4, stroke=INK, sw=2)
    ex += "".join(line(-34, y, -34, y + 5, stroke=CREAM, sw=1.7) for y in range(-106, -6, 11))
    for x, y, a in ((-12, -97, -30), (21, -99, 40), (27, -24, 20), (-13, -18, -50), (6, -36, 0), (-17, -44, 30)):
        ex += leaf(x, y + 5, 9, 4.5, a + 150, "#a9c49a", 1.2) + daisy(x, y, 6.4, CREAM, OCRE)
    g += vol(S, rr_d(-40, -112, 76, 108, 6), pk, sw=3, dx=6, dy=5, extra=ex)
    g += rect(-15, -84, 40, 31, r=4, fill=CREAM, stroke=INK, sw=2) + path(heart_d(5, -62, 0.56), fill=BRICK, stroke=INK, sw=1.4)
    g += line(-6, -57.5, 16, -57.5, stroke=INK, sw=1.4, opacity=".6")
    g += vol(S, rr_d(19, -50, 26, 15, 3), BRASS, sw=2.4, dx=2.5, dy=2) + circle(25, -42.5, 1.7, fill=INK)        # le fermoir
    lock = path("M34.5 -27 L34.5 -34 A6 6 0 0 1 46.5 -34 L46.5 -27", stroke=INK, sw=6.4) + path("M34.5 -27 L34.5 -34 A6 6 0 0 1 46.5 -34 L46.5 -27", stroke=STEEL, sw=2.6)
    lock += vol(S, rr_d(30, -29, 21, 18, 4), BRASS, sw=2.4, dx=2.5, dy=2.5)
    lock += circle(40.5, -21.5, 2.4, fill=INK) + line(40.5, -21, 40.5, -16, stroke=INK, sw=2)
    g += lock + hl("M-22 -104 L-22 -70", 2.6, 0.4)
    return O("Journal intime à cadenas", "regret", at(rot(g, -4, 0, 0), -2, -3.5), 42)


def o_boite_chocolats(S):
    gold, paper = OCRE, "#cba27c"
    lid = vol(S, heart_d(0, 0, 2.7), gold, sw=3, dx=6, dy=5,
              extra=path("M-60 -70 L60 -34", stroke=BRICK, sw=11) + path("M-60 -70 L60 -34", stroke=tint(BRICK, 0.3), sw=2.5))
    lid += bow(4, -51, 0.95, BRICK, 2.4)
    g = at(lid, -13, -42, rot=-17)                                                                       # le couvercle, derrière
    g += vol(S, heart_d(8, -2, 2.75), gold, sw=3, dx=6, dy=5)
    inner = ""
    cups = ((-13, -58), (30, -58), (8, -45), (-4, -27), (21, -27), (8, -11))
    g += path(heart_d(8, -8, 2.25), fill=tint(gold, 0.6), stroke=INK, sw=2)
    for i, (x, y) in enumerate(cups):                                                                    # les alvéoles vides
        pts = []
        for k in range(14):
            a = 2 * math.pi * k / 14
            rr = 9.4 if k % 2 else 8.0
            pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
        g += path(poly(pts), fill=paper, stroke=INK, sw=1.6)
        for k in range(7):                                                                               # papier plissé
            a = 2 * math.pi * (k + 0.5) / 7
            g += line(x + math.cos(a) * 4.6, y + math.sin(a) * 4.6, x + math.cos(a) * 7.6, y + math.sin(a) * 7.6, stroke=shade(paper, 0.45), sw=1.1, opacity=".8")
        g += circle(x, y, 4.6, fill=tint(paper, 0.55), stroke=shade(paper, 0.45), sw=1.1)
        if i % 2 == 0:
            g += circle(x - 1.5, y + 1, 0.9, fill=shade(WOOD_D, 0.3)) + circle(x + 1.6, y - 0.6, 0.7, fill=shade(WOOD_D, 0.3))
    g += hl("M-27 -66 Q-22 -78 -10 -80", 2.8, 0.6)
    return O("Boîte de chocolats vide", "regret", at(g, 10, 0), 44)


def o_pantoufle(S):
    c = FELT
    sole = vol(S, rr_d(-59, -10, 119, 10, 4.5), WOOD_D, sw=2.8, dx=3, dy=2)
    upper = "M-57 -8 L-57 -30 Q-57 -45 -43 -45 L-18 -45 Q-7 -45 1 -53 Q15 -64 33 -59 Q54 -53 58 -31 Q60 -16 55 -8 Z"
    ex = path("M-50 -26 l6 3 M-44 -18 l7 2 M10 -22 l8 2 M20 -40 l7 3 M-6 -30 l7 2", stroke=shade(c, 0.4), sw=1.5, opacity=".6")
    ex += path("M-60 -14 L62 -14", stroke=shade(c, 0.35), sw=2, opacity=".6", stroke_dasharray="5 4")
    g = vol(S, upper, c, sw=3, dx=6, dy=5, extra=ex)
    g += ellipse(-26, -45, 23, 7.5, fill=shade(c, 0.6), stroke=INK, sw=2.4)                              # l'ouverture
    fl = "M-52 -46 Q-49 -54 -43 -50 Q-39 -57 -32 -52 Q-27 -58 -20 -52 Q-14 -57 -9 -51 Q-3 -54 -1 -47 Q-6 -40 -12 -43 Q-17 -37 -24 -41 Q-30 -36 -36 -41 Q-43 -37 -47 -42 Q-53 -41 -52 -46 Z"
    g += vol(S, fl + trou(-26, -46.5, 15, 3.4), CREAM, sw=2.2, dx=2, dy=2, t=0.2)
    hole = "M37 -37 L41 -46 L45 -42 L50 -47 L52 -41 L58 -40 L55 -34 L59 -29 L53 -27 L51 -21 L45 -25 L40 -22 L40 -29 L35 -31 Z"
    g += path(hole, fill=shade(c, 0.62), stroke=INK, sw=2.2, stroke_linejoin="round")                    # le trou de l'orteil
    g += path("M40 -32 Q46 -38 53 -33", stroke=CREAM, sw=2.2, opacity=".75")
    g += sole + hl("M-52 -34 L-52 -18", 2.6, 0.4)
    return O("Pantoufle trouée", "regret", g, 56)


# ============================================================ fierté
PEARL = "#f4ede2"


def o_epingle(S):
    # dessinée debout (pointe en bas), puis penchée : la lumière locale vient donc de la gauche
    g = vol(S, "M-1.1 -7 L-3.3 -106 L3.3 -106 L1.1 -7 Q0 0 -1.1 -7 Z", BRASS, sw=2.2, dx=1.8, dy=0.3)
    g += "".join(line(-3.2, y, 3.2, y - 3.5, stroke=shade(BRASS, 0.45), sw=1.2, opacity=".8") for y in range(-100, -74, 5))
    g += vol(S, rr_d(-6.5, -34, 13, 18, 3.5), BRASS, sw=2.2, dx=2.5, dy=0.5) + line(-5.5, -28, 5.5, -28, stroke=INK, sw=1.3, opacity=".6") + line(-5.5, -22, 5.5, -22, stroke=INK, sw=1.3, opacity=".6")
    g += vol(S, "M-5.5 -104 L5.5 -104 L10.5 -115 L-10.5 -115 Z", BRASS, sw=2.2, dx=2.5, dy=0.5)
    sheen = ellipse(6, -122, 10, 10, fill=PINK, opacity=".28", filter="url(#soft3)") + ellipse(-2, -117, 9, 5.5, fill=BLUE, opacity=".16", filter="url(#soft3)")
    g += vol(S, ell_d(0, -129, 16.5, 16.5), PEARL, sw=2.6, dx=6.5, dy=1, t=0.2, extra=sheen)
    g += gloss(-7, -133.5, 5, 3.3, 50, 0.95) + circle(6, -122, 1.6, fill=WHITE, opacity=".7")
    g = rot(g, 40, 0, 0)
    g += sparkle(60, -76, 6.5, WHITE) + sparkle(105, -103, 4, WHITE)
    return O("Épingle de cravate", "fierté", at(g, -50, -1), 16)


def o_ecusson(S):
    cloth = "#9bb38d"
    edge = rr_d(-41.5, -93.5, 83, 83, 9)
    ex = path(edge, stroke=BRICK, sw=8) + path(edge, stroke=shade(BRICK, 0.45), sw=8, stroke_dasharray="1.6 3.6", stroke_linecap="butt", opacity=".55")
    ex += "".join(path("M%s %s l3 4 l3 -4" % (N(x), N(y)), stroke=shade(cloth, 0.4), sw=1.3, opacity=".45")
                  for x, y in ((-28, -80), (-10, -84), (18, -82), (26, -66), (-30, -60), (-28, -38), (24, -44), (22, -24), (-8, -18)))
    g = vol(S, rr_d(-46, -98, 92, 92, 12), cloth, sw=3, dx=6, dy=5, extra=ex)
    g += vol(S, capsule(-17, -43, 17, -51, 4.2), WOOD_D, sw=1.8, dx=1.5, dy=1.5) + vol(S, capsule(-17, -51, 17, -43, 4.2), WOOD, sw=1.8, dx=1.5, dy=1.5)   # le feu de camp
    g += path("M0 -86 C9 -74 15 -66 9 -54 Q0 -45 -9 -54 C-15 -64 -5 -70 0 -86 Z", fill=OCRE, stroke=INK, sw=1.8)
    g += path("M0 -70 C5 -63 7 -59 4 -54 Q0 -50 -4 -54 C-7 -59 -3 -62 0 -70 Z", fill=tint(BRICK, 0.15))
    g += text(0, -22, "PRÊT", 13.5, "Special Elite", fill=CREAM, anchor="middle", letter_spacing="1.5")
    th = ""                                                                                              # trois fils de travers
    for d in ("M-49 -90 L-37 -99", "M40 -101 L49 -88", "M-50 -16 L-39 -5"):
        th += path(d, stroke=INK, sw=3.2) + path(d, stroke=CREAM, sw=1.4)
    loose = "M42 -8 C52 -2 60 -10 54 -16 C49 -21 45 -14 51 -11"
    th += path(loose, stroke=INK, sw=3.6) + path(loose, stroke=CREAM, sw=1.6)
    return O("Écusson de scout", "fierté", at(rot(g + th, -7, 0, -52), -2, -1), 44)


def o_epee(S):
    # dessinée debout (pointe en haut), puis couchée à 45 degrés : la lumière locale vient de la gauche
    g = vol(S, "M-4 -46 L-1.6 -164 Q0 -173 1.6 -164 L4 -46 Z", tint(STEEL, 0.2), sw=2.2, dx=2.2, dy=0, t=0.3)
    g += line(0, -160, 0, -50, stroke=shade(STEEL, 0.3), sw=1, opacity=".6")
    cup = "M-19 -42 Q-21 -61 0 -61 Q21 -61 19 -42 Q0 -35 -19 -42 Z"
    chis = path("M-12 -47 q3 -8 9 -3 M3 -52 q5 -5 9 2 M-5 -56 q4 -3 8 0", stroke=shade(BRASS, 0.45), sw=1.5, opacity=".8")
    g += vol(S, cup, BRASS, sw=2.6, dx=4, dy=0, extra=chis)                                              # la coquille ciselée
    g += ellipse(0, -42, 19, 4.6, fill=shade(BRASS, 0.34), stroke=INK, sw=2.2)
    wrap = "".join(line(-6, y, 6, y - 4, stroke=shade(BRASS, 0.5), sw=1.3, opacity=".8") for y in range(-36, -14, 5))
    g += vol(S, rr_d(-4.2, -42, 8.4, 27, 2.5), BRASS, sw=2.2, dx=2, dy=0, extra=wrap)
    g += vol(S, ell_d(0, -10, 6.4, 6.4), BRASS, sw=2.2, dx=2, dy=0)
    g += hl("M-1.2 -150 L-1.6 -70", 1.2, 0.8)
    return O("Épée de duelliste", "fierté", at(rot(g, 45, 0, 0), -61, 0), 14)


def o_monocle(S):
    cx, cy = -9.0, -47.0
    cordon = "M43 -47 C60 -52 68 -34 56 -27 C42 -19 36 -8 48 -4.5 C54 -3 59 -4 62 -9"
    g = cord(cordon, 2.2, SLATE, 1.7)
    g += circle(39, -47, 5, stroke=INK, sw=6) + circle(39, -47, 5, stroke=BRASS, sw=2.4)
    g += circle(cx, cy, 39, fill=tint(BLUE, 0.7), fill_opacity=".42")
    g += path("M-36 -60 Q-28 -76 -12 -80", stroke=WHITE, sw=4, opacity=".8") + path("M-2 -36 L13 -51 M7 -31 L18 -42", stroke=WHITE, sw=2.4, opacity=".55")
    g += vol(S, ring_d(cx, cy, 45, 45, 38, 38), BRASS, sw=2.8, dx=4, dy=3.5)
    g += path("M-45 -66 A40 40 0 0 1 -22 -87", stroke=tint(BRASS, 0.55), sw=2.6, opacity=".9")
    return O("Monocle", "fierté", g, 44)


def o_chevaliere(S):
    g = vol(S, ring_d(0, -40, 40, 39, 27.5, 28.5), BRASS, sw=3, dx=5, dy=4)
    g += path("M-33 -52 A35 34 0 0 1 -16 -71", stroke=tint(BRASS, 0.55), sw=2.6, opacity=".9")
    g += vol(S, "M-37 -88 Q-35 -64 -21 -57 L21 -57 Q35 -64 37 -88 Z", BRASS, sw=2.8, dx=4, dy=3)
    g += vol(S, ell_d(0, -92, 39, 24.5), BRASS, sw=3, dx=6, dy=4)                                       # le plateau gravé
    g += ellipse(0, -92, 31.5, 18.5, fill=tint(BRASS, 0.22), stroke=shade(BRASS, 0.5), sw=1.8)
    eng = shade(BRASS, 0.6)
    g += text(0.9, -83.8, "AB", 24, "Special Elite", fill=WHITE, anchor="middle", opacity=".5")
    g += text(0, -84.6, "AB", 24, "Special Elite", fill=eng, anchor="middle")
    g += hl("M-27 -103 Q-16 -111 -2 -112", 2.6, 0.7)
    return O("Chevalière", "fierté", rot(g, 7, 0, 0), 36)


def o_roman(S):
    pages = "".join(line(36, y, 41.5, y, stroke=shade(CREAM, 0.4), sw=1.1, opacity=".8") for y in range(-104, -4, 6))
    g = vol(S, rr_d(-30, -110, 73, 110, 3), CREAM, sw=2.6, dx=3, dy=3, t=0.2, extra=pages)             # le bloc de pages
    ex = rect(-44, -118, 12, 120, fill=shade(BLUE, 0.22)) + line(-32, -118, -32, 4, stroke=INK, sw=1.8, opacity=".7")
    ex += rect(-25, -100, 46, 8, r=2, fill=CREAM) + rect(-25, -87, 30, 4.4, r=2, fill=CREAM, opacity=".8")   # le nom, en gras
    ex += path(star5(-2, -62, 11.5), fill=CREAM, stroke=INK, sw=1.6)
    g += vol(S, rr_d(-38, -114, 72, 110, 4), BLUE, sw=3, dx=6, dy=5, extra=ex)
    g += vol(S, rr_d(-40.5, -42, 77, 23, 2), BRICK, sw=2.6, dx=4, dy=3)                                 # le bandeau
    g += text(-2, -26.6, "PREMIER ROMAN", 8.6, "Special Elite", fill=CREAM, anchor="middle")
    g += hl("M-27 -108 L-27 -52", 2.4, 0.4)
    return O("Premier roman", "fierté", at(rot(g, 4, 0, 0), 2, -3), 42)


def o_sceau(S):
    wax = BRICK
    # le tampon : un manche de bois court, une tête de laiton gravée
    st = vol(S, "M0 -104 C14 -104 18 -90 13 -78 C10 -70 7 -62 7 -47 L-7 -47 C-7 -62 -10 -70 -13 -78 C-18 -90 -14 -104 0 -104 Z", WOOD_D, sw=2.8, dx=4, dy=3.5)
    st += gloss(-7, -91, 3, 6, 20, 0.45)
    st += vol(S, rr_d(-11, -50, 22, 9.5, 3.5), BRASS, sw=2.6, dx=3, dy=2)
    st += vol(S, "M-8 -41 L8 -41 L12 -29 L-12 -29 Z", BRASS, sw=2.6, dx=3, dy=2)
    grooves = line(-24, -22, 24, -22, stroke=shade(BRASS, 0.45), sw=1.6, opacity=".7") + line(-24, -7, 24, -7, stroke=shade(BRASS, 0.45), sw=1.6, opacity=".7")
    st += vol(S, rr_d(-20, -30, 40, 30, 5), BRASS, sw=2.8, dx=5, dy=4, extra=grooves)
    st += hl("M-14 -24 L-14 -8", 2.6, 0.6)
    g = at(st, -33, 0, rot=-6)
    pts = []
    for i in range(16):                                                                                  # la goutte de cire, pressée
        a = 2 * math.pi * i / 16
        rr = 31 * (1.0 + (0.1, -0.05, 0.07, -0.08)[i % 4])
        pts.append((24 + math.cos(a) * rr, -36 + math.sin(a) * rr))
    g += vol(S, blob(pts), wax, sw=3, dx=6, dy=5)
    g += vol(S, ell_d(24, -36, 21, 21), shade(wax, 0.12), sw=2, dx=-3, dy=-3, t=0.0)
    g += circle(24, -36, 16.5, stroke=tint(wax, 0.35), sw=1.4, opacity=".8")
    g += text(24.7, -27.8, "B", 24, "Special Elite", fill=shade(wax, 0.5), anchor="middle") + text(24, -28.6, "B", 24, "Special Elite", fill=tint(wax, 0.35), anchor="middle")
    g += hl("M-2 -47 Q2 -59 12 -64", 2.6, 0.55)
    return O("Sceau de cire", "fierté", at(g, 1, -2.5), 54)


def lys(x, y, s=1.0):
    d = ("M0 -8 Q3.6 -2 0 4.5 Q-3.6 -2 0 -8 Z M-1.6 2.5 Q-7.5 0 -7 -5.5 Q-3 -4.5 -1.6 2.5 Z M1.6 2.5 Q7.5 0 7 -5.5 Q3 -4.5 1.6 2.5 Z "
         "M-4 3 L4 3 L4 5 L-4 5 Z M0 5 L2.6 8.5 L-2.6 8.5 Z")
    return at(path(d, fill=OCRE, stroke=INK, sw=1), x, y, s=s)


def o_blason(S):
    sh = "M-44 -124 L44 -124 L44 -76 Q44 -42 0 -22 Q-44 -42 -44 -76 Z"
    g = path(sh, fill=WOOD_D, stroke=INK, sw=3, transform="translate(4 4)")                               # la planche de bois
    ex = rect(-50, -130, 100, 28, fill=mix(BLUE, SLATE, 0.25))
    ex += rect(-50, -102, 50, 90, fill=BRICK) + rect(0, -102, 50, 90, fill=CREAM)
    ex += line(-50, -102, 50, -102, stroke=INK, sw=2) + line(0, -102, 0, -16, stroke=INK, sw=2)
    ex += path(sh, stroke=OCRE, sw=9)
    g += vol(S, sh, CREAM, sw=3, dx=6, dy=5, t=0.2, extra=ex)
    g += lys(-24, -113, 0.95) + lys(0, -113, 0.95) + lys(24, -113, 0.95)
    def limb(d):
        return path(d, stroke=INK, sw=5.6) + path(d, stroke=OCRE, sw=3)
    lion = limb("M-13 -58 C-4 -58 -3 -70 -8 -76 C-11 -80 -9 -85 -5 -85")                                # la queue, en S
    lion += path(ell_d(-5, -87, 3.4, 2.6, -30), fill=OCRE, stroke=INK, sw=1.3)
    lion += limb("M-17 -56 L-26 -47 L-31 -48") + limb("M-13 -57 L-12 -45 L-17 -43")                      # pattes arrière
    lion += path(ell_d(-19, -66, 7.6, 14, 24), fill=OCRE, stroke=INK, sw=1.6)
    lion += limb("M-24 -75 L-33 -80 L-35 -86") + limb("M-22 -69 L-32 -68 L-37 -72")                     # pattes avant, dressées
    mane = []
    for i in range(12):
        a = 2 * math.pi * i / 12
        rr = 9.6 if i % 2 else 7.6
        mane.append((-24 + math.cos(a) * rr, -86 + math.sin(a) * rr))
    lion += path(blob(mane), fill=shade(OCRE, 0.22), stroke=INK, sw=1.5)
    lion += circle(-26, -86, 5.4, fill=OCRE, stroke=INK, sw=1.4) + circle(-28, -87, 0.9, fill=INK) + path("M-31 -84.5 l-2 0.6", stroke=INK, sw=1.3)
    g += lion
    tw = SLATE
    tower = rect(11, -82, 22, 34, fill=tw, stroke=INK, sw=1.6)
    tower += "".join(rect(x, -90, 6.5, 9, fill=tw, stroke=INK, sw=1.6) for x in (9, 18.75, 28.5))
    tower += path("M18.5 -48 L18.5 -58 A3.5 3.5 0 0 1 25.5 -58 L25.5 -48 Z", fill=CREAM, stroke=INK, sw=1.3) + line(22, -74, 22, -68, stroke=CREAM, sw=2.2)
    g += tower
    g += hl("M-38 -118 L-38 -84", 2.4, 0.4)
    for sg in (-1, 1):                                                                                   # la devise
        g += path("M%s -22 L%s -27 L%s -17 L%s -8 L%s -6 Z" % (N(sg * 44), N(sg * 57), N(sg * 52), N(sg * 57), N(sg * 44)), fill=shade(OCRE, 0.3), stroke=INK, sw=2)
    g += vol(S, "M-47 -23 Q0 -19 47 -23 L47 -7 Q0 -3 -47 -7 Z", OCRE, sw=2.4, dx=3, dy=2.5)
    g += text(0, -9.6, "ERRARE · CDIV", 8.8, "Special Elite", fill=INK, anchor="middle")
    return O("Blason", "fierté", at(g, -2, 2), 50)


# ============================================================ espoir
HOPE = "#8dbb97"
EGG = "#a9c9dd"


def o_loterie(S):
    ex = rect(-40, -116, 80, 27, fill=HOPE) + line(-40, -89, 40, -89, stroke=INK, sw=2)
    ex += text(0, -95, "LOTO", 17, "Special Elite", fill=INK, anchor="middle", letter_spacing="2.5")
    ticked = ((0, 1), (0, 3), (1, 0), (2, 2), (2, 4), (3, 1))                                           # six numéros cochés
    for r in range(4):
        for c in range(5):
            x, y = -27.5 + c * 11.5, -83 + r * 11.5
            ex += rect(x, y, 9, 9, r=1.5, fill=WHITE, stroke=INK, sw=1.1)
            if (r, c) in ticked:
                ex += path("M%s %s l7 7 M%s %s l-7 7" % (N(x + 1), N(y + 1), N(x + 8), N(y + 1)), stroke=BRICK, sw=2.2)
    ex += rect(-27.5, -33, 55, 21, r=3, fill=STEEL, stroke=INK, sw=1.6)                                 # la zone à gratter
    ex += path("M-22 -17 L-14 -29 L-10 -18 L-2 -29 L2 -17 L9 -28", stroke=CREAM, sw=4.4) + path("M-21 -19 l5 -6 M-8 -21 l4 -5", stroke=shade(CREAM, 0.35), sw=1, opacity=".8")
    g = vol(S, rr_d(-34, -112, 68, 112, 4), CREAM, sw=3, dx=5, dy=4, t=0.2, extra=ex)
    g = rot(g, -6, 0, 0)
    g += vol(S, ell_d(44, -13, 12.5, 12.5), BRASS, sw=2.6, dx=3.5, dy=3) + circle(44, -13, 8.6, stroke=shade(BRASS, 0.45), sw=1.5)   # la pièce
    g += text(44, -8, "2", 14, "Special Elite", fill=shade(BRASS, 0.6), anchor="middle") + hl("M35 -18 Q37 -22 41 -23.5", 2, 0.75)
    return O("Billet de loterie", "espoir", at(g, -1, -4), 44)


def o_carte_tresor(S):
    parch = "#e9d7a8"
    pts = [(-58, -80), (-41, -84), (-23, -80), (-6, -85), (14, -81), (30, -85), (46, -80), (58, -83), (60, -66), (56, -50), (61, -34), (57, -18),
           (60, -3), (44, 0), (28, -4), (10, 0), (-8, -4), (-26, -1), (-42, -5), (-58, -1), (-61, -16), (-56, -30), (-60, -46), (-57, -62)]
    d = poly(pts)
    ex = path(d, stroke=mix(WOOD_D, SLATE, 0.5), sw=14, opacity=".72", filter="url(#soft3)")             # bords brûlés
    ex += "".join(line(x, -90, x, 6, stroke=shade(parch, 0.45), sw=1.4, opacity=".55") for x in (-30, 0, 30)) + line(-66, -42, 66, -42, stroke=shade(parch, 0.45), sw=1.4, opacity=".55")
    ex += path(blob([(-47, -60), (-37, -71), (-22, -69), (-12, -59), (-16, -47), (-30, -41), (-44, -47)]), fill="#b9cf9f", stroke=INK, sw=1.6)   # l'île
    ex += path("M-32 -52 L-30 -62 M-30 -62 q-6 -4 -9 1 M-30 -62 q5 -5 9 -1 M-30 -62 q-1 -6 -6 -7", stroke=INK, sw=1.5)
    ex += path("M-22 -55 l4 -6 l4 6", stroke=INK, sw=1.4)
    for x, y in ((-50, -24), (-34, -16), (-14, -22), (12, -14), (30, -70), (6, -68)):
        ex += path("M%s %s q3 -3.4 6 0 q3 3.4 6 0" % (N(x), N(y)), stroke=BLUE, sw=1.6)
    ex += path("M-20 -48 Q-8 -28 6 -42 Q18 -56 26 -40 Q30 -32 36 -27", stroke=INK, sw=2, stroke_dasharray="4 4.6", stroke_linecap="butt")
    ex += path("M35 -31 L49 -13 M49 -31 L35 -13", stroke=BRICK, sw=5)                                    # le grand X
    ex += circle(40, -62, 10.5, stroke=INK, sw=1.4) + path("M40 -76 L43 -65 L54 -62 L43 -59 L40 -48 L37 -59 L26 -62 L37 -65 Z", fill=parch, stroke=INK, sw=1.4)
    ex += path("M40 -76 L43 -65 L37 -65 Z", fill=BRICK)
    g = vol(S, d, parch, sw=2.8, dx=5, dy=4, t=0.2, extra=ex)
    g += path("M60 -3 L46 -14 L44 0 Z", fill=shade(parch, 0.3), stroke=INK, sw=2)                        # coin corné
    return O("Carte au trésor", "espoir", at(rot(g, -5, 0, -42), 0, -6), 56)


def o_fer(S):
    c = RUST
    outer = [(-46, -106), (-57, -76), (-54, -40), (-33, -10), (0, -1), (33, -10), (54, -40), (57, -76), (46, -106)]
    inner = [(29, -104), (35, -76), (32, -47), (19, -29), (0, -24), (-19, -29), (-32, -47), (-35, -76), (-29, -104)]
    holes = ((-44, -82), (-43, -56), (-30, -29), (0, -12.5), (30, -29), (43, -56), (44, -82))            # sept trous
    ex = path(spline(list(holes)), stroke=shade(c, 0.4), sw=2.2, opacity=".55")
    for x, y, rx, ry, col, op in ((-40, -100, 14, 12, IRON, 0.5), (40, -100, 14, 12, IRON, 0.5), (-38, -38, 10, 14, IRON, 0.3), (20, -12, 14, 7, IRON, 0.3),
                                  (-48, -66, 6, 10, OCRE, 0.45), (40, -42, 7, 9, OCRE, 0.4), (6, -8, 8, 4, OCRE, 0.4)):
        ex += ellipse(x, y, rx, ry, fill=col, opacity=N(op), filter="url(#soft3)")
    g = vol(S, blob(outer + inner), c, sw=3, dx=6, dy=5, extra=ex)
    for i, (x, y) in enumerate(holes):
        g += ellipse(x, y, 2.5, 3.3, rot=(0, 0, -40, 90, 40, 0, 0)[i], fill=mix(INK, c, 0.15))
    nail = "M43 -56 L55 -63 L60 -59"
    g += path(nail, stroke=INK, sw=5) + path(nail, stroke=STEEL, sw=2.2)                                 # un clou qui dépasse
    g += hl("M-51 -84 Q-52 -60 -47 -44", 2.6, 0.45)
    return O("Fer à cheval", "espoir", rot(g, -6, 0, -54), 40)


def o_etoile_papier(S):
    cx, cy, R, r2 = 0.0, -55.0, 50.0, 20.5
    P = []
    for i in range(10):
        a = math.radians(-90 + i * 36)
        rr = R if i % 2 == 0 else r2
        if i == 6:                                                                                       # la pointe un peu triste
            a += math.radians(11)
            rr *= 0.84
        P.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    ex = ""
    for i in range(10):
        q = P[(i + 1) % 10]
        if i % 2 == 1:
            ex += path("M%s %s L%s %s L%s %s Z" % (N(cx), N(cy), N(P[i][0]), N(P[i][1]), N(q[0]), N(q[1])), fill=shade(CREAM, 0.17))
    ex += "".join(line(-60, y, 60, y, stroke=BLUE, sw=1.1, opacity=".5") for y in range(-104, -6, 8))    # feuille de cahier
    ex += line(-17, -110, -17, 0, stroke=BRICK, sw=1.2, opacity=".55")
    ex += "".join(line(cx, cy, x, y, stroke=shade(CREAM, 0.45), sw=1.2, opacity=".7") for x, y in P)
    ex += path("M8 -47 q4 -3 8 0 q4 3 8 0 M10 -39 q4 -3 8 0", stroke=INK, sw=1.1, opacity=".4")           # le vœu, au crayon
    st = vol(S, poly(P), CREAM, sw=2.8, dx=5, dy=4, t=0.14, extra=ex)
    g = line(-7, -104, -2, -122, stroke=INK, sw=1.4)                                                     # suspendue à un fil
    g += rot(st, -8, cx, cy)
    g += circle(-2, -123, 4.2, fill=BRICK, stroke=INK, sw=1.8) + gloss(-3.2, -124.2, 1.3, 0.9, -30, 0.8)
    return O("Étoile en papier", "espoir", at(g, 2, 0), 30)


def o_mappemonde(S):
    cx, cy, r, ra = 2.0, -72.0, 41.0, 48.0
    def on(a, rad):
        return (cx + rad * math.cos(math.radians(a)), cy + rad * math.sin(math.radians(a)))
    p0, p1 = on(78, ra), on(300, ra)
    arc = "M%s %s A%s %s 0 1 1 %s %s" % (N(p0[0]), N(p0[1]), N(ra), N(ra), N(p1[0]), N(p1[1]))
    g = vol(S, "M-32 0 Q-33 -13 2 -14 Q37 -13 36 0 Z", WOOD, sw=2.8, dx=4, dy=3, extra=path("M-34 -5 Q2 -9 38 -5", stroke=shade(WOOD, 0.35), sw=1.6, opacity=".7"))
    g += vol(S, rr_d(-2.5, -27, 10, 15, 2.5), WOOD_D, sw=2.4, dx=2, dy=2)
    sea = mix(BLUE, WHITE, 0.14)
    land = "#93c28a"
    co = path(blob([(-26, -96), (-14, -101), (-7, -91), (-14, -81), (-9, -71), (-15, -58), (-22, -52), (-25, -64), (-20, -75), (-29, -85)]), fill=land, stroke=INK, sw=1.4)
    co += path(blob([(9, -99), (22, -101), (31, -91), (25, -83), (31, -70), (25, -56), (17, -50), (12, -62), (8, -75), (15, -85), (7, -91)]), fill=land, stroke=INK, sw=1.4)
    co += ellipse(-1, -47, 6, 3.4, fill=land, stroke=INK, sw=1.2) + ellipse(34, -52, 4, 6, fill=land, stroke=INK, sw=1.2)
    co += path("M-41 -72 Q2 -60 45 -72 M2 -113 Q-14 -72 2 -31", stroke=WHITE, sw=1.3, opacity=".4")
    g += vol(S, ell_d(cx, cy, r, r), sea, sw=3, dx=7, dy=6, extra=rot(co, 21, cx, cy))
    g += hl("M-27 -90 Q-21 -103 -8 -108", 3, 0.7)
    g += path(arc, stroke=INK, sw=8.6) + path(arc, stroke=BRASS, sw=4)                                   # l'axe en laiton
    for a in (293, 113):
        q0, q1 = on(a, r - 1), on(a, ra)
        g += line(q0[0], q0[1], q1[0], q1[1], stroke=INK, sw=4.6) + circle(q1[0], q1[1], 4.2, fill=BRASS, stroke=INK, sw=2)
    return O("Mappemonde", "espoir", at(g, 3, 0), 36)


def o_billet_avion(S):
    d = ("M-54 -54 L22 -54 A4 4 0 0 0 30 -54 L54 -54 Q59 -54 59 -49 L59 -5 Q59 0 54 0 L30 0 A4 4 0 0 0 22 0 "
         "L-54 0 Q-59 0 -59 -5 L-59 -49 Q-59 -54 -54 -54 Z")
    ex = rect(-62, -58, 124, 19, fill=TEAL) + line(-62, -39, 62, -39, stroke=INK, sw=2)
    ex += path("M-53 -47 L-41 -47 M-46 -53 L-44.5 -47 L-46 -41 M-51.5 -49.5 L-51 -47 L-51.5 -44.5", stroke=CREAM, sw=2.4)      # l'avion
    ex += text(-34, -43.6, "EMBARQUEMENT", 8.2, "Special Elite", fill=CREAM)
    ex += line(26, -50, 26, -4, stroke=INK, sw=1.4, opacity=".6", stroke_dasharray="2.5 3", stroke_linecap="butt")
    ex += text(-52, -29.5, "SIÈGE", 6.6, "Special Elite", fill=mix(INK, CREAM, 0.3)) + text(-52, -9.5, "14A", 20, "Special Elite", fill=INK)
    ex += text(-10, -29.5, "DÉPART", 6.6, "Special Elite", fill=mix(INK, CREAM, 0.3)) + text(-10, -11, "6h50", 13.5, "Special Elite", fill=INK)
    x = 32.0
    for w in (2.2, 1, 3, 1, 1.6, 2.6, 1, 1.8):                                                           # le code-barres
        ex += rect(x, -33, w, 26, fill=INK)
        x += w + 1.5
    g = vol(S, d, WHITE, sw=3, dx=5, dy=4, t=0.17, extra=ex)
    return O("Billet d'avion", "espoir", at(rot(g, 7, 0, -27), 0, -9), 54)


def o_nid(S):
    tw = "#b98f68"
    g = ""
    for x0, y0, x1, y1 in ((-50, -30, -60, -47), (-44, -22, -60, -27), (50, -32, 60, -50), (46, -22, 60, -29), (-30, -40, -40, -58)):
        g += vol(S, capsule(x0, y0, x1, y1, 2.2), WOOD_D, sw=1.8, dx=1, dy=1)                            # brindilles qui dépassent
    g += ellipse(0, -40, 53, 15, fill=shade(WOOD_D, 0.38), stroke=INK, sw=2.8)
    g += flat("M-42 -37 Q-36 -50 -27 -43 Q-19 -52 -9 -44 Q0 -52 9 -44 Q19 -52 27 -43 Q36 -50 42 -37 Q0 -24 -42 -37 Z", CREAM, 1.4)   # le duvet
    for x, y, a in ((-27, -48, -14), (27, -47, 14), (-9, -52, -5), (10, -52, 6)):                        # quatre œufs bleus
        sp = "".join(circle(x + dx_, y + dy_, 1, fill=shade(EGG, 0.45), opacity=".7") for dx_, dy_ in ((-3, -6), (3, -3), (-1, 1), (4, -9), (-5, -1)))
        g += vol(S, ell_d(x, y, 10.5, 13.5, a), EGG, sw=2.4, dx=3, dy=3, extra=sp) + gloss(x - 3.5, y - 7, 2.4, 1.5, -30 + a, 0.8)
    bowl = "M-56 -40 Q-59 -12 -32 -3 Q0 3 32 -3 Q59 -12 56 -40 Q30 -25 0 -25 Q-30 -25 -56 -40 Z"
    twigs = ""
    for i in range(13):
        x = -54 + i * 9
        twigs += path("M%s %s q%s %s 22 %s" % (N(x), N(-34 + (i * 7) % 11), N(10), N(8 - (i % 3) * 4), N(6 - (i % 4) * 5)),
                      stroke=(shade(tw, 0.42), tint(tw, 0.4), shade(tw, 0.25))[i % 3], sw=1.8, opacity=".85")
        twigs += path("M%s %s q8 -6 20 -2" % (N(x - 4), N(-12 + (i * 5) % 9)), stroke=(tint(tw, 0.4), shade(tw, 0.42))[i % 2], sw=1.6, opacity=".8")
    g += vol(S, bowl, tw, sw=3, dx=6, dy=5, extra=twigs)
    for x, y, rr, a in ((-39, -31, 9, 0.3), (33, -28, 8, 1.2), (-4, -24, 6.5, 2.0)):                     # la mousse
        pts = [(x + math.cos(a + k * 0.9) * rr * (1.0 if k % 2 else 0.72), y + math.sin(a + k * 0.9) * rr * 0.62 * (1.0 if k % 2 else 0.72)) for k in range(7)]
        g += path(blob(pts), fill=GREEN, stroke=INK, sw=1.6)
    g += leaf(37, -38, 25, 7.5, 60, WHITE, 1.8)                                                          # une plume
    return O("Nid d'oiseau", "espoir", g, 54)


def o_ancre(S):
    c = mix(SLATE, STEEL, 0.2)
    def rust(*spots):
        return "".join(ellipse(x, y, rx, ry, fill=RUST, opacity=".6", filter="url(#soft3)") for x, y, rx, ry in spots)
    chain = "M10 -115 C36 -122 55 -99 49 -72 C46 -52 58 -30 52 -7"
    g = beads(chain, mix(STEEL, RUST, 0.3), 5, 9.5)
    g += vol(S, ring_d(0, -112, 12, 12, 5.4, 5.4), c, sw=2.6, dx=2.5, dy=2.5)
    g += vol(S, rr_d(-5.5, -102, 11, 97, 3), c, sw=2.8, dx=3, dy=2.5, extra=rust((2, -66, 6, 12), (-2, -24, 6, 8)))
    g += vol(S, rr_d(-25, -97, 50, 10, 4.5), c, sw=2.6, dx=3, dy=2.5, extra=rust((-16, -92, 8, 5)))
    g += circle(-27, -92, 5.6, fill=c, stroke=INK, sw=2.4) + circle(27, -92, 5.6, fill=shade(c, 0.2), stroke=INK, sw=2.4)
    crown = "M45 -36.4 A46 46 0 0 1 -45 -36.4 L-34.2 -38.7 A35 35 0 0 0 34.2 -38.7 Z"
    g += vol(S, crown, c, sw=2.8, dx=4, dy=3.5, extra=rust((-28, -12, 12, 7), (22, -8, 10, 6)))
    for sg in (-1, 1):                                                                                   # les deux crochets
        fl = "M%s -66 Q%s -53 %s -37 L%s -30 Q%s -47 %s -66 Z" % (N(sg * 51), N(sg * 36), N(sg * 28), N(sg * 56), N(sg * 60), N(sg * 51))
        g += vol(S, fl, c, sw=2.6, dx=3, dy=3, extra=rust((sg * 48, -44, 6, 8)))
    g += hl("M-2.5 -84 L-2.5 -40", 2, 0.45)
    return O("Ancre", "espoir", g, 46)


OBJETS_B = [
    ("joie", [o_tire_bouchon, o_singe, o_sifflet, o_chapeau_fete, o_marionnette, o_boule_neige, o_moulin, o_cartes]),
    ("regret", [o_disque, o_billet_train, o_bouquet, o_gant, o_pipe, o_journal, o_boite_chocolats, o_pantoufle]),
    ("fierté", [o_epingle, o_ecusson, o_epee, o_monocle, o_chevaliere, o_roman, o_sceau, o_blason]),
    ("espoir", [o_loterie, o_carte_tresor, o_fer, o_etoile_papier, o_mappemonde, o_billet_avion, o_nid, o_ancre]),
]
TOUS_B = [f for _, fs in OBJETS_B for f in fs]
