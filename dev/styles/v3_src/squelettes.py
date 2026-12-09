# -*- coding: utf-8 -*-
"""Desk 404 · V3 — les stagiaires squelettes de l'Atelier (et le petit crâne des lignes d'étage).

Unités : 2 unités de dessin = 1 px du jeu (écran de 1280 × 720). Un stagiaire mesure environ 140 unités, soit 70 px en jeu.
Repère d'un personnage : x = 0 au milieu des pieds, y = 0 au sol, y négatif vers le haut.

Chaque stagiaire est un pantin de papier, en pièces rigides que le jeu anime par le code :
    corps   jambes, bassin, côtes, bras (deux poses : « repos », et « travail » où un bras porte le pot de colle)
    tete    posée sur le cou (COU), elle penche autour de ce point
    bras_haut, avant_bras   le bras qui travaille, commun à tous : il pivote à l'épaule (EPAULE) puis au coude
    pot     le pot de colle, dessiné devant le pinceau : le pinceau plonge derrière son bord
    ombre   l'ombre au sol

Usage :
    python3 squelettes.py            écrit dev/styles/planche_v3_squelettes.png
    python3 squelettes.py test       écrit un contrôle dans DESK404_TMP (jamais dans le dépôt)
Les images du jeu sont produites par export_squelettes.py.
"""
import math, os, sys, tempfile
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HERE, ".."))
TMP = os.environ.get("DESK404_TMP") or tempfile.gettempdir()

BONE = "#f7f1e2"                 # l'os : crème, jamais blanc pur
SOCK = mix(INK, SHADOW, 0.4)     # orbites et creux : brun violacé, jamais noir
RED = "#c9574b"                  # le brassard de la déléguée : la brique, un cran plus rouge
GLUE = "#aba9c9"                 # la colle (le jeu dessine ses gouttes en #a3a7c0)
PANEL = "#d8d5c8"                # fond de l'Atelier dans le jeu (Sketch.PAPER_DARK)
OW = 3.8                         # cerne des grandes formes (1,9 px en jeu)
LW = 3.2                         # cerne des os longs

COU = (0.0, -84.0)               # pivot de la tête
EPAULE = (20.0, -77.0)           # pivot du bras qui travaille (à droite de l'image)
L1, L2, LB = 15.0, 14.0, 26.0    # longueurs : bras, avant-bras, pinceau au-delà de la main
BETA = -80.0                     # angle du pinceau par rapport à l'avant-bras : il est tenu en travers du poing
POT = (-16.0, -49.0)             # milieu du fond du pot, posé sur l'autre main
# Angles du bras articulé, en degrés : 0 = pendant vers le bas, positif = sens horaire à l'écran (vers la gauche de l'image).
# Le second angle est celui de l'avant-bras par rapport au bras. Entre les deux poses, l'avant-bras passe par le bas.
TREMPE = (10.0, 140.0)           # la main devant la poitrine, le pinceau touche la colle du pot
GESTE = (-22.0, -63.0)           # la main sur le côté, le pinceau dressé ; le jeu fait battre l'avant-bras autour de cet angle
BATTEMENT = 18.0                 # amplitude du battement de l'avant-bras


# ------------------------------------------------------------------ os
class Os:
    """Os longs et rotules : tous les cernes d'abord, puis les aplats, puis la lumière. Deux os qui se touchent partagent
    ainsi un seul cerne, et l'ombre tombe à droite et en bas comme sur le reste des planches."""

    def __init__(self, col=BONE, ow=LW):
        self.col, self.dark, self.ow = col, shade(col, 0.27), ow
        self.o = self.f = self.l = ""

    def shaft(self, a, b, w=6.4, bend=0.0):
        mx, my = (a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0
        dx, dy = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dy) or 1.0
        d = "M%s Q%s %s" % (pt(a), pt((mx - dy / ln * bend, my + dx / ln * bend)), pt(b))
        self.o += path(d, stroke=INK, sw=w + 2 * self.ow)
        self.f += path(d, stroke=self.dark, sw=w)
        self.l += path(d, stroke=self.col, sw=max(1.0, w - 2.4), transform="translate(-1.2 -1.2)")
        return self

    def knob(self, p, r=4.6):
        self.o += circle(p[0], p[1], r + self.ow, fill=INK)
        self.f += circle(p[0], p[1], r, fill=self.dark)
        self.l += circle(p[0] - 1.2, p[1] - 1.2, max(0.5, r - 1.2), fill=self.col)
        return self

    def oval(self, p, rx, ry, rot=0.0):
        self.o += ellipse(p[0], p[1], rx + self.ow, ry + self.ow, rot=rot, fill=INK)
        self.f += ellipse(p[0], p[1], rx, ry, rot=rot, fill=self.dark)
        self.l += ellipse(p[0] - 1.2, p[1] - 1.2, max(0.5, rx - 1.2), max(0.5, ry - 1.2), rot=rot, fill=self.col)
        return self

    def svg(self):
        return self.o + self.f + self.l


def pol(a, deg, ln):
    """Point à la distance ln de a, dans la direction deg (0 = vers le bas, positif = sens horaire à l'écran)."""
    r = math.radians(deg)
    return (a[0] - math.sin(r) * ln, a[1] + math.cos(r) * ln)


# ------------------------------------------------------------------ tête
def orbite(x, y, rx, ry, sg, hl=1.0, etoile=False):
    s = ellipse(x, y, rx, ry, rot=-sg * 6, fill=SOCK)
    s += circle(x - rx * 0.30, y - ry * 0.34, rx * 0.34 * hl, fill=WHITE, opacity=".95")
    s += circle(x + rx * 0.36, y + ry * 0.38, rx * (0.24 if etoile else 0.15), fill=WHITE, opacity=".85")
    return s


def paupiere(x, y, rx, ry, sg, inner, outer, marge=2.5):
    """Paupière d'os sur le haut d'une orbite : inner / outer = hauteur du bord côté nez / côté tempe (négatif = plus haut)."""
    xi, xo = x - sg * (rx + marge), x + sg * (rx + marge)
    a, b = ((xi, y + inner), (xo, y + outer)) if sg > 0 else ((xo, y + outer), (xi, y + inner))
    d = "M%s L%s L%s %s L%s %s Z" % (pt(a), pt(b), N(b[0]), N(y - ry - 4), N(a[0]), N(y - ry - 4))
    return path(d, fill=BONE) + line(a[0], a[1], b[0], b[1], stroke=INK, sw=2.8)


def crane(S, yeux="ronds", bouche="sourire", rx=9.5, ry=11.5, gap=29.0, mid="", front="", back=""):
    """Le crâne, dans le repère du cou : (0, 0) est le pivot, la tête monte jusqu'à y = -59."""
    R = [(0, -59), (20, -56.5), (33, -45.5), (37.5, -30), (34.5, -15.5), (25.5, -8.5), (19.5, -1.5), (11.5, 3.8), (0, 5)]
    d = blob(R + [(-x, y) for x, y in R[-2:0:-1]])
    ey = -28.0
    ex = "".join(ellipse(sg * 26.5, -12.5, 6.5, 4.2, fill=BLUSH, opacity=".6") for sg in (-1, 1)) + mid
    g = back + vol(S, d, BONE, sw=OW, dx=6, dy=5, t=0.27, extra=ex)
    g += gloss(-19, -45, 4.2, 8.5, rot=34, op=0.75)
    for sg in (-1, 1):
        x = sg * gap / 2.0
        if yeux == "ronds":
            g += orbite(x, ey, rx, ry, sg)
        elif yeux == "etoiles":
            g += orbite(x, ey, rx, ry, sg, hl=1.25, etoile=True)
        elif yeux == "decides":
            g += orbite(x, ey + 1, rx, ry - 1, sg) + paupiere(x, ey + 1, rx, ry - 1, sg, -7.4, -6.6, marge=0.6)
        elif yeux == "mi-clos":
            g += ellipse(x, ey + 2, rx, ry - 2.5, fill=SOCK) + paupiere(x, ey + 2, rx, ry - 2.5, sg, -0.4, 2.6)
            g += circle(x - rx * 0.28, ey + 5.2, rx * 0.2, fill=WHITE, opacity=".8")
    # nez : un petit cœur à l'envers
    g += path("M0 -16 Q-4.6 -10.6 -2.4 -9.6 Q-0.7 -9.1 0 -11.2 Q0.7 -9.1 2.4 -9.6 Q4.6 -10.6 0 -16 Z", fill=SOCK)
    if bouche == "sourire":
        g += path("M-11 -4.6 Q0 3.6 11 -4.6", stroke=INK, sw=2.8)
        for x in (-6.2, -2.1, 2.1, 6.2):
            t = (x + 11) / 22.0
            y = -4.6 + 16.4 * t * (1 - t)
            g += line(x, y - 2.6, x, y + 2.2, stroke=INK, sw=1.9)
    elif bouche == "dents":
        d2 = "M-12 -6 Q0 -2.4 12 -6 Q11 1.6 0 3 Q-11 1.6 -12 -6 Z"
        g += path(d2, fill=WHITE, stroke=INK, sw=2.6)
        g += path("M-10.6 -1.6 Q0 1.2 10.6 -1.6", stroke=INK, sw=1.6)
        for x in (-6, -2, 2, 6):
            g += line(x, -4.4, x, 2.0, stroke=INK, sw=1.6)
    elif bouche == "o":
        g += ellipse(0, -2.4, 4.4, 5.2, fill=SOCK) + ellipse(0, -0.6, 2.6, 2.2, fill=mix(BRICK, SOCK, 0.45))
    elif bouche == "petit":
        g += path("M-6.5 -3.6 Q0 2 6.5 -3.6", stroke=INK, sw=2.8)
        for x in (-2.2, 2.2):
            g += line(x, -2.8, x, 0.6, stroke=INK, sw=1.8)
    return g + front


# ------------------------------------------------------------------ corps
def jambes(ecart=1.0):
    o = Os()
    for sg in (-1, 1):
        hip, knee, ankle = (sg * 7.4, -38.5), (sg * 8.6 * ecart, -24.5), (sg * 9.4 * ecart, -9.5)
        o.shaft(hip, knee, 6.2).shaft(knee, ankle, 6.2).knob(knee, 4.3)
        o.oval((sg * (12.6 * ecart + 0.6), -5.2), 8.8, 5.0, rot=sg * 4)
    return o.svg()


def bassin(S):
    R = [(0, -48.5), (8, -49), (12.5, -46.2), (14.2, -40.5), (11.2, -36), (5.4, -35.4), (0, -38.6)]
    d = blob(R + [(-x, y) for x, y in R[-2:0:-1]])
    return circle(0, -51.5, 4.2, fill=BONE, stroke=INK, sw=LW) + vol(S, d, BONE, sw=LW + 0.4, dx=3.5, dy=3, t=0.27)


def cage(S, extra=""):
    R = [(0, -85), (11, -85), (18.5, -80), (20, -70), (17, -60), (10.5, -54.5), (0, -53.5)]
    d = blob(R + [(-x, y) for x, y in R[-2:0:-1]])
    ribs = ""
    for y, w in ((-74.5, 21.0), (-67.0, 21.0), (-60.0, 18.0)):
        for sg in (-1, 1):
            ribs += path("M%s %s Q%s %s %s %s" % (N(sg * 4.6), N(y + 0.8), N(sg * 11), N(y + 1.6), N(sg * w), N(y - 2.2)),
                         stroke=SOCK, sw=3.0, opacity=".82")
    return vol(S, d, BONE, sw=OW, dx=5, dy=4, t=0.27, extra=ribs + extra)


def bras(shoulder, elbow, hand, o=None, main=True):
    o = o or Os()
    o.shaft(shoulder, elbow, 6.0).shaft(elbow, hand, 5.6).knob(shoulder, 4.9).knob(elbow, 4.0)
    if main:
        o.knob(hand, 5.4)
    return o


def brassard(shoulder, elbow):
    """Le brassard rouge, enfilé sur l'humérus."""
    mx, my = shoulder[0] + (elbow[0] - shoulder[0]) * 0.56, shoulder[1] + (elbow[1] - shoulder[1]) * 0.56
    ang = math.degrees(math.atan2(elbow[1] - shoulder[1], elbow[0] - shoulder[0]))
    g = rect(-4.8, -8.2, 9.6, 16.4, r=2.6, fill=shade(RED, 0.24), stroke=INK, sw=3.0)
    g += rect(-4.8, -8.2, 7.0, 13.6, r=2.4, fill=RED)
    g += line(-1.6, -5.2, -1.6, 2.6, stroke=tint(RED, 0.5), sw=1.8, opacity=".8")
    return at(g, mx, my, rot=ang)


def cravate():
    """Une cravate beaucoup trop courte, nouée de travers, et les deux pointes d'un col."""
    g = ""
    for sg in (-1, 1):
        g += path(poly([(sg * 12.5, -86.5), (sg * 1.5, -80), (sg * 8.5, -72.5)]), fill=WHITE, stroke=INK, sw=2.8)
    blade = "M-3.4 -74 L3.4 -74 L6.2 -62 L0 -56.5 L-6.2 -62 Z"
    t = path(blade, fill=shade(BRICK, 0.24), stroke=INK, sw=2.8)
    t += path("M-3.4 -74 L1.2 -74 L3 -62.6 L-0.6 -58.6 L-6.2 -62 Z", fill=BRICK)
    t += path("M-4.6 -66.5 L4.8 -69.5", stroke=tint(BRICK, 0.55), sw=2.2, opacity=".85")
    t += path("M-4.6 -81.5 L4.6 -81.5 L3.6 -73.6 L-3.6 -73.6 Z", fill=BRICK, stroke=INK, sw=2.8)
    return g + rot(t, 7, 0, -80)


def badge():
    """Le badge au bout de son cordon : la photo d'identité est un crâne, évidemment."""
    g = path("M-9 -84 L-1.6 -66 M9 -84 L1.6 -66", stroke=INK, sw=5.0) + path("M-9 -84 L-1.6 -66 M9 -84 L1.6 -66", stroke=TEAL, sw=2.4)
    c = rect(-7.5, -8.5, 15, 17, r=2.6, fill=shade(WHITE, 0.2), stroke=INK, sw=2.8) + rect(-7.5, -8.5, 13, 15, r=2.4, fill=WHITE)
    c += rect(-3, -11.5, 6, 4.6, r=1.4, fill=OCRE, stroke=INK, sw=2.0)
    c += circle(-1.6, -2.4, 3.3, fill=tint(BLUE, 0.35), stroke=INK, sw=1.5) + circle(-2.8, -2.8, 0.8, fill=INK) + circle(-0.4, -2.8, 0.8, fill=INK)
    c += line(-4.6, 4.2, 4.2, 4.2, stroke=mix(INK, WHITE, 0.45), sw=1.5) + line(3.4, -3.6, 4.6, -3.6, stroke=mix(INK, WHITE, 0.45), sw=1.5)
    return g + at(c, 0.6, -60, rot=-5)


def tract():
    """Le tract de la déléguée, tenu à bout de phalanges."""
    g = rect(-8.5, -11, 17, 22, r=1.6, fill=shade(WHITE, 0.2), stroke=INK, sw=2.8) + rect(-8.5, -11, 15, 20, r=1.4, fill=WHITE)
    g += rect(-5.6, -8, 10.4, 4.2, r=1, fill=RED)
    for i, w in enumerate((10.4, 8.6, 10.0)):
        g += line(-5.6, -0.6 + i * 3.4, -5.6 + w, -0.6 + i * 3.4, stroke=mix(INK, WHITE, 0.4), sw=1.4)
    return g


def crayon():
    """Le crayon « derrière l'oreille » : il n'y a pas d'oreille, alors il tient avec un bout de scotch."""
    g = path("M-3 -17 L3 -17 L3 12 L0 18.5 L-3 12 Z", fill=INK, stroke=INK, sw=5.6, stroke_linejoin="round")
    g += rect(-3, -11, 6, 23, fill=shade(OCRE, 0.24)) + rect(-3, -11, 3.8, 23, fill=OCRE)
    g += path("M-3 12 L3 12 L0 18.5 Z", fill=tint(WOOD, 0.4)) + path("M-1.2 15.9 L1.2 15.9 L0 18.5 Z", fill=INK)
    g += rect(-3, -13.5, 6, 3.2, fill=mix(INK, WHITE, 0.6)) + rect(-3, -17, 6, 4, r=1.6, fill=BLUSH)
    tape = rect(-8, -3.4, 16, 7.6, r=1.2, fill=WHITE, stroke=mix(INK, WHITE, 0.35), sw=1.5, fill_opacity=".8")
    return g + rot(tape, 14, 0, 0.4)


def lunettes(gap):
    col = mix(INK, TEAL, 0.35)
    g = ""
    for sg in (-1, 1):
        g += ellipse(sg * gap / 2.0, -27.5, 13.6, 13.6, fill=WHITE, fill_opacity=".28", stroke=col, sw=3.2)
        g += path("M%s -35 q2.6 -4.6 7.4 -5.2" % N(sg * gap / 2.0 - 8.5), stroke=WHITE, sw=2.0, opacity=".85")
    b0 = gap / 2.0 - 13.6
    return g + path("M%s -29 Q0 -33.5 %s -29" % (N(-b0), N(b0)), stroke=col, sw=3.2)


# ------------------------------------------------------------------ pièces communes
def p_ombre(S=None):
    return ellipse(3.0, 0.5, 25.0, 5.6, fill=SHADOW, opacity=".30", filter="url(#soft3)")


def p_pot(S):
    """Le pot de colle, dans son repère : (0, 0) au milieu du fond, l'ouverture est à y = -17."""
    d = "M-10.5 -16 L10.5 -16 L9 -1.5 Q9 0.5 6.5 0.5 L-6.5 0.5 Q-9 0.5 -9 -1.5 Z"
    lab = rect(-6.4, -11, 12.8, 7.4, r=1.4, fill=CREAM) + line(-3.8, -8.6, 3.6, -8.6, stroke=mix(INK, CREAM, 0.35), sw=1.5)
    lab += line(-3.8, -6.0, 1.6, -6.0, stroke=mix(INK, CREAM, 0.5), sw=1.3)
    g = vol(S, d, TEAL, sw=3.4, dx=4, dy=3, t=0.26, extra=lab)
    rim = ell_d(0, -16.5, 11.6, 3.6)
    g += path(rim, fill=tint(GLUE, 0.25), stroke=INK, sw=3.0)
    g += path("M-6.5 -17.4 Q0 -19.6 6.5 -17.4", stroke=WHITE, sw=1.6, opacity=".8")
    drip = "M5.2 -15 Q5 -8.6 7.4 -7.4 Q9.8 -8.6 9.4 -15 Z"
    g += path(drip, fill=tint(GLUE, 0.25), stroke=INK, sw=2.2)
    return g


def p_bras_haut(S=None):
    """Le bras (humérus) du bras qui travaille : l'épaule est en (0, 0), le coude en (0, L1)."""
    return Os().shaft((0, 0), (0, L1), 6.0).knob((0, 0), 4.9).svg()


def pinceau():
    """Le pinceau, le long de l'axe y : la main le tient en (0, 0), le bout des poils est en (0, LB)."""
    b = line(0, -6, 0, LB - 9, stroke=INK, sw=3.4 + 2 * 2.4) + line(0, -6, 0, LB - 9, stroke=WOOD_D, sw=3.4)
    b += line(-0.7, -6, -0.7, LB - 9, stroke=tint(WOOD, 0.25), sw=1.6)
    b += rect(-3.5, LB - 11.6, 7.0, 4.4, r=1, fill=OCRE, stroke=INK, sw=2.2)
    tip = "M-3.3 %s L3.3 %s Q5.4 %s 0 %s Q-5.4 %s -3.3 %s Z" % (N(LB - 7.4), N(LB - 7.4), N(LB - 2.4), N(LB), N(LB - 2.4), N(LB - 7.4))
    b += path(tip, fill=tint(GLUE, 0.2), stroke=INK, sw=2.4)
    b += path("M-1.3 %s Q-2.3 %s -0.6 %s" % (N(LB - 6.2), N(LB - 3.6), N(LB - 1.6)), stroke=WHITE, sw=1.4, opacity=".85")
    return b


def p_avant_bras(S=None):
    """L'avant-bras, la main et le pinceau : le coude est en (0, 0), la main en (0, L2). Le pinceau part de la main dans la
    direction BETA ; le bout des poils est en pol((0, L2), BETA, LB)."""
    o = Os().shaft((0, 0), (0, L2), 5.6).knob((0, 0), 4.0)
    return o.svg() + at(pinceau(), 0, L2, rot=BETA) + Os().knob((0, L2), 4.9).svg()


def bras_articule(a1, a2):
    """Le bras qui travaille, posé à l'épaule avec ses deux angles (voir TREMPE et GESTE)."""
    elbow = pol(EPAULE, a1, L1)
    return at(p_bras_haut(), EPAULE[0], EPAULE[1], rot=a1) + at(p_avant_bras(), elbow[0], elbow[1], rot=a1 + a2)


def bout_du_pinceau(a1, a2):
    """Où se trouve le bout des poils, dans le repère du personnage."""
    return pol(pol(pol(EPAULE, a1, L1), a1 + a2, L2), a1 + a2 + BETA, LB)


def p_mini(S):
    """Le petit crâne des lignes d'étage (un par niveau) : 40 unités de large, pensé pour 17 px en jeu."""
    R = [(0, -21), (11.5, -19.5), (18.5, -10), (18, 1.5), (12, 8), (10.5, 14.5), (5.5, 17.5), (0, 18)]
    d = blob(R + [(-x, y) for x, y in R[-2:0:-1]])
    ex = "".join(ellipse(sg * 13.5, 4.6, 3.6, 2.4, fill=BLUSH, opacity=".65") for sg in (-1, 1))
    g = vol(S, d, BONE, sw=3.3, dx=3.4, dy=3, t=0.27, extra=ex, soft=False)
    for sg in (-1, 1):
        g += ellipse(sg * 7.4, -3.4, 4.9, 5.9, rot=-sg * 6, fill=SOCK) + circle(sg * 7.4 - 1.6, -5.6, 1.7, fill=WHITE, opacity=".95")
    g += path("M0 3.4 L-2 6.8 L2 6.8 Z", fill=SOCK, stroke=SOCK, sw=1.0, stroke_linejoin="round")
    g += path("M-5.6 11.4 Q0 14.6 5.6 11.4", stroke=INK, sw=2.4)
    return g


# ------------------------------------------------------------------ les cinq stagiaires
def perso(ident, name, detail, corps, tete, tilt=0.0, echelle=1.0, ennui=False, cou=COU):
    return dict(id=ident, name=name, detail=detail, corps=corps, tete=tete, tilt=tilt, echelle=echelle, ennui=ennui, cou=cou)


def bras_pot(o):
    """Le bras gauche de l'image, au travail : la main à plat sous le pot de colle."""
    return bras((-20, -77), (-27.5, -63.5), (-18.0, -47.0), o)


def pot_en_main(S):
    return at(p_pot(S), POT[0], POT[1])


def s_zele(S, pose="repos"):
    """Le zélé : col de chemise et cravate trop courte. Au garde-à-vous, il attend qu'on lui confie quelque chose."""
    o = Os()
    pot = ""
    if pose == "travail":
        bras_pot(o)
        pot = pot_en_main(S)
    else:
        bras((-20, -77), (-25, -62.5), (-24, -47.5), o)
        bras((20, -77), (25, -62.5), (24, -47.5), o)
    corps = jambes() + bassin(S) + cage(S) + cravate() + o.svg() + pot
    return perso("zele", "Le zélé", "cravate trop courte", corps, crane(S, "ronds", "sourire"))


def s_deleguee(S, pose="repos"):
    """La déléguée syndicale : le brassard rouge sur l'humérus, un poing sur la hanche, un tract à la main."""
    o = Os()
    if pose == "travail":
        bras_pot(o)
        front = brassard((-20, -77), (-27.5, -63.5)) + pot_en_main(S)
    else:
        bras((-20, -77), (-31.5, -66), (-17.5, -52.5), o)
        bras((20, -77), (27.5, -64), (32, -77.5), o)
        front = brassard((-20, -77), (-31.5, -66)) + at(tract(), 37.5, -88, rot=12)
    corps = jambes() + bassin(S) + cage(S) + o.svg() + front
    return perso("deleguee", "La déléguée", "brassard rouge, tract", corps, crane(S, "decides", "dents"), echelle=0.97)


def s_reveur(S, pose="repos"):
    """Le rêveur : le crayon scotché à la tempe, les orbites mi-closes. C'est lui qui s'ennuie, et qui bâille."""
    o = Os()
    pot = ""
    if pose == "travail":
        bras_pot(o)
        pot = pot_en_main(S)
    else:
        bras((-20, -77), (-23.5, -61), (-25, -45), o)
        bras((20, -77), (23.5, -61), (25, -45), o)
    corps = jambes(1.06) + bassin(S) + cage(S) + o.svg() + pot
    tete = crane(S, "mi-clos", "o", front=at(crayon(), 33.5, -40, rot=24))
    return perso("reveur", "Le rêveur", "crayon scotché à la tempe", corps, tete, tilt=9.0, echelle=0.95, ennui=True)


def s_nouveau(S, pose="repos"):
    """Le petit nouveau : son badge autour du cou, les mains jointes, des orbites comme des soucoupes."""
    o = Os()
    if pose == "travail":
        bras_pot(o)
        devant = badge() + o.svg() + pot_en_main(S)
    else:
        bras((-20, -77), (-22, -62), (-5.5, -52.5), o)
        bras((20, -77), (22, -62), (5.5, -52.5), o)
        devant = badge() + o.svg()
    corps = jambes(0.9) + bassin(S) + cage(S) + devant
    return perso("nouveau", "Le petit nouveau", "badge, mains jointes", corps, crane(S, "etoiles", "petit", rx=10.2, ry=12.2),
                 tilt=-5.0, echelle=0.88)


def s_binocle(S, pose="repos"):
    """Le binoclard : de grandes lunettes rondes, les mains dans le dos, l'air de celui qui a lu la notice."""
    o = Os()
    back = pot = ""
    if pose == "travail":
        bras_pot(o)
        pot = pot_en_main(S)
    else:
        b = Os()
        bras((-20, -77), (-24.5, -62), (-12, -52), b, main=False)
        bras((20, -77), (24.5, -62), (12, -52), b, main=False)
        back = b.svg()
    corps = jambes() + bassin(S) + back + cage(S) + o.svg() + pot
    tete = crane(S, "ronds", "sourire", rx=7.6, ry=9.2, gap=30.0, front=lunettes(30.0))
    return perso("binocle", "Le binoclard", "lunettes rondes, mains dans le dos", corps, tete, echelle=0.93)


STAGIAIRES = [s_zele, s_deleguee, s_reveur, s_nouveau, s_binocle]
# Qui occupe chaque place de la rangée (une par niveau de l'Atelier, huit au plus). La déléguée n'y est qu'une fois : il n'y a
# qu'une déléguée. Les autres reviennent, jamais côte à côte.
RANGEE = [0, 1, 2, 3, 4, 0, 3, 2]


def montage(S, f, pose="repos", angles=None, ombre=True, tilt=None, s=1.0):
    """Le pantin assemblé comme dans le jeu (pour les planches). angles = (a1, a2) du bras qui travaille."""
    p = f(S, pose)
    k = p["echelle"] * s
    g = p["corps"] + at(p["tete"], p["cou"][0], p["cou"][1], rot=p["tilt"] if tilt is None else tilt)
    if pose == "travail":
        a1, a2 = angles or GESTE
        g += bras_articule(a1, a2)
    return (p_ombre() if ombre else "") + at(g, 0, 0, k), p


# ------------------------------------------------------------------ planche
def header(S, title, sub, x=60, y=78):
    S.add(text(x, y, title, 50, "Special Elite"))
    S.add(text(x, y + 38, sub, 24, "Patrick Hand", fill=mix(INK, PAPER, 0.25)))


def bande(S, x, y, w, h, floor_h=40, col=PANEL):
    cid = S.uid("c")
    S.defs.append('<clipPath id="%s"><rect x="%s" y="%s" width="%s" height="%s" rx="18"/></clipPath>' % (cid, N(x), N(y), N(w), N(h)))
    g = rect(x, y, w, h, fill=col) + rect(x, y + h - floor_h, w, floor_h, fill=shade(col, 0.1))
    g += rect(x, y + h - floor_h, w, 4, fill=shade(col, 0.24), opacity=".5")
    S.add(group(g, clip_path="url(#%s)" % cid) + rect(x, y, w, h, r=18, stroke=INK, sw=3))
    return y + h - floor_h + 16


def planche():
    muted = mix(INK, PAPER, 0.3)
    W = 1860
    S = Svg(W, 1500)
    header(S, "Les stagiaires squelettes", "Cinq pantins de papier pour l'Atelier, un par niveau. Mêmes gestes que les âmes : un aplat, une ombre à droite, un cerne brun, un reflet.")
    # 1. au repos, en grand
    cw = (W - 120) / 5.0
    gy = bande(S, 60, 150, W - 120, 396)
    for i, f in enumerate(STAGIAIRES):
        cx = 60 + cw * i + cw / 2.0
        g, p = montage(S, f, "repos")
        S.add(at(g, cx, gy, 2.2))
        S.add(text(cx, 150 + 396 + 34, p["name"], 27, "Patrick Hand", anchor="middle"))
        S.add(text(cx, 150 + 396 + 58, p["detail"], 21, "Caveat", fill=muted, anchor="middle"))
    S.add(text(78, 182, "au repos", 22, "Special Elite", fill=mix(INK, PANEL, 0.4)))
    # 2. au travail : le pinceau trempe, puis se lève
    y2 = 650
    gy = bande(S, 60, y2, W - 120, 330)
    for i, f in enumerate(STAGIAIRES):
        cx = 60 + cw * i + cw / 2.0
        g, _ = montage(S, f, "travail", TREMPE if i % 2 == 0 else GESTE, tilt=-6.0 if i % 2 == 0 else 5.0)
        S.add(at(g, cx, gy, 1.8))
    S.add(text(78, y2 + 32, "au travail : le pinceau trempe dans le pot, se lève, bat trois fois, et recommence", 22, "Special Elite",
               fill=mix(INK, PANEL, 0.4)))
    # 3. les pièces du pantin
    y3 = 1016
    S.add(text(60, y3 + 26, "Les pièces du pantin", 30, "Special Elite"))
    px, py, k = 60, y3 + 50, 1.7
    S.add(rect(px, py, 830, 250, r=18, fill=PANEL, stroke=INK, sw=3))
    p = s_zele(S, "repos")
    pw = s_zele(S, "travail")
    items = [(p["tete"], 92, 186, "la tête", True), (p["corps"], 232, 202, "le corps, au repos", False),
             (pw["corps"], 392, 202, "le corps, au travail", False), (p_bras_haut(), 530, 132, "le bras", True),
             (p_avant_bras(), 630, 128, "l'avant-bras", True), (p_ombre(), 748, 168, "l'ombre", False)]
    for svg, x, y, lab, pivot in items:
        S.add(at(svg, px + x, py + y, k))
        if pivot:
            S.add(circle(px + x, py + y, 4, fill=BRICK, stroke=INK, sw=1.8))
        S.add(text(px + x, py + 236, lab, 21, "Patrick Hand", fill=muted, anchor="middle"))
    S.add(text(px + 16, py + 28, "point rouge : le pivot (cou, épaule, coude)", 19, "Caveat", fill=mix(INK, PANEL, 0.25)))
    # 4. le petit crâne des étages
    mx = 940
    S.add(rect(mx, py, 300, 250, r=18, fill=CREAM, stroke=INK, sw=3))
    S.add(at(p_mini(S), mx + 150, py + 92, 2.8))
    for i in range(5):
        S.add(at(p_mini(S), mx + 70 + i * 40, py + 184, 0.85, rot=(-5, 3, -2, 4, -3)[i]))
    S.add(text(mx + 150, py + 236, "le crâne des lignes d'étage", 21, "Patrick Hand", fill=muted, anchor="middle"))
    # 5. la rangée, à la taille du jeu (× 2 sur la planche)
    rx0, rw = 1280, 520
    S.add(rect(rx0, py, rw, 250, r=18, fill=PANEL, stroke=INK, sw=3))
    for i, who in enumerate(RANGEE[:5]):
        g, _ = montage(S, STAGIAIRES[who], "repos" if i < 3 else "travail", GESTE)
        S.add(at(g, rx0 + 62 + i * 99, py + 196, 1.0))
    S.add(text(rx0 + rw / 2.0, py + 236, "la rangée, comme dans l'Atelier", 21, "Patrick Hand", fill=muted, anchor="middle"))
    # légende
    y4 = py + 250 + 44
    notes = ["La déléguée syndicale porte son brassard rouge sur l'humérus. Elle n'apparaît qu'une fois dans la rangée.",
             "Le jeu anime les pièces : le corps se balance autour des pieds, la tête penche autour du cou, le bras pivote à l'épaule puis au coude.",
             "Avec « mouvement réduit », chacun garde une pose fixe."]
    for i, ln in enumerate(notes):
        S.add(text(60, y4 + i * 30, ln, 23, "Patrick Hand", fill=mix(INK, PAPER, 0.2)))
    S.h = y4 + len(notes) * 30 + 10
    os.makedirs(os.path.join(HERE, "svg"), exist_ok=True)
    render(S.tostring(1.25), os.path.join(OUT, "planche_v3_squelettes.png"), svg_out=os.path.join(HERE, "svg", "planche_v3_squelettes.svg"))


def essai():
    """Contrôle rapide : les cinq au repos, puis au travail dans les deux positions du bras, sur le fond de l'Atelier."""
    k, cw = 3.0, 300
    S = Svg(cw * 5, 1500, bg=PANEL)
    for r, (pose, ang, tl) in enumerate((("repos", None, None), ("travail", TREMPE, -6.0), ("travail", GESTE, 5.0))):
        for i, f in enumerate(STAGIAIRES):
            g, _ = montage(S, f, pose, ang, tilt=tl)
            S.add(at(g, cw * i + cw / 2.0, 470 + r * 480, k))
    render(S.tostring(1.0), os.path.join(TMP, "sq_test.png"), grain=False)
    # à la taille du jeu : 8 de front, espacés de 87,5 px, au repos puis au travail
    S = Svg(832, 260, bg=PANEL)
    for r, pose in enumerate(("repos", "travail")):
        for i, who in enumerate(RANGEE):
            g, _ = montage(S, STAGIAIRES[who], pose, GESTE if i % 2 else TREMPE)
            S.add(at(g, 416 + (i - 3.5) * 87.5, 110 + r * 130, 0.5))
    render(S.tostring(2.0), os.path.join(TMP, "sq_rangee.png"), grain=False)
    S = Svg(200, 60, bg=CREAM)
    for i in range(5):
        S.add(at(p_mini(S), 30 + i * 20, 30, 17.0 / 40.0))
    render(S.tostring(4.0), os.path.join(TMP, "sq_mini.png"), grain=False)
    print("ok", TMP)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "test":
        essai()
    else:
        planche()
        print("planche ok")
