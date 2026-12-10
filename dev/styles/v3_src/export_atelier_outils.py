# -*- coding: utf-8 -*-
"""Desk 404 · outils et petits éléments des mini-jeux de réparation de l'Atelier (style V3) -> images du jeu.
Rendu librsvg en mémoire : aucune fenêtre, Godot n'est pas lancé.

Usage :
    python3 export_atelier_outils.py <dossier_sortie>             écrit les PNG et pivots.json
    python3 export_atelier_outils.py <dossier_sortie> --planche   écrit aussi _planche.png (bois moyen et papier)

Sorties, au double de la taille logique (1 unité de dessin = 1 px d'image = 0,5 px du jeu), fond transparent, rognées
au plus juste (2 px de marge, sur des pixels pairs). Le grain de papier est posé sur la couleur seulement, avec une
graine fixe par image : deux exports successifs donnent les mêmes fichiers.
pivots.json : {"nom": {"w": largeur, "h": hauteur, "pivot": [x, y]}} en px d'image (l'aiguille a aussi "chas").
Lumière en haut à gauche, comme les objets trouvés.
"""
import json, math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *            # noqa: E402,F401

TEX = 2.0            # px d'image par px logique
CW, CH = 560, 560    # toile de rendu (rognée ensuite)
OX, OY = 280, 280    # origine du dessin dans la toile : le pivot de chaque pièce
PAD = 2              # marge autour du rognage, en px d'image
GRAINE = 5150

ACIER = mix("#aab3c2", WHITE, 0.52)     # acier clair, gris bleuté très pâle
ACIER_M = mix("#aab3c2", WHITE, 0.22)   # acier moyen (viroles)
COLLE = "#a3a7c0"


# ------------------------------------------------------------------ petites aides
def hl(d, sw=3.0, op=0.7):
    return path(d, stroke=WHITE, sw=sw, opacity=N(op))


def trou(cx, cy, rx, ry, rot_=0.0, n=16, sens=-1):
    """Ellipse tracée à l'envers (sens = -1) : ajoutée à un chemin, elle y perce un vrai trou."""
    pts = arc_pts(cx, cy, rx, ry, 0, 360.0 * (n - 1) / n, n - 1, rot_)
    return blob(pts[::-1] if sens < 0 else pts)


def pol(r, a):
    return (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)))


def ech(g, s):
    """Met un dessin à l'échelle autour de son pivot."""
    return group(g, transform="scale(%.3f)" % s)


def ombre_sol(rx, ry=8.0, dx=5.0, op=0.32):
    """Ombre de contact d'un objet posé sur l'établi (pivot = milieu de la base)."""
    return ellipse(dx, 1.5, rx, ry, fill=SHADOW, opacity=N(op), filter="url(#soft3)")


# ------------------------------------------------------------------ outils tenus sous la souris
def o_aiguille(S):
    """Aiguille à coudre : pointe au pivot (0, 0), chas en haut à droite."""
    ang = -45.0
    up = [(0, 0), (26, -2.5), (62, -4.0), (96, -4.8), (108, -7.4), (123, -8.0), (135, -6.2), (141, 0)]
    lo = [(x, -y) for x, y in up][::-1]
    d_out = "M0 0 " + spline_seg(up) + " " + spline_seg(lo) + " Z"
    chas = (121.0, 0.0)
    d_trou = trou(chas[0], chas[1], 11.0, 3.7)
    g = vol(S, d_out + " " + d_trou, ACIER, sw=0, dx=0.0, dy=2.2, t=0.34)
    g += hl("M16 -1.2 L94 -2.3", 1.6, 0.85)
    g += path(d_out, stroke=INK, sw=2.4) + path(d_trou, stroke=INK, sw=1.8)
    return rot(g, ang), {"chas": rot_pt(chas, ang)}


def o_chiffon(S):
    """Chiffon doux plié, vu de dessus : liseré crème cousu, plis, un coin replié."""
    c = tint(BLUE, 0.5)
    a, b = (28, -47), (63, -8)                        # la pliure du coin replié
    pts = [b, (66, 18), (59, 42), (28, 50), (-14, 53), (-50, 47), (-64, 30), (-66, -4), (-61, -36), (-40, -49), (-8, -52), a]
    d = spline(pts) + " Z"
    dessous = path(d, fill=shade(c, 0.3), stroke=INK, sw=2.8, transform="translate(5 6) rotate(2.5)")
    lisere = path(d, stroke=CREAM, sw=14)
    couture = path(d, stroke=mix(BLUE, INK, 0.25), sw=1.5, stroke_dasharray="5 4.5", opacity=".75", transform="scale(0.935)")
    plis = ""
    for pd in ("M-70 5 Q-22 -7 18 2 Q44 8 70 6", "M-3 -56 Q4 -12 -8 58"):
        plis += path(pd, stroke=shade(c, 0.3), sw=7, opacity=".22", transform="translate(1.5 3.5)", filter="url(#soft1)")
        plis += path(pd, stroke=WHITE, sw=2.2, opacity=".4", transform="translate(-1 -2.2)")
        plis += path(pd, stroke=shade(c, 0.42), sw=1.8, opacity=".7")
    fd_bord = "M63 -8 Q46 -8 33 -14 Q29.5 -16 29 -21 Q27 -34 28 -47"
    fd = fd_bord + " Z"
    ombre_coin = path(fd, fill=SHADOW, opacity=".3", transform="translate(3 5)", filter="url(#soft3)")
    g = dessous + vol(S, d, c, sw=2.8, dx=6, dy=5, t=0.2, extra=plis + lisere + couture + ombre_coin)
    g += vol(S, fd, tint(c, 0.35), sw=2.6, dx=3, dy=3, t=0.16, extra=path(fd_bord, stroke=CREAM, sw=11))
    return ech(g, 0.92), {}


def o_cle(S):
    """Clé de remontage « papillon » en laiton, vue de face : deux ailes percées autour d'un moyeu rond."""
    aile = [(12, -10), (32, -31), (58, -41), (79, -29), (85, 0), (79, 29), (58, 41), (32, 31), (12, 10)]
    g = ""
    for sg in (1, -1):
        d = blob([(sg * x, y) for x, y in aile]) + " " + trou(sg * 57, 0, 15, 19, sens=-sg)
        g += vol(S, d, OCRE, sw=2.8, dx=4, dy=4)
    g += hl("M24 -19 Q36 -33 54 -36", 2.4, 0.5) + hl("M-78 -22 Q-70 -35 -52 -37", 2.4, 0.5)
    g += vol(S, ell_d(0, 0, 22, 22, n=24), tint(OCRE, 0.14), sw=2.8, dx=4, dy=4)
    g += circle(0, 0, 14, stroke=shade(OCRE, 0.4), sw=1.8, opacity=".65")
    g += rect(-6.5, -6.5, 13, 13, r=1.5, fill=mix(OCRE, INK, 0.72), stroke=INK, sw=1.8)
    g += gloss(-10, -12, 5.5, 3, -40, 0.7)
    return ech(g, 0.955), {}


def o_fer(S):
    """Petit fer à repasser ancien, trois quarts dessus, pointe en haut à gauche. Pivot : le milieu de la semelle."""
    ax, cx = (-0.92, -0.39), (0.27, -0.64)            # l'axe (vers la pointe) et le travers, à l'écran

    def P(u, v, z=0.0):
        return (u * ax[0] + v * cx[0], u * ax[1] + v * cx[1] - z)

    cote = [(-74, 0), (-74, 16), (-72, 27), (-62, 31), (-30, 32), (5, 30), (34, 23), (56, 13), (70, 4.5)]
    tour = cote + [(77, 0)] + [(u, -v) for u, v in cote[:0:-1]]

    def fp(z, k=1.0):
        return blob([P(u * k, v * k, z) for u, v in tour])

    def bloc(z0, z1, col, k=1.0):
        zs = [z0 + i for i in range(int(z1 - z0) + 1)]
        return ("".join(path(fp(z, k), fill=INK, stroke=INK, sw=5.4) for z in zs)
                + "".join(path(fp(z, k), fill=col) for z in zs))

    corps = mix(mix(TEAL, SLATE, 0.36), CREAM, 0.27)
    p_pointe, p_talon = P(77, 0), P(-74, 0)
    g_acier = S.lin(p_pointe[0], p_pointe[1], p_talon[0], p_talon[1], [(0, ACIER, 1), (1, shade(ACIER, 0.3), 1)])
    g_flanc = S.lin(p_pointe[0], p_pointe[1], p_talon[0], p_talon[1], [(0, shade(corps, 0.12), 1), (1, shade(corps, 0.42), 1)])
    zs, zc = 6.0, 28.0                                # dessus de la semelle, dessus du corps
    g = bloc(0, zs, "url(#%s)" % g_acier, 1.08)
    g += path(fp(zs, 1.08), fill=tint(ACIER, 0.35))
    g += bloc(zs, zc, "url(#%s)" % g_flanc)
    a0, a1 = P(-40, 0, zc), P(32, 0, zc)
    ombre = path("M%s L%s" % (pt(a0), pt(a1)), stroke=SHADOW, sw=13, opacity=".24", transform="translate(5 7)", filter="url(#soft3)")
    filet = path(fp(zc, 0.8), stroke=shade(corps, 0.3), sw=1.6, opacity=".55")
    g += vol(S, fp(zc), corps, sw=2.6, dx=5, dy=4, t=0.2, extra=filet + ombre)
    q = P(38, -13, zc)
    g += gloss(q[0], q[1], 11, 3.2, 23, 0.5)
    # la poignée : un étrier de fer, une prise de bois
    zh = 57.0
    e = [P(-44, 0, zc - 2), P(-44, 0, zh), P(36, 0, zh), P(36, 0, zc - 2)]
    g += tube("M%s L%s L%s L%s" % tuple(pt(p) for p in e), 6.5, shade(corps, 0.3), INK, 2.5)
    b0, b1 = P(-33, 0, zh), P(25, 0, zh)
    bd = "M%s L%s" % (pt(b0), pt(b1))
    g += tube(bd, 15, WOOD, INK, 2.6)
    g += path(bd, stroke=shade(WOOD, 0.3), sw=5, opacity=".55", transform="translate(1.5 4.5)")
    g += path("M%s L%s" % (pt((b0[0] - 3, b0[1] - 4.4)), pt((b1[0] + 5, b1[1] - 2.6))), stroke=WHITE, sw=2.6, opacity=".6")
    return g, {}


def o_pinceau(S):
    """Pinceau à colle : bout des poils au pivot (0, 0), manche en haut à droite."""
    ang = -45.0
    manche = blob([(52, -6.5), (72, -8.6), (100, -8.2), (128, -6.2), (143, -5), (149.5, 0), (143, 5), (128, 6.2),
                   (100, 8.2), (72, 8.6), (52, 6.5)])
    g = vol(S, manche, WOOD, sw=2.6, dx=0.0, dy=3.0, t=0.26)
    g += hl("M68 -4.6 L132 -3.2", 2.0, 0.5)
    poils_c = tint(WOOD, 0.5)
    poils = "M48 -9.5 Q22 -11 9 -6 Q2 -3 0.5 0 Q2 3 9 6 Q22 11 48 9.5 Z"
    brins = "".join(path("M46 %s Q24 %s 8 %s" % (N(y), N(y * 1.1), N(y * 0.45)), stroke=shade(poils_c, 0.4), sw=1.2, opacity=".6")
                    for y in (-5.5, -1.8, 1.8, 5.5))
    g += vol(S, poils, poils_c, sw=2.6, dx=0.0, dy=3.0, t=0.24, extra=brins)
    goutte = ("M25 -10.6 Q13 -10.5 5 -6.5 Q-3.5 -2 -2.5 2.5 Q-1 9 10 10 Q19 11.5 26 9.6 "
              "Q21.5 5.5 25.5 1.5 Q22 -4 25 -10.6 Z")
    g += vol(S, goutte, COLLE, sw=2.4, dx=0.0, dy=3.0, t=0.22) + gloss(8.5, -3.6, 5, 2.2, 0, 0.75)
    virole = "M41 -10.5 L62 -8.6 Q64 0 62 8.6 L41 10.5 Q39 0 41 -10.5 Z"
    sertis = "".join(line(x, -12, x, 12, stroke=shade(ACIER_M, 0.4), sw=1.5, opacity=".7") for x in (47, 56.5))
    g += vol(S, virole, ACIER_M, sw=2.6, dx=0.0, dy=3.4, t=0.3, extra=sertis)
    g += hl("M44 -5.6 L59.5 -4.6", 1.8, 0.75)
    return rot(g, ang), {}


# ------------------------------------------------------------------ petits éléments
def o_eclat(S):
    """Éclat à quatre branches : cœur crème presque blanc, bords ocre doux, sans cerne d'encre."""
    r, k = 42.0, 0.16
    d = "M0 %s Q%s %s %s 0 Q%s %s 0 %s Q%s %s %s 0 Q%s %s 0 %s Z" % (
        N(-r), N(r * k), N(-r * k), N(r), N(r * k), N(r * k), N(r), N(-r * k), N(r * k), N(-r), N(-r * k), N(-r * k), N(-r))
    gid = S.rad(0, 0, r, [(0, WHITE, 1), (0.3, CREAM, 1), (0.62, tint(OCRE, 0.5), 1), (1, OCRE, 1)])
    g = circle(0, 0, 17, fill=tint(OCRE, 0.35), opacity=".55", filter="url(#soft6)")
    g += path(d, fill="url(#%s)" % gid, stroke=mix(OCRE, WOOD_D, 0.25), sw=1.5, stroke_opacity=".7")
    g += circle(0, 0, 6.5, fill=WHITE, opacity=".95", filter="url(#soft1)")
    return g, {}


def o_tache(S, pts, mouches, gouttes):
    """Tache de ternissure : flaque irrégulière gris-brun-verdâtre, bord plus foncé, mouchetures, sans cerne."""
    c = mix(mix(mix(SHADOW, TEAL, 0.55), mix(OCRE, SHADOW, 0.45), 0.36), CREAM, 0.3)
    d = blob(pts)
    cid = S.clip(d)
    inner = path(d, stroke=shade(c, 0.5), sw=9, opacity=".55", filter="url(#soft1)")
    inner += path(d, fill=tint(c, 0.3), opacity=".45", transform="scale(0.62)", filter="url(#soft6)")
    g = path(d, fill=c) + group(inner, clip_path="url(#%s)" % cid)
    g += "".join(circle(x, y, r, fill=shade(c, 0.5), opacity=".75") for x, y, r in mouches)
    g += "".join(ellipse(x, y, rx, ry, rot=a, fill=shade(c, 0.12)) for x, y, rx, ry, a in gouttes)
    return group(g, opacity=".8"), {}


def o_tache_1(S):
    pts = [(-58, -2), (-54, -26), (-34, -42), (-8, -38), (12, -48), (38, -42), (54, -26), (50, -8), (60, 8), (54, 30),
           (36, 42), (12, 37), (-6, 47), (-30, 44), (-44, 31), (-48, 14)]
    return o_tache(S, pts, [(-24, -18, 3.2), (22, -22, 2.4), (30, 20, 3.6), (-18, 26, 2.2)],
                   [(-57, 32, 4.5, 3.4, 20), (56, -38, 3.6, 3, 0)])


def o_tache_2(S):
    pts = [(-59, 6), (-50, -20), (-30, -27), (-18, -47), (10, -51), (30, -37), (34, -18), (55, -10), (59, 16), (40, 29),
           (28, 49), (2, 45), (-14, 30), (-36, 41), (-54, 29)]
    return o_tache(S, pts, [(2, -30, 3.4), (38, 6, 2.6), (-34, 8, 3.0), (10, 30, 2.2)],
                   [(50, 42, 4.6, 3.6, -25), (-52, -40, 3.4, 2.8, 0)])


def o_vapeur(S):
    """Bouffée de vapeur : petit nuage crème très clair en trois lobes, bord doux."""
    c = mix(CREAM, WHITE, 0.55)
    bord = mix(CREAM, SHADOW, 0.16)
    lobes = [(-22, 8, 19), (2, -8, 25), (26, 8, 17)]
    formes = "".join(circle(x, y, r, fill=bord, stroke=bord, sw=3.4) for x, y, r in lobes) + ellipse(2, 15, 33, 12, fill=bord, stroke=bord, sw=3.4)
    fonds = "".join(circle(x, y, r, fill=c) for x, y, r in lobes) + ellipse(2, 15, 33, 12, fill=c)
    creux = path("M-30 20 Q-22 27 -10 22 M-4 12 Q6 20 18 12 M16 21 Q26 26 34 18", stroke=mix(CREAM, LILAC, 0.32), sw=2.4, opacity=".55")
    reflet = ellipse(-6, -20, 9, 4.5, rot=-25, fill=WHITE, opacity=".9")
    return group(formes + fonds + creux + reflet, filter="url(#soft1)", opacity=".95"), {}


def roue_d(R, Rr, n, haut=0.17, pied=0.29):
    """Contour d'une roue dentée régulière (n dents en trapèze), centre en (0, 0)."""
    pas = 360.0 / n
    pts = []
    for i in range(n):
        a = i * pas
        for da, r in ((-pied, Rr), (-haut, R), (haut, R), (pied, Rr)):
            pts.append(pol(r, a + da * pas))
    return poly(pts)


def ajour_d(r1, r2, a0, a1):
    """Fenêtre en secteur d'anneau, tracée à l'envers pour percer."""
    p = [pol(r2, a1), pol(r2, a0), pol(r1, a0), pol(r1, a1)]
    return "M%s A%s %s 0 0 0 %s L%s A%s %s 0 0 1 %s Z" % (pt(p[0]), N(r2), N(r2), pt(p[1]), pt(p[2]), N(r1), N(r1), pt(p[3]))


def o_rouage(S):
    """Rouage de laiton, 12 dents, quatre ajours, moyeu percé. Pivot : le centre exact."""
    d = roue_d(59.5, 47.5, 12)
    for i in range(4):
        d += " " + ajour_d(20.5, 37.5, 45 + 90 * i - 31, 45 + 90 * i + 31)
    d += " " + trou(0, 0, 5.5, 5.5)
    g = vol(S, d, OCRE, sw=2.6, dx=2.6, dy=2.6, t=0.26)
    g += circle(0, 0, 42.8, stroke=shade(OCRE, 0.4), sw=1.4, opacity=".55")
    g += vol(S, ring_d(0, 0, 13.5, 13.5, 5.5, 5.5, n=24), tint(OCRE, 0.18), sw=2.2, dx=2, dy=2, t=0.24)
    a, b = pol(43, 196), pol(43, 252)
    g += path("M%s A43 43 0 0 1 %s" % (pt(a), pt(b)), stroke=WHITE, sw=2.4, opacity=".5")
    return ech(g, 0.967), {}


def o_rouage_petit(S):
    """Petit rouage de laiton, 8 dents, quatre ajours ronds, moyeu percé. Pivot : le centre exact."""
    d = roue_d(38.5, 29.0, 8, haut=0.15, pied=0.27)
    for i in range(4):
        x, y = pol(17.5, 45 + 90 * i)
        d += " " + trou(x, y, 5.6, 5.6)
    d += " " + trou(0, 0, 3.8, 3.8)
    g = vol(S, d, OCRE, sw=2.4, dx=2.2, dy=2.2, t=0.26)
    g += circle(0, 0, 25.6, stroke=shade(OCRE, 0.4), sw=1.2, opacity=".5")
    g += vol(S, ring_d(0, 0, 8.8, 8.8, 3.8, 3.8, n=20), tint(OCRE, 0.18), sw=2.0, dx=1.6, dy=1.6, t=0.24)
    return ech(g, 0.95), {}


# ------------------------------------------------------------------ décor de l'établi (pivot : milieu de la base)
def o_pot_colle(S):
    """Petit pot de colle en verre, étiquette crème, spatule de bois dedans."""
    verre = tint(TEAL, 0.66)
    g = ombre_sol(54, 8)
    g += ellipse(0, -90, 40, 10, fill=tint(verre, 0.35), stroke=INK, sw=2.6)
    g += ellipse(0, -90, 32, 6.5, fill=shade(verre, 0.36), stroke=INK, sw=1.6)
    sd = "M-13 -22 L31 -131"
    g += tube(sd, 9.5, tint(WOOD, 0.12), INK, 2.5) + path(sd, stroke=WHITE, sw=2, opacity=".45", transform="translate(-2.4 -1)")
    corps = ("M-38 -90 A38 9 0 0 0 38 -90 Q48 -84 48 -70 L48 -12 Q48 0 36 0 L-36 0 Q-48 0 -48 -12 "
             "L-48 -70 Q-48 -84 -38 -90 Z")
    dedans = path(sd, stroke=shade(WOOD, 0.15), sw=9.5, opacity=".6")
    dedans += path("M-60 -57 Q0 -50 60 -57 L60 10 L-60 10 Z", fill=COLLE, opacity=".86")
    dedans += path("M-48 -57 Q0 -50 48 -57", stroke=tint(COLLE, 0.5), sw=2.2, opacity=".8")
    g += vol(S, corps, verre, sw=2.8, dx=6, dy=5, t=0.2, extra=dedans)
    g += hl("M-40 -72 L-40 -16", 3.6, 0.6) + hl("M-33 -76 L-33 -64", 2.2, 0.5)
    g += rect(-25, -45, 54, 32, r=4, fill=CREAM, stroke=INK, sw=2.2)
    g += line(-15, -35, 19, -35, stroke=BRICK, sw=3.4) + line(-13, -26.5, 17, -26.5, stroke=INK, sw=1.6, opacity=".55")
    g += line(-8, -20.5, 12, -20.5, stroke=INK, sw=1.6, opacity=".55")
    g += path("M-38 -90 A38 9 0 0 0 38 -90", stroke=INK, sw=2.2)
    return g, {}


def o_bobine(S):
    """Bobine de fil ocre-brique sur son axe de bois, un bout de fil qui dépasse."""
    fil = mix(OCRE, BRICK, 0.6)
    bois = tint(WOOD, 0.22)

    def flasque(y, ep=7.0):
        d = "M-44 %s L-44 %s A44 10 0 0 0 44 %s L44 %s A44 10 0 0 0 -44 %s Z" % (N(y), N(y + ep), N(y + ep), N(y), N(y))
        return vol(S, d, bois, sw=2.6, dx=4, dy=3) + path("M-44 %s A44 10 0 0 0 44 %s" % (N(y), N(y)), stroke=INK, sw=1.6, opacity=".75")

    g = ombre_sol(46, 7.5) + flasque(-17)
    corps = "M-33 -100 Q-36 -58 -33 -17 A33 8 0 0 0 33 -17 Q36 -58 33 -100 Z"
    tours = "".join(path("M-37 %s A37 8 0 0 0 37 %s" % (N(y), N(y + 2.5)), stroke=shade(fil, 0.34), sw=1.5, opacity=".6")
                    for y in range(-96, -14, 8))
    g += vol(S, corps, fil, sw=2.6, dx=7, dy=3, t=0.26, extra=tours)
    g += hl("M-24 -88 Q-26 -56 -24 -26", 3.2, 0.4)
    g += tube("M32 -46 Q51 -52 50 -33 Q49 -19 58 -12", 2.6, fil, INK, 1.6)
    g += flasque(-106)
    g += ellipse(0, -106, 27, 5.8, stroke=shade(bois, 0.3), sw=1.4, opacity=".7")
    g += ellipse(0, -106, 10, 3.2, fill=mix(WOOD_D, INK, 0.55), stroke=INK, sw=1.6)
    return ech(g, 0.87), {}


def o_burette(S):
    """Petite burette d'huile en laiton : corps en dôme, long bec fin, anse."""
    g = ombre_sol(44, 7)
    g += tube("M-24 -41 Q-57 -42 -53 -19 Q-51 -8 -33 -11", 5, shade(OCRE, 0.14), INK, 2.5)
    g += taper([(3, -58), (11, -76), (27, -96), (47, -113)], 10.5, 4.6, OCRE, INK, 2.6)
    g += hl("M9 -78 L25 -98", 1.6, 0.55)
    corps = "M-36 -8 Q-37 -30 -21 -42 Q-11 -50 -9 -59 L9 -59 Q11 -50 21 -42 Q37 -30 36 -8 Z"
    joint = path("M-40 -30 Q0 -22 40 -30", stroke=shade(OCRE, 0.4), sw=1.6, opacity=".55")
    g += vol(S, corps, OCRE, sw=2.8, dx=7, dy=5, t=0.26, extra=joint)
    g += gloss(-17, -36, 4, 8.5, 38, 0.6)
    g += vol(S, rr_d(-11.5, -66, 23, 9.5, 3.5), tint(OCRE, 0.15), sw=2.4, dx=3, dy=2)
    g += vol(S, rr_d(-40, -11.5, 80, 11.5, 4.5), shade(OCRE, 0.06), sw=2.8, dx=5, dy=3)
    return ech(g, 0.9), {}


PIECES = [
    ("outil_aiguille", o_aiguille), ("outil_chiffon", o_chiffon), ("outil_cle", o_cle), ("outil_fer", o_fer),
    ("outil_pinceau", o_pinceau), ("eclat", o_eclat), ("tache_1", o_tache_1), ("tache_2", o_tache_2),
    ("vapeur", o_vapeur), ("rouage", o_rouage), ("rouage_petit", o_rouage_petit),
    ("pot_colle", o_pot_colle), ("bobine", o_bobine), ("burette", o_burette),
]


# ------------------------------------------------------------------ rendu
def render_rgba(svg_str):
    import gi
    gi.require_version('Rsvg', '2.0')
    from gi.repository import Rsvg
    from PIL import Image
    pb = Rsvg.Handle.new_from_data(svg_str.encode("utf-8")).get_pixbuf()
    mode = "RGBA" if pb.get_has_alpha() else "RGB"
    im = Image.frombuffer(mode, (pb.get_width(), pb.get_height()), pb.get_pixels(), "raw", mode, pb.get_rowstride(), 1)
    return im.convert("RGBA")


def grain(im, seed):
    """Grain de papier des planches, posé sur la couleur seulement : l'alpha ne change pas (comme export_squelettes)."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    rnd = random.Random(seed)

    def noise(nw, nh, sigma):
        return Image.frombytes("L", (nw, nh), bytes(max(0, min(255, int(rnd.gauss(128.0, sigma) + 0.5))) for _ in range(nw * nh)))

    rgb, a = im.convert("RGB"), im.getchannel("A")
    for nz, blur in ((noise(w, h, 6).filter(ImageFilter.GaussianBlur(0.4)), 0.0), (noise(w // 5 + 2, h // 5 + 2, 4), 2.0)):
        if nz.size != (w, h):
            nz = nz.resize((w, h), Image.BICUBIC)
        if blur:
            nz = nz.filter(ImageFilter.GaussianBlur(blur))
        rgb = ImageChops.overlay(rgb, Image.merge("RGB", (nz, nz, nz)))
    rgb = Image.composite(rgb, Image.new("RGB", (w, h), (0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
    rgb.putalpha(a)
    return rgb


def piece(build, seed):
    """Rend une pièce (build(S) -> (svg, points nommés) dans le repère du pivot), la rogne, pose le grain.
    Renvoie (image, pivot en px d'image, points nommés en px d'image)."""
    S = Svg(CW, CH, bg="none")
    svg, extra = build(S)
    S.add(at(svg, OX, OY))
    im = render_rgba(S.tostring(1.0))
    box = im.getchannel("A").point(lambda v: 255 if v > 2 else 0).getbbox()
    if box is None:
        sys.exit("export_atelier_outils : une pièce ne dessine rien.")
    x0, y0, x1, y1 = box
    x0, y0 = (x0 - PAD) // 2 * 2, (y0 - PAD) // 2 * 2
    x1, y1 = -(-(x1 + PAD) // 2) * 2, -(-(y1 + PAD) // 2) * 2
    if x0 < 0 or y0 < 0 or x1 > im.size[0] or y1 > im.size[1]:
        sys.exit("export_atelier_outils : une pièce déborde de la toile de rendu.")
    im = grain(im.crop((x0, y0, x1, y1)), seed)
    pts = {k: [round(OX + p[0] - x0, 1), round(OY + p[1] - y0, 1)] for k, p in extra.items()}
    return im, [OX - x0, OY - y0], pts


def planche(images, out_png):
    """Planche-contact : toutes les images sur un fond bois moyen puis sur un fond papier."""
    from PIL import Image
    marge, larg = 18, 1180
    rows, row, x = [], [], marge
    for name, im in images:
        if row and x + im.size[0] + marge > larg:
            rows.append(row)
            row, x = [], marge
        row.append(im)
        x += im.size[0] + marge
    rows.append(row)
    band_h = sum(max(i.size[1] for i in r) + marge for r in rows) + marge
    sheet = Image.new("RGB", (larg, band_h * 2), WOOD)
    for n, bg in enumerate((WOOD, PAPER)):
        band = Image.new("RGBA", (larg, band_h), bg)
        y = marge
        for r in rows:
            hmax = max(i.size[1] for i in r)
            x = marge
            for i in r:
                band.alpha_composite(i, (x, y + (hmax - i.size[1]) // 2))
                x += i.size[0] + marge
            y += hmax + marge
        sheet.paste(band.convert("RGB"), (0, n * band_h))
    sheet.save(out_png)


def export(out_dir, with_planche=False):
    os.makedirs(out_dir, exist_ok=True)
    table, images = {}, []
    for n, (name, build) in enumerate(PIECES):
        im, pivot, pts = piece(build, GRAINE + n)
        im.save(os.path.join(out_dir, name + ".png"), optimize=True)
        entry = {"w": im.size[0], "h": im.size[1], "pivot": pivot}
        entry.update(pts)
        table[name] = entry
        images.append((name, im))
        print("%-16s %3d × %-3d px   (logique %5.1f × %-5.1f)   pivot %s%s" % (
            name, im.size[0], im.size[1], im.size[0] / TEX, im.size[1] / TEX, pivot,
            "".join("   %s %s" % (k, v) for k, v in pts.items())))
    with open(os.path.join(out_dir, "pivots.json"), "w", encoding="utf-8") as fh:
        json.dump(table, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    if with_planche:
        planche(images, os.path.join(out_dir, "_planche.png"))
    print("%d image(s) et pivots.json dans %s%s" % (len(PIECES), out_dir, " (+ _planche.png)" if with_planche else ""))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) != 1:
        sys.exit("usage : python3 export_atelier_outils.py <dossier_sortie> [--planche]")
    export(args[0], "--planche" in sys.argv[1:])
