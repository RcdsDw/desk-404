# -*- coding: utf-8 -*-
"""Desk 404 · la porte de la salle d'attente (11 déc. 2026, demande de l'utilisateur : « par une porte qu'on rajoute dans
le décor, quand elle s'ouvre on voit l'ombre de la file d'attente »).

Une porte de bois peint dans le mur du fond, avec son chambranle crème (le même que celui de la fenêtre). Elle s'ouvre
vers le couloir de la salle d'attente : le battant pivote autour de ses gonds et reste dans l'encadrement, rien ne passe
devant le mur. Dans le couloir, éclairé au fond, la file d'attente : des silhouettes d'âmes en ombre douce, de tailles
variées, qui attendent leur tour.

Tout est posé en 3D (cm) et projeté par la caméra du décor (`decor_jeu.CAM`) : la porte est dans le plan du mur du fond
(Z = ZB), le couloir et le battant ouvert fuient vers le point de fuite. Emplacements essayés (variable DESK404_PORTE) :
  affiche : à droite de l'âme, entre elle et le grand classeur ; l'affiche « Perdu ? » est punaisée sur le battant ;
  fond    : derrière l'âme, sous la lampe (la maquette du 10 déc.) ;
  gauche  : entre l'horloge et l'âme.
Le jeu reprend la géométrie (`scripts/art/door_data.gd`, généré par `export_porte.py`) ; le fond du décor
(`export_decor.py`) peint la porte fermée.
"""
import math, os
from kit import *
import decor_jeu as dj
from decor import poster_perdu

CAM, ZB = dj.CAM, dj.ZB
# x0 : X du monde du bord gauche de l'ouverture ; w, h : largeur et hauteur de l'ouverture (cm) ; hinge : côté des gonds
# (le battant s'ouvre de l'autre côté, celui par où l'âme sort vers la lampe) ; poster : l'affiche est sur le battant.
SPOTS = {
    "affiche": dict(x0=-93.0, w=90.0, h=206.0, hinge="droite", poster=True),
    "fond": dict(x0=-210.0, w=90.0, h=206.0, hinge="droite", poster=False),
    "gauche": dict(x0=-268.0, w=84.0, h=200.0, hinge="gauche", poster=False),
}
SPOT_NAME = os.environ.get("DESK404_PORTE", "affiche")
FRAME = 6.0                                   # largeur du chambranle (cm)
THICK = 4.0                                   # épaisseur du battant (cm)
DEPTH = 18.0                                  # épaisseur du mur : l'ébrasement de l'ouverture
OPEN_DEG = 72.0                               # ouverture maximale du battant (degrés)
LEAF = "#b98c62"                              # bois du battant, un peu plus soutenu que le lambris
CORR_WALL = "#e8dcc0"                         # couloir de la salle d'attente : murs chauds, éclairés du fond
CORR_FLOOR = "#cdbfa6"
CORR_LIGHT = "#fff3d6"
QUEUE_COL = mix(SHADOW, CORR_WALL, 0.22)      # les ombres de la file : l'ombre du décor, adoucie par la lumière du couloir
POSTER_S = 0.72                               # l'affiche, sur le battant : un peu plus petite que sur le mur


def spot(name=None):
    return SPOTS[name or SPOT_NAME]


def P(X, Y, Z):
    return CAM.p(X, Y, Z)


def opening_rect(name=None):
    """Ouverture (sans le chambranle), à l'écran : (x, y, w, h)."""
    s = spot(name)
    a, b = P(s["x0"], s["h"], ZB), P(s["x0"] + s["w"], 0.0, ZB)
    return (a[0], a[1], b[0] - a[0], b[1] - a[1])


def frame_rect(name=None):
    """Porte et chambranle, à l'écran : (x, y, w, h)."""
    s = spot(name)
    a, b = P(s["x0"] - FRAME, s["h"] + FRAME, ZB), P(s["x0"] + s["w"] + FRAME, 0.0, ZB)
    return (a[0], a[1], b[0] - a[0], b[1] - a[1])


def hinge_x(name=None):
    s = spot(name)
    return s["x0"] + s["w"] if s["hinge"] == "droite" else s["x0"]


def poster_place(name=None):
    """Milieu de l'affiche posée sur le battant (écran), son échelle."""
    s = spot(name)
    c = P(s["x0"] + s["w"] / 2.0 + 1.5, 146.0, ZB)
    return c[0], c[1], POSTER_S


# ------------------------------------------------------------------ la porte fermée (cuite dans le fond)
def _panel(S, x, y, w, h, col):
    """Panneau en creux du battant : fond un peu plus sombre, biseau clair en haut à gauche, ombré en bas à droite."""
    g = rect(x, y, w, h, r=1.5, fill=shade(col, 0.12))
    g += path("M%s %s L%s %s L%s %s" % (N(x + 1.2), N(y + h - 1.2), N(x + 1.2), N(y + 1.2), N(x + w - 1.2), N(y + 1.2)),
              stroke=tint(col, 0.35), sw=2.0, opacity=".9")
    g += path("M%s %s L%s %s L%s %s" % (N(x + w - 1.0), N(y + 1.5), N(x + w - 1.0), N(y + h - 1.0), N(x + 1.5), N(y + h - 1.0)),
              stroke=shade(col, 0.4), sw=1.8, opacity=".8")
    return g + rect(x, y, w, h, r=1.5, stroke=INK, sw=1.6)


def leaf_front(S, name=None, poster=None):
    """Le battant vu de face, à sa place (porte fermée) : bois peint, deux panneaux, poignée et entrée de serrure du
    côté qui s'ouvre, l'affiche « Perdu ? » si elle y est punaisée. Sans cerne extérieur (le chambranle le porte)."""
    s = spot(name)
    x, y, w, h = opening_rect(name)
    k = CAM.s(ZB)
    g = vol(S, rr_d(x, y, w, h, 1.0), LEAF, sw=0, dx=3, dy=3, t=0.18)
    # veinage discret
    for i, f in enumerate((0.18, 0.37, 0.61, 0.83)):
        vx = x + w * f
        g += path("M%s %s Q%s %s %s %s" % (N(vx), N(y + 4), N(vx + (2.0 if i % 2 else -2.0)), N(y + h * 0.5), N(vx + 0.5), N(y + h - 2)),
                  stroke=shade(LEAF, 0.16), sw=1.1, opacity=".35")
    m = 11.0 * k                                   # marges des panneaux (11 cm)
    pw = w - 2 * m
    g += _panel(S, x + m, y + 12.0 * k, pw, h * 0.42, LEAF)
    g += _panel(S, x + m, y + h * 0.55, pw, h * 0.38, LEAF)
    # poignée (bouton de laiton sur sa rosace) et serrure, côté libre ; gonds côté charnière
    free_left = s["hinge"] == "droite"
    hx = x + (7.5 * k if free_left else w - 7.5 * k)
    hy = P(0, 100.0, ZB)[1]
    g += ellipse(hx, hy, 3.6, 5.2, fill=shade(OCRE, 0.12), stroke=INK, sw=1.3)
    g += circle(hx, hy - 0.6, 3.4, fill=OCRE, stroke=INK, sw=1.4) + circle(hx - 1.0, hy - 1.7, 1.1, fill=WHITE, opacity=".8")
    g += path("M%s %s l0 3.2" % (N(hx), N(hy + 9.0)), stroke=INK, sw=1.8) + circle(hx, hy + 8.6, 1.4, fill=INK)
    gx = x + (w - 1.0 if free_left else 1.0)
    for gy in (y + 22.0 * k, y + h - 24.0 * k):
        g += rect(gx - 1.6, gy - 6.0, 3.2, 12.0, r=1.0, fill=shade(OCRE, 0.35), stroke=INK, sw=1.0)
    if poster if poster is not None else s["poster"]:
        px, py, ps = poster_place(name)
        g += at(poster_perdu(S), px, py, ps, rot=2)
    return g


def door_wall(S, name=None):
    """La porte fermée dans le mur du fond : ombre portée sur le mur, chambranle crème, battant, seuil. Peinte dans le
    fond du décor (par-dessus le lambris et la cimaise, qu'elle interrompt)."""
    fx, fy, fw, fh = frame_rect(name)
    x, y, w, h = opening_rect(name)
    g = rect(fx + 6, fy + 5, fw, fh, r=2, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    g += vol(S, "M%s %s L%s %s L%s %s L%s %s Z" % (N(fx), N(fy), N(fx + fw), N(fy), N(fx + fw), N(fy + fh), N(fx), N(fy + fh)),
             CREAM, sw=2.4, dx=2, dy=2, t=0.16)
    # moulure du chambranle : une ligne fine à mi-largeur
    mx = (x - fx) * 0.45
    g += path("M%s %s L%s %s L%s %s L%s %s" % (N(fx + mx), N(fy + fh), N(fx + mx), N(fy + mx), N(fx + fw - mx), N(fy + mx), N(fx + fw - mx), N(fy + fh)),
              stroke=shade(CREAM, 0.22), sw=1.2, opacity=".8")
    g += rect(x - 0.6, y - 0.6, w + 1.2, h + 1.2, fill=shade(CREAM, 0.3))
    g += leaf_front(S, name)
    g += rect(x, y, w, h, stroke=INK, sw=2.0)
    return g


# ------------------------------------------------------------------ ouverte : le couloir, la file, le battant
def corridor(S, name=None):
    """Ce qu'on voit par la porte grande ouverte, sans le battant ni la file : le couloir de la salle d'attente, ses
    murs chauds éclairés du fond, son sol, l'ébrasement de l'ouverture. Rogné à l'ouverture."""
    s = spot(name)
    x, y, w, h = opening_rect(name)
    xl, xr = s["x0"] - 24.0, s["x0"] + s["w"] + 24.0
    zf = ZB + 1250.0
    g = rect(x - 2, y - 2, w + 4, h + 4, fill=CORR_WALL)
    # mur du fond du couloir : la lumière vient de là
    a, b = P(xl, 260.0, zf), P(xr, 0.0, zf)
    glow = S.rad((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0, max(30.0, (b[0] - a[0]) * 1.4),
                 [(0, CORR_LIGHT, 1), (0.6, tint(CORR_WALL, 0.3), 1), (1, CORR_WALL, 1)])
    # murs latéraux : unis, plus clairs vers le fond
    for X in (xl, xr):
        q = CAM.quad([(X, 0.0, ZB), (X, 260.0, ZB), (X, 260.0, zf), (X, 0.0, zf)])
        p0, p1 = P(X, 100.0, ZB), P(X, 100.0, zf)
        gr = S.lin(p0[0], p0[1], p1[0], p1[1], [(0, shade(CORR_WALL, 0.16), 1), (1, tint(CORR_WALL, 0.3), 1)])
        g += path(q, fill="url(#%s)" % gr)
    # sol, puis le mur du fond et sa lumière
    fq = CAM.quad([(xl, 0.0, ZB), (xr, 0.0, ZB), (xr, 0.0, zf), (xl, 0.0, zf)])
    f0, f1 = P(0, 0.0, ZB), P(0, 0.0, zf)
    fg = S.lin(0, f0[1], 0, f1[1], [(0, shade(CORR_FLOOR, 0.18), 1), (1, tint(CORR_FLOOR, 0.3), 1)])
    g += path(fq, fill="url(#%s)" % fg)
    Z = ZB + 60.0
    while Z < zf:
        a2, b2 = P(xl, 0.0, Z), P(xr, 0.0, Z)
        g += line(a2[0], a2[1], b2[0], b2[1], stroke=shade(CORR_FLOOR, 0.2), sw=1.0, opacity=".22")
        Z += 60.0
    g += rect(a[0], a[1], b[0] - a[0], b[1] - a[1], fill="url(#%s)" % glow)
    # halo de la lumière du fond, doux : les âmes qui attendent se détachent dessus, en ombre
    cx, cy = (a[0] + b[0]) / 2.0, P(0, 150.0, zf)[1]
    halo = S.rad(cx, cy, 90.0, [(0, CORR_LIGHT, 0.95), (0.5, CORR_LIGHT, 0.45), (1, CORR_LIGHT, 0)])
    g += circle(cx, cy, 90.0, fill="url(#%s)" % halo)
    # ébrasement : la tranche du mur, côté visible (vers le point de fuite)
    for X, sg in ((s["x0"], 1), (s["x0"] + s["w"], -1)):
        if (CAM.cx - X) * sg > 0:
            g += path(CAM.quad([(X, 0.0, ZB), (X, s["h"], ZB), (X, s["h"], ZB + DEPTH), (X, 0.0, ZB + DEPTH)]), fill=shade(WALL, 0.12))
    cid = S.clip(poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)]))
    return group(g, clip_path="url(#%s)" % cid)


# Les silhouettes de la file : (forme, X relatif dans l'ouverture 0..1, profondeur Z derrière le mur). Du plus proche au
# plus lointain ; tailles et coiffes variées (chapeau mou, oreilles rondes, longues oreilles, chignon), jamais d'oreilles
# de chat : il n'y a qu'un chat dans le décor.
SHAPES = (
    dict(body=dict(wh=52, hh=50, H=168, keys=[(106, 58), (168, 66)], k=2.2), hat=True),
    dict(body=dict(wh=44, hh=42, H=112, keys=[(80, 48), (112, 50)], k=2.1)),
    dict(body=dict(wh=50, hh=48, H=146, keys=[(98, 56), (146, 60)], k=2.2), ears="longues"),
    dict(body=dict(wh=60, hh=54, H=150, keys=[(100, 72), (150, 72)], k=2.5), ears="rondes"),
    dict(body=dict(wh=46, hh=48, H=178, keys=[(110, 50), (178, 60)], k=2.2), bun=True),
    dict(body=dict(wh=64, hh=52, H=138, keys=[(92, 76), (138, 74)], k=2.8)),
)
SLOTS = ((0.30, 160.0), (0.80, 260.0), (0.46, 380.0), (0.14, 520.0), (0.68, 690.0))
Z_REST = 430.0                                # profondeur où une âme a sa taille du guichet (échelle 1)
FEET_Y = 44.0                                 # hauteur (cm) du bas de l'ourlet des âmes qui attendent
SHADOW_BASE = 0.75                            # échelle de dessin des silhouettes exportées (la place la plus proche)


def queue_alpha(i):
    """Opacité de l'ombre à la place i : franche devant, effacée au loin (la lumière du fond la mange)."""
    return 0.5 - 0.06 * i


def slot_place(i, name=None):
    """Place i de la file (0 la plus proche) : (x, y) du bas de l'ourlet à l'écran, échelle de l'âme."""
    s = spot(name)
    fx, dz = SLOTS[i]
    Z = ZB + dz
    p = P(s["x0"] + s["w"] * fx, FEET_Y, Z)
    return p[0], p[1], Z_REST / Z


def silhouette(S, j, alpha=1.0):
    """Silhouette j (forme de SHAPES), en ombre douce : (0, 0) au milieu du bas de l'ourlet, à l'échelle 1."""
    sh = SHAPES[j % len(SHAPES)]
    b = Body(hem=[(1, 12), (1, 14), (1, 12), (1, 14)], **sh["body"])
    g = path(b.outline(), fill=QUEUE_COL)
    top = 0.0
    if sh.get("hat"):
        hat, _ = brim_hat(S, b, 20.0, 30.0, QUEUE_COL, brim=20.0)
        g += hat.replace(INK, QUEUE_COL)
        top = -34.0
    if sh.get("ears") == "rondes":
        for sg in (-1, 1):
            g += circle(sg * b.wh * 0.72, 6.0, 15.0, fill=QUEUE_COL)
    if sh.get("ears") == "longues":
        for sg in (-1, 1):
            g += ellipse(sg * 17.0, -24.0, 9.0, 30.0, rot=sg * 12, fill=QUEUE_COL)
    if sh.get("bun"):
        g += circle(0, -8.0, 15.0, fill=QUEUE_COL)
    g = group(g, opacity=N(alpha), filter="url(#soft3)")
    return at(g, 0, -b.bottom), b.bottom - top


def queue(S, name=None, first=0, skip_first=False):
    """La file vue par la porte ouverte, du plus lointain au plus proche, rognée à l'ouverture."""
    x, y, w, h = opening_rect(name)
    g = ""
    for i in reversed(range(len(SLOTS))):
        if skip_first and i == 0:
            continue
        sx, sy, sc = slot_place(i, name)
        sil, _ = silhouette(S, first + i, alpha=queue_alpha(i))
        g += at(sil, sx, sy, sc)
    cid = S.clip(poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)]))
    return group(g, clip_path="url(#%s)" % cid)


def leaf_corners(theta_deg, name=None):
    """Les quatre coins du battant ouvert de `theta_deg` (0 fermé), à l'écran : charnière haut, libre haut, libre bas,
    charnière bas."""
    s = spot(name)
    t = math.radians(theta_deg)
    hx = hinge_x(name)
    sg = -1.0 if s["hinge"] == "droite" else 1.0
    fxw, fz = hx + sg * s["w"] * math.cos(t), ZB + s["w"] * math.sin(t)
    return [P(hx, s["h"], ZB), P(fxw, s["h"], fz), P(fxw, 0.0, fz), P(hx, 0.0, ZB)]
