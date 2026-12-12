# -*- coding: utf-8 -*-
"""Desk 404 · le coin de la pièce que découvre le registre replié (11 déc. 2026) : le coin d'attente du sous-sol.

Le registre se replie à droite (A-DECIDER 4, « la languette ») : la pièce du guichet se prolonge de x = 880 à 1280. Ce
coin (mur du fond à droite du grand classeur, mur de droite, carrelage au-dessus du tapis) est le coin d'attente du
guichet, dans la main de l'écran d'accueil :
  - fixe : la suite de la pièce (mur rayé, lambris, carrelage, le tuyau qui tourne au coin et file le long du mur de
    droite, le tapis roulant) ;
  - en cours de partie (12 déc. 2026, pieces_decor.py, plan « coin ») : un tableau de liège et ses papiers punaisés, une
    fontaine à eau, un portemanteau et son manteau, un paillasson devant la porte de sortie (agent sortie : le mur du
    fond reste nu de x 985 à 1135) ;
  - à chaque étage acheté, une déco de plus (les marques « coin » de FloorMarks, posées par les stagiaires), liée à son
    étage : voir CORNER plus bas.
Même main que le décor (kit.py : aplats, cerne, volume `vol`, grain cuit), même caméra (`decor_jeu.CAM`, un point de
fuite), même échelle (2 px d'image par px du jeu). Rien d'important sous la languette (les 48 px de droite) : rien
qu'un bout de mur et de tapis.
Exporté par `export_decor.py` (le fond du coin : `art/decor/coin_fond.png`) et `marques_etages.py` (les décos des
étages : `art/decor/etages/coin_*.png`, table CORNER de `scripts/art/floor_marks_data.gd`)."""
import math
from kit import *
from decor import box, face, floor_shadow
import decor_jeu as dj

CAM = dj.CAM
P = CAM.p
ZB, XR = dj.ZB, dj.XR
X0 = 880.0                      # bord gauche du coin (pixels du jeu) : le décor du jeu s'arrête là
W = 1280.0                      # bord droit de l'écran
TAB = 48.0                      # la languette du registre replié : rien d'important dessous (x > W - TAB)
BLEND = 24.0                    # le fond du coin recouvre le décor sur tant de px, fondu (deux grains de papier)
CORNER_X = P(XR, 0, ZB)[0]      # le coin des deux murs (x 1146)


def kz(Z):
    return CAM.f / float(Z)


# ------------------------------------------------------------------ la pièce prolongée : le tuyau tourne au coin
PIPE_Y = (318.0, 332.0)         # le tuyau du haut du mur (cm), comme `decor_jeu.pipe`
BRACKETS = (958.0, 1110.0)      # ses colliers sur le mur du fond, au même pas que ceux du décor (654, 806)


def pipe(S):
    """Le tuyau du haut du mur, prolongé : il file jusqu'au coin, tourne (un coude) et longe le mur de droite en fuyant
    vers le haut de l'écran. À gauche de x = 880, le même dessin que `decor_jeu.pipe`."""
    y0, y1 = P(0, PIPE_Y[1], ZB)[1], P(0, PIPE_Y[0], ZB)[1]
    xe = 512.0
    g = vol(S, rr_d(xe, -14, 16.5, y1 + 8, 6), dj.PIPE, sw=2.2, dx=4, dy=0, out=dj.FAR)
    g += vol(S, rr_d(xe, y0, CORNER_X + 4 - xe, y1 - y0, 7), dj.PIPE, sw=2.2, dx=0, dy=5, out=dj.FAR)
    g += rect(xe - 3, y0 - 2.5, 22.5, y1 - y0 + 5, r=4, fill="#a3adb9", stroke=dj.FAR, sw=2)
    for bx in (654.0, 806.0) + BRACKETS:
        g += rect(bx - 6, (y0 + y1) / 2 - 10.5, 12, 21, r=3, fill="#a3adb9", stroke=dj.FAR, sw=2)
    # le long du mur de droite : une bande en perspective, de Z = ZB jusqu'au-delà du haut de l'écran
    za, zb = ZB - 4.0, 380.0
    q = [P(XR - 1, PIPE_Y[1], za), P(XR - 1, PIPE_Y[1], zb), P(XR - 1, PIPE_Y[0], zb), P(XR - 1, PIPE_Y[0], za)]
    g += path(poly(q), fill=dj.PIPE, stroke=dj.FAR, sw=2.2)
    lo = [P(XR - 1, PIPE_Y[0] + 3.5, za), P(XR - 1, PIPE_Y[0] + 3.5, zb), P(XR - 1, PIPE_Y[0], zb), P(XR - 1, PIPE_Y[0], za)]
    g += path(poly(lo), fill=shade(dj.PIPE, 0.18), opacity=".8")
    hi = [P(XR - 1, PIPE_Y[1] - 3, za), P(XR - 1, PIPE_Y[1] - 3, zb)]
    g += line(hi[0][0], hi[0][1], hi[1][0], hi[1][1], stroke=WHITE, sw=2.2, opacity=".5")
    # un collier sur le mur de droite
    for Z in (452.0,):
        a, b = P(XR - 1, PIPE_Y[1] + 4, Z), P(XR - 1, PIPE_Y[0] - 4, Z)
        c, d = P(XR - 1, PIPE_Y[1] + 4, Z - 9), P(XR - 1, PIPE_Y[0] - 4, Z - 9)
        g += path(poly([a, c, d, b]), fill="#a3adb9", stroke=dj.FAR, sw=2)
    # le coude, au coin des deux murs
    cx, cy = CORNER_X, (y0 + y1) / 2
    g += vol(S, ell_d(cx - 1, cy, 10.5, 10.5), dj.PIPE, sw=2.2, dx=2, dy=3, out=dj.FAR)
    g += rect(cx - 12, cy - 11.5, 6, 23, r=2, fill="#a3adb9", stroke=dj.FAR, sw=1.8)
    return g


# ------------------------------------------------------------------ le coin d'attente (ses meubles arrivent en cours de partie)
# (12 déc. 2026 : la rangée de trois sièges sarcelle est partie, elle passait sous la porte de sortie)
METAL = dj.METAL
CORK = "#d9bb93"


# 12 déc. 2026 (« le coin recomposé ») : la porte de sortie (agent sortie, ExitDoor) occupe le mur du fond de x 985 à
# 1135, de y 135 à 440 (la zone reste nue ; la lueur de la porte ouverte va de x 971 à 1174) ; la trappe (agent trappe)
# prend le sol à droite (x ≥ 1150, y ≥ 440). Le coin d'attente se range autour : à gauche de la porte, le tableau de
# liège en haut, le miroir, le distributeur de tickets, la fontaine et le chariot des archives ; à droite, le
# portemanteau ; devant la porte, le paillasson. Les sièges sont partis (ils passaient sous la porte). Les meubles
# arrivent en cours de partie (pieces_decor.py, plan « coin ») ; le fond du coin n'a plus que la pièce.
BOARD = (207.5, 278.5, 220.0, 268.0)     # X0, X1, Y0, Y1 (cm), contre le mur du fond, au-dessus du miroir


def board(S):
    """Le tableau de liège, haut sur le mur à gauche de la porte : des papiers punaisés, une photo, sans un mot."""
    xa, xb, ya, yb = BOARD
    Z = ZB - 1
    x, y, w, h = CAM.fr(xa, xb, ya, yb, Z)
    g = rect(x + 3, y + 4, w, h, r=3, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    g += vol(S, rr_d(x, y, w, h, 3), WOOD, sw=2.2, dx=2, dy=2, t=0.26)
    ix, iy, iw, ih = x + 5, y + 5, w - 10, h - 10
    specks = "".join(circle(ix + iw * u, iy + ih * v, 0.9, fill=shade(CORK, 0.3), opacity=".5")
                     for u, v in ((.12, .2), (.3, .7), (.45, .15), (.62, .55), (.8, .3), (.9, .8), (.22, .45), (.7, .85), (.55, .35)))
    g += vol(S, rr_d(ix, iy, iw, ih, 2), CORK, sw=1.6, dx=-2, dy=-2, t=0.18, extra=specks)

    def paper(cx, cy, pw, ph, rot, col, lines=3, pin=BRICK):
        p = rect(-pw / 2 + 1.5, -ph / 2 + 2, pw, ph, fill=SHADOW, opacity=".22", filter="url(#soft1)")
        p += vol(S, rr_d(-pw / 2, -ph / 2, pw, ph, 1.2), col, sw=1.4, dx=1.2, dy=1.2, t=0.12)
        for k in range(lines):
            ly = -ph / 2 + 7 + k * 4.2
            p += line(-pw / 2 + 4, ly, pw / 2 - 4 - (k % 2) * 5, ly, stroke=shade(col, 0.35), sw=1.1, opacity=".7")
        p += circle(0, -ph / 2 + 2.6, 2.1, fill=pin, stroke=INK, sw=1.0)
        return at(p, cx, cy, 1.0, rot=rot)

    g += paper(ix + 13, iy + 16, 18, 22, -5, CREAM, 3)
    g += paper(ix + 32, iy + 14, 14, 17, 4, tint(BLUE, 0.62), 2, OCRE)
    # une photo : un paysage (une colline, un soleil), cadre blanc
    ph = rect(-11 + 1.5, -13 + 2, 22, 26, fill=SHADOW, opacity=".22", filter="url(#soft1)")
    ph += vol(S, rr_d(-11, -13, 22, 26, 1), WHITE, sw=1.4, dx=1, dy=1, t=0.1)
    ph += rect(-8, -10, 16, 15, fill=tint(BLUE, 0.5))
    ph += path("M-8 5 L-8 -1 Q-2 -6 4 -1 Q6 -3 8 -2 L8 5 Z", fill=tint(GREEN, 0.15))
    ph += circle(3.5, -6, 2.2, fill=tint(OCRE, 0.3))
    ph += rect(-8, -10, 16, 15, stroke=INK, sw=0.9, opacity=".6")
    ph += circle(0, -11, 2.0, fill=TEAL, stroke=INK, sw=1.0)
    g += '<g transform="translate(%.2f %.2f) rotate(6) scale(0.8500)">%s</g>' % (ix + 52, iy + 18, ph)
    g += paper(ix + 66, iy + 31, 11, 13, -7, tint(OCRE, 0.55), 2, TEAL)
    g += paper(ix + 26, iy + 37, 22, 12, 2, CREAM, 2, LILAC)
    return g


# (12 déc. 2026 : la fontaine est une pièce du décor, dessinée sous les décos des étages ; elle ne touche pas le chariot
# des Archives, à sa droite, qui passerait devant elle)
FOUNTAIN = dict(x0=201.0, x1=231.0, z0=476.0, z1=500.0, h=95.0)
WATER = "#bcd9e6"


def fountain(S):
    """La fontaine à eau, tout à gauche du coin : un meuble crème, deux robinets, la bonbonne bleue, les gobelets."""
    f = FOUNTAIN
    x0, x1, z0, z1, h = f["x0"], f["x1"], f["z0"], f["z1"], f["h"]
    g = floor_shadow(CAM, x1, z0, z1, 22, 6, 0.2)
    g += box(S, CAM, x0, x1, 0, h, z0, z1, mix(CREAM, WALL, 0.25), 2.3, dark=0.12)
    # le panneau avant, le bac égouttoir, les deux robinets
    x, y, w, hh = CAM.fr(x0 + 4, x1 - 4, 48, h - 8, z0)
    g += rect(x, y, w, hh, r=2, fill=shade(mix(CREAM, WALL, 0.25), 0.06), stroke=INK, sw=1.4, opacity=".9")
    tx, ty, tw, th = CAM.fr(x0 + 5, x1 - 5, 44, 50, z0 - 3)
    g += vol(S, rr_d(tx, ty, tw, th, 2), METAL, sw=1.6, dx=0, dy=2)
    for X, col in ((x0 + 11, tint(BLUE, 0.3)), (x1 - 11, tint(BRICK, 0.25))):
        px, py = P(X, h - 22, z0)
        g += vol(S, rr_d(px - 3.6, py - 5, 7.2, 9, 2.5), col, sw=1.6, dx=1.2, dy=1.2)
        g += line(px, py + 4, px, py + 8, stroke=INK, sw=2.6) + line(px, py + 4, px, py + 8, stroke=METAL, sw=1.2)
    # les gobelets dans leur tube, sur le flanc gauche
    gx, gy = P(x0 - 1.5, h - 30, (z0 + z1) / 2)
    g += vol(S, rr_d(gx - 3.4, gy - 20, 6.8, 26, 3), tint(BLUE, 0.55), sw=1.5, dx=1, dy=1, t=0.15)
    g += path("M%s %s L%s %s L%s %s L%s %s Z" % (N(gx - 3.2), N(gy + 6), N(gx + 3.2), N(gy + 6), N(gx + 2.2), N(gy + 11),
                                                N(gx - 2.2), N(gy + 11)), fill=WHITE, stroke=INK, sw=1.2)
    # la bonbonne : col dans le meuble, corps arrondi, l'eau et ses reflets
    cx = P((x0 + x1) / 2, h, (z0 + z1) / 2)[0]
    top = P((x0 + x1) / 2, h, (z0 + z1) / 2)[1]
    k = kz((z0 + z1) / 2)
    bw, bh = 15.5 * k, 40.0 * k
    body = ("M%s %s L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s %s Z" % (
        N(cx - 3.2 * k), N(top + 1), N(cx - 3.2 * k), N(top - 3.5 * k), N(cx - bw), N(top - 4.5 * k), N(cx - bw), N(top - 12 * k),
        N(cx - bw), N(top - bh + 7 * k), N(cx - bw), N(top - bh), N(cx), N(top - bh),
        N(cx + bw), N(top - bh), N(cx + bw), N(top - bh + 7 * k), N(cx + bw), N(top - 12 * k),
        N(cx + bw), N(top - 4.5 * k), N(cx + 3.2 * k), N(top - 3.5 * k), N(cx + 3.2 * k), N(top + 1)))
    lvl = top - bh * 0.72
    water = rect(cx - bw - 2, lvl, 2 * bw + 4, bh + 4, fill=tint(BLUE, 0.35), opacity=".55")
    g += vol(S, body, WATER, sw=2.0, dx=-2.5, dy=-1.5, t=0.12, extra=water)
    g += line(cx - bw + 3, lvl, cx + bw - 3, lvl, stroke=WHITE, sw=1.2, opacity=".7")
    for yy in (top - bh * 0.5, top - bh * 0.3):
        g += line(cx - bw + 1.5, yy, cx + bw - 1.5, yy, stroke=shade(WATER, 0.25), sw=1.0, opacity=".5")
    g += path("M%s %s Q%s %s %s %s" % (N(cx - bw + 4), N(top - 14 * k), N(cx - bw + 3), N(top - bh + 9 * k), N(cx - bw + 7), N(top - bh + 4 * k)),
              stroke=WHITE, sw=2.2, opacity=".7")
    g += circle(cx + bw * 0.35, top - bh * 0.25, 1.5, fill=WHITE, opacity=".7") + circle(cx + bw * 0.1, top - bh * 0.4, 1.0, fill=WHITE, opacity=".6")
    return g


RACK = dict(X=414.0, Z=452.0, h=176.0)   # (ses pieds au-dessus de y 440 : la trappe est dessous ; son manteau à gauche
                                         # de x 1232 : la languette du registre)
COAT = "#d9b36a"                 # le manteau : moutarde adoucie
RACK_FEET = ((-20, -6), (10, -5), (4, 14))    # ses trois pieds (dX, dZ), sans entrer dans le mur de droite


def rack_top():
    """Le haut du mât du portemanteau (pixels du jeu) et l'échelle à sa profondeur."""
    r = RACK
    return P(r["X"], r["h"], r["Z"]), kz(r["Z"])


def coat_rack(S):
    """Le portemanteau de bois, contre le mur de droite : trois pieds, un mât, quatre patères ; un manteau moutarde
    pendu à droite (à gauche, la lueur de la porte ouverte)."""
    r = RACK
    X, Z, h = r["X"], r["Z"], r["h"]
    k = kz(Z)
    base = P(X, 0, Z)
    top = P(X, h, Z)
    g = ellipse(base[0] + 6, base[1] - 4, 22 * k * 0.9, 3.6 * k * 0.9, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    # trois pieds en V renversé
    for dx, dz in RACK_FEET:
        f = P(X + dx, 0, Z + dz)
        m = P(X, 22, Z)
        g += line(m[0], m[1], f[0], f[1], stroke=INK, sw=5.8) + line(m[0], m[1], f[0], f[1], stroke=WOOD_D, sw=2.8)
    # le mât
    pw = 2.4 * k
    g += vol(S, rr_d(top[0] - pw, top[1], 2 * pw, base[1] - top[1] - 10 * k, pw), WOOD, sw=2.0, dx=1.2, dy=0, t=0.26)
    g += circle(top[0], top[1] - 2.5 * k, 3.6 * k, fill=WOOD_D, stroke=INK, sw=1.6)
    # les patères : deux de face, deux de profil
    for sx, sy in ((-1, 8), (1, 8), (-1, 22), (1, 22)):
        a = (top[0] + sx * pw, top[1] + sy * k)
        b = (top[0] + sx * 13 * k, top[1] + (sy - 7) * k)
        g += path("M%s %s Q%s %s %s %s" % (N(a[0]), N(a[1]), N((a[0] + b[0]) / 2), N(a[1] + 2), N(b[0]), N(b[1])), stroke=INK, sw=4.2)
        g += path("M%s %s Q%s %s %s %s" % (N(a[0]), N(a[1]), N((a[0] + b[0]) / 2), N(a[1] + 2), N(b[0]), N(b[1])), stroke=WOOD_D, sw=1.8)
        g += circle(b[0], b[1], 1.9 * k, fill=WOOD_D, stroke=INK, sw=1.2)
    # le manteau, pendu à la patère de droite (vers nous) : col, épaules, une manche, des boutons
    hx, hy = top[0] + 13 * k, top[1] + 1 * k
    cw, ch = 17 * k, 74 * k
    coat = blob([(hx, hy - 1), (hx + cw * 0.55, hy + 4 * k), (hx + cw * 0.78, hy + 16 * k), (hx + cw * 0.86, hy + ch * 0.6),
                 (hx + cw * 0.92, hy + ch), (hx, hy + ch + 1.5 * k), (hx - cw * 0.98, hy + ch), (hx - cw * 1.02, hy + ch * 0.6),
                 (hx - cw * 0.95, hy + 16 * k), (hx - cw * 0.7, hy + 4 * k)])
    g += vol(S, coat, COAT, sw=2.1, dx=3, dy=2, t=0.24)
    g += path("M%s %s L%s %s L%s %s" % (N(hx - 5 * k), N(hy + 2 * k), N(hx + 1 * k), N(hy + 14 * k), N(hx + 6 * k), N(hy + 3 * k)), fill=shade(COAT, 0.2), stroke=INK, sw=1.4)
    g += line(hx + 1 * k, hy + 14 * k, hx + 2 * k, hy + ch - 2, stroke=shade(COAT, 0.35), sw=1.2, opacity=".8")
    for i in range(3):
        g += circle(hx + 4.2 * k, hy + (24 + 12 * i) * k, 1.3 * k, fill=shade(COAT, 0.45))
    g += path("M%s %s Q%s %s %s %s" % (N(hx - cw * 0.95), N(hy + 18 * k), N(hx - cw * 1.25), N(hy + 40 * k), N(hx - cw * 0.85), N(hy + 56 * k)),
              stroke=shade(COAT, 0.3), sw=1.4, opacity=".8")
    return g


RUG = dict(x0=255.0, x1=332.0, z0=405.0, z1=436.0)   # le paillasson, devant la porte de sortie (y 443 à 466)
RUG_COL = "#c9a46e"               # la fibre de coco, adoucie
RUG_EDGE = "#8f7a66"              # son bord de caoutchouc


def rug(S):
    """Le paillasson devant la porte de sortie : fibre de coco, bord de caoutchouc, des brins. Il reste sous y 440 (la
    zone nue de la porte s'arrête là), et sans franges."""
    r = RUG
    x0, x1, z0, z1 = r["x0"], r["x1"], r["z0"], r["z1"]
    q = CAM.quad([(x0, 0, z0), (x1, 0, z0), (x1, 0, z1), (x0, 0, z1)])
    g = path(CAM.quad([(x0 + 3, 0, z0 - 2), (x1 + 2, 0, z0 - 2), (x1 + 2, 0, z1 - 3), (x0 + 3, 0, z1 - 3)]), fill=SHADOW,
             opacity=".16", filter="url(#soft1)")
    g += path(q, fill=RUG_EDGE, stroke=INK, sw=1.8)
    inner = CAM.quad([(x0 + 4, 0, z0 + 3), (x1 - 4, 0, z0 + 3), (x1 - 4, 0, z1 - 3), (x0 + 4, 0, z1 - 3)])
    g += path(inner, fill=RUG_COL)
    # les brins de coco : de petits traits serrés, un peu plus sombres, en quinconce
    hatch = ""
    row = 0
    Z = z0 + 6.0
    while Z < z1 - 4.0:
        X = x0 + 8.0 + (3.5 if row % 2 else 0.0)
        while X < x1 - 7.0:
            a, b = P(X, 0, Z), P(X + 2.2, 0, Z + 1.6)
            hatch += line(a[0], a[1], b[0], b[1], stroke=shade(RUG_COL, 0.22), sw=1.0, opacity=".7")
            X += 7.0
        Z += 4.5
        row += 1
    g += hatch
    g += path(inner, stroke=shade(RUG_COL, 0.3), sw=1.1, opacity=".8")
    return g


def fixed(S):
    """Le coin d'attente fixe : plus rien depuis le 12 déc. 2026 (les meubles arrivent en cours de partie)."""
    return ""


def corner_room(S):
    """Le fond du coin : la pièce prolongée à 1280 px (la même que le décor du jeu, le tuyau prolongé), puis le coin
    d'attente fixe. À rendre sur une toile de 1280 px de large (`decor_jeu.W` et `BELT_X1` réglés en conséquence)."""
    old = dj.pipe
    dj.pipe = pipe
    try:
        g = dj.room(S, "cadre")
    finally:
        dj.pipe = old
    g += dj.desk(S) + dj.deco_under(S) + dj.desk_things(S) + dj.deco_over(S) + dj.belt(S, False) + dj.button_mount(S)
    return g + fixed(S)


# ------------------------------------------------------------------ la trappe des réserves, sur le tapis
# Le jeu rogne les objets du tapis à x = 880 (`Counter.belt_clip`) et les fait revenir par là : ce bord ne bouge pas, le
# jeu non plus. Quand le coin se voit, les objets sortent de la trappe des réserves, un capot posé sur le tapis juste à
# droite. Son flanc gauche (ouvert) suit le rayon de vue X = 0,4 · Z : vu de la caméra, il est de profil et son bord est
# exactement la verticale x = 880, à toutes les hauteurs. Un objet coupé à 880 passe donc derrière le capot, sans
# rien à poser devant lui. Une image à part (`coin_tunnel`), au-dessus des décos et des stagiaires du coin : le capot est
# devant eux. À sa droite, le tapis vide continue jusqu'au bord ; le jeu y fait défiler les joints (CORNER_BELT_X0).
TUNNEL = dict(zf=191.0, zb=244.0, h=90.0, xr=101.9)     # devant, fond, hauteur, côté droit (cm) : haut de la face y 548
TUNNEL_COL = tint(dj.FRAME, 0.2)
TUNNEL_SW = 3.0


def tunnel_xl(Z):
    """Le flanc gauche du capot à la profondeur Z : sur un rayon de vue, son cerne commence à x = 880 tout juste."""
    return (X0 + TUNNEL_SW / 2.0 - CAM.vx) / CAM.f * Z + CAM.cx


def tunnel_x1():
    """Le bord droit du capot à l'écran, cerne compris : la bande vide du tapis reprend là."""
    return round(P(TUNNEL["xr"], 0, TUNNEL["zf"])[0] + TUNNEL_SW / 2.0, 1)


def tunnel(S):
    """La trappe des réserves : un capot de métal peint (le sarcelle du tapis, plus clair) qui enjambe le tapis, de face
    et par-dessus (son flanc gauche est de profil, son flanc droit tourné vers le mur) ; une plaque « RÉSERVE », deux
    boulons, un voyant ocre. Une ombre douce sur le tapis, à sa droite (la lumière vient de la gauche)."""
    t = TUNNEL
    zf, zb, h, xr = t["zf"], t["zb"], t["h"], t["xr"]
    bx0, bx1, bz0, bz1, bh = dj.BELT_WORLD
    xrb = xr + tunnel_xl(zb) - tunnel_xl(zf)     # le flanc droit, parallèle au gauche : un capot de largeur égale
    g = path(CAM.quad([(xr - 2, bh, bz0), (xr + 16, bh, bz0 + 4), (xr + 16 + xrb - xr, bh, bz1), (xrb - 2, bh, bz1)]),
             fill=SHADOW, opacity=".16", filter="url(#soft3)")
    top = CAM.quad([(tunnel_xl(zf), h, zf), (xr, h, zf), (xrb, h, zb), (tunnel_xl(zb), h, zb)])
    g += face(S, top, tint(TUNNEL_COL, 0.4), TUNNEL_SW)
    # la face avant descend jusque sur la rive avant du tapis (ses rivets restent visibles dessous)
    yb = bh + 3.0
    front = CAM.quad([(tunnel_xl(zf), yb, zf), (xr, yb, zf), (xr, h, zf), (tunnel_xl(zf), h, zf)])
    g += face(S, front, TUNNEL_COL, TUNNEL_SW, dark=0.16)
    a, b = P(tunnel_xl(zf), yb + 2.5, zf), P(xr, yb + 2.5, zf)
    g += line(a[0] + 2, a[1], b[0] - 2, b[1], stroke=dj.RUBBER, sw=3, opacity=".55")   # le joint de caoutchouc du bas
    x, y, w, _ = CAM.fr(tunnel_xl(zf), xr, 0, h, zf)
    # un liseré clair sous l'arête du haut, la lumière d'en haut
    g += line(x + 3, y + 4, x + w - 3, y + 4, stroke=WHITE, sw=2, opacity=".35")
    # la plaque « RÉSERVE », vissée
    pw, ph = 58.0, 19.0
    px, py = x + (w - pw) / 2.0 + 1.0, y + 26.0
    g += vol(S, rr_d(px, py, pw, ph, 4), CREAM, sw=2.0, dx=2, dy=2, t=0.14)
    g += text(px + pw / 2.0, py + ph / 2.0 + 3.6, "RÉSERVE", 10.5, "Special Elite", anchor="middle")
    for bx_ in (x + 9.0, x + w - 9.0):
        g += circle(bx_, py + ph + 22.0, 2.6, fill=tint(TUNNEL_COL, 0.55), stroke=INK, sw=1.3)
    g += circle(x + w / 2.0, py + ph + 22.0, 3.6, fill=OCRE, stroke=INK, sw=1.4) + circle(x + w / 2.0 - 1.0, py + ph + 21.0, 1.1, fill=WHITE, opacity=".8")
    return clip_corner(S, g)


# ------------------------------------------------------------------ les décos des étages, dans le coin
# Chacune est dessinée à sa place dans la scène (pixels du jeu) ; `tier` : son palier (1, ou 2 pour les tubes).
TEAL_DISP = tint(TEAL, 0.12)


DISP = (250.0, 282.0, 150.0, 175.0)   # le distributeur : X0, X1, Y0, Y1 (cm), à droite du miroir, avant la porte


def ticket_dispenser(S, tier=1):
    """Le Guichet d'Accueil : le distributeur de tickets au mur, à droite du miroir, celui de l'écran d'accueil sans un
    mot : son voyant ambre, sa fenêtre sombre où s'allume le numéro (vide), sa fente et le ticket rose qui en sort."""
    Z = ZB - 1
    x, y, w, h = CAM.fr(DISP[0], DISP[1], DISP[2], DISP[3], Z)
    g = rect(x + 4, y + 5, w, h + 2, r=6, fill=SHADOW, opacity=".22", filter="url(#soft3)")
    # le voyant, sur le dessus
    g += circle(x + w - 13, y - 4, 7, fill="#ffe9b0", opacity=".3", filter="url(#soft3)")
    g += vol(S, "M%s %s a5.5 5.5 0 0 1 11 0 Z" % (N(x + w - 18.5), N(y + 1)), OCRE, sw=1.6, dx=1.4, dy=1.1)
    g += circle(x + w - 15, y - 2.2, 1.1, fill=WHITE, opacity=".8")
    stripes = line(x + 5, y + 5.5, x + w - 5, y + 5.5, stroke=shade(TEAL_DISP, 0.3), sw=1.2, opacity=".4")
    g += vol(S, rr_d(x, y, w, h, 6), TEAL_DISP, sw=2.0, dx=2.5, dy=2.0, t=0.22, extra=stripes)
    g += path("M%s %s q1.5 -7 8 -8.5" % (N(x + 4.5), N(y + 13)), stroke=WHITE, sw=1.5, opacity=".5")
    for sx in (x + 5, x + w - 5):
        g += circle(sx, y + 5, 1.4, fill=tint(TEAL_DISP, 0.5), stroke=INK, sw=0.9)
    # une plaque crème sans mot, et la fenêtre sombre du compteur, une lueur ambre au fond
    g += rect(x + 6, y + 9.5, w * 0.5, 10, r=2, fill=CREAM, stroke=INK, sw=1.2)
    g += line(x + 9, y + 14.5, x + 3 + w * 0.5, y + 14.5, stroke=BRICK, sw=1.2, opacity=".8")
    dx_, dw = x + w * 0.62, w * 0.3
    g += vol(S, rr_d(dx_, y + 8.5, dw, 12, 2.4), "#4d4960", sw=1.4, dx=-1.5, dy=-1.5, t=0.3)
    g += circle(dx_ + dw / 2, y + 14.5, 5, fill="#ffe2a0", opacity=".22", filter="url(#soft1)")
    g += line(dx_ + 2, y + 10.5, dx_ + dw - 2, y + 10.5, stroke=WHITE, sw=0.9, opacity=".3")
    # la fente, et le ticket rose qui en sort, prédécoupé, un peu de travers
    g += rect(x + 7, y + h - 6.5, w - 14, 4.2, r=2.1, fill="#3d3a4c", stroke=INK, sw=1.2)
    tk = TICKET
    tx0, tx1, ty = x + w / 2 - 9, x + w / 2 + 9, y + h - 4.6
    strip = "M%s %s L%s %s L%s %s Q%s %s %s %s Q%s %s %s %s L%s %s Z" % (
        N(tx0), N(ty), N(tx1), N(ty), N(tx1 + 1.2), N(ty + 15), N(tx1 + 0.4), N(ty + 17.5), N(tx1 - 2.5), N(ty + 17.4),
        N((tx0 + tx1) / 2), N(ty + 17.0), N(tx0 + 1.6), N(ty + 17.6), N(tx0 + 0.6), N(ty + 15))
    g += path(strip, fill=SHADOW, opacity=".2", filter="url(#soft1)", transform="translate(2 2)")
    g += vol(S, strip, tk, sw=1.3, dx=1.0, dy=1.0, t=0.14)
    g += line(tx0 + 1.6, ty + 9.5, tx1 - 0.6, ty + 9.7, stroke=INK, sw=0.9, stroke_dasharray="1.5 1.5", opacity=".6")
    g += circle(tx0 + 0.8, ty + 9.6, 1.0, fill=TEAL_DISP) + circle(tx1 + 0.6, ty + 9.7, 1.0, fill=TEAL_DISP)
    return g


TICKET = "#f3c6c0"


CRATE = dict(x0=172.0, x1=218.0, z0=376.0, z1=400.0, h=27.0)
DUCK = "#f1d27a"


def lost_box(S, tier=1):
    """Le Tri Magnétique : la caisse des objets trouvés, ce que l'aimant a retiré du tapis (un parapluie, un ballon, une
    chaussette, un canard en caoutchouc), devant la fontaine."""
    c = CRATE
    x0, x1, z0, z1, h = c["x0"], c["x1"], c["z0"], c["z1"], c["h"]
    k = kz(z0)
    wood = tint(WOOD, 0.18)
    g = floor_shadow(CAM, x1, z0, z1, 20, 6, 0.24)
    # l'intérieur de la caisse : le fond dans l'ombre, la paroi de droite au jour
    g += path(CAM.quad([(x0, h, z0), (x1, h, z0), (x1, h, z1), (x0, h, z1)]), fill=shade(wood, 0.5), stroke=INK, sw=1.8)
    g += path(CAM.quad([(x1 - 1.5, h, z0 + 1), (x1 - 1.5, h - 9, z0 + 1), (x1 - 1.5, h - 9, z1 - 1), (x1 - 1.5, h, z1 - 1)]), fill=shade(wood, 0.25))
    # ce qui dépasse : le parapluie (canne en crosse), le ballon, la chaussette, plantés dedans
    ux, uy = P(x0 + 12, h - 6, z1 - 6)
    umb_top = (ux + 8 * k, uy - 33 * k)
    fold = blob([(ux - 2.5 * k, uy), (ux - 0.5 * k, uy - 14 * k), (ux + 4 * k, uy - 24 * k), (umb_top[0] - 1, umb_top[1] + 4 * k),
                 (ux + 9.5 * k, uy - 20 * k), (ux + 6.5 * k, uy - 8 * k), (ux + 4 * k, uy)])
    g += vol(S, fold, tint(BLUE, 0.3), sw=1.6, dx=1.5, dy=1.0, t=0.22)
    g += path("M%s %s L%s %s" % (N(ux + 1.5 * k), N(uy - 4 * k), N(ux + 6 * k), N(uy - 24 * k)), stroke=shade(tint(BLUE, 0.3), 0.3), sw=1.0, opacity=".8")
    hk = "M%s %s L%s %s Q%s %s %s %s Q%s %s %s %s" % (N(umb_top[0] - 1), N(umb_top[1] + 4 * k), N(umb_top[0]), N(umb_top[1]),
                                                     N(umb_top[0] + 1.5 * k), N(umb_top[1] - 7 * k), N(umb_top[0] + 6 * k), N(umb_top[1] - 6 * k),
                                                     N(umb_top[0] + 10 * k), N(umb_top[1] - 5 * k), N(umb_top[0] + 9 * k), N(umb_top[1] + 0.5 * k))
    g += path(hk, stroke=INK, sw=4.4) + path(hk, stroke=tint(BRICK, 0.12), sw=2.2)
    sx, sy = P(x1 - 9, h - 4, z1 - 5)
    sock = blob([(sx - 4 * k, sy + 2), (sx - 4.6 * k, sy - 13 * k), (sx - 1 * k, sy - 16 * k), (sx + 3.4 * k, sy - 14 * k),
                 (sx + 3.8 * k, sy - 6 * k), (sx + 9 * k, sy - 4.5 * k), (sx + 9.6 * k, sy + 0.5 * k), (sx + 4 * k, sy + 2)])
    rib = "".join(line(sx - 4.3 * k, sy - (12.6 - 2.2 * i) * k, sx + 3.4 * k, sy - (12.6 - 2.2 * i) * k, stroke=shade(LILAC, 0.3), sw=0.9) for i in range(2))
    g += vol(S, sock, tint(LILAC, 0.25), sw=1.5, dx=1.4, dy=1.2, t=0.22, extra=rib)
    bx, by = P((x0 + x1) / 2 + 4, h + 3, (z0 + z1) / 2 + 2)
    rb = 8.8 * k
    ball = ell_d(bx, by, rb, rb)
    bands = (path("M%s %s Q%s %s %s %s" % (N(bx - rb), N(by - 2 * k), N(bx - 1 * k), N(by - rb * 1.1), N(bx + rb * 0.8), N(by - rb * 0.6)), stroke=tint(BRICK, 0.2), sw=3.2 * k)
             + path("M%s %s Q%s %s %s %s" % (N(bx - rb * 0.9), N(by + 4 * k), N(bx + 1 * k), N(by + 2 * k), N(bx + rb), N(by + 3.5 * k)), stroke=tint(TEAL, 0.25), sw=3.2 * k))
    g += vol(S, ball, CREAM, sw=1.7, dx=2.0, dy=1.6, t=0.2, extra=bands)
    g += circle(bx - 3.2 * k, by - 3.6 * k, 1.3 * k, fill=WHITE, opacity=".8")
    # la caisse : le flanc gauche au jour, la face avant à claire-voie
    g += face(S, CAM.quad([(x0, 0, z0), (x0, h, z0), (x0, h, z1), (x0, 0, z1)]), tint(wood, 0.2), 2.2)
    a, b_ = P(x0, h * 0.5, z0), P(x0, h * 0.5, z1)
    g += line(a[0], a[1], b_[0], b_[1], stroke=shade(wood, 0.3), sw=1.2, opacity=".8")
    fx, fy, fw, fh = CAM.fr(x0, x1, 0, h, z0)
    slats = line(fx + 2, fy + fh * 0.5, fx + fw - 2, fy + fh * 0.5, stroke=shade(wood, 0.35), sw=1.3, opacity=".8")
    g += vol(S, rr_d(fx, fy, fw, fh, 2), wood, sw=2.2, dx=2.5, dy=2.0, t=0.2, extra=slats)
    for xx in (fx + 4.5, fx + fw - 4.5):
        for yy in (fy + 4, fy + fh - 4):
            g += circle(xx, yy, 0.9, fill=INK, opacity=".6")
    # le canard, assis sur le bord avant, qui regarde dehors
    dx_, dy_ = fx + fw * 0.7, fy + 1
    duck = blob([(dx_ - 8, dy_), (dx_ - 9, dy_ - 4.5), (dx_ - 4.5, dy_ - 7.5), (dx_ + 2, dy_ - 6.5), (dx_ + 5.5, dy_ - 3.5), (dx_ + 6.5, dy_)])
    g += vol(S, duck, DUCK, sw=1.5, dx=1.3, dy=1.1, t=0.18)
    g += vol(S, ell_d(dx_ + 3, dy_ - 10.5, 4.3, 4.1), DUCK, sw=1.5, dx=1.1, dy=1.0, t=0.18)
    g += path("M%s %s l4 0.6 l-3.6 1.7 Z" % (N(dx_ + 6.6), N(dy_ - 10.7)), fill=tint(BRICK, 0.3), stroke=INK, sw=1.0)
    g += circle(dx_ + 4.1, dy_ - 11.6, 0.85, fill=INK)
    g += path("M%s %s q2.6 -1.8 5.4 0" % (N(dx_ - 5.5), N(dy_ - 4.2)), stroke=shade(DUCK, 0.3), sw=1.0)
    return g


MIRROR = (226.0, 176.0, 19.0)    # X, Y du milieu (cm), rayon : au-dessus de la fontaine


def mended_mirror(S, tier=1):
    """L'Atelier de Colle Astrale : un miroir rond recollé à l'or, pendu au-dessus de la fontaine."""
    X, Y, R = MIRROR
    Z = ZB - 1
    cx, cy = P(X, Y, Z)
    r = R * kz(Z)
    g = path("M%s %s L%s %s L%s %s" % (N(cx - r * 0.55), N(cy - r * 0.82), N(cx), N(cy - r - 11), N(cx + r * 0.55), N(cy - r * 0.82)), stroke=INK, sw=1.2)
    g += circle(cx, cy - r - 11, 1.6, fill=METAL, stroke=INK, sw=1.0)
    g += circle(cx + 3.5, cy + 4.5, r + 2.5, fill=SHADOW, opacity=".22", filter="url(#soft3)")
    g += vol(S, ell_d(cx, cy, r + 3.4, r + 3.4), tint(GOLD_FRAME, 0.05), sw=2.0, dx=1.6, dy=1.6, t=0.26)
    glass = ell_d(cx, cy, r - 1.2, r - 1.2)
    cid = S.clip(glass)
    gl = S.lin(0, 0, 1, 1, [(0, "#eef4f4", 1), (1, "#bccdd3", 1)], units="objectBoundingBox")
    inside = path(glass, fill="url(#%s)" % gl)
    inside += path("M%s %s L%s %s" % (N(cx - r * 0.8), N(cy + r * 0.1), N(cx - r * 0.05), N(cy - r * 0.85)), stroke=WHITE, sw=3.4, opacity=".75")
    inside += path("M%s %s L%s %s" % (N(cx - r * 0.55), N(cy + r * 0.45), N(cx + r * 0.25), N(cy - r * 0.4)), stroke=WHITE, sw=1.6, opacity=".6")
    g += group(inside, clip_path="url(#%s)" % cid) + path(glass, stroke=INK, sw=1.4)
    import marques_etages as me
    g += group(me.gold_seam("M%s %s l%s %s l%s %s l%s %s l%s %s" % (N(cx - r * 0.95), N(cy + r * 0.12), N(r * 0.4), N(-r * 0.08), N(r * 0.22), N(r * 0.3),
                                                                 N(r * 0.45), N(-r * 0.12), N(r * 0.8), N(r * 0.26)), 1.4)
                + me.gold_seam("M%s %s l%s %s l%s %s" % (N(cx + r * 0.1), N(cy + r * 0.18), N(-r * 0.12), N(r * 0.4), N(r * 0.18), N(r * 0.38)), 1.2)
                + me.gold_seam("M%s %s l%s %s l%s %s" % (N(cx - r * 0.35), N(cy + r * 0.06), N(r * 0.02), N(-r * 0.45), N(r * 0.22), N(-r * 0.42)), 1.2),
                clip_path="url(#%s)" % cid)
    return g


GOLD_FRAME = "#dcb765"


def corner_tubes(S, tier):
    """Les Tubes Pneumatiques : la suite des deux tubes de verre du plafond du guichet. Le premier (palier 1) arrive de
    la gauche à y 57, file dans le coin et remonte dans le tuyau du mur ; le second (palier 2, celui du courrier des
    étages) aussi, un peu plus tôt, à y 37 : une bague large de laiton, juste au bord du coin, d'où sort la capsule qui
    passe."""
    import marques_etages as me
    ya, yb = me.TUBE_A_Y, me.TUBE_B_Y
    yp = P(0, PIPE_Y[0], ZB)[1]                  # le dessous du tuyau du mur
    xa, xb = TUBE_UP
    g = ""
    dA = "M%s %s L%s %s Q%s %s %s %s L%s %s" % (N(X0), N(ya), N(xa - 14), N(ya), N(xa), N(ya), N(xa), N(ya - 14), N(xa), N(yp + 3))
    g += path(dA, stroke=SHADOW, sw=10, opacity=".15", filter="url(#soft3)", transform="translate(5 8)")
    g += me._glass(dA)
    g += me._ring(934, ya) + me._ring(xa - 22, ya) + me._ring(xa, ya - 24, vert=True)
    g += rect(xa - 10, yp - 1, 20, 6, r=1.6, fill=me.BRASS, stroke=INK, sw=1.8)
    if tier >= 2:
        dB = "M%s %s L%s %s Q%s %s %s %s L%s %s" % (N(X0), N(yb), N(xb - 10), N(yb), N(xb), N(yb), N(xb), N(yb - 8), N(xb), N(yp + 3))
        g += path("M%s %s L%s %s" % (N(X0), N(yb + 10), N(xb - 6), N(yb + 10)), stroke=SHADOW, sw=8, opacity=".14", filter="url(#soft3)")
        g += me._glass(dB)
        g += me._ring(964, yb)
        g += rect(xb - 10, yp - 1, 20, 6, r=1.6, fill=me.BRASS, stroke=INK, sw=1.8)
        # la bague large d'où sort la capsule, au bord gauche du coin
        g += rect(X0 - 2, yb - 10, 26, 20, r=2.4, fill=me.BRASS, stroke=INK, sw=2.0)
        g += rect(X0 + 1, yb - 8.6, 20, 2.2, fill=WHITE, opacity=".45")
        g += line(X0 + 12, yb - 10, X0 + 12, yb + 10, stroke=shade(me.BRASS, 0.3), sw=1.2)
    return g


TUBE_UP = (1062.0, 1016.0)      # où les deux tubes remontent dans le tuyau du mur (x du premier, du second)


ARCH_CART = dict(x0=245.0, x1=273.0, z0=479.0, z1=500.0, h=78.0)   # à droite de la fontaine, avant la porte (x ≤ 984)
KRAFT = tint(WOOD, 0.24)


def archive_cart(S, tier=1):
    """La Salle des Archives : un chariot de dossiers sur roulettes, à droite de la fontaine : un carton d'archives sur
    la planche du bas, quatre classeurs debout sur celle du haut, sa poignée à droite. 12 déc. 2026 (« c'est
    transparent, on voit à travers ») : un fond et deux flancs pleins, de tôle peinte (le droit monte jusqu'à la
    poignée : on en voit le dedans, entre le carton et le montant de devant, et sous la poignée, à côté des classeurs) ;
    plus rien ne se voit au travers, et le carton reste dans le chariot (son flanc gauche passe derrière celui du
    chariot). Garde-fou : dev/dessins_test (aucun jour enfermé dans une image)."""
    c = ARCH_CART
    x0, x1, z0, z1, h = c["x0"], c["x1"], c["z0"], c["z1"], c["h"]
    frame = tint(BLUE, 0.1)
    y_lo, y_hi, y_top = 10.0, 44.0, 50.0

    def post(X, Z, y1):
        a, b = P(X, 5, Z), P(X, y1, Z)
        return line(a[0], a[1], b[0], b[1], stroke=INK, sw=4.2) + line(a[0], a[1], b[0], b[1], stroke=frame, sw=1.9)

    def wheel(X, Z):
        wx_, wy_ = P(X, 2.6, Z)
        r = 2.6 * kz(Z)
        return circle(wx_, wy_, r, fill=METAL, stroke=INK, sw=1.3) + circle(wx_ - r * 0.3, wy_ - r * 0.3, r * 0.3, fill=WHITE, opacity=".4")

    def shelf(Y):
        s = face(S, CAM.quad([(x0, Y, z0), (x1, Y, z0), (x1, Y, z1), (x0, Y, z1)]), tint(frame, 0.4), 1.7)
        return s + face(S, CAM.quad([(x0, Y - 3, z0), (x1, Y - 3, z0), (x1, Y, z0), (x0, Y, z0)]), frame, 1.5)

    # une ombre de contact sous lui, serrée (la zone nue de la porte commence à x 985)
    bx0, by0 = P(x0, 0, z1)
    bx1, by1 = P(x1, 0, z0)
    g = ellipse((bx0 + bx1) / 2, by1 - 3, (bx1 - bx0) / 2 - 2, 4.5, fill=SHADOW, opacity=".24", filter="url(#soft1)")
    g += wheel(x0 + 2, z1 - 2) + wheel(x1 - 2, z1 - 2)
    g += post(x0, z1, y_top) + post(x1, z1, h)
    # le fond, plein : de la tôle dans l'ombre, de la planche du bas au haut des montants
    g += face(S, CAM.quad([(x0, 5, z1), (x1, 5, z1), (x1, y_top, z1), (x0, y_top, z1)]), shade(frame, 0.3), 1.6)
    # le flanc droit, plein lui aussi, jusqu'à la poignée : on en voit le dedans, un peu dans l'ombre (sans lui, on
    # voyait le mur entre le carton et le montant de devant, et sous la poignée)
    g += face(S, CAM.quad([(x1, 5, z1), (x1, h, z1), (x1, h, z0), (x1, 5, z0)]), shade(frame, 0.14), 1.6)
    g += post(x1, z1, h)
    g += shelf(y_lo)
    # en bas : un carton d'archives, sa poignée, son étiquette
    xa, xb = x0 + 2.5, x1 - 2.5
    g += box(S, CAM, xa, xb, y_lo, y_lo + 24, z0 + 3, z1 - 3, KRAFT, 1.8, dark=0.1)
    fx, fy, fw, fh = CAM.fr(xa, xb, y_lo, y_lo + 24, z0 + 3)
    g += rect(fx + fw / 2 - 5, fy + fh * 0.64, 10, 4, r=2, fill=shade(KRAFT, 0.45), stroke=INK, sw=1.0)
    g += rect(fx + fw / 2 - 7, fy + 5, 14, 8, r=1, fill=CREAM, stroke=INK, sw=1.0)
    g += shelf(y_hi)
    # en haut : quatre classeurs debout (dos de couleur, étiquette, trou de doigt)
    cols = (tint(BRICK, 0.3), tint(TEAL, 0.3), tint(OCRE, 0.2), tint(LILAC, 0.25))
    zc = z0 + 8
    for i, col in enumerate(cols):
        xa = x0 + 1.6 + i * 6.2
        q = [P(xa, y_hi, zc), P(xa + 5.6, y_hi, zc), P(xa + 5.6, y_hi + 28, zc), P(xa, y_hi + 28, zc)]
        tp = [P(xa, y_hi + 28, zc), P(xa + 5.6, y_hi + 28, zc), P(xa + 5.6, y_hi + 28, zc + 12), P(xa, y_hi + 28, zc + 12)]
        g += path(poly(tp), fill=shade(col, 0.15), stroke=INK, sw=1.2)
        g += path(poly(q), fill=col, stroke=INK, sw=1.5)
        mx, my = P(xa + 2.8, y_hi + 20, zc)
        g += rect(mx - 2.4, my - 3, 4.8, 6, r=1, fill=CREAM, stroke=INK, sw=0.8)
        rx_, ry_ = P(xa + 2.8, y_hi + 7, zc)
        g += circle(rx_, ry_, 1.5, fill=shade(col, 0.4), stroke=INK, sw=0.8)
    # le flanc gauche, plein (au jour) : il cache le flanc du carton et le dos des classeurs
    g += face(S, CAM.quad([(x0, 5, z0), (x0, y_top, z0), (x0, y_top, z1), (x0, 5, z1)]), tint(frame, 0.22), 1.8)
    a, b = P(x0, (y_lo + y_hi) / 2, z0), P(x0, (y_lo + y_hi) / 2, z1)
    g += line(a[0], a[1], b[0], b[1], stroke=shade(frame, 0.25), sw=1.1, opacity=".8")
    # les montants de devant, la poignée, les roulettes de devant
    g += post(x0, z0, y_top) + post(x1, z0, h)
    a, b = P(x1, h, z0), P(x1, h, z1)
    g += line(a[0], a[1], b[0], b[1], stroke=INK, sw=5.0) + line(a[0], a[1], b[0], b[1], stroke=tint(frame, 0.2), sw=2.6)
    g += wheel(x0 + 2, z0 + 1) + wheel(x1 - 2, z0 + 1)
    return g


MOON = "#f2dc95"
NIGHT_BLUE = "#8fa3c9"


NAP = dict(x0=306.0, x1=329.0, z0=407.0, z1=427.0)   # le plaid plié, sur la droite du paillasson
MOON_AT = (317.0, 3.0, 416.0)                          # le milieu du coussin lune, couché sur le plaid (X, Y, Z)


def nap_set(S, tier=1):
    """Le Bureau des Rêves Oubliés : sur le paillasson de la sortie, un plaid bleu nuit étoilé, plié, et sur lui un
    coussin en croissant de lune, couché, endormi (12 déc. 2026 : les sièges sont partis, quelqu'un a fait sa sieste
    devant la porte). Tout reste à plat : sous y 440, la zone nue de la porte."""
    n = NAP
    x0, x1, z0, z1 = n["x0"], n["x1"], n["z0"], n["z1"]
    k = kz((z0 + z1) / 2)
    # le plaid plié : un dessus étoilé, un bord épais devant
    top = CAM.quad([(x0, 2.6, z0), (x1, 2.6, z0), (x1, 2.6, z1), (x0, 2.6, z1)])
    edge = CAM.quad([(x0, 0.4, z0), (x1, 0.4, z0), (x1, 2.6, z0), (x0, 2.6, z0)])
    g = path(CAM.quad([(x0 + 1, 0, z0 - 1.5), (x1 + 3, 0, z0 - 1.5), (x1 + 3, 0, z1), (x0 + 1, 0, z1)]), fill=SHADOW,
             opacity=".2", filter="url(#soft1)")
    g += path(edge, fill=shade(NIGHT_BLUE, 0.18), stroke=INK, sw=1.4)
    stars = ""
    for u, v in ((.18, .3), (.5, .2), (.8, .38), (.32, .72), (.68, .8)):
        sx, sy = P(x0 + (x1 - x0) * u, 2.6, z0 + (z1 - z0) * v)
        stars += at(path(star5(0, 0, 2.3), fill=CREAM), sx, sy)
    g += vol(S, top, NIGHT_BLUE, sw=1.6, dx=1.6, dy=1.2, t=0.2, extra=stars)
    a, b = P(x0 + 1.5, 2.6, z0 + 2.5), P(x1 - 1.5, 2.6, z0 + 2.5)
    g += line(a[0], a[1], b[0], b[1], stroke=tint(NIGHT_BLUE, 0.4), sw=1.2, opacity=".8")
    # le coussin en croissant, couché sur le plaid (aplati : on le voit d'en haut), les yeux fermés
    cx, cy = P(*MOON_AT)
    R = 12.0 * k
    moon = ("M%s %s A%s %s 0 1 0 %s %s A%s %s 0 1 1 %s %s Z" % (
        N(R * 0.55), N(-R * 0.84), N(R), N(R), N(R * 0.62), N(R * 0.8), N(R * 0.82), N(R * 0.82), N(R * 0.55), N(-R * 0.84)))
    m = path(moon, fill=SHADOW, opacity=".22", filter="url(#soft1)", transform="translate(2 2)")
    m += vol(S, moon, MOON, sw=1.8, dx=2.0, dy=1.6, t=0.2)
    m += path("M%s %s Q%s %s %s %s" % (N(-R * 0.62), N(-R * 0.15), N(-R * 0.6), N(R * 0.45), N(-R * 0.15), N(R * 0.7)),
              stroke=shade(MOON, 0.3), sw=1.1, stroke_dasharray="1.6 1.6")
    m += circle(-R * 0.42, -R * 0.1, 1.0, fill=INK, opacity=".75") + path("M%s %s q1.6 1.2 3 0" % (N(-R * 0.5), N(R * 0.12)), stroke=INK, sw=0.9, opacity=".7")
    g += '<g transform="translate(%.2f %.2f) scale(1.0000 0.6000) rotate(-20)">%s</g>' % (cx, cy, m)
    return g


ROSE = "#da7d78"


BOUQUET = ((262.0, 2.5, 411.0), (296.0, 3.5, 408.0))   # le bas des tiges, le haut des roses (X, Y, Z), sur le paillasson


def bouquet(S, tier=1):
    """Le Service des Amours Manquées : un bouquet de roses oublié sur le paillasson de la sortie (12 déc. 2026 : il
    était sur un siège), dans son cornet de papier kraft noué d'un ruban rose ; un pétale tombé par terre, devant.
    Couché, il reste sous y 440 (la zone nue de la porte)."""
    stem = P(*BOUQUET[0])
    head = P(*BOUQUET[1])
    k = kz(BOUQUET[0][2]) * 0.72
    ang = math.degrees(math.atan2(head[1] - stem[1], head[0] - stem[0]))
    L = math.hypot(head[0] - stem[0], head[1] - stem[1])
    b = path("M3 3 L%s 4" % N(L), stroke=SHADOW, sw=10, opacity=".2", filter="url(#soft1)")
    # les tiges qui dépassent du cornet, au bas du bouquet
    for dy in (-1.8, 0.2, 2.0):
        b += line(-6, dy, 5, dy * 0.6, stroke=INK, sw=2.6) + line(-6, dy, 5, dy * 0.6, stroke="#86ad7c", sw=1.1)
    # le cornet de papier kraft, qui s'ouvre vers les fleurs
    hw = 10.5 * k
    cone = "M3 -2.6 L%s %s Q%s 0 %s %s L3 2.6 Z" % (N(L * 0.7), N(-hw), N(L * 0.77), N(L * 0.7), N(hw))
    b += vol(S, cone, KRAFT, sw=1.6, dx=1.4, dy=1.2, t=0.2)
    b += path("M%s %s L%s %s" % (N(L * 0.3), N(-4.2 * k), N(L * 0.62), N(5 * k)), stroke=shade(KRAFT, 0.3), sw=1.0, opacity=".8")
    # les roses, serrées au bout, et leurs feuilles
    for (u, v, a) in ((0.7, -10.5, -40), (0.68, 10.0, 38)):
        b += at(path("M0 0 q6 -3.4 10 1 q-6 3.4 -10 -1 Z", fill="#9cbb96", stroke=INK, sw=1.0), L * u, v * k, 1.0, rot=a)
    for (u, v, s) in ((0.84, -6.4, 1.0), (0.97, 0.6, 1.08), (0.83, 6.6, 0.95), (1.03, -5.6, 0.82), (1.02, 6.4, 0.8)):
        rx_, ry_ = L * u, v * k
        rr = 5.4 * s * k
        b += vol(S, ell_d(rx_, ry_, rr, rr * 0.94), ROSE, sw=1.3, dx=1.2, dy=1.0, t=0.25)
        b += path("M%s %s q%s %s %s 0" % (N(rx_ - rr * 0.6), N(ry_ + rr * 0.05), N(rr * 0.6), N(rr * 0.65), N(rr * 1.2)), stroke=shade(ROSE, 0.45), sw=0.9)
        b += path("M%s %s q%s %s %s %s" % (N(rx_ - rr * 0.25), N(ry_ - rr * 0.55), N(rr * 0.55), N(-rr * 0.2), N(rr * 0.65), N(rr * 0.4)), stroke=shade(ROSE, 0.45), sw=0.9)
    # le ruban et son nœud
    rx0 = L * 0.24
    b += line(rx0, -3.4 * k, rx0, 3.4 * k, stroke=INK, sw=3.8) + line(rx0, -3.4 * k, rx0, 3.4 * k, stroke=tint(BRICK, 0.35), sw=2.2)
    b += path("M%s 0 q-4.5 -6.5 -7 -2 q2.2 3.4 7 2 q4.5 -6.5 7 -2 q-2.2 3.4 -7 2 Z" % N(rx0), fill=tint(BRICK, 0.35), stroke=INK, sw=1.0)
    g = at(b, stem[0], stem[1], 1.0, rot=ang)
    # un pétale tombé par terre, devant le paillasson
    px, py = P(BOUQUET[0][0] + 6, 0, 398.0)
    g += ellipse(px + 1, py + 1, 3.8, 1.6, fill=SHADOW, opacity=".2")
    g += at(path("M0 0 q3.2 -3.6 6.4 0 q-3.2 2.8 -6.4 0 Z", fill=ROSE, stroke=INK, sw=0.9), px - 3, py, 1.0, rot=-12)
    return g


TOPHAT = "#5f5872"


def director_hat(S, tier=1):
    """Le Bureau de la Direction : le chapeau haut-de-forme du Directeur coiffe le portemanteau (celui du portrait), sa
    canne à pommeau d'or pend à une patère."""
    (tx, ty), k = rack_top()
    g = ""
    # la canne, pendue par sa crosse à la patère de gauche (le manteau est à droite depuis le 12 déc. 2026)
    hx, hy = tx - 13 * k, ty + 1 * k
    cane = "M%s %s Q%s %s %s %s L%s %s" % (N(hx + 4 * k), N(hy + 6 * k), N(hx + 4.5 * k), N(hy - 2 * k), N(hx), N(hy - 1.5 * k), N(hx - 4.5 * k), N(hy + 70 * k))
    g += path(cane, stroke=INK, sw=4.4) + path(cane, stroke="#6d5446", sw=2.2)
    g += circle(hx + 4 * k, hy + 6.5 * k, 2.2 * k, fill=GOLD_FRAME, stroke=INK, sw=1.2)
    g += line(hx - 4.4 * k, hy + 66 * k, hx - 4.6 * k, hy + 70 * k, stroke=GOLD_FRAME, sw=2.6)
    # le chapeau, posé sur la boule du mât, un peu penché
    hat = ""
    w, hh = 13.5 * k, 15.5 * k
    hat += ellipse(0, 0, w * 1.55, 3.6 * k, fill=shade(TOPHAT, 0.15), stroke=INK, sw=1.8)
    crown = "M%s 0 L%s %s Q%s %s 0 %s Q%s %s %s %s L%s 0 Z" % (
        N(-w), N(-w * 0.92), N(-hh), N(-w * 0.9), N(-hh - 3 * k), N(-hh - 3.2 * k), N(w * 0.9), N(-hh - 3 * k), N(w * 0.92), N(-hh), N(w))
    band = rect(-w - 1, -5.5 * k, 2 * w + 2, 4.2 * k, fill=tint(BRICK, 0.15))
    hat += vol(S, crown, TOPHAT, sw=1.9, dx=2.2, dy=1.2, t=0.26, extra=band)
    hat += line(-w + 2, -hh + 3, -w + 2.6, -7 * k, stroke=WHITE, sw=1.4, opacity=".45")
    hat += path("M%s 0 A%s %s 0 0 0 %s 0" % (N(-w * 1.55), N(w * 1.55), N(3.6 * k), N(w * 1.55)), stroke=INK, sw=1.6)
    g += at(hat, tx + 0.5 * k, ty - 4.5 * k, 1.0, rot=-6)
    return g


def clip_corner(S, content):
    """Rogne un dessin au bord gauche du coin (x = 880) : à gauche, c'est le décor du jeu (une ombre ou une bague qui
    déborde de quelques px n'y passe pas)."""
    cid = S.clip("M%s -80 L%s -80 L%s 800 L%s 800 Z" % (N(X0), N(W + 80), N(W + 80), N(X0)))
    return group(content, clip_path="url(#%s)" % cid)


def dispenser_light():
    """Le voyant du distributeur de tickets (pixels du jeu) : sa lueur de nuit."""
    x, y, w, h = CAM.fr(DISP[0], DISP[1], DISP[2], DISP[3], ZB - 1)
    return (x + w - 13.0, y - 2.0)


def moon_center():
    """Le milieu du coussin en croissant de lune (pixels du jeu) : sa lueur de nuit."""
    return P(*MOON_AT)


def _mat_front(X):
    """Où se tient le stagiaire qui pose quelque chose sur le paillasson, à la hauteur X : devant lui (pixels du jeu)."""
    x, y = P(X, 0, RUG["z0"] - 14.0)
    return (round(x), round(y))


# Les décos des étages, du fond vers l'avant (l'ordre où le jeu les pose les unes sur les autres). Pour chacune :
#   name, fn (le dessin, par palier), tiers (niveaux de l'étage où elle apparaît, puis change), index (l'étage, indice
#   de Game.levels), anchor (le point d'où elle grandit quand elle apparaît), show (« nacelle » : au mur ou au plafond,
#   la nacelle descend dans le coin ; « pied » : ils entrent par la droite, devant le paillasson), at (nacelle : le milieu du
#   dessus de sa planche ; à pied : les pieds de celui qui pose), face (1 : tourné vers la droite), pose (son geste),
#   crew (combien de stagiaires).
# À pied, les stagiaires passent devant le paillasson (son bord avant à y 470), au-dessus du capot de la trappe (le haut
# de son image à y 505) : on les voit en entier. (Jusqu'au 12 déc. 2026, ils longeaient le tapis à y 552, derrière la
# trappe : on ne voyait que le haut de leur crâne ; l'utilisateur : « on corrige pour les squelettes ».)
LANE_Y = 492.0
DOOR_X = 1310.0                 # ils entrent et sortent par la droite (sous la languette, puis hors de l'écran)
# (12 déc. 2026, le coin recomposé autour de la porte de sortie : le distributeur à droite du miroir, le chariot à droite
# de la fontaine, le bouquet et le coussin lune sur le paillasson ; le chapeau attend le portemanteau, le bouquet et le
# coussin le paillasson : DecorPiecesData.SUPPORTS)
MARKS_COIN = (
    dict(name="coin_tubes", fn=corner_tubes, tiers=(1, 10), index=3, anchor=(X0, 57.0), show="nacelle", at=(986.0, 84.0),
         face=1.0, pose="hammer", crew=3),
    dict(name="coin_accueil", fn=ticket_dispenser, tiers=(1,), index=0, anchor=(953.0, 196.0), show="nacelle",
         at=(953.0, 262.0), face=-1.0, pose="screw", crew=1),
    dict(name="coin_atelier", fn=mended_mirror, tiers=(1,), index=2, anchor=(906.0, 152.0), show="nacelle", at=(909.0, 224.0),
         face=1.0, pose="hammer", crew=1),
    dict(name="coin_archives", fn=archive_cart, tiers=(1,), index=4, anchor=(962.0, 414.0), show="pied", at=(1000.0, 436.0),
         face=-1.0, pose="screw", crew=2),
    # la nacelle à gauche du portemanteau (pas devant le manteau), son chiffon sur le bord du chapeau : on le voit
    dict(name="coin_direction", fn=director_hat, tiers=(1,), index=7, anchor=(1190.0, 182.0), show="nacelle",
         at=(1165.0, 232.0), face=1.0, pose="polish", crew=1),
    dict(name="coin_reves", fn=nap_set, tiers=(1,), index=5, anchor=(1105.0, 452.0), show="pied", at=_mat_front(MOON_AT[0]),
         face=-1.0, pose="reach", crew=1),
    dict(name="coin_amours", fn=bouquet, tiers=(1,), index=6, anchor=(1056.0, 456.0), show="pied", at=_mat_front(BOUQUET[0][0]),
         face=-1.0, pose="reach", crew=1),
    dict(name="coin_tri", fn=lost_box, tiers=(1,), index=1, anchor=(950.0, 491.0), show="pied", at=(1004.0, 502.0),
         face=-1.0, pose="hammer", crew=2),
)
# Lueurs de nuit des décos du coin [centre, rayon, couleur] : le voyant du distributeur, le coussin lune.
GLOWS = {"coin_accueil": (dispenser_light(), 16.0, (1.0, 0.85, 0.55)), "coin_reves": (moon_center(), 26.0, (1.0, 0.92, 0.66))}


def export_room(ed):
    """Le fond du coin, pour le jeu : la pièce prolongée et le coin d'attente fixe, rendus sur une toile de 1280 px
    (exactement comme le fond du décor, puis rognés) :
      coin_fond.png     opaque, de x = 880 au bord droit, toute la hauteur ;
      coin_raccord.png  la bande de BLEND px juste à gauche (x 856..880), de plus en plus opaque vers la droite, sur le
                        haut du fond du décor (sous y = CUT, le guichet la cache) : les deux grains de papier s'y mêlent,
                        aucune couture ne se voit à x = 880 ;
      coin_tunnel.png   la trappe des réserves, sur le tapis (transparente, rognée) : le jeu la pose devant les décos.
    `ed` : le module export_decor (dessin, grain, table des images)."""
    import os
    from PIL import Image
    K = ed.K
    old = dj.W, dj.BELT_X1
    dj.W, dj.BELT_X1 = int(W), W
    try:
        im = ed.draw(corner_room, w=int(W), h=ed.H)
    finally:
        dj.W, dj.BELT_X1 = old
    xa = int((X0 - BLEND) * K)
    crop = ed.grain(im.crop((xa, 0, int(W) * K, ed.H * K)), 4050, opaque=True)
    bk = int(BLEND * K)
    crop.crop((bk, 0, crop.width, crop.height)).save(os.path.join(ed.OUT, "coin_fond.png"), optimize=True)
    ed.PIECES["coin_fond"] = {"rect": (X0, 0.0, W - X0, float(ed.H))}
    rac = crop.crop((0, 0, bk, ed.CUT * K)).convert("RGBA")
    ramp = Image.new("L", rac.size)
    ramp.putdata([int(round(255.0 * (x + 0.5) / bk)) for _y in range(rac.height) for x in range(bk)])
    rac.putalpha(ramp)
    rac.save(os.path.join(ed.OUT, "coin_raccord.png"), optimize=True)
    ed.PIECES["coin_raccord"] = {"rect": (X0 - BLEND, 0.0, BLEND, float(ed.CUT))}
    tun = ed.draw(tunnel, w=int(W), h=ed.H)
    ed.save("coin_tunnel", tun, ed.snap(ed.bbox(tun)), 4060)
