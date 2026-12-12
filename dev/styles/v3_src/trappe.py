# -*- coding: utf-8 -*-
"""Desk 404 · la trappe des réserves au bord droit du coin (12 déc. 2026, agent trappe).

L'utilisateur : « L'espèce de métal sur le tapis où il y a écrit réserve, quand on a le menu replié, c'est bien, mais en
fait il faudrait qu'il soit totalement sur la droite et que du coup quand le menu est replié, les objets arrivent sur
tout le tapis. » Le registre replié, les objets sortent donc d'une trappe posée contre le bord droit de l'écran et
remplissent le tapis de x 0 jusqu'à elle.

Le même capot de métal peint que l'ancienne trappe (le sarcelle du tapis, plus clair, la plaque « RÉSERVE », deux
boulons, un voyant ocre), vu par la caméra du décor (`decor_jeu.CAM`, un seul point de fuite) : à droite du point de
fuite, on voit sa face avant, son dessus qui s'arrondit vers le fond, et son flanc gauche, ouvert, fermé par un rideau
de lanières de caoutchouc (comme la sortie d'un tapis à bagages). Le plan du flanc (X = OPEN_X) coupe la ligne des
objets (leur sol à y 655) à x = mouth_x() : le jeu les rogne là quand le registre est replié (TrappeData.MOUTH_X), une
lanière commence exactement là, l'objet sort de derrière elle. Les joints du tapis s'arrêtent au pied du rideau
(TrappeData.SEAM_XL, leur abscisse sur BELT_LINE). La plaque est sur la face avant, à gauche de la languette du registre
replié (x < 1232).

N'écrit QUE `art/decor/coin_tunnel.png` (l'image que RoomCorner pose par-dessus les décos du coin) et affiche les
constantes de `scripts/art/trappe_data.gd`, à recopier à la main. Ne pas relancer `export_decor.py` pour elle : son
`coin_attente.tunnel` (l'ancienne trappe, à x 880) écraserait cette image.
Lancer : cd dev/styles/v3_src && python3 trappe.py
"""
import math
from kit import *
from decor import face
import decor_jeu as dj

CAM = dj.CAM
P = CAM.p
COL = tint(dj.FRAME, 0.2)       # le métal peint du capot (celui de l'ancienne trappe)
SW = 3.0
OPEN_X = 166.0                  # le plan du flanc ouvert (cm) : son arête avant tombe à x 1161,5
XR = 560.0                      # le bout droit du capot, loin hors de l'écran
ZF, ZB = 191.0, 244.0           # sa face avant, son fond (cm) : il couvre tout le tapis, rives comprises
YF = 45.0                       # bas de la face avant, sur la rive avant (ses rivets restent visibles dessous)
YT = 88.0                       # le dessus, à l'avant (l'objet le plus haut monte à 78 cm)
ZC = 203.0                      # le dessus s'arrondit à partir d'ici vers le fond...
YK = 52.0                       # ... jusqu'à cette hauteur au fond
SHELL = 2.6                     # épaisseur de la tôle du capot (cm) : la lèvre autour du rideau
BELT_H = dj.BELT_WORLD[4]       # le dessus de la bande (42 cm)
BELT_Z0 = dj.BELT_WORLD[2]      # le devant de la bande (196 cm ; la rive avant est à 195)
ITEM_GROUND_Y = 655.0           # le sol des objets à l'écran (Counter.belt_clip y 555, ItemView.GROUND_Y 104, -4)
BELT_LINE = 650.0               # la ligne où le jeu repère ses joints (DecorData.BELT_LINE)
TAB_X = 1232.0                  # la languette du registre replié : rien d'important à droite
RUBBER = shade(dj.RUBBER, 0.3)  # les lanières, un peu plus sombres que la bande
INSIDE = mix(dj.RUBBER, INK, 0.55)


def z_at_y(y, Y):
    """La profondeur Z où un point de hauteur Y (cm) tombe à l'ordonnée y de l'écran."""
    return CAM.f * (CAM.cy - Y) / (y - CAM.vy)


def mouth_x():
    """Où les objets (leur sol à y 655, sur la bande) traversent le plan du rideau : le jeu les rogne là."""
    return P(OPEN_X, BELT_H, z_at_y(ITEM_GROUND_Y, BELT_H))[0]


def seam_xl():
    """L'abscisse, sur BELT_LINE, du pied du rideau (la ligne X = OPEN_X de la bande) : les joints à sa gauche se voient
    en entier, ceux à sa droite passent sous le capot."""
    return P(OPEN_X, BELT_H, z_at_y(BELT_LINE, BELT_H))[0]


def roof_y(Z):
    """Hauteur du dessus du capot (cm) à la profondeur Z : plat à l'avant, puis un quart d'ellipse jusqu'au fond."""
    if Z <= ZC:
        return YT
    u = min(max((Z - ZC) / (ZB - ZC), 0.0), 1.0)
    return YK + (YT - YK) * math.sqrt(max(1.0 - u * u, 0.0))


def bottom_y(Z):
    """Le bas du flanc (cm) à la profondeur Z : posé sur la bande (le long du joint X = OPEN_X : rien du tapis ne passe
    dessous), puis sur la rive avant, tout devant."""
    if Z >= BELT_Z0:
        return BELT_H
    return BELT_H + (YF - BELT_H) * (BELT_Z0 - Z) / (BELT_Z0 - ZF)


def roof_profile(n=14):
    """Le dessus, de l'avant au fond : (Z, Y)."""
    pts = [(ZF, YT), (ZC, YT)]
    for i in range(1, n + 1):
        a = math.pi / 2.0 * i / n
        pts.append((ZC + (ZB - ZC) * math.sin(a), YK + (YT - YK) * math.cos(a)))
    return pts


def opening_pts(X=OPEN_X, inset=0.0):
    """Le contour du flanc ouvert à l'écran (le « D » couché), rentré de `inset` cm (la lèvre de tôle)."""
    top = [(Z, Y - inset) for Z, Y in roof_profile()]
    top[0] = (ZF + inset, YT - inset)
    top[1] = (ZC, YT - inset)
    top[-1] = (ZB - inset, top[-1][1])
    bot = [(ZB - inset, BELT_H), (BELT_Z0, BELT_H), (ZF + inset, YF)]   # le bas : sur la bande, puis sur la rive avant
    return [P(X, Y, Z) for Z, Y in top + bot]


def roof(S):
    """Le dessus : clair à l'avant (la lumière vient d'en haut à gauche), plus sombre où il s'arrondit vers le fond. On
    n'en voit que l'avant de l'arrondi : jusqu'à sa ligne la plus haute à l'écran (le reste file derrière)."""
    prof = roof_profile()
    k = min(range(len(prof)), key=lambda i: P(OPEN_X, prof[i][1], prof[i][0])[1])
    prof = prof[:k + 1]
    pts = [P(OPEN_X, Y, Z) for Z, Y in prof] + [P(XR, Y, Z) for Z, Y in reversed(prof)]
    d = poly(pts)
    y_front = P(OPEN_X, YT, ZF)[1]
    y_top = min(p[1] for p in pts)
    gr = S.lin(0, y_front, 0, y_top, [(0, tint(COL, 0.46), 1), (0.45, tint(COL, 0.36), 1), (1, tint(COL, 0.12), 1)])
    g = path(d, fill="url(#%s)" % gr)
    # un reflet le long de l'arrondi, puis le cerne
    a, b = P(OPEN_X + 2.0, roof_y(ZC + 9.0), ZC + 9.0), P(XR, roof_y(ZC + 9.0), ZC + 9.0)
    g += line(a[0] + 3, a[1], b[0], b[1], stroke=WHITE, sw=2.2, opacity=".28")
    return g + path(d, stroke=INK, sw=SW)


def strips():
    """Les bords des lanières du rideau (profondeurs, cm) : une lanière commence pile sur la ligne des objets, ceux-ci
    sortent de derrière elle ; trois devant eux, sept derrière."""
    z_items = z_at_y(ITEM_GROUND_Y, BELT_H)
    front = [ZF + SHELL + (z_items - ZF - SHELL) * i / 3.0 for i in range(4)]
    back = [z_items + (ZB - SHELL - z_items) * i / 7.0 for i in range(1, 8)]
    return front + back


def curtain(S):
    """Le flanc ouvert : le dedans sombre, le rideau de lanières de caoutchouc (chacune pend du dessus jusqu'à la bande,
    un reflet clair à gauche), la lèvre de tôle autour, d'un sarcelle éclairé."""
    outer = opening_pts()
    inner = opening_pts(inset=SHELL)
    cid = S.clip(poly(inner))
    g = path(poly(outer), fill=tint(COL, 0.3))                     # la lèvre (tôle vue par la tranche)
    inside = path(poly(inner), fill=INSIDE)
    edges = strips()
    n = len(edges) - 1
    for i in range(n):
        za, zb = edges[i], edges[i + 1]
        # chaque lanière déborde un peu sur la suivante (le rideau est fermé) ; ses bords sont droits (plan X constant)
        zb2 = min(zb + 0.9, ZB - SHELL)
        ya, yb = roof_y(za) - SHELL, roof_y(zb2) - SHELL
        bot = bottom_y(za) + 0.6
        q = [P(OPEN_X, ya + 1.0, za), P(OPEN_X, yb + 1.0, zb2), P(OPEN_X, bottom_y(zb2) + 1.4, zb2), P(OPEN_X, bot, za)]
        col = RUBBER if i % 2 == 0 else shade(RUBBER, 0.08)
        inside += path(poly(q), fill=col, stroke=INK, sw=1.3)
        # le reflet de la lanière, sur son bord gauche (le plus loin du devant), et une ombre douce sous la lèvre
        ra, rb = P(OPEN_X, ya - 1.0, zb2 - 0.5), P(OPEN_X, bot + 4.0, zb2 - 0.5)
        inside += line(ra[0] + 1.6, ra[1] + 2, rb[0] + 1.6, rb[1], stroke=WHITE, sw=1.4, opacity=".16")
    sh = [P(OPEN_X, Y - SHELL - 6.0, Z) for Z, Y in roof_profile()]
    sh_line = poly(sh, closed=False)
    inside += path(sh_line, stroke=SHADOW, sw=7, opacity=".22", filter="url(#soft3)")
    g += group(inside, clip_path="url(#%s)" % cid)
    g += path(poly(inner), stroke=INK, sw=1.8)
    return g + path(poly(outer), stroke=INK, sw=SW)


def front(S):
    """La face avant, plate, jusqu'au bord de l'écran : la plaque « RÉSERVE » vissée à gauche de la languette, deux
    boulons et le voyant ocre dessous, le joint de caoutchouc du bas, un liseré clair sous l'arête du haut."""
    q = CAM.quad([(OPEN_X, YF, ZF), (XR, YF, ZF), (XR, YT, ZF), (OPEN_X, YT, ZF)])
    g = face(S, q, COL, SW, dark=0.16)
    x0, y0 = P(OPEN_X, YT, ZF)
    _x1, y1 = P(OPEN_X, YF, ZF)
    a, b = P(OPEN_X, YF + 2.5, ZF), P(XR, YF + 2.5, ZF)
    g += line(a[0] + 2, a[1], 1290, b[1], stroke=dj.RUBBER, sw=3, opacity=".55")   # le joint de caoutchouc du bas
    g += line(x0 + 3, y0 + 4, 1290, y0 + 4, stroke=WHITE, sw=2, opacity=".35")
    pw, ph = 58.0, 19.0
    cx = (x0 + TAB_X) / 2.0
    px, py = cx - pw / 2.0, y0 + 22.0
    g += vol(S, rr_d(px, py, pw, ph, 4), CREAM, sw=2.0, dx=2, dy=2, t=0.14)
    g += text(cx, py + ph / 2.0 + 3.6, "RÉSERVE", 10.5, "Special Elite", anchor="middle")
    by = py + ph + 22.0
    for bx_ in (x0 + 9.0, TAB_X - 9.0):
        g += circle(bx_, by, 2.6, fill=tint(COL, 0.55), stroke=INK, sw=1.3)
    g += circle(cx, by, 3.6, fill=OCRE, stroke=INK, sw=1.4) + circle(cx - 1.0, by - 1.0, 1.1, fill=WHITE, opacity=".8")
    return g


def foot_shadow():
    """Une ombre douce sur la bande, au pied du rideau, à l'extérieur : le capot couvre un peu la lumière d'en haut."""
    q = CAM.quad([(OPEN_X - 7.0, BELT_H, BELT_Z0 + 1.0), (OPEN_X - 0.5, BELT_H, BELT_Z0 + 1.0),
                  (OPEN_X - 0.5, BELT_H, ZB - 5.0), (OPEN_X - 7.0, BELT_H, ZB - 5.0)])
    return path(q, fill=SHADOW, opacity=".2", filter="url(#soft3)")


def trap(S):
    """La trappe des réserves, à sa place dans la scène (pixels du jeu, toile de 1280 × 720)."""
    return foot_shadow() + roof(S) + curtain(S) + front(S)


def export(ed):
    """Rend la trappe sur une toile de 1280 × 720, la rogne et l'écrit en `art/decor/coin_tunnel.png` (grain de la même
    graine que l'ancienne, 4060). Renvoie sa place à l'écran (x, y, l, h)."""
    im = ed.draw(trap, w=1280, h=ed.H)
    box = ed.snap(ed.bbox(im))
    ed.save("coin_tunnel", im, box, 4060)
    r = ed.PIECES["coin_tunnel"]["rect"]
    return r


def gd_lines(r):
    """Les constantes de `scripts/art/trappe_data.gd` (à recopier)."""
    x0, y0 = P(OPEN_X, YT, ZF)
    return "\n".join([
        "const RECT := Rect2(%s, %s, %s, %s)" % tuple(("%.1f" % v) for v in r),
        "const MOUTH_X := %.1f" % mouth_x(),
        "const SEAM_XL := %.1f" % seam_xl(),
        "const FLANK_X := %.1f" % x0,
        "const PLATE_RIGHT := %.1f" % ((x0 + TAB_X) / 2.0 + 29.0 + 2.0),
    ])


if __name__ == "__main__":
    import export_decor as ed
    r = export(ed)
    print("art/decor/coin_tunnel.png écrit ; place à l'écran :", r)
    print(gd_lines(r))
