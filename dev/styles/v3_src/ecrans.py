# -*- coding: utf-8 -*-
"""Desk 404 · style V3 — images des écrans d'accueil et de pause, exportées dans `art/ecrans/`.

    python3 ecrans.py            tout
    python3 ecrans.py accueil    seulement l'écran d'accueil (le fond et les images de sa vie)
    python3 ecrans.py pause      seulement les vignettes du menu pause
    python3 ecrans.py test       fond d'accueil avec le titre, le menu et des âmes posés dessus (contrôle, hors dépôt)

L'écran d'accueil est la salle d'attente du sous-sol, devant la porte du guichet. Le jeu pose par-dessus : le titre tapé
à la machine sur la plaque suspendue (laissée vide ici), la file des âmes, et les boutons du menu sur la bande de tickets
qui sort du distributeur. Les rectangles ci-dessous sont recopiés dans `scripts/title_screen.gd` : changer l'un oblige à
changer l'autre. La petite plaque du sous-titre (« Le Bureau des Objets Trouvés de l'Au-Delà ») est retirée le
11 déc. 2026 (« on répète deux fois "objets trouvés" ») : reste la plaque « OBJETS TROUVÉS » au-dessus de la porte.

La vie de la salle (11 déc. 2026, `scripts/ui/title_life.gd`) a ses images à part, posées par le jeu sur le fond :
la lampe (`lampe.png`, absente du fond : le jeu la balance autour de son point d'accroche au plafond), les ombres qui
passent derrière la vitre dépolie de la porte (`ombre_vitre_1..4.png`, déjà floues), et pour la porte qui s'ouvre quand
la file avance, son battant tel qu'il est peint dans le fond (`porte_battant.png`) et ce qu'on voit derrière
(`porte_couloir.png`). Leurs repères (`LAMPE_BOX`, `lampe_pivot()`, `vitre_rect()`, `battant_rect()`, `CAM`, `PORTE`)
sont recopiés dans `title_life.gd` : `python3 ecrans.py accueil` les imprime.

Même méthode que `decor.py` : chaque élément est posé en centimètres dans un repère 3D puis projeté par une caméra à un
point de fuite. Rendu en mémoire par librsvg, aucune fenêtre."""
import math, os, sys, tempfile
from kit import *
from decor import Cam, face, box, floor_shadow, poster_perdu

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "ecrans")
TMP = os.environ.get("DESK404_TMP") or tempfile.gettempdir()
SCALE = 2                       # pixels par unité logique (1 unité = 1 px du jeu en 1280 × 720)

# ------------------------------------------------------------------ repères partagés avec title_screen.gd
PLATE = (48, 34, 524, 120)      # la plaque suspendue : « DESK 404 » y est tapé par le jeu
BTN_X, BTN_W = 932, 300         # colonne des boutons (tickets)
BTN_Y = (208, 292, 358, 424, 490)
BTN_H = (76, 58, 58, 58, 58)
TAPE = (924, 1240)              # bords gauche et droit de la bande de tickets
MACHINE = (906, 60, 352, 136)   # le distributeur
# file d'attente : point au sol (x, y) et échelle de chaque place, de la plus proche à la plus lointaine
QUEUE = ((150, 593, 1.00), (312, 560, 0.90), (454, 530, 0.81), (580, 503, 0.73), (676, 480, 0.66))

CAM = Cam(430, 262, 600, 195)   # horizon à hauteur de regard : on est debout dans la salle
ZB, XL, XR, YC = 600.0, -340.0, 640.0, 330.0
LAMPE = (150.0, 470.0, 252.0)   # la suspension : X, Z, et Y du bas de l'abat-jour (repère du décor, cm)
PORTE = (245.0, 90.0, 205.0)    # la porte du guichet, dans le mur du fond (Z = ZB) : X du bord gauche, largeur, hauteur
LAMPE_BOX = (575, 85, 94, 114)  # l'image de la lampe à l'écran (x, y, l, h : entiers, alignée sur les pixels du fond)
OMBRE_VITRE = (76, 124)         # toile d'une ombre derrière la vitre (pixels du jeu) ; le haut de la tête vers y = 12 à 30
WALLP = "#c7d7cf"               # le papier peint du sous-sol (décor A)
PLASTER = mix(WALL, CREAM, 0.42)
METAL = "#5d5870"


def P(X, Y, Z):
    return CAM.p(X, Y, Z)


def soft_shadow(d, dx=6, dy=8, op=0.2, f="soft3"):
    return path(d, fill=SHADOW, opacity=N(op), transform="translate(%s %s)" % (N(dx), N(dy)), filter="url(#%s)" % f)


# ------------------------------------------------------------------ la salle
def salle(S):
    cam = CAM
    far = mix(INK, WALLP, 0.18)
    wains, rail = tint(WOOD, 0.28), WOOD_D
    wall_l = mix(WALLP, SHADOW, 0.14)
    g = rect(0, 0, 1280, 720, fill=WALLP)
    # mur du fond : papier rayé
    X = XL
    while X < XR:
        x, y, w, h = cam.fr(X, X + 16, 104, YC, ZB)
        g += rect(x, y, w, h, fill=tint(WALLP, 0.4), opacity=".5")
        X += 46
    # mur de gauche, en fuite
    g += path(cam.quad([(XL, YC, ZB), (XL, 0, ZB), (XL, 0, 150), (XL, YC, 150)]), fill=wall_l)
    Z = ZB - 30
    while Z > 380:
        g += path(cam.quad([(XL, 104, Z), (XL, YC, Z), (XL, YC, Z - 16), (XL, 104, Z - 16)]), fill=tint(wall_l, 0.3), opacity=".45")
        Z -= 46
    # plafond : il s'assombrit vers le fond
    ceil_d = cam.quad([(XL, YC, ZB), (XR, YC, ZB), (XR, YC, 250), (XL - 400, YC, 250)])
    cg = S.lin(0, 0, 0, P(0, YC, ZB)[1], [(0, SHADOW, 0), (1, SHADOW, 0.16)])
    g += path(ceil_d, fill=mix(CREAM, WALLP, 0.25)) + path(ceil_d, fill="url(#%s)" % cg)
    a, b = P(XL, YC, ZB), P(XR, YC, ZB)
    g += line(a[0], a[1], b[0], b[1], stroke=far, sw=2)
    c = P(XL, YC, 250)
    g += line(a[0], a[1], c[0], c[1], stroke=far, sw=2)
    # tuyau le long du mur du fond, sous le plafond
    x, y, w, h = cam.fr(XL, XR, 296, 311, ZB)
    g += rect(x, y + 6, w, h, fill=SHADOW, opacity=".14", filter="url(#soft3)")
    g += vol(S, rr_d(x - 20, y, w + 40, h, 6), "#b9c2cc", sw=2.2, dx=0, dy=5, out=far)
    for X in (XL + 70, XL + 330, XL + 590, XL + 850):
        cx_, cy_ = P(X, 303.5, ZB)
        g += rect(cx_ - 6, cy_ - 12, 12, 24, r=3, fill="#a3adb9", stroke=far, sw=2)
    # lambris, cimaise, plinthe
    x, y, w, h = cam.fr(XL, XR, 0, 95, ZB)
    g += rect(x, y, w, h, fill=wains)
    X = XL
    while X < XR:
        a, b = P(X, 0, ZB), P(X, 95, ZB)
        g += line(a[0], a[1], b[0], b[1], stroke=shade(wains, 0.3), sw=1.6, opacity=".55")
        X += 27
    g += path(cam.quad([(XL, 0, ZB), (XL, 0, 150), (XL, 95, 150), (XL, 95, ZB)]), fill=shade(wains, 0.2))
    Z = ZB
    while Z > 380:
        a, b = P(XL, 0, Z), P(XL, 95, Z)
        g += line(a[0], a[1], b[0], b[1], stroke=shade(wains, 0.42), sw=1.6, opacity=".55")
        Z -= 27
    for ya, yb, c_ in ((95, 104, rail), (0, 11, shade(rail, 0.15))):
        g += path(cam.quad([(XL, ya, ZB), (XR, ya, ZB), (XR, yb, ZB), (XL, yb, ZB)]), fill=c_, stroke=far, sw=2)
        g += path(cam.quad([(XL, ya, ZB), (XL, ya, 150), (XL, yb, 150), (XL, yb, ZB)]), fill=shade(c_, 0.2), stroke=far, sw=2)
    a, b = P(XL, 0, ZB), P(XL, YC, ZB)
    g += line(a[0], a[1], b[0], b[1], stroke=SHADOW, sw=5, opacity=".16", filter="url(#soft1)") + line(a[0], a[1], b[0], b[1], stroke=far, sw=1.8, opacity=".7")
    return g


def sol(S):
    cam = CAM
    t1, t2 = "#f0e8d6", "#bccbd8"
    da, db = "", ""
    i = 0
    X = XL - 124
    while X < XR:
        j = 0
        Z = 170.0
        while Z < ZB:
            xa, xb = max(X, XL), min(X + 62, XR)
            q = cam.quad([(xa, 0, Z), (xb, 0, Z), (xb, 0, min(Z + 62, ZB)), (xa, 0, min(Z + 62, ZB))])
            if xb > xa:
                if (i + j) % 2:
                    da += q + " "
                else:
                    db += q + " "
            Z += 62
            j += 1
        X += 62
        i += 1
    y0 = P(0, 0, ZB)[1]
    fl = S.lin(0, y0, 0, 720, [(0, SHADOW, 0.22), (0.3, SHADOW, 0.05), (1, WHITE, 0.06)])
    return path(db, fill=t1) + path(da, fill=t2) + rect(0, y0, 1280, 720 - y0, fill="url(#%s)" % fl)


# ------------------------------------------------------------------ ce qui meuble le fond
def chaises(S, x0=-292.0, n=6, pas=52.0):
    """Rangée de sièges de salle d'attente sur une poutre, contre le mur du fond."""
    cam = CAM
    zf, zb, ys, yd = 548.0, 590.0, 44.0, 88.0
    x1 = x0 + n * pas
    g = floor_shadow(cam, x1, zf, zb, 40, 6, 0.16)
    # pieds et poutre
    for X in (x0 + 16, x1 - 16):
        a, b = P(X, 0, zf + 22), P(X, 40, zf + 22)
        g += line(a[0], a[1], b[0], b[1], stroke=INK, sw=7) + line(a[0], a[1], b[0], b[1], stroke=METAL, sw=3.4)
        f0, f1 = P(X - 14, 0, zf + 22), P(X + 14, 0, zf + 22)
        g += line(f0[0], f0[1], f1[0], f1[1], stroke=INK, sw=7) + line(f0[0], f0[1], f1[0], f1[1], stroke=METAL, sw=3.4)
    x, y, w, h = cam.fr(x0 + 4, x1 - 4, 34, 41, zf + 18)
    g += vol(S, rr_d(x, y, w, h, 3), METAL, sw=2.2, dx=0, dy=3)
    for i in range(n):
        xa, xb = x0 + i * pas + 4, x0 + (i + 1) * pas - 4
        col = TEAL if i % 2 == 0 else tint(TEAL, 0.18)
        bx, by, bw, bh = cam.fr(xa, xb, ys + 6, yd, zb)
        g += vol(S, rr_d(bx, by, bw, bh, 9), col, sw=2.4, dx=4, dy=3)
        g += ellipse(bx + bw / 2, by + bh * 0.3, bw * 0.18, 3, fill=shade(col, 0.4), opacity=".6")
        seat = cam.quad([(xa, ys, zf), (xb, ys, zf), (xb, ys, zb), (xa, ys, zb)])
        g += path(seat, fill=tint(col, 0.3), stroke=INK, sw=2.2)
        sx, sy, sw_, sh = cam.fr(xa, xb, ys - 6, ys, zf)
        g += vol(S, rr_d(sx, sy, sw_, sh, 3), col, sw=2.2, dx=3, dy=2)
    return g


def porte(S, x0=245.0, larg=90.0, haut=205.0):
    """La porte du guichet dans le mur du fond : vitre dépolie éclairée de l'intérieur, plaque au-dessus."""
    cam = CAM
    x1 = x0 + larg
    fx, fy, fw, fh = cam.fr(x0 - 8, x1 + 8, 0, haut + 8, ZB)
    g = rect(fx + 5, fy + 4, fw, fh, fill=SHADOW, opacity=".16", filter="url(#soft3)")
    g += vol(S, rr_d(fx, fy, fw, fh + 3, 3), CREAM, sw=2.4, dx=3, dy=3, t=0.2)
    dx_, dy_, dw, dh = cam.fr(x0, x1, 0, haut, ZB)
    g += vol(S, "M%s %s h%s v%s h%s Z" % (N(dx_), N(dy_), N(dw), N(dh), N(-dw)), WOOD, sw=2.4, dx=4, dy=4)
    # vitre dépolie : la lumière du bureau passe au travers
    vx, vy, vw, vh = cam.fr(x0 + 14, x1 - 14, 104, haut - 16, ZB)
    gl = S.lin(0, vy, 0, vy + vh, [(0, "#fff6d6", 1), (1, "#f3dc9c", 1)])
    cid = S.clip(rr_d(vx, vy, vw, vh, 4))
    frost = ellipse(vx + vw * 0.42, vy + vh * 0.72, vw * 0.3, vh * 0.34, fill=OCRE, opacity=".22", filter="url(#soft6)")
    frost += ellipse(vx + vw * 0.44, vy + vh * 0.42, vw * 0.17, vh * 0.16, fill=OCRE, opacity=".2", filter="url(#soft3)")
    frost += path("M%s %s l%s %s M%s %s l%s %s" % (N(vx + 8), N(vy + vh * 0.5), N(vw * 0.36), N(-vh * 0.42), N(vx + 16), N(vy + vh * 0.62), N(vw * 0.5), N(-vh * 0.56)),
                  stroke=WHITE, sw=4, opacity=".55")
    g += circle(vx + vw / 2, vy + vh / 2, 78, fill="#ffe9b0", opacity=".3", filter="url(#soft12)")
    g += rect(vx, vy, vw, vh, r=4, fill="url(#%s)" % gl) + group(frost, clip_path="url(#%s)" % cid) + rect(vx, vy, vw, vh, r=4, stroke=INK, sw=2.2)
    # panneaux du bas, poignée
    for xa, xb in ((x0 + 12, x0 + larg / 2 - 4), (x0 + larg / 2 + 4, x1 - 12)):
        px, py, pw, ph = cam.fr(xa, xb, 14, 90, ZB)
        g += rect(px, py, pw, ph, r=3, fill=shade(WOOD, 0.14), stroke=INK, sw=1.8) + rect(px + 4, py + 4, pw - 8, ph - 8, r=2, stroke=shade(WOOD, 0.4), sw=1.3, opacity=".6")
    kx, ky = P(x0 + 9, 97, ZB)
    g += circle(kx + 2, ky + 2, 5.5, fill=SHADOW, opacity=".3", filter="url(#soft1)") + circle(kx, ky, 5.2, fill=OCRE, stroke=INK, sw=1.8) + circle(kx - 1.5, ky - 1.5, 1.5, fill=WHITE, opacity=".8")
    # plaque émaillée au-dessus
    cx_ = dx_ + dw / 2.0
    g += plaque(S, cx_ - 76, fy - 44, 152, 34, "OBJETS TROUVÉS", 16)
    # un peu de lumière qui déborde au sol
    px_, py_ = P(x0 + larg / 2, 0, ZB - 34)
    pl = S.rad(0.5, 0.5, 0.5, [(0, "#fff0c0", 0.55), (1, "#fff0c0", 0)], units="objectBoundingBox")
    g += '<ellipse cx="%s" cy="%s" rx="74" ry="15" fill="url(#%s)"/>' % (N(px_), N(py_), pl)
    return g


def plaque(S, x, y, w, h, label, size, vis=True, col=CREAM, line_c=BRICK):
    """Plaque émaillée : crème, filet brique, texte à la machine (comme la plaque « GUICHET 404 » du décor)."""
    d = rr_d(x, y, w, h, min(7, h * 0.2))
    g = soft_shadow(d, 3, 4, 0.2) + vol(S, d, col, sw=2.4, dx=3, dy=3, t=0.16)
    g += rect(x + 4.5, y + 4.5, w - 9, h - 9, r=3, stroke=line_c, sw=1.6)
    if vis:
        for sx_, sy_ in ((x + 10, y + h / 2.0), (x + w - 10, y + h / 2.0)):
            g += circle(sx_, sy_, 2.2, fill=shade(col, 0.3), stroke=INK, sw=1.1)
    if label:
        g += text(x + w / 2.0, y + h / 2.0 + size * 0.34, label, size, "Special Elite", anchor="middle")
    return g


def lampe_pivot():
    """Le point d'accroche de la suspension au plafond, à l'écran : le jeu balance la lampe autour de lui."""
    X, Z, yb = LAMPE
    return P(X, YC, Z)


def suspension(S, X=LAMPE[0], Z=LAMPE[1], yb=LAMPE[2]):
    """Suspension en tôle brique (celle du décor A), plus loin dans la salle, et sa flaque de lumière au sol.
    Renvoie (lueur, lampe, flaque) : la lueur et la flaque restent peintes dans le fond ; la lampe (fil, abat-jour,
    ampoule) est une image à part (`lampe.png`), que le jeu balance."""
    k = CAM.s(Z)
    lx, ly = P(X, yb, Z)
    top = P(X, YC, Z)[1]
    glow_id = S.rad(lx, ly + 3, 150 * k / 2.0, [(0, "#ffe9b0", 0.5), (0.5, "#ffe9b0", 0.14), (1, "#ffe9b0", 0)])
    glow = circle(lx, ly + 3, 150 * k / 2.0, fill="url(#%s)" % glow_id)
    sh = lambda v: v * k / 2.0
    g = line(lx, top, lx, ly - sh(52), stroke=INK, sw=2.4)
    g += vol(S, rr_d(lx - sh(9), ly - sh(60), sh(18), sh(14), 3), METAL, sw=2, dx=2, dy=2)
    shade_d = "M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (N(lx - sh(15)), N(ly - sh(48)), N(lx - sh(50)), N(ly - sh(40)), N(lx - sh(58)), N(ly),
                                                         N(lx + sh(58)), N(ly), N(lx + sh(50)), N(ly - sh(40)), N(lx + sh(15)), N(ly - sh(48)))
    g += vol(S, shade_d, BRICK, sw=2.4, dx=5, dy=3)
    g += ellipse(lx, ly, sh(58), sh(9.5), fill="#fbeec4", stroke=INK, sw=2.2) + ellipse(lx, ly + 1, sh(17), sh(5.5), fill=WHITE, stroke=mix(OCRE, INK, 0.3), sw=1.3)
    g += path("M%s %s Q%s %s %s %s" % (N(lx - sh(43)), N(ly - sh(12)), N(lx - sh(38)), N(ly - sh(32)), N(lx - sh(20)), N(ly - sh(40))), stroke=WHITE, sw=2.2, opacity=".55")
    fx, fy = P(X, 0, Z)
    pl = S.rad(0.5, 0.5, 0.5, [(0, "#fff0c0", 0.5), (1, "#fff0c0", 0)], units="objectBoundingBox")
    pool = '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="url(#%s)"/>' % (N(fx), N(fy), N(150 * k), N(30 * k), pl)
    return glow, g, pool


# ------------------------------------------------------------------ l'enseigne suspendue (le titre s'y tape)
def enseigne(S):
    """La plaque du titre, pendue au plafond par deux chaînes. (La petite plaque du sous-titre qui pendait dessous est
    retirée le 11 déc. 2026, avec ses chaînes et ses œillets du bas : le mur et le tuyau se voient à sa place.)"""
    x, y, w, h = PLATE
    g = ""
    # crochets au plafond et chaînes
    for cx_ in (x + 62, x + w - 62):
        g += rect(cx_ - 9, 8, 18, 7, r=2, fill=METAL, stroke=INK, sw=1.8)
        g += chaine(cx_, 14, y + 4)
    d = rr_d(x, y, w, h, 10)
    g += soft_shadow(d, 8, 12, 0.2, "soft6")
    g += vol(S, d, CREAM, sw=3, dx=5, dy=4, t=0.16)
    g += rect(x + 8, y + 8, w - 16, h - 16, r=5, stroke=BRICK, sw=2.4)
    g += path("M%s %s q4 -22 30 -26" % (N(x + 20), N(y + 46)), stroke=WHITE, sw=3, opacity=".7")
    # œillets (ceux du haut : les chaînes y tiennent)
    for cx_ in (x + 62, x + w - 62):
        g += circle(cx_, y + 9, 4.2, fill=OCRE, stroke=INK, sw=1.6) + circle(cx_, y + 9, 1.5, fill=shade(WALLP, 0.5))
    return g


def chaine(cx_, y0, y1, n=None):
    """Petite chaîne verticale : maillons ovales qui se croisent."""
    L = y1 - y0
    n = n or max(2, int(round(L / 7.0)))
    step = L / float(n)
    g = ""
    for i in range(n):
        cy_ = y0 + (i + 0.5) * step
        rx_ = 2.6 if i % 2 == 0 else 1.2
        g += ellipse(cx_, cy_, rx_, step * 0.62, fill="none", stroke=INK, sw=3.6) + ellipse(cx_, cy_, rx_, step * 0.62, fill="none", stroke="#c9c4bb", sw=1.6)
    return g


# ------------------------------------------------------------------ le pilier, le distributeur, la bande de tickets
def pilier(S):
    cam = CAM
    Xp, Z0, Z1 = 150.0, 200.0, 240.0
    a0, a1 = P(Xp, YC + 60, Z1), P(Xp, YC + 60, Z0)
    b0, b1 = P(Xp, -20, Z1), P(Xp, -20, Z0)
    flank = poly([a0, a1, b1, b0])
    # ombre du pilier sur le mur du fond et le sol, vers la droite : cachée derrière lui ; on garde celle du flanc
    g = path(flank, fill=tint(PLASTER, 0.35))
    fg = S.lin(a0[0], 0, a1[0], 0, [(0, SHADOW, 0.16), (1, SHADOW, 0.0)])
    g += path(flank, fill="url(#%s)" % fg) + path(flank, stroke=INK, sw=2.6)
    x0 = a1[0]
    front = "M%s -10 H1300 V740 H%s Z" % (N(x0), N(x0))
    g += path(front, fill=PLASTER)
    vg = S.lin(0, 0, 0, 720, [(0, WHITE, 0.16), (0.5, WHITE, 0), (1, SHADOW, 0.12)])
    hg = S.lin(x0, 0, 1280, 0, [(0, WHITE, 0.14), (0.25, WHITE, 0), (1, SHADOW, 0.10)])
    g += path(front, fill="url(#%s)" % vg) + path(front, fill="url(#%s)" % hg)
    g += line(x0, -10, x0, 740, stroke=INK, sw=2.8)
    return g


def distributeur(S):
    x, y, w, h = MACHINE
    body = rr_d(x, y, w, h, 16)
    g = soft_shadow(body, 9, 12, 0.24, "soft6")
    # voyant sur le dessus
    g += vol(S, "M%s %s a15 15 0 0 1 30 0 Z" % (N(x + w - 62), N(y + 2)), OCRE, sw=2.4, dx=3, dy=2)
    g += circle(x + w - 47, y - 7, 26, fill="#ffe9b0", opacity=".35", filter="url(#soft6)")
    stripes = "".join(line(x + 12, yy, x + w - 12, yy, stroke=shade(TEAL, 0.3), sw=1.6, opacity=".35") for yy in (y + 13, y + h - 34))
    g += vol(S, body, TEAL, sw=3, dx=6, dy=5, t=0.24, extra=stripes)
    g += path("M%s %s q3 -20 24 -24" % (N(x + 12), N(y + 40)), stroke=WHITE, sw=3, opacity=".5")
    for sx_, sy_ in ((x + 12, y + 12), (x + w - 12, y + 12)):
        g += circle(sx_, sy_, 3.2, fill=tint(TEAL, 0.5), stroke=INK, sw=1.4)
    # plaque et compteur
    g += plaque(S, x + 18, y + 26, 226, 54, "Prenez un ticket", 22, vis=False)
    cx_, cy_, cw, ch = x + 258, y + 26, 78, 54
    g += vol(S, rr_d(cx_, cy_, cw, ch, 6), "#4d4960", sw=2.4, dx=-3, dy=-3, t=0.3)
    g += circle(cx_ + cw / 2, cy_ + ch / 2, 26, fill="#ffe9b0", opacity=".16", filter="url(#soft6)")
    g += text(cx_ + cw / 2.0, cy_ + ch / 2.0 + 10, "404", 28, "Special Elite", fill="#ffe2a0", anchor="middle")
    g += path("M%s %s l%s 0" % (N(cx_ + 6), N(cy_ + 7), N(cw - 12)), stroke=WHITE, sw=2, opacity=".25")
    # fente
    g += rect(TAPE[0] - 8, y + h - 22, TAPE[1] - TAPE[0] + 16, 12, r=6, fill="#3d3a4c", stroke=INK, sw=2.2)
    return g


def bande(S):
    """La bande de tickets : elle sort de la fente, un ticket par bouton du menu, pointillés et encoches entre eux."""
    x0, x1 = TAPE
    y0 = MACHINE[1] + MACHINE[3] - 16
    y1 = BTN_Y[-1] + BTN_H[-1] + 9
    # bord bas déchiré le long des pointillés : petites dents
    n = 22
    step = (x1 - x0) / float(n)
    teeth = "".join(" L%s %s L%s %s" % (N(x1 - (i + 0.5) * step), N(y1 + 3.2), N(x1 - (i + 1) * step), N(y1)) for i in range(n))
    cuts = [BTN_Y[i] - 2.5 for i in range(1, len(BTN_Y))]
    # contour avec une encoche ronde de chaque côté à chaque pointillé
    r = 5.0
    d = "M%s %s" % (N(x0), N(y0))
    d += " L%s %s" % (N(x1), N(y0))
    for cy_ in cuts:
        d += " L%s %s A%s %s 0 0 0 %s %s" % (N(x1), N(cy_ - r), N(r), N(r), N(x1), N(cy_ + r))
    d += " L%s %s" % (N(x1), N(y1)) + teeth
    for cy_ in reversed(cuts):
        d += " L%s %s A%s %s 0 0 0 %s %s" % (N(x0), N(cy_ + r), N(r), N(r), N(x0), N(cy_ - r))
    d += " Z"
    g = soft_shadow(d, 7, 6, 0.22, "soft3")
    lines = ""
    for cy_ in cuts:
        lines += line(x0 + r + 3, cy_, x1 - r - 3, cy_, stroke=mix(INK, CREAM, 0.45), sw=1.6, stroke_dasharray="5 5", stroke_linecap="butt")
    g += vol(S, d, CREAM, sw=2.4, dx=4, dy=0, t=0.12, extra=lines)
    # ombre de la fente sur le haut de la bande
    cid = S.clip(d)
    g += group(rect(x0, y0, x1 - x0, 16, fill=SHADOW, opacity=".28", filter="url(#soft3)"), clip_path="url(#%s)" % cid)
    return g


# ------------------------------------------------------------------ assemblage de l'accueil
def accueil(S, lampe=True):
    """Le fond de l'écran d'accueil. `lampe` : False pour le fond du jeu, où la lampe est une image à part qui se
    balance (sa lueur et sa flaque de lumière restent peintes)."""
    g = salle(S)
    g += sol(S)
    glow, lamp, pool = suspension(S)
    g += pool
    g += chaises(S)
    ax, ay = P(-52, 188, ZB)
    g += at(poster_perdu(S), ax, ay, 0.86, rot=-2)
    g += porte(S)
    g += glow
    if lampe:
        g += lamp
    g += pilier(S)
    g += enseigne(S)
    g += distributeur(S)
    g += bande(S)
    return g


# ------------------------------------------------------------------ la vie de la salle : images posées par le jeu
def battant_rect():
    """Le battant de la porte à l'écran (x, y, l, h), tel que `porte()` le peint : (675, 252, 90, 205)."""
    x0, larg, haut = PORTE
    return CAM.fr(x0, x0 + larg, 0, haut, ZB)


def vitre_rect():
    """La vitre dépolie du battant, à l'écran (x, y, l, h), telle que `porte()` la peint : (689, 268, 62, 85)."""
    x0, larg, haut = PORTE
    return CAM.fr(x0 + 14, x0 + larg - 14, 104, haut - 16, ZB)


def ombres_vitre():
    """Les passants derrière la vitre dépolie de la porte : quatre âmes en ombre chinoise (chapeau mou, oreilles de
    lapin, bonnet à pompon, une pile de dossiers dans les bras), en aplat d'ombre sur une toile de OMBRE_VITRE. Le flou
    du verre est ajouté au rendu (`build_vie`) ; le jeu les fait glisser derrière la vitre, à peine opaques."""
    W, H = OMBRE_VITRE
    cx = W / 2.0

    def corps(top, half=22.0, bottom=110.0, n=4):
        """Dôme, flancs à peine évasés, ourlet en festons."""
        d = "M%s %s" % (N(cx - half), N(top + half))
        d += " A%s %s 0 0 1 %s %s" % (N(half), N(half), N(cx + half), N(top + half))
        d += " L%s %s" % (N(cx + half + 3), N(bottom))
        w = (2 * half + 6) / float(n)
        for i in range(n):
            xa = cx + half + 3 - i * w
            d += " Q%s %s %s %s" % (N(xa - w / 2), N(bottom + 9), N(xa - w), N(bottom))
        d += " L%s %s Z" % (N(cx - half), N(top + half))
        return path(d, fill=SHADOW)

    chapeau = corps(30) + ellipse(cx + 1, 31, 30, 5.5, fill=SHADOW) + path(rr_d(cx - 14, 13, 30, 20, 7), fill=SHADOW)
    lapin = corps(34, half=21) + ellipse(cx - 9, 20, 6, 16, rot=-12, fill=SHADOW) + ellipse(cx + 10, 18, 6, 16, rot=10, fill=SHADOW)
    pompon = corps(26, half=20) + circle(cx, 19, 7.5, fill=SHADOW)
    pile = (path(rr_d(cx - 27, 62, 54, 9, 2), fill=SHADOW) + path(rr_d(cx - 25, 70, 52, 9, 2), fill=SHADOW, transform="rotate(-4 %s 74)" % N(cx))
            + path(rr_d(cx - 28, 78, 56, 10, 2), fill=SHADOW))
    dossiers = corps(28, half=21) + pile
    return [chapeau, lapin, pompon, dossiers]


def couloir(S):
    """Ce qu'on voit par la porte ouverte : le bureau du guichet, éclairé. Un pan de son mur du fond, un classeur, le sol
    carrelé qui fuit, plus chaud que la salle d'attente (c'est sa lumière qui passe par la vitre). Opaque, à la place
    exacte du battant fermé : le jeu la pose dans l'ouverture, sous le battant qui tourne."""
    bx, by, bw, bh = battant_rect()
    zw = 1000.0                                    # le mur du fond du bureau
    warm = "#ffe9b0"
    g = rect(bx, by, bw, bh, fill=mix("#f3e2bd", WALLP, 0.15))
    # le mur : rayé comme la salle, en plus chaud ; une lampe hors champ l'éclaire par le haut
    X = -464.0
    while X < 700:
        x, y, w, h = CAM.fr(X, X + 16, 9, 400, zw)
        g += rect(x, y, w, h, fill=WHITE, opacity=".22")
        X += 46
    lg = S.rad(bx + bw * 0.6, by + 18, 110, [(0, "#fff8e4", 0.95), (0.6, "#fff3d6", 0.35), (1, "#fff3d6", 0)])
    g += rect(bx, by, bw, bh, fill="url(#%s)" % lg)
    # le sol carrelé, de la porte au mur du fond
    t1, t2 = mix("#f0e8d6", warm, 0.3), mix("#bccbd8", warm, 0.35)
    da, db = "", ""
    i = 0
    X = XL - 124
    while X < 900:
        j = 0
        Z = ZB
        while Z < zw:
            q = CAM.quad([(X, 0, Z), (X + 62, 0, Z), (X + 62, 0, min(Z + 62, zw)), (X, 0, min(Z + 62, zw))])
            if (i + j) % 2:
                da += q + " "
            else:
                db += q + " "
            Z += 62
            j += 1
        X += 62
        i += 1
    yw = P(0, 0, zw)[1]
    g += path(db, fill=t1) + path(da, fill=t2)
    fl = S.lin(0, yw, 0, by + bh, [(0, SHADOW, 0.16), (1, warm, 0.2)])
    g += rect(bx, yw, bw, by + bh - yw, fill="url(#%s)" % fl)
    # la plinthe du mur du fond
    x, y, w, h = CAM.fr(-500, 900, 0, 9, zw)
    g += rect(x, y, w, h, fill=mix(WOOD_D, warm, 0.2)) + line(x, y, x + w, y, stroke=INK, sw=1.2, opacity=".5")
    # un classeur contre le mur, son ombre douce à droite
    cx0, cx1, ch = 466.0, 528.0, 128.0
    x, y, w, h = CAM.fr(cx0, cx1, 0, ch, zw - 12)
    g += rect(x + 4, y + 3, w, h, fill=SHADOW, opacity=".18", filter="url(#soft3)")
    cab = mix(TEAL, CREAM, 0.38)
    g += vol(S, rr_d(x, y, w, h, 2), cab, sw=1.8, dx=2, dy=2, t=0.18)
    for k in range(3):
        yy = y + 5 + k * (h - 8) / 3.0
        g += rect(x + 4, yy, w - 8, (h - 8) / 3.0 - 4, r=1.5, stroke=shade(cab, 0.35), sw=1.2)
        g += rect(x + w / 2 - 5, yy + 5, 10, 3, r=1.5, fill=mix(OCRE, INK, 0.2))
    # l'embrasure : un peu d'ombre sur les bords, et sous le linteau
    eg = S.lin(bx, 0, bx + bw, 0, [(0, SHADOW, 0.3), (0.12, SHADOW, 0), (0.9, SHADOW, 0), (1, SHADOW, 0.22)])
    g += rect(bx, by, bw, bh, fill="url(#%s)" % eg)
    tg = S.lin(0, by, 0, by + 26, [(0, SHADOW, 0.28), (1, SHADOW, 0)])
    g += rect(bx, by, bw, 26, fill="url(#%s)" % tg)
    cid = S.clip("M%s %s h%s v%s h%s Z" % (N(bx), N(by), N(bw), N(bh), N(-bw)))
    return group(g, clip_path="url(#%s)" % cid)


# ------------------------------------------------------------------ vignettes du menu pause et du choix d'emplacement
# Petites images transparentes, sans grain (comme les âmes). Le jeu les pose sur des cartes dessinées par code.
TASSE = (104, 124)        # toile ; la base de la soucoupe est en (52, 112)
PANCARTE = (440, 112)     # toile ; le clou en (220, 16), les œillets en (60, 92) et (380, 92) ; le haut de la carte passe à y = 76
PINCE = (188, 92)         # toile ; la pince mord le haut de la feuille à y = 46


def tasse(S):
    """La tasse du guichetier, qui fume : émail sarcelle, liseré crème, soucoupe."""
    cx, by = 52.0, 112.0
    g = ellipse(cx + 5, by + 1, 40, 6, fill=SHADOW, opacity=".26", filter="url(#soft3)")
    g += vol(S, ell_d(cx, by - 4, 39, 7.5), CREAM, sw=2.6, dx=4, dy=2, t=0.2)
    g += ellipse(cx, by - 5.5, 26, 4, fill=shade(CREAM, 0.14))
    # anse
    g += path("M%s %s C%s %s %s %s %s %s" % (N(cx + 24), N(by - 46), N(cx + 50), N(by - 49), N(cx + 50), N(by - 16), N(cx + 22), N(by - 19)), stroke=INK, sw=12.5)
    g += path("M%s %s C%s %s %s %s %s %s" % (N(cx + 24), N(by - 46), N(cx + 50), N(by - 49), N(cx + 50), N(by - 16), N(cx + 22), N(by - 19)), stroke=TEAL, sw=7)
    band = path("M%s %s Q%s %s %s %s" % (N(cx - 34), N(by - 48), N(cx), N(by - 40), N(cx + 34), N(by - 48)), stroke=CREAM, sw=6)
    body = "M%s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s %s Z" % (
        N(cx - 29), N(by - 60), N(cx - 25), N(by - 12), N(cx - 24), N(by - 5), N(cx - 16), N(by - 5),
        N(cx + 16), N(by - 5), N(cx + 24), N(by - 5), N(cx + 25), N(by - 12), N(cx + 29), N(by - 60))
    g += vol(S, body, TEAL, sw=2.8, dx=5, dy=3, t=0.24, extra=band)
    g += ellipse(cx, by - 60, 29, 7, fill=tint(TEAL, 0.5), stroke=INK, sw=2.6) + ellipse(cx + 1, by - 58.5, 22.5, 4.4, fill="#8a6a55")
    g += ellipse(cx - 6, by - 59.5, 8, 1.6, fill="#b99a80", opacity=".8")
    g += path("M%s %s L%s %s" % (N(cx - 21), N(by - 46), N(cx - 19), N(by - 18)), stroke=WHITE, sw=2.6, opacity=".55")
    # la fumée : trois volutes qui montent et s'effacent
    for dx_, h_, w_, op in ((-12, 34, 7, 0.75), (2, 44, 9, 0.85), (15, 30, 6, 0.65)):
        x0, y0 = cx + dx_, by - 66
        d = "M%s %s C%s %s %s %s %s %s S%s %s %s %s" % (N(x0), N(y0), N(x0 - w_), N(y0 - h_ * 0.25), N(x0 + w_), N(y0 - h_ * 0.45), N(x0), N(y0 - h_ * 0.7),
                                                     N(x0 - w_ * 0.8), N(y0 - h_ * 0.9), N(x0 + 1), N(y0 - h_))
        g += path(d, stroke=WHITE, sw=6, opacity=N(op * 0.6), filter="url(#soft1)") + path(d, stroke=mix(INK, WHITE, 0.62), sw=2.2, opacity=N(op))
    return g


def pancarte(S):
    """De quoi suspendre la carte du menu pause : un clou, une ficelle, deux œillets."""
    w, h = PANCARTE
    nx, ny = w / 2.0, 16.0
    twine = "#cbb48c"
    g = ""
    for ex in (60.0, w - 60.0):
        d = "M%s %s Q%s %s %s %s" % (N(nx), N(ny + 2), N((nx + ex) / 2.0), N((ny + 92) / 2.0 + 5), N(ex), N(92))
        g += path(d, stroke=SHADOW, sw=4.5, opacity=".18", transform="translate(3 4)", filter="url(#soft1)")
        g += path(d, stroke=INK, sw=4.4) + path(d, stroke=twine, sw=2.2) + path(d, stroke=WHITE, sw=1, opacity=".4", stroke_dasharray="3 6")
    for ex in (60.0, w - 60.0):
        g += circle(ex + 1.5, 94, 9, fill=SHADOW, opacity=".22", filter="url(#soft1)")
        g += path(ring_d(ex, 92, 8.2, 8.2, 3.6, 3.6), fill=OCRE, stroke=INK, sw=1.8, fill_rule="evenodd")
        g += path("M%s %s a6 6 0 0 1 5 -4" % (N(ex - 5.5), N(90)), stroke=WHITE, sw=1.6, opacity=".7")
    g += circle(nx + 2, ny + 3, 9, fill=SHADOW, opacity=".3", filter="url(#soft1)")
    g += vol(S, ell_d(nx, ny, 8.5, 8.5), "#b9c2cc", sw=2.2, dx=2, dy=2, t=0.3)
    g += circle(nx - 2.5, ny - 2.5, 2.2, fill=WHITE, opacity=".8")
    return g


def pince(S):
    """La pince de la planchette à pince (choix d'un emplacement)."""
    w, h = PINCE
    cx = w / 2.0
    steel = "#aab3c2"
    g = ""
    # anneau d'accroche
    g += path(ring_d(cx, 15, 12, 11, 6.5, 5.5), fill=steel, stroke=INK, sw=2, fill_rule="evenodd")
    plate = "M%s 30 Q%s 22 %s 22 L%s 22 Q%s 22 %s 30 L%s 62 Q%s 70 %s 70 L%s 70 Q%s 70 %s 62 Z" % (
        N(18), N(18), N(30), N(w - 30), N(w - 18), N(w - 18), N(w - 12), N(w - 12), N(w - 22), N(22), N(12), N(12))
    g += path(plate, fill=SHADOW, opacity=".24", transform="translate(4 6)", filter="url(#soft3)")
    ridges = "".join(line(34 + i * 12, 60, 38 + i * 12, 60, stroke=shade(steel, 0.35), sw=2, opacity=".6") for i in range(11))
    g += vol(S, plate, steel, sw=2.8, dx=5, dy=4, t=0.26, extra=ridges)
    g += path("M26 36 q3 -9 16 -10", stroke=WHITE, sw=2.6, opacity=".7")
    for ex in (40.0, w - 40.0):
        g += circle(ex, 42, 4.6, fill=tint(steel, 0.5), stroke=INK, sw=1.6) + circle(ex - 1.2, 40.8, 1.3, fill=WHITE, opacity=".8")
    g += plaque(S, cx - 34, 33, 68, 20, "", 10, vis=False)
    return g


def rasterize(svg_str):
    load_fonts()
    import gi
    gi.require_version('Rsvg', '2.0')
    from gi.repository import Rsvg
    from PIL import Image
    pb = Rsvg.Handle.new_from_data(svg_str.encode("utf-8")).get_pixbuf()
    mode = "RGBA" if pb.get_has_alpha() else "RGB"
    im = Image.frombuffer(mode, (pb.get_width(), pb.get_height()), pb.get_pixels(), "raw", mode, pb.get_rowstride(), 1)
    return im.convert("RGBA")


def build_accueil():
    S = Svg(1280, 720, bg=WALLP)
    S.add(accueil(S, lampe=False))
    os.makedirs(OUT, exist_ok=True)
    out = os.path.join(OUT, "accueil.png")
    im = render(S.tostring(SCALE), out, grain=True)
    print("accueil.png", im.size, "%.1f Mo" % (os.path.getsize(out) / 1e6))
    build_vie(im)


def grain_rgba(im):
    """Le grain de papier du fond sur une image transparente (la transparence est gardée telle quelle)."""
    out = paper_grain(im.convert("RGB")).convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return out


def build_vie(fond):
    """Les images de la vie de la salle, posées par le jeu sur le fond `fond` (image du fond déjà rendue)."""
    from PIL import Image, ImageFilter
    # la lampe seule, sur une toile transparente alignée sur les pixels du fond
    lx0, ly0, lw, lh = LAMPE_BOX
    S = Svg(lw, lh, bg="none")
    glow, lamp, pool = suspension(S)
    S.add(at(lamp, -lx0, -ly0))
    im = grain_rgba(rasterize(S.tostring(SCALE)))
    a = im.getchannel("A")
    edge = max(a.crop((0, 0, 1, im.height)).getextrema()[1], a.crop((im.width - 1, 0, im.width, im.height)).getextrema()[1],
               a.crop((0, 0, im.width, 1)).getextrema()[1], a.crop((0, im.height - 1, im.width, im.height)).getextrema()[1])
    if edge > 0:
        sys.exit("ecrans.py : la lampe touche le bord de sa toile LAMPE_BOX.")
    im.save(os.path.join(OUT, "lampe.png"))
    # le battant de la porte, découpé dans le fond tel qu'il y est peint (le jeu le fait tourner sur ses gonds)
    bx, by, bw, bh = battant_rect()
    box = tuple(int(round(v * SCALE)) for v in (bx, by, bx + bw, by + bh))
    fond.convert("RGB").crop(box).convert("RGBA").save(os.path.join(OUT, "porte_battant.png"))
    # ce qu'on voit par la porte ouverte, à la même place
    S = Svg(int(bw), int(bh), bg="none")
    S.add(at(couloir(S), -bx, -by))
    grain_rgba(rasterize(S.tostring(SCALE))).save(os.path.join(OUT, "porte_couloir.png"))
    # les passants derrière la vitre, floutés par le verre dépoli
    W, H = OMBRE_VITRE
    for i, sil in enumerate(ombres_vitre()):
        S = Svg(W, H, bg="none")
        S.add(sil)
        alpha = rasterize(S.tostring(SCALE)).getchannel("A").filter(ImageFilter.GaussianBlur(2.6 * SCALE))
        sh = Image.new("RGBA", alpha.size, hex2rgb(SHADOW) + (255,))
        sh.putalpha(alpha)
        sh.save(os.path.join(OUT, "ombre_vitre_%d.png" % (i + 1)))
    px, py = lampe_pivot()
    vx, vy, vw, vh = vitre_rect()
    print("vie de la salle : lampe.png, porte_battant.png, porte_couloir.png, ombre_vitre_1..%d.png" % len(ombres_vitre()))
    print("  repères pour scripts/ui/title_life.gd :")
    print("  LAMP_RECT := Rect2(%s, %s, %s, %s) ; LAMP_PIVOT := Vector2(%.2f, %.2f)" % (lx0, ly0, lw, lh, px, py))
    print("  LEAF := Rect2(%s, %s, %s, %s) ; GLASS := Rect2(%s, %s, %s, %s)" % (N(bx), N(by), N(bw), N(bh), N(vx), N(vy), N(vw), N(vh)))
    print("  caméra : VX %s, VY %s, F %s, EYE %s ; porte : X %s à %s, haut %s, mur Z %s" % (N(CAM.vx), N(CAM.vy), N(CAM.f), N(CAM.cy),
          N(PORTE[0]), N(PORTE[0] + PORTE[1]), N(PORTE[2]), N(ZB)))
    print("  ombre de la vitre : toile %d × %d" % OMBRE_VITRE)


VIGNETTES = (("tasse", TASSE, tasse), ("pancarte", PANCARTE, pancarte), ("pince", PINCE, pince))


def build_vignettes():
    os.makedirs(OUT, exist_ok=True)
    for name, (w, h), fn in VIGNETTES:
        S = Svg(w, h, bg="none")
        S.add(fn(S))
        im = rasterize(S.tostring(SCALE))
        out = os.path.join(OUT, name + ".png")
        im.save(out)
        print(name + ".png", im.size, "%.0f ko" % (os.path.getsize(out) / 1e3))


def build_test_vignettes():
    """Contrôle hors dépôt : les vignettes sur un fond crème, agrandies."""
    S = Svg(800, 260, bg=CREAM)
    x = 30
    for name, (w, h), fn in VIGNETTES:
        S.add(at(fn(S), x, 40))
        S.add(rect(x, 40, w, h, stroke=BLUE, sw=1, stroke_dasharray="4 4", opacity=".5"))
        x += w + 30
    out = os.path.join(TMP, "ecrans_test_vignettes.png")
    render(S.tostring(2.0), out, grain=False)
    print(out)


def build_test():
    """Contrôle hors dépôt : le fond, plus le titre, les tickets et quelques âmes à leurs places."""
    import fantomes
    S = Svg(1280, 720, bg=WALLP)
    S.add(accueil(S))
    x, y, w, h = PLATE
    S.add(text(x + w / 2.0, y + 95, "DESK 404", 96, "Special Elite", anchor="middle"))
    labels = ("Continuer", "Nouvelle partie", "Charger une partie", "Réglages", "Quitter")
    for i, lab in enumerate(labels):
        bx, by, bw, bh = BTN_X + 3, BTN_Y[i] + 3, BTN_W - 6, BTN_H[i] - 8
        S.add(rect(bx, by, bw, bh, r=12, fill=CREAM if i else tint(LILAC, 0.6), stroke=INK, sw=2.6))
        S.add(text(bx + bw / 2.0, by + (26 if i == 0 else bh / 2.0 + 8), lab, 24, "Special Elite", anchor="middle"))
    funcs = (fantomes.g_ours, fantomes.g_souris, fantomes.g_cuisinier, fantomes.g_grenouille, fantomes.g_lapin)
    for (qx, qy, qs), f in reversed(list(zip(QUEUE, funcs))):
        ch = f(S)
        b = ch["body"]
        S.add(at(ground_shadow(b.maxw * 0.78), qx, qy, qs))
        S.add(at(ch["svg"], qx, qy - (ch["float"] + b.bottom) * qs, qs))
    out = os.path.join(TMP, "ecrans_test_accueil.png")
    render(S.tostring(1.0), out, grain=True)
    print(out)


if __name__ == "__main__":
    what = sys.argv[1:] or ["accueil", "pause"]
    if "test" in what:
        build_test()
        build_test_vignettes()
    if "accueil" in what:
        build_accueil()
    if "pause" in what:
        build_vignettes()
