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
# Les cinq du 11 déc. 2026 (au soir) : chacun sa couleur, qu'aucun des cinq premiers ne porte.
ROSE = "#e59ba5"                 # la frileuse : bonnet et doudoune, rose framboise à peine pastel
TWEED = "#9a8c7c"                # le doyen : la casquette plate, tweed gris-brun
POIL = "#d6d0c6"                 # ses sourcils et sa moustache : gris clair, un cran sous l'os pour se lire
PAILLE = "#e6cf93"               # la jardinière : le chapeau de paille
SAUGE = "#94b08a"                # son tablier
TERRE = "#cc8a67"                # son pot de fleurs, en terre cuite
CANARD = "#5d93a2"               # la mélomane : casque audio et baladeur, bleu canard
ABRICOT = "#e3a061"              # la bricoleuse : le casque de chantier
CUIR = "#a57650"                 # sa ceinture à outils
STEEL = "#bdbab3"                # le métal des outils (lame, tête de marteau)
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
        elif yeux == "rieurs" or (yeux == "clin" and sg > 0):
            g += rieur(x, ey, rx, ry)
        elif yeux == "clin":
            g += orbite(x, ey, rx, ry, sg)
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
    elif bouche == "grand":
        # grand sourire ouvert : la rangée de dents du haut, la langue rose au fond
        d2 = "M-12.5 -6.5 Q0 -4.4 12.5 -6.5 Q11.4 4.6 0 5.6 Q-11.4 4.6 -12.5 -6.5 Z"
        g += path(d2, fill=SOCK, stroke=INK, sw=2.6)
        g += ellipse(0, 2.4, 6.2, 2.6, fill=mix(BLUSH, SOCK, 0.25))
        g += path("M-11.4 -5.9 Q0 -4 11.4 -5.9 L10.4 -2.6 Q0 -0.8 -10.4 -2.6 Z", fill=WHITE)
        for x in (-6.4, -2.1, 2.1, 6.4):
            g += line(x, -5.0, x, -1.9, stroke=mix(INK, WHITE, 0.45), sw=1.4)
    elif bouche == "grelotte":
        # les dents qui claquent : serrées, la ligne entre les deux rangées en zigzag
        d2 = "M-11 -6.4 Q0 -4.6 11 -6.4 Q10.6 1.4 0 2.6 Q-10.6 1.4 -11 -6.4 Z"
        g += path(d2, fill=WHITE, stroke=INK, sw=2.6)
        g += path("M-9.8 -2.6 L-7 -0.6 L-4.2 -3 L-1.4 -0.6 L1.4 -3 L4.2 -0.6 L7 -3 L9.8 -1", stroke=INK, sw=1.6)
    return g + front


def rieur(x, y, rx, ry):
    """Une orbite fermée de bonheur : l'os remonte en arc par-dessus, comme un œil qui rit."""
    d = "M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (N(x - rx), N(y + 3.2), N(x), N(y - ry * 1.15), N(x + rx), N(y + 3.2),
                                                N(x), N(y - ry * 0.32), N(x - rx), N(y + 3.2))
    return path(d, fill=SOCK, stroke=SOCK, sw=1.6)


# ------------------------------------------------------------------ corps
def jambes(ecart=1.0, ep=1.0, genou=0.0, pied=0.0):
    """Les deux jambes. ep : épaisseur des os ; genou : écart des genoux en plus (négatif : genoux rentrés) ;
    pied : pointes des pieds tournées vers l'intérieur (degrés)."""
    o = Os()
    for sg in (-1, 1):
        hip, knee, ankle = (sg * 7.4, -38.5), (sg * (8.6 * ecart + genou), -24.5), (sg * 9.4 * ecart, -9.5)
        o.shaft(hip, knee, 6.2 * ep).shaft(knee, ankle, 6.2 * ep).knob(knee, 4.3 * ep)
        o.oval((sg * (12.6 * ecart + 0.6 - pied * 0.1), -5.2), 8.8, 5.0, rot=sg * (4 - pied))
    return o.svg()


def bassin(S, large=1.0):
    R = [(0, -48.5), (8, -49), (12.5, -46.2), (14.2, -40.5), (11.2, -36), (5.4, -35.4), (0, -38.6)]
    R = [(x * large, y) for x, y in R]
    d = blob(R + [(-x, y) for x, y in R[-2:0:-1]])
    return circle(0, -51.5, 4.2, fill=BONE, stroke=INK, sw=LW) + vol(S, d, BONE, sw=LW + 0.4, dx=3.5, dy=3, t=0.27)


def cage(S, extra="", large=1.0):
    R = [(0, -85), (11, -85), (18.5, -80), (20, -70), (17, -60), (10.5, -54.5), (0, -53.5)]
    R = [(x * large, y) for x, y in R]
    d = blob(R + [(-x, y) for x, y in R[-2:0:-1]])
    ribs = ""
    for y, w in ((-74.5, 21.0), (-67.0, 21.0), (-60.0, 18.0)):
        for sg in (-1, 1):
            ribs += path("M%s %s Q%s %s %s %s" % (N(sg * 4.6), N(y + 0.8), N(sg * 11 * large), N(y + 1.6), N(sg * w * large), N(y - 2.2)),
                         stroke=SOCK, sw=3.0, opacity=".82")
    return vol(S, d, BONE, sw=OW, dx=5, dy=4, t=0.27, extra=ribs + extra)


def bras(shoulder, elbow, hand, o=None, main=True, ep=1.0):
    o = o or Os()
    o.shaft(shoulder, elbow, 6.0 * ep).shaft(elbow, hand, 5.6 * ep).knob(shoulder, 4.9 * ep).knob(elbow, 4.0 * ep)
    if main:
        o.knob(hand, 5.4 * ep)
    return o


def main_levee(elbow, hand, ep=1.0):
    """Une main ouverte au bout de l'avant-bras levé : la paume, trois doigts en éventail et le pouce (cerne plus fin,
    pour que les doigts restent lisibles à 70 px)."""
    ang = math.degrees(math.atan2(hand[1] - elbow[1], hand[0] - elbow[0]))
    o = Os(ow=2.4)
    for da, ln in ((-26, 9.5), (0, 11.0), (26, 9.5), (-82, 7.0)):
        a = math.radians(ang + da)
        tip = (hand[0] + math.cos(a) * ln, hand[1] + math.sin(a) * ln)
        o.shaft(hand, tip, 3.0 * ep).knob(tip, 2.0 * ep)
    o.knob(hand, 5.2 * ep)
    return o.svg()


def brassard(shoulder, elbow):
    """Le brassard rouge, enfilé sur l'humérus."""
    mx, my = shoulder[0] + (elbow[0] - shoulder[0]) * 0.56, shoulder[1] + (elbow[1] - shoulder[1]) * 0.56
    ang = math.degrees(math.atan2(elbow[1] - shoulder[1], elbow[0] - shoulder[0]))
    g = rect(-4.8, -8.2, 9.6, 16.4, r=2.6, fill=shade(RED, 0.24), stroke=INK, sw=3.0)
    g += rect(-4.8, -8.2, 7.0, 13.6, r=2.4, fill=RED)
    g += line(-1.6, -5.2, -1.6, 2.6, stroke=tint(RED, 0.5), sw=1.8, opacity=".8")
    return at(g, mx, my, rot=ang)


def cravate(col=BRICK):
    """Une cravate beaucoup trop courte, nouée de travers, et les deux pointes d'un col. (Le zélé la porte bleue et plus
    large depuis le 11 déc. 2026 : la déléguée garde seule le rouge.)"""
    g = ""
    for sg in (-1, 1):
        g += path(poly([(sg * 12.5, -86.5), (sg * 1.5, -80), (sg * 8.5, -72.5)]), fill=WHITE, stroke=INK, sw=2.8)
    blade = "M-4.4 -74 L4.4 -74 L8 -61 L0 -54.5 L-8 -61 Z"
    t = path(blade, fill=shade(col, 0.24), stroke=INK, sw=2.8)
    t += path("M-4.4 -74 L1.4 -74 L3.6 -61.6 L-0.8 -57 L-8 -61 Z", fill=col)
    t += path("M-6 -66.5 L6.2 -69.8 M-7 -60.6 L5.4 -64", stroke=tint(col, 0.55), sw=2.2, opacity=".85")
    t += path("M-5.2 -82 L5.2 -82 L4.2 -73.4 L-4.2 -73.4 Z", fill=col, stroke=INK, sw=2.8)
    return g + rot(t, 7, 0, -80)


def visiere():
    """La visière verte de comptable du zélé (dans le repère du cou) : un bord translucide au-dessus des orbites, tenu par
    un élastique ; la lumière y passe en vert."""
    vc = mix(GREEN, TEAL, 0.4)
    g = ellipse(0, -33, 31, 8.5, fill=vc, opacity=".2")                                           # la lumière verte sur les orbites
    g += path("M-37.5 -46 Q0 -53.5 37.5 -46", stroke=shade(vc, 0.35), sw=3.4)                      # l'élastique
    brim = "M-35 -46.5 Q0 -55 35 -46.5 Q38.5 -42 33 -37 Q0 -44 -33 -37 Q-38.5 -42 -35 -46.5 Z"
    g += path(brim, fill=vc, fill_opacity=".66", stroke=INK, sw=2.8)
    g += path("M-31 -39.4 Q0 -46 31 -39.4", stroke=shade(vc, 0.4), sw=2, opacity=".8")
    g += path("M-26 -46.2 Q0 -51.6 26 -46.2", stroke=WHITE, sw=1.8, opacity=".7")
    return g


def beret(col=RED):
    """Le béret de la déléguée, mou, posé de travers sur le crâne (dans le repère du cou), et sa petite queue."""
    d = blob([(-31, -48.5), (-28, -55.5), (-14, -60.5), (4, -62), (22, -60.5), (36, -55.5), (44, -50), (41, -45.5), (30, -47),
              (14, -49.5), (-4, -49.5), (-20, -48)])
    g = path("M2 -60.5 Q3 -65 6.5 -65.5", stroke=INK, sw=6.2) + path("M2 -60.5 Q3 -65 6.5 -65.5", stroke=col, sw=3.2)
    return g + path(d, fill=shade(col, 0.22), stroke=INK, sw=3.2) + path(blob([(-27, -50.5), (-24, -56), (-11, -59.6), (5, -60.6),
                                                                              (20, -58.8), (31, -54.6), (26, -52), (10, -52.6), (-10, -51.6)]), fill=col) \
        + path("M-16 -57 Q0 -60.4 16 -58.2", stroke=tint(col, 0.45), sw=2, opacity=".8")


def echarpe_dos():
    """Le bout d'écharpe du rêveur jeté par-dessus l'épaule : il pend dans le dos, derrière le bras droit de l'image."""
    d = "M14 -84 Q26 -84 29 -76 Q33 -64 32 -50 L25 -50 Q25 -64 22 -74 Z"
    g = path(d, fill=shade(LILAC, 0.16), stroke=INK, sw=2.8)
    for y in (-72, -64, -56):
        g += path("M%s %s L%s %s" % (N(22.5 + (y + 74) * 0.12), N(y), N(30.5 + (y + 74) * 0.05), N(y - 1)), stroke=CREAM, sw=2.6, opacity=".85")
    g += "".join(line(x, -50, x - 0.4, -45.5, stroke=INK, sw=1.6) for x in (26, 28.5, 31))
    return g


def echarpe(S):
    """L'écharpe du rêveur, enroulée lâche sur les épaules, un long bout qui pend devant (rayures crème, franges)."""
    wrap = "M-23 -82 Q0 -74 23 -82 Q25 -76.5 21.5 -72.5 Q0 -65.5 -21.5 -72.5 Q-25 -76.5 -23 -82 Z"
    stripes = "".join(path("M%s -82 Q%s -74 %s -68" % (N(x), N(x + 1.5), N(x + 0.8)), stroke=CREAM, sw=2.6, opacity=".85") for x in (-14, -4, 6, 16))
    g = vol(S, wrap, LILAC, sw=2.8, dx=2.5, dy=2, t=0.2, extra=stripes)
    end = "M-14 -74 Q-11 -60 -15 -46 Q-16.5 -41 -14 -38 L-4.5 -38 Q-6 -42 -5 -47 Q-2 -60 -4 -72 Z"
    bands = "".join(path("M-17 %s L-2 %s" % (N(y), N(y - 0.8)), stroke=CREAM, sw=2.6, opacity=".85") for y in (-64, -55, -46))
    g += vol(S, end, LILAC, sw=2.8, dx=2.5, dy=2, t=0.2, extra=bands)
    g += "".join(line(x, -38, x + 0.3, -33.5, stroke=INK, sw=1.6) for x in (-12.5, -9.5, -6.5))
    return g


def besace(S):
    """La besace neuve du petit nouveau, en bandoulière : la courroie barre les côtes, le sac pend sur la hanche droite de
    l'image (loin du pot de colle, qu'il tient de l'autre main au travail)."""
    col = WOOD
    strap = "M-17 -85 Q2 -74 20 -58"
    g = path(strap, stroke=INK, sw=9.6) + path(strap, stroke=shade(col, 0.1), sw=4.4)
    g += path("M-12 -82.4 Q3 -73.4 17 -61", stroke=tint(col, 0.35), sw=1.4, opacity=".8", stroke_dasharray="2.6 2.2")
    g += vol(S, rr_d(8, -62, 27, 21, 4.5), col, sw=3.2, dx=3, dy=2.5, t=0.22,
             extra=path("M11 -57.5 L32 -57.5", stroke=tint(col, 0.35), sw=1.4, opacity=".8", stroke_dasharray="2.6 2.2"))
    g += path("M8 -62 L35 -62 L35 -52 Q21.5 -47 8 -52 Z", fill=shade(col, 0.14), stroke=INK, sw=2.8)          # le rabat
    g += rect(18.6, -53.6, 6, 5.4, r=1.2, fill=OCRE, stroke=INK, sw=1.8)                                   # la boucle
    return g


def gilet(S, col=OCRE):
    """Le pull sans manches du binoclard, sur les côtes : col en V, côtes de tricot en bas, losanges à peine marqués."""
    d = blob([(-11, -85.5), (-19.5, -81), (-21, -71), (-19.5, -60), (-17.5, -52.5), (0, -51), (17.5, -52.5), (19.5, -60), (21, -71),
              (19.5, -81), (11, -85.5), (0, -66)])
    knit = "".join(line(x, -56.5, x, -51.5, stroke=shade(col, 0.3), sw=1.4, opacity=".8") for x in range(-15, 17, 3))
    knit += path("M-18.5 -56.5 Q0 -55 18.5 -56.5", stroke=shade(col, 0.3), sw=1.6, opacity=".8")
    for cx, cy in ((-11, -70), (11, -70), (0, -60)):
        knit += path("M%s %s L%s %s L%s %s L%s %s Z" % (N(cx), N(cy - 6), N(cx + 4.5), N(cy), N(cx), N(cy + 6), N(cx - 4.5), N(cy)),
                     stroke=tint(col, 0.5), sw=1.6, opacity=".9")
    return vol(S, d, col, sw=OW - 0.6, dx=3.5, dy=3, t=0.24, extra=knit)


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


# ------------------------------------------------------------------ les accessoires des cinq derniers (11 déc. 2026)
# Mêmes conventions : repère du cou pour ce qui va sur la tête, repère des pieds pour le reste ; une bande qui fait le
# tour de la tête s'arque vers le haut au milieu (comme la visière du zélé), une couture du torse vers le bas.
def _bande(y_bord, y_haut, x):
    """Hauteur, à l'abscisse relative u = x / demi-largeur, d'un bord en arc (quadratique symétrique)."""
    return y_bord + (1.0 - x * x) * 0.5 * (y_haut - y_bord)


def bonnet(S, col=ROSE):
    """Le bonnet à pompon de la frileuse, enfoncé jusqu'au-dessus des orbites (repère du cou) : la calotte tricotée, le
    revers à côtes, un pompon crème ébouriffé."""
    dome = "M-35.5 -49 C-37 -61 -22 -68.5 0 -68.5 C22 -68.5 37 -61 35.5 -49 Z"
    knit = "".join(path("M%s -51 Q%s -60 %s -67" % (N(x), N(x * 1.03), N(x * 0.68)), stroke=shade(col, 0.3), sw=1.6, opacity=".7")
                   for x in (-24.0, -12.0, 0.0, 12.0, 24.0))
    g = vol(S, dome, col, sw=3.0, dx=4, dy=3.5, t=0.22, extra=knit)
    cuff = "M-38.5 -52 Q0 -59.5 38.5 -52 L37.6 -40.6 Q0 -48 -37.6 -40.6 Z"
    ribs = ""
    for i in range(1, 14):
        u = -1.0 + 2.0 * i / 14.0
        ribs += line(u * 36.0, _bande(-52.0, -59.5, u) + 1.8, u * 35.6, _bande(-40.6, -48.0, u) - 1.4,
                     stroke=shade(col, 0.34), sw=1.5, opacity=".75")
    g += vol(S, cuff, tint(col, 0.12), sw=3.0, dx=3, dy=2.5, t=0.22, extra=ribs)
    pts = []
    for i in range(22):
        a = 2 * math.pi * i / 22.0
        r = 7.9 + 0.55 * math.sin(i * 2.3) + (0.35 if i % 2 == 0 else -0.35)
        pts.append((3.0 + math.cos(a) * r, -70.5 + math.sin(a) * r * 0.94))
    fluff = path("M-1 -73.5 Q2.5 -75.6 5.5 -73.2 M0.5 -68 Q3.5 -66.4 6.8 -68.4 M-2.6 -70.4 Q-1.6 -71.8 0 -71.2",
                 stroke=shade(CREAM, 0.22), sw=1.3, opacity=".75")
    g += vol(S, blob(pts), CREAM, sw=2.6, dx=2.4, dy=2.4, t=0.24, extra=fluff)
    return g


def doudoune(S, col=ROSE):
    """La doudoune sans manches de la frileuse, sur les côtes : quatre boudins matelassés plus larges que la cage, le col
    montant, la fermeture éclair."""
    R = [(0, -88.5), (8.5, -92.5), (17.5, -88.0), (22.0, -81.5), (23.0, -76.5), (28.5, -71.5), (25.0, -66.5), (29.5, -61.5),
         (25.8, -56.5), (29.5, -51.0), (24.5, -45.0), (0, -43.5)]
    d = blob(R + [(-x, y) for x, y in R[-2:0:-1]])
    seams = "".join(path("M%s %s Q0 %s %s %s" % (N(-w), N(y), N(y + 3.4), N(w), N(y)), stroke=shade(col, 0.4), sw=2.4, opacity=".95")
                    for y, w in ((-76.5, 23.0), (-66.5, 25.0), (-56.5, 25.8)))
    puffs = "".join(ellipse(-15.0, y, 6.0, 2.0, rot=-8, fill=WHITE, opacity=".6") for y in (-81.5, -71.5, -61.5, -51.0))
    zip_ = line(0, -88, 0, -45.5, stroke=shade(col, 0.45), sw=2.2) + "".join(
        line(-1.6, y, 1.6, y, stroke=shade(col, 0.45), sw=1.2) for y in range(-85, -47, 3))
    g = vol(S, d, col, sw=OW - 0.4, dx=4, dy=3.5, t=0.24, extra=seams + puffs + zip_)
    g += rect(-1.9, -85.5, 3.8, 7.0, r=1.4, fill=CREAM, stroke=INK, sw=1.6)            # la tirette
    return g


def tasse(S):
    """La tasse de thé de la frileuse (repère : le milieu du fond), un cœur rose dessus, la vapeur qui monte."""
    body = "M-8 -14.5 L8 -14.5 L7 -1.6 Q7 0.5 5 0.5 L-5 0.5 Q-7 0.5 -7 -1.6 Z"
    heart = path("M0 -5 Q-4.6 -8.6 -2.4 -10.6 Q-0.8 -11.6 0 -9.6 Q0.8 -11.6 2.4 -10.6 Q4.6 -8.6 0 -5 Z", fill=ROSE)
    g = path("M-7.5 -12 Q-13.5 -11.5 -12.6 -7 Q-12 -3.6 -6.8 -4", stroke=INK, sw=5.6) \
        + path("M-7.5 -12 Q-13.5 -11.5 -12.6 -7 Q-12 -3.6 -6.8 -4", stroke=CREAM, sw=2.4)  # l'anse
    g += vol(S, body, CREAM, sw=2.8, dx=3, dy=2.5, t=0.2, extra=heart)
    g += path(ell_d(0, -14.5, 8.0, 2.4), fill=mix(WOOD, BLUSH, 0.35), stroke=INK, sw=2.2)     # le thé
    for x, h in ((-2.8, 14.0), (3.2, 11.0)):
        g += path("M%s -18 Q%s %s %s %s Q%s %s %s %s" % (N(x), N(x - 3.6), N(-18 - h * 0.3), N(x), N(-18 - h * 0.55),
                                                       N(x + 3.6), N(-18 - h * 0.8), N(x), N(-18 - h)),
                  stroke=WHITE, sw=3.0, opacity=".92")
    return g


def casquette(S, col=TWEED):
    """La casquette plate du doyen (repère du cou) : la calotte souple qui avance sur le front, la courte visière, le
    bouton ; le tweed se devine en petits chevrons."""
    crown = "M-37 -48 C-40 -59 -26 -67.5 -2 -67.5 C22 -67.5 41 -60.5 39.5 -49.5 Q1 -56 -37 -48 Z"
    tex = ""
    for y in (-60.5, -55.0):
        for x in range(-28, 32, 8):
            tex += path("M%s %s l2.6 -2 l2.6 2" % (N(x), N(y + (x % 16) * 0.05)), stroke=shade(col, 0.3), sw=1.3, opacity=".75")
    g = vol(S, crown, col, sw=3.0, dx=4, dy=3.5, t=0.24, extra=tex)
    brim = "M-29 -49.5 Q0 -57 29 -49.5 Q26.5 -42.4 0 -42 Q-26.5 -42.4 -29 -49.5 Z"
    g += path(brim, fill=shade(col, 0.3), stroke=INK, sw=2.8)
    g += path("M-23 -48.6 Q0 -54 23 -48.6", stroke=tint(col, 0.35), sw=1.6, opacity=".7")
    g += circle(1.0, -66.6, 2.6, fill=shade(col, 0.12), stroke=INK, sw=1.8)
    return g


def sourcils(gap):
    """Les sourcils broussailleux du doyen : une touffe au-dessus de chaque orbite, le bout qui retombe vers la tempe
    (l'air bonhomme, pas fâché : le côté du nez reste haut)."""
    g = ""
    for sg in (-1, 1):
        x = sg * gap / 2.0
        pts = [(x - sg * 7.5, -42.8), (x - sg * 1.5, -45.6), (x + sg * 6.0, -45.0), (x + sg * 11.5, -41.6), (x + sg * 14.0, -35.6),
               (x + sg * 9.5, -38.4), (x + sg * 3.0, -40.6), (x - sg * 5.5, -40.4)]
        g += path(blob(pts), fill=POIL, stroke=INK, sw=2.2)
        g += path("M%s -43 Q%s -43.6 %s -40.6" % (N(x - sg * 2.0), N(x + sg * 5.0), N(x + sg * 10.5)), stroke=shade(POIL, 0.3), sw=1.2)
    return g


def moustache():
    """La moustache de morse du doyen, sous le nez, qui retombe sur le sourire."""
    R = [(0, -10.6), (5.0, -12.6), (11.0, -12.0), (16.5, -7.6), (18.4, -0.6), (14.2, -2.0), (9.8, -4.0), (5.0, -3.2), (0, -5.0)]
    d = blob(R + [(-x, y) for x, y in R[-2:0:-1]])
    g = path(d, fill=POIL, stroke=INK, sw=2.4)
    for sg in (-1, 1):
        g += path("M%s -9.4 Q%s -7.4 %s -4.0" % (N(sg * 4.0), N(sg * 8.6), N(sg * 12.5)), stroke=shade(POIL, 0.3), sw=1.3)
    return g


def canne(main=(27.0, -50.0), sol=(31.5, -0.5)):
    """La canne du doyen : un bâton de bois, la crosse sous la main, l'embout de caoutchouc."""
    o = Os(col=WOOD, ow=2.6)
    o.dark = WOOD_D
    o.shaft(main, sol, 4.2)
    hook = "M%s %s Q%s %s %s %s Q%s %s %s %s" % (N(main[0]), N(main[1] + 2), N(main[0] - 0.5), N(main[1] - 8.5),
                                                  N(main[0] - 7.5), N(main[1] - 8.0), N(main[0] - 12.0), N(main[1] - 7.5), N(main[0] - 12.5), N(main[1] - 2.5))
    g = o.svg() + path(hook, stroke=INK, sw=4.2 + 2 * 2.6) + path(hook, stroke=WOOD_D, sw=4.2) \
        + path(hook, stroke=tint(WOOD, 0.2), sw=1.6, transform="translate(-0.8 -0.8)")
    g += rect(sol[0] - 3.0, sol[1] - 5.0, 6.0, 5.0, r=1.4, fill=SLATE, stroke=INK, sw=2.0)
    return g


def chapeau_paille(S):
    """Le grand chapeau de paille de la jardinière (repère du cou) : le large bord souple, la calotte ronde, le ruban
    sauge et sa marguerite."""
    cy, rx, ry, rot_ = -50.5, 48.0, 9.5, -3.0
    brim = ell_d(0, cy, rx, ry, rot=rot_, n=24)
    straw = "".join(path(ell_d(0, cy, rx * k, ry * k, rot=rot_, n=24), stroke=shade(PAILLE, 0.3), sw=1.2, opacity=".55") for k in (0.82, 0.66))
    g = vol(S, brim, shade(PAILLE, 0.06), sw=3.0, dx=0, dy=-2.5, t=0.22, extra=straw)
    crown = "M-30.5 -52 C-32 -62 -19 -70 0 -70 C19 -70 32 -62 30.5 -52 Z"
    weave = "".join(path("M-30 %s Q0 %s 30 %s" % (N(y), N(y + 2.6), N(y)), stroke=shade(PAILLE, 0.28), sw=1.2, opacity=".6") for y in (-63.0, -58.0))
    g += vol(S, crown, PAILLE, sw=3.0, dx=4, dy=3.5, t=0.2, extra=weave)
    band = "M-31 -57 Q0 -61.5 31 -57 L30.8 -51.5 Q0 -56 -30.8 -51.5 Z"
    g += vol(S, band, SAUGE, sw=2.6, dx=2, dy=2, t=0.2)
    front = brim_front(0, cy, rx, ry, rot_, irx=31.0, iry=4.2)
    g += vol(S, front, PAILLE, sw=3.0, dx=2, dy=-2, t=0.15,
             extra="".join(path("M%s %s l%s 4.5" % (N(x), N(cy + 2.5 - abs(x) * 0.02), N(x * 0.05)), stroke=shade(PAILLE, 0.3), sw=1.1, opacity=".55")
                           for x in range(-40, 44, 7)))
    return g + daisy(-21.5, -55.0, 6.4)


def tablier(S, col=SAUGE):
    """Le tablier de la jardinière : la bavette sur les côtes, la jupe jusqu'au-dessus des genoux, une poche d'où dépasse
    un sachet de graines, les liens noués à la taille."""
    bib = "M-11.5 -87 L11.5 -87 L13.8 -60 L-13.8 -60 Z"
    skirt = "M-15.5 -62 L15.5 -62 Q21 -47 24 -30.5 Q0 -27 -24 -30.5 Q-21 -47 -15.5 -62 Z"
    stitch = dict(stroke=CREAM, sw=1.3, opacity=".8", stroke_dasharray="2.4 2.2")
    g = path("M-10 -86 L-6 -95 M10 -86 L6 -95", stroke=INK, sw=4.6) + path("M-10 -86 L-6 -95 M10 -86 L6 -95", stroke=col, sw=2.0)
    g += vol(S, skirt, col, sw=OW - 0.6, dx=3.5, dy=3, t=0.24,
             extra=path("M-21 -32.5 Q0 -29.4 21 -32.5", **stitch))
    g += vol(S, bib, col, sw=OW - 0.6, dx=3, dy=2.5, t=0.22, extra=path("M-9.4 -84.6 L9.4 -84.6", **stitch))
    g += path("M-15.5 -61 Q0 -58 15.5 -61", stroke=shade(col, 0.35), sw=2.2)                 # la taille
    for sg in (-1, 1):                                                                         # les liens
        g += path("M%s -61 q%s -4 %s 0.6 q%s 4.4 %s 2" % (N(sg * 15), N(sg * 4), N(sg * 6.5), N(-sg * 2), N(-sg * 5.5)), stroke=INK, sw=4.0)
        g += path("M%s -61 q%s -4 %s 0.6 q%s 4.4 %s 2" % (N(sg * 15), N(sg * 4), N(sg * 6.5), N(-sg * 2), N(-sg * 5.5)), stroke=col, sw=1.8)
    g += rect(-3.5, -56.5, 8.5, 9.5, r=1.2, fill=CREAM, stroke=INK, sw=1.8, transform="rotate(-8 0 -52)")    # le sachet
    g += circle(0.8, -53.0, 2.2, fill=OCRE, transform="rotate(-8 0 -52)")
    g += vol(S, rr_d(-10.5, -51.0, 21.0, 12.5, 2.4), shade(col, 0.08), sw=2.4, dx=2, dy=1.6, t=0.2,
             extra=path("M-8.6 -49.2 L8.6 -49.2", **stitch))
    return g


def pot_fleur(S):
    """Le petit pot de la jardinière (repère : le milieu du fond) : la terre cuite, le rebord, une pousse à deux feuilles."""
    g = path("M0 -13 Q-0.6 -19 1.5 -25", stroke=INK, sw=4.6) + path("M0 -13 Q-0.6 -19 1.5 -25", stroke=GREEN, sw=2.2)
    g += leaf(1.5, -25.0, 11.0, 6.4, rot=-128.0, col=GREEN, sw=2.0) + leaf(1.5, -25.0, 10.0, 6.0, rot=-40.0, col=GREEN, sw=2.0)
    g += vol(S, "M-7.4 -11 L7.4 -11 L5.6 0 L-5.6 0 Z", TERRE, sw=2.6, dx=2.5, dy=2, t=0.24)
    g += vol(S, rr_d(-9.0, -14.6, 18.0, 4.8, 1.6), tint(TERRE, 0.1), sw=2.4, dx=2, dy=1.5, t=0.22)
    return g


def arrosoir(S, col=TEAL):
    """Le petit arrosoir de la jardinière (repère : le poing, sur l'anse du dessus) : la panse pend dessous, le bec part
    vers la droite et finit par sa pomme. Le bleu-vert de l'arrosoir du bureau."""
    da = "M-7.4 10 C-7.4 -2.8 7.4 -2.8 7.4 10"
    g = tube(da, 3.0, shade(col, 0.20), ow=2.6)
    g += path(da, stroke=tint(col, 0.25), sw=1.2, transform="translate(-0.6 -0.6)")
    p0, tip = (6.5, 24.5), (21.0, 8.5)                  # le bec : de la panse à la pomme
    ux, uy = tip[0] - p0[0], tip[1] - p0[1]
    ln = math.hypot(ux, uy)
    ux, uy = ux / ln, uy / ln
    nx, ny = -uy, ux
    p1 = (tip[0] - ux * 5.0, tip[1] - uy * 5.0)
    c = (tip[0] - ux * 1.4, tip[1] - uy * 1.4)
    bec = [(p0[0] + nx * 3.4, p0[1] + ny * 3.4), (p1[0] + nx * 1.9, p1[1] + ny * 1.9),
           (p1[0] - nx * 1.9, p1[1] - ny * 1.9), (p0[0] - nx * 3.4, p0[1] - ny * 3.4)]
    g += vol(S, poly(bec), col, sw=2.8, dx=1.5, dy=1.5, t=0.26, soft=False)
    cone = [(p1[0] + nx * 1.9, p1[1] + ny * 1.9), (c[0] + nx * 4.6, c[1] + ny * 4.6),
            (c[0] - nx * 4.6, c[1] - ny * 4.6), (p1[0] - nx * 1.9, p1[1] - ny * 1.9)]
    g += path(poly(cone), fill=shade(col, 0.26), stroke=INK, sw=2.6)
    g += ellipse(c[0], c[1], 1.9, 4.6, rot=math.degrees(math.atan2(uy, ux)), fill=tint(col, 0.5), stroke=INK, sw=2.2)
    d = "M-11 9 L11 9 L10 26.2 Q10 28.6 7.6 28.6 L-7.6 28.6 Q-10 28.6 -10 26.2 Z"     # la panse
    ex = rect(-12, 21.0, 24, 2.8, fill=tint(col, 0.32), opacity=".85")
    ex += ellipse(-6.2, 15.4, 1.5, 3.8, rot=6, fill=WHITE, opacity=".5")
    g += vol(S, d, col, sw=3.0, dx=3.6, dy=2.8, t=0.26, extra=ex)
    g += path(ell_d(0, 8.8, 11.4, 2.7), fill=tint(BLUE, 0.30), stroke=INK, sw=2.6)   # l'ouverture : on voit l'eau
    g += path("M-6 8 Q0 6.4 6 8", stroke=WHITE, sw=1.3, opacity=".8")
    return g


def casque_audio(S, col=CANARD):
    """Le casque audio de la mélomane (repère du cou) : l'arceau par-dessus le crâne, deux gros écouteurs sur les tempes
    (il n'y a pas d'oreilles : ils tiennent quand même), les coussinets crème."""
    band = "M-35.5 -33 C-38.5 -51 -23 -64.5 0 -64.5 C23 -64.5 38.5 -51 35.5 -33"
    g = tube(band, 5.6, col, ow=2.8) + path("M-27 -52 Q-16 -61.5 0 -62", stroke=tint(col, 0.4), sw=1.8, opacity=".85")
    for sg in (-1, 1):
        x = sg * 39.5
        g += ellipse(sg * 34.0, -27.0, 4.6, 11.0, fill=CREAM, stroke=INK, sw=2.6)
        g += rect(x - 2.6, -42.0, 5.2, 7.0, r=1.4, fill=shade(col, 0.2), stroke=INK, sw=2.0)
        g += vol(S, ell_d(x, -27.0, 8.4, 12.6), col, sw=3.0, dx=sg * 2.5 + 1.0, dy=2.5, t=0.26,
                 extra=ellipse(x + sg * 1.2, -27.0, 4.2, 7.4, fill=tint(col, 0.25), opacity=".8"))
    return g


def baladeur(S, col=CANARD):
    """Le baladeur accroché au bassin, sur la hanche droite de l'image, sa cassette, et le fil en tire-bouchon qui monte
    vers le casque."""
    a, b = (15.5, -61.0), (4.0, -86.0)
    L = math.hypot(b[0] - a[0], b[1] - a[1])
    tx, ty = (b[0] - a[0]) / L, (b[1] - a[1]) / L
    nx, ny = -ty, tx
    pts = []
    for i in range(73):
        s = i / 72.0
        th = 2 * math.pi * 6.0 * s
        r = 2.6 * min(1.0, s * 6.0, (1.0 - s) * 6.0)
        pts.append((a[0] + tx * L * s + tx * r * math.cos(th) + nx * r * math.sin(th),
                    a[1] + ty * L * s + ty * r * math.cos(th) + ny * r * math.sin(th)))
    cord = "M" + " L".join(pt(p) for p in pts)
    g = path(cord, stroke=INK, sw=3.6) + path(cord, stroke=shade(col, 0.15), sw=1.6)
    # la fenêtre de la cassette : la bande brune tendue entre deux petites bobines (pas deux gros yeux : on y verrait un visage)
    win = rr_d(11.4, -57.0, 12.2, 8.0, 1.6)
    tape = rect(12.6, -53.8, 9.8, 2.2, fill=mix(WOOD_D, INK, 0.35)) + circle(14.4, -52.7, 1.1, fill=CREAM, stroke=INK, sw=1.0) \
        + circle(20.6, -52.7, 1.1, fill=CREAM, stroke=INK, sw=1.0)
    g += vol(S, rr_d(9.5, -60.5, 16.0, 19.5, 3.2), col, sw=2.8, dx=2.5, dy=2, t=0.24,
             extra=path(win, fill=CREAM) + tape + line(12.5, -46.0, 22.5, -46.0, stroke=tint(col, 0.4), sw=1.6))
    g += rect(12.0, -63.0, 4.4, 3.0, r=0.8, fill=OCRE, stroke=INK, sw=1.4) + rect(18.0, -63.0, 4.4, 3.0, r=0.8, fill=ROSE, stroke=INK, sw=1.4)
    return g


def casque_chantier(S, col=ABRICOT):
    """Le casque de chantier de la bricoleuse (repère du cou) : la coque bombée, l'arête du milieu, le rebord et la courte
    visière au-dessus des orbites."""
    shell = "M-35.5 -47 C-37.5 -60 -22 -68.5 0 -68.5 C22 -68.5 37.5 -60 35.5 -47 Q0 -54 -35.5 -47 Z"
    ridge = "M-5.4 -50.5 Q-5.8 -61 -3.2 -68 L3.2 -68 Q5.8 -61 5.4 -50.5 Z"
    g = vol(S, shell, col, sw=3.0, dx=4.5, dy=4, t=0.24,
            extra=path(ridge, fill=tint(col, 0.22)) + path("M-5.4 -50.5 Q-5.8 -61 -3.2 -68 M5.4 -50.5 Q5.8 -61 3.2 -68",
                                                          stroke=shade(col, 0.3), sw=1.5))
    g += gloss(-19.0, -60.0, 3.6, 7.0, rot=38, op=0.7)
    rim = "M-39 -48.5 Q0 -56.5 39 -48.5 Q40 -44.6 36.6 -43.6 Q0 -51.5 -36.6 -43.6 Q-40 -44.6 -39 -48.5 Z"
    g += path(rim, fill=shade(col, 0.12), stroke=INK, sw=2.6)
    peak = "M-22 -50.8 Q0 -56.6 22 -50.8 Q19.5 -43.4 0 -42.4 Q-19.5 -43.4 -22 -50.8 Z"
    g += path(peak, fill=shade(col, 0.2), stroke=INK, sw=2.6) + path("M-17 -50.2 Q0 -54.6 17 -50.2", stroke=tint(col, 0.35), sw=1.5, opacity=".75")
    return g


def ceinture_outils(S):
    """La ceinture à outils de la bricoleuse, sur le bassin : la courroie, sa boucle, deux poches ; le manche d'un
    marteau et un tournevis dépassent."""
    g = ""
    # ce qui dépasse des poches (derrière elles)
    g += rect(15.4, -64.0, 4.2, 18.0, r=1.6, fill=WOOD, stroke=INK, sw=2.0, transform="rotate(10 17.5 -50)")      # le manche
    g += rect(12.0, -67.6, 11.0, 5.2, r=1.2, fill=STEEL, stroke=INK, sw=2.0, transform="rotate(10 17.5 -50)")     # sa tête
    g += rect(-19.6, -61.0, 3.6, 11.0, r=1.4, fill=ROSE, stroke=INK, sw=1.8, transform="rotate(-12 -17.8 -50)")    # le tournevis
    g += line(-17.8, -61.5, -18.6, -66.5, stroke=INK, sw=3.4, transform="rotate(-12 -17.8 -50)")
    g += line(-17.8, -61.5, -18.6, -66.5, stroke=STEEL, sw=1.6, transform="rotate(-12 -17.8 -50)")
    strap = "M-21.5 -52.5 Q0 -49 21.5 -52.5 L21.5 -46 Q0 -42.6 -21.5 -46 Z"
    g += vol(S, strap, CUIR, sw=2.6, dx=2, dy=1.5, t=0.22,
             extra=path("M-19.5 -49.6 Q0 -46.2 19.5 -49.6", stroke=tint(CUIR, 0.35), sw=1.2, opacity=".8", stroke_dasharray="2.4 2.2"))
    g += rect(-3.4, -48.8, 6.8, 6.0, r=1.2, fill=OCRE, stroke=INK, sw=1.8)                        # la boucle
    for sg in (-1, 1):
        d = rr_d(sg * 17.5 - 7.0, -50.0, 14.0, 14.5, 2.6)
        g += vol(S, d, shade(CUIR, 0.06), sw=2.6, dx=sg * 1.5 + 1.0, dy=1.5, t=0.24,
                 extra=path("M%s -46.4 L%s -46.4" % (N(sg * 17.5 - 5.0), N(sg * 17.5 + 5.0)), stroke=tint(CUIR, 0.3), sw=1.4))
    return g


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


def p_note(S=None):
    """La note qui s'envole du casque de la mélomane quand elle attend (le pendant du « z » du rêveur) ; son repère : le
    milieu de la tête de la note."""
    stem = line(2.4, -1.4, 2.4, -19.0, stroke=INK, sw=2.6)
    flag = path("M2.4 -19.4 Q9.4 -17.2 9.6 -9.4 Q7.6 -13.2 2.4 -13.6 Z", fill=INK, stroke=INK, sw=1.4)
    return stem + flag + ellipse(-2.4, 0.0, 5.6, 4.2, rot=-22, fill=CANARD, stroke=INK, sw=2.4) \
        + ellipse(-3.8, -1.0, 1.8, 1.0, rot=-22, fill=WHITE, opacity=".8")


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
def perso(ident, name, detail, corps, tete, tilt=0.0, echelle=1.0, ennui=False, cou=COU, manie=""):
    """manie : un petit geste que le jeu ajoute à l'attente (« musique » : la tête bat la mesure, une note s'envole)."""
    return dict(id=ident, name=name, detail=detail, corps=corps, tete=tete, tilt=tilt, echelle=echelle, ennui=ennui, cou=cou,
                manie=manie)


def bras_pot(o, ep=1.0):
    """Le bras gauche de l'image, au travail : la main à plat sous le pot de colle."""
    return bras((-20, -77), (-27.5, -63.5), (-18.0, -47.0), o, ep=ep)


def pot_en_main(S):
    return at(p_pot(S), POT[0], POT[1])


# Les cinq se distinguent d'un coup d'œil (11 déc. 2026 ; avant, le même pantin aux détails près) : chacun sa carrure, sa
# posture, sa couleur et une pièce qui se lit à 70 px, sur la tête (elle reste au travail) et sur le corps.
#   le zélé      grand et sec, pieds joints ; visière verte de comptable, cravate bleue ; au repos il lève la main
#   la déléguée  trapue, os épais, campée jambes écartées ; béret rouge, brassard rouge, poing sur la hanche, tract
#   le rêveur    avachi, bras ballants, genoux rentrés, tête penchée ; longue écharpe lilas, crayon scotché à la tempe
#   le nouveau   tout petit, grosse tête ronde, pieds en dedans, mains jointes ; besace brune en bandoulière, badge
#   le binoclard tête en œuf, lunettes rondes, mains dans le dos ; pull sans manches moutarde
def s_zele(S, pose="repos"):
    """Le zélé : grand et sec, visière verte de comptable, cravate bleue trop courte. Au repos, il lève la main : on ne
    lui a encore rien confié, mais il est volontaire."""
    o = Os()
    pot = hand = ""
    if pose == "travail":
        bras_pot(o, 0.9)
        pot = pot_en_main(S)
    else:
        bras((-20, -77), (-23.5, -62.5), (-22.5, -47.5), o, ep=0.9)                  # au garde-à-vous
        bras((20, -77), (35, -87), (44, -104), o, main=False, ep=0.9)                # « moi ! »
        hand = main_levee((35, -87), (44, -104), 0.9)
    corps = jambes(0.84, ep=0.9) + bassin(S, 0.95) + cage(S, large=0.96) + cravate(BLUE) + o.svg() + hand + pot
    return perso("zele", "Le zélé", "visière verte, cravate bleue, la main levée", corps, crane(S, "ronds", "sourire", front=visiere()))


def s_deleguee(S, pose="repos"):
    """La déléguée syndicale : trapue, campée jambes écartées ; béret et brassard rouges, un poing sur la hanche, un tract
    à la main."""
    o = Os()
    if pose == "travail":
        bras_pot(o, 1.15)
        front = brassard((-20, -77), (-27.5, -63.5)) + pot_en_main(S)
    else:
        bras((-20, -77), (-33, -66), (-19.5, -52.5), o, ep=1.15)
        bras((20, -77), (28.5, -64), (33, -77.5), o, ep=1.15)
        front = brassard((-20, -77), (-33, -66)) + at(tract(), 38.5, -88, rot=12)
    corps = jambes(1.24, ep=1.15) + bassin(S, 1.14) + cage(S, large=1.1) + o.svg() + front
    tete = at(crane(S, "decides", "dents", front=beret()), 0, 0, 0.95)        # (béret compris, elle tient sous les textes de l'Atelier)
    return perso("deleguee", "La déléguée", "béret et brassard rouges, tract", corps, tete, echelle=0.97)


def s_reveur(S, pose="repos"):
    """Le rêveur : avachi, les bras ballants, une longue écharpe lilas, le crayon scotché à la tempe, les orbites
    mi-closes. C'est lui qui s'ennuie, et qui bâille."""
    o = Os()
    pot = ""
    if pose == "travail":
        bras_pot(o)
        pot = pot_en_main(S)
    else:
        bras((-20, -77), (-24.5, -60), (-26, -41.5), o)
        bras((20, -77), (24.5, -60), (26.5, -41.5), o)
    corps = echarpe_dos() + jambes(1.1, genou=-2.2) + bassin(S) + cage(S) + echarpe(S) + o.svg() + pot
    tete = crane(S, "mi-clos", "o", front=at(crayon(), 33.5, -40, rot=24))
    return perso("reveur", "Le rêveur", "écharpe lilas, crayon scotché à la tempe", corps, tete, tilt=9.0, echelle=0.95, ennui=True)


def s_nouveau(S, pose="repos"):
    """Le petit nouveau : une grosse tête ronde, sa besace neuve en bandoulière, son badge autour du cou, les pieds en
    dedans et les mains jointes, des orbites comme des soucoupes."""
    o = Os()
    if pose == "travail":
        bras_pot(o)
        devant = besace(S) + badge() + o.svg() + pot_en_main(S)
    else:
        bras((-20, -77), (-22, -62), (-5.5, -52.5), o)
        bras((20, -77), (22, -62), (5.5, -52.5), o)
        devant = besace(S) + badge() + o.svg()
    corps = jambes(0.9, genou=-1.2, pied=12) + bassin(S) + cage(S) + devant
    tete = at(crane(S, "etoiles", "petit", rx=10.2, ry=12.2), 0, 0, 1.13)
    return perso("nouveau", "Le petit nouveau", "besace neuve, badge, mains jointes", corps, tete, tilt=-5.0, echelle=0.88)


def s_binocle(S, pose="repos"):
    """Le binoclard : une tête en œuf, de grandes lunettes rondes, un pull sans manches moutarde, les mains dans le dos,
    l'air de celui qui a lu la notice."""
    o = Os()
    back = pot = ""
    if pose == "travail":
        bras_pot(o, 0.92)
        pot = pot_en_main(S)
    else:
        b = Os()
        bras((-20, -77), (-24.5, -62), (-12, -52), b, main=False, ep=0.92)
        bras((20, -77), (24.5, -62), (12, -52), b, main=False, ep=0.92)
        back = b.svg()
    corps = jambes(0.88, ep=0.92) + bassin(S) + back + cage(S) + gilet(S) + o.svg() + pot
    tete = group(crane(S, "ronds", "sourire", rx=7.6, ry=9.2, gap=30.0, front=lunettes(30.0)), transform="scale(0.93 1.12)")
    return perso("binocle", "Le binoclard", "tête en œuf, lunettes rondes, pull moutarde", corps, tete, echelle=0.93)


# Les cinq derniers (11 déc. 2026 au soir : « rajoutes-en 5 autres qu'on en ait 10 différents »). Même règle que les cinq
# premiers : une carrure, une posture, une couleur qu'aucun autre ne porte, une pièce sur la tête (elle reste au travail)
# et une sur le corps (elle reste dans le bureau).
#   la frileuse   petite et toute ronde ; bonnet à pompon et doudoune sans manches roses ; une tasse de thé, genoux serrés
#   le doyen      tassé, jambes arquées ; casquette plate en tweed, sourcils et moustache blancs, nœud papillon ; une canne
#   la jardinière grand chapeau de paille à marguerite, tablier sauge ; une pousse en pot levée à côté de la joue
#   la mélomane   longue et fine ; casque audio et baladeur bleu canard ; la main sur l'écouteur, les yeux fermés, le pied
#                 qui bat la mesure
#   la bricoleuse solide ; casque de chantier abricot, ceinture à outils ; bras croisés, clin d'œil
ENFONCE = 3.5    # le doyen rentre la tête dans les épaules : son crâne est dessiné plus bas sur le cou


def noeud_pap():
    """Le nœud papillon du doyen, ardoise, juste sous la mâchoire (rentrée dans les épaules)."""
    return bow(0.0, -72.0, 0.42, SLATE, sw=2.2)


def claque(x, y):
    """Un claquement de doigts : trois petits traits qui partent de la main."""
    g = ""
    for a in (-75.0, -35.0, 5.0):
        r = math.radians(a)
        g += line(x + math.cos(r) * 8.0, y + math.sin(r) * 8.0, x + math.cos(r) * 12.5, y + math.sin(r) * 12.5, stroke=INK, sw=2.0)
    return g


def jambes_tape(ecart=1.0, ep=1.0):
    """Les jambes de la mélomane : la gauche de l'image bien plantée, la droite qui bat la mesure (genou en dehors,
    talon levé, la pointe au sol)."""
    o = Os()
    hip, knee, ankle = (-7.4, -38.5), (-8.6 * ecart, -24.5), (-9.4 * ecart, -9.5)
    o.shaft(hip, knee, 6.2 * ep).shaft(knee, ankle, 6.2 * ep).knob(knee, 4.3 * ep)
    o.oval((-(12.6 * ecart + 0.6), -5.2), 8.8, 5.0, rot=-4)
    hip, knee, ankle = (7.4, -38.5), (12.8, -25.5), (12.0, -12.5)
    o.shaft(hip, knee, 6.2 * ep).shaft(knee, ankle, 6.2 * ep).knob(knee, 4.3 * ep)
    o.oval((16.4, -6.6), 8.6, 4.8, rot=24)
    return o.svg()


def s_frileuse(S, pose="repos"):
    """La frileuse : petite et toute ronde dans sa doudoune sans manches, le bonnet à pompon enfoncé jusqu'aux orbites,
    les dents qui claquent. Au repos, elle se réchauffe les phalanges sur une tasse de thé, genoux serrés."""
    o = Os()
    if pose == "travail":
        bras_pot(o, 0.95)
        devant = o.svg() + pot_en_main(S)
    else:
        bras((-20, -77), (-25.0, -63.0), (-10.5, -56.5), o, ep=0.95)
        bras((20, -77), (25.0, -63.0), (10.5, -56.5), o, ep=0.95)
        devant = at(tasse(S), 0.0, -50.0) + o.svg()
    corps = jambes(0.86, ep=0.95, genou=-2.6, pied=10) + bassin(S) + cage(S) + doudoune(S) + devant
    tete = crane(S, "ronds", "grelotte", front=bonnet(S))
    return perso("frileuse", "La frileuse", "bonnet à pompon, doudoune rose, tasse de thé", corps, tete, tilt=-4.0, echelle=0.88)


def s_doyen(S, pose="repos"):
    """Le doyen : stagiaire depuis toujours. Casquette plate, sourcils et moustache de morse tout blancs, nœud papillon,
    jambes arquées. Au repos, une main sur sa canne, l'autre dans le creux du dos."""
    o = Os()
    back = ""
    if pose == "travail":
        bras_pot(o, 0.92)
        devant = o.svg() + pot_en_main(S)
    else:
        b = Os()
        bras((-20, -77), (-27.0, -64.0), (-13.0, -52.0), b, main=False, ep=0.92)
        back = b.svg()
        bras((20, -77), (28.5, -63.0), (27.0, -50.0), o, ep=0.92)
        devant = canne() + o.svg()
    corps = jambes(1.0, ep=0.92, genou=2.6) + bassin(S) + back + cage(S) + noeud_pap() + devant
    face = sourcils(30.0) + moustache() + at(casquette(S), 0.0, -3.5)
    tete = at(crane(S, "ronds", "sourire", rx=8.4, ry=10.0, gap=30.0, front=face), 0.0, ENFONCE)
    return perso("doyen", "Le doyen", "casquette plate, moustache blanche, canne", corps, tete, tilt=5.0, echelle=0.88)


def s_jardiniere(S, pose="repos"):
    """La jardinière : grand chapeau de paille à marguerite, tablier sauge, grand sourire. Au repos, elle montre sa pousse
    dans un petit pot, levée à côté de la joue, l'arrosoir pendu à l'autre main."""
    o = Os()
    if pose == "travail":
        bras_pot(o)
        devant = o.svg() + pot_en_main(S)
    else:
        bras((-20, -77), (-33.0, -67.0), (-44.0, -74.0), o)
        bras((20, -77), (25.5, -61.0), (27.5, -45.5), o)
        devant = at(arrosoir(S), 27.5, -45.5) + o.svg() + at(pot_fleur(S), -44.5, -78.5)
    corps = jambes(1.0) + bassin(S) + cage(S) + tablier(S) + devant
    tete = crane(S, "ronds", "grand", front=chapeau_paille(S))
    return perso("jardiniere", "La jardinière", "chapeau de paille, tablier sauge, pousse et arrosoir", corps, tete, tilt=-3.0, echelle=0.92)


def s_melomane(S, pose="repos"):
    """La mélomane : longue et fine, grand casque audio bleu canard, baladeur à la hanche, les yeux fermés de bonheur.
    Au repos, une main sur l'écouteur, l'autre qui claque des doigts, un pied qui bat la mesure."""
    o = Os()
    if pose == "travail":
        bras_pot(o, 0.88)
        devant = o.svg() + pot_en_main(S)
        legs = jambes(0.92, ep=0.88)
    else:
        bras((-20, -77), (-36.0, -87.0), (-47.0, -103.0), o, ep=0.88)
        bras((20, -77), (29.5, -63.0), (31.0, -48.5), o, ep=0.88)
        devant = o.svg() + claque(31.0, -48.5)
        legs = jambes_tape(0.92, ep=0.88)
    corps = legs + bassin(S) + cage(S) + baladeur(S) + devant
    tete = crane(S, "rieurs", "sourire", front=casque_audio(S))
    return perso("melomane", "La mélomane", "casque audio, baladeur, le pied qui bat", corps, tete, tilt=-6.0, echelle=0.94,
                 manie="musique")


def s_bricoleuse(S, pose="repos"):
    """La bricoleuse : solide, casque de chantier abricot, ceinture à outils. Au repos, les bras croisés et un clin
    d'œil : elle a ce qu'il faut."""
    o = Os()
    if pose == "travail":
        bras_pot(o, 1.05)
        devant = o.svg() + pot_en_main(S)
    else:
        b = Os()
        bras((-20, -77), (-24.5, -61.5), (10.5, -66.5), b, ep=1.05)
        bras((20, -77), (24.5, -62.5), (-11.0, -69.0), o, ep=1.05)
        devant = b.svg() + o.svg()
    corps = jambes(1.12, ep=1.05) + bassin(S, 1.05) + cage(S, large=1.04) + ceinture_outils(S) + devant
    tete = crane(S, "clin", "dents", front=casque_chantier(S))
    return perso("bricoleuse", "La bricoleuse", "casque de chantier, ceinture à outils, bras croisés", corps, tete, tilt=-3.0, echelle=0.94)


def torse(S, ident):
    """Le tronc d'un stagiaire et ce qu'il porte, sans bras ni jambes : pour les stagiaires du bureau (export_bureau.py),
    qui marchent avec des bras et des jambes communs. Mêmes pièces, mêmes proportions que dans l'Atelier."""
    return {"zele": lambda: bassin(S, 0.95) + cage(S, large=0.96) + cravate(BLUE),
            "deleguee": lambda: bassin(S, 1.14) + cage(S, large=1.1),
            "reveur": lambda: echarpe_dos() + bassin(S) + cage(S) + echarpe(S),
            "nouveau": lambda: bassin(S) + cage(S) + besace(S) + badge(),
            "binocle": lambda: bassin(S) + cage(S) + gilet(S),
            "frileuse": lambda: bassin(S) + cage(S) + doudoune(S),
            "doyen": lambda: bassin(S) + cage(S) + noeud_pap(),
            "jardiniere": lambda: bassin(S) + cage(S) + tablier(S),
            "melomane": lambda: bassin(S) + cage(S) + baladeur(S),
            "bricoleuse": lambda: bassin(S, 1.05) + cage(S, large=1.04) + ceinture_outils(S)}[ident]()


# Les cinq premiers d'abord : leurs images gardent leur rang (et donc la graine de leur grain de papier) à l'export.
STAGIAIRES = [s_zele, s_deleguee, s_reveur, s_nouveau, s_binocle, s_frileuse, s_doyen, s_jardiniere, s_melomane, s_bricoleuse]
# Qui occupe chaque place de la rangée (une par niveau de l'Atelier, dix au plus) : les dix, chacun une fois. Un ancien,
# un nouveau, et ainsi de suite (dès le deuxième niveau, on en voit un nouveau) ; deux voisins n'ont jamais la même
# couleur dominante ni la même taille.
RANGEE = [0, 6, 1, 7, 2, 9, 3, 8, 4, 5]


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
    S = Svg(W, 2400)
    header(S, "Les stagiaires squelettes", "Dix pantins de papier pour l'Atelier, un par niveau. Mêmes gestes que les âmes : un aplat, une ombre à droite, un cerne brun, un reflet.")
    # 1. au repos, en grand : les cinq premiers, puis les cinq derniers
    cw = (W - 120) / 5.0
    for b, (y1, titre) in enumerate(((150, "au repos : les cinq premiers"), (636, "au repos : les cinq derniers"))):
        gy = bande(S, 60, y1, W - 120, 396)
        for i, f in enumerate(STAGIAIRES[b * 5:b * 5 + 5]):
            cx = 60 + cw * i + cw / 2.0
            g, p = montage(S, f, "repos")
            S.add(at(g, cx, gy, 2.2))
            S.add(text(cx, y1 + 396 + 34, p["name"], 27, "Patrick Hand", anchor="middle"))
            S.add(text(cx, y1 + 396 + 58, p["detail"], 21, "Caveat", fill=muted, anchor="middle"))
        S.add(text(78, y1 + 32, titre, 22, "Special Elite", fill=mix(INK, PANEL, 0.4)))
    # 2. au travail : le pinceau trempe, puis se lève (les dix, dans le même ordre)
    y2 = 1136
    gy = bande(S, 60, y2, W - 120, 300)
    cw2 = (W - 120) / 10.0
    for i, f in enumerate(STAGIAIRES):
        cx = 60 + cw2 * i + cw2 / 2.0
        g, _ = montage(S, f, "travail", TREMPE if i % 2 == 0 else GESTE, tilt=-6.0 if i % 2 == 0 else 5.0)
        S.add(at(g, cx, gy, 1.3))
    S.add(text(78, y2 + 32, "au travail : le pinceau trempe dans le pot, se lève, bat trois fois, et recommence", 22, "Special Elite",
               fill=mix(INK, PANEL, 0.4)))
    # 3. les pièces du pantin
    y3 = 1462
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
    # 5. la note de la mélomane
    nx = 1280
    S.add(rect(nx, py, 520, 250, r=18, fill=PANEL, stroke=INK, sw=3))
    g, _ = montage(S, s_melomane, "repos")
    S.add(at(g, nx + 150, py + 212, 1.3))
    for i, (dx, dy, a, k2) in enumerate(((250, 150, -8, 2.2), (320, 104, 6, 2.0), (390, 64, -4, 1.7))):
        S.add(at(p_note(S), nx + dx, py + dy, k2, rot=a))
    S.add(text(nx + 260, py + 236, "la mélomane bat la mesure ; une note s'envole", 21, "Patrick Hand", fill=muted, anchor="middle"))
    # 6. la rangée de dix, à la taille du jeu (× 2 sur la planche : 70 px entre deux places)
    ry = py + 250 + 30
    S.add(rect(60, ry, W - 120, 250, r=18, fill=PANEL, stroke=INK, sw=3))
    n = len(RANGEE)
    for i, who in enumerate(RANGEE):
        g, _ = montage(S, STAGIAIRES[who], "repos" if i % 3 else "travail", GESTE)
        S.add(at(g, W / 2.0 + (i - (n - 1) / 2.0) * 140, ry + 196, 0.97))
    S.add(text(W / 2.0, ry + 236, "la rangée, comme dans l'Atelier : un ancien, un nouveau, et ainsi de suite", 21, "Patrick Hand",
               fill=muted, anchor="middle"))
    # légende
    y4 = ry + 250 + 44
    notes = ["La déléguée syndicale porte son brassard rouge sur l'humérus. Chacun n'apparaît qu'une fois dans la rangée.",
             "Le jeu anime les pièces : le corps se balance autour des pieds, la tête penche autour du cou, le bras pivote à l'épaule puis au coude.",
             "Avec « mouvement réduit », chacun garde une pose fixe."]
    for i, ln in enumerate(notes):
        S.add(text(60, y4 + i * 30, ln, 23, "Patrick Hand", fill=mix(INK, PAPER, 0.2)))
    S.h = y4 + len(notes) * 30 + 10
    os.makedirs(os.path.join(HERE, "svg"), exist_ok=True)
    render(S.tostring(1.25), os.path.join(OUT, "planche_v3_squelettes.png"), svg_out=os.path.join(HERE, "svg", "planche_v3_squelettes.svg"))


def essai():
    """Contrôle rapide : tous au repos, puis au travail dans les deux positions du bras, sur le fond de l'Atelier (cinq
    par bande : les cinq premiers, puis les cinq derniers)."""
    k, cw = 3.0, 300
    S = Svg(cw * 5, 2880, bg=PANEL)
    for r, (pose, ang, tl) in enumerate((("repos", None, None), ("travail", TREMPE, -6.0), ("travail", GESTE, 5.0))):
        for i, f in enumerate(STAGIAIRES):
            g, _ = montage(S, f, pose, ang, tilt=tl)
            S.add(at(g, cw * (i % 5) + cw / 2.0, 470 + r * 480 + (i // 5) * 1440, k))
    render(S.tostring(1.0), os.path.join(TMP, "sq_test.png"), grain=False)
    # à la taille du jeu : la rangée entière, espacée comme dans l'Atelier (InternArt.slot_x), au repos puis au travail
    n = len(RANGEE)
    step = min(90.0, 700.0 / n)
    S = Svg(832, 260, bg=PANEL)
    for r, pose in enumerate(("repos", "travail")):
        for i, who in enumerate(RANGEE):
            g, _ = montage(S, STAGIAIRES[who], pose, GESTE if i % 2 else TREMPE)
            S.add(at(g, 416 + (i - (n - 1) / 2.0) * step, 110 + r * 130, 0.5 * 0.97))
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
