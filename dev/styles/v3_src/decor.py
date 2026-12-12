# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — les décors. Une vraie pièce : chaque élément est posé en 3D (cm) puis projeté par une
caméra à un point de fuite (vx, vy). Repère monde : X vers la droite, Y vers le haut, Z qui s'éloigne de la caméra.
Cadre du jeu : 1280 x 720 ; les 400 px de droite sont réservés à l'interface."""
from kit import *
import fantomes
import objets

CAT, CAT_OUT, CAT_CREAM, CAT_PINK = SLATE, "#2c2833", "#f3e3a8", "#d79aa3"

class Cam:
    def __init__(self, vx, vy, f, cy, cx=0.0):
        self.vx, self.vy, self.f, self.cy, self.cx = float(vx), float(vy), float(f), float(cy), float(cx)

    def p(self, X, Y, Z):
        k = self.f / float(Z)
        return (self.vx + k * (X - self.cx), self.vy - k * (Y - self.cy))

    def s(self, Z):
        return self.f / float(Z)

    def quad(self, pts):
        return poly([self.p(*q) for q in pts])

    def fr(self, x0, x1, y0, y1, z):
        """Rectangle frontal (plan Z constant) -> (x, y, w, h) à l'écran."""
        a, b = self.p(x0, y1, z), self.p(x1, y0, z)
        return a[0], a[1], b[0] - a[0], b[1] - a[1]

def face(S, d, col, sw=2.6, out=INK, dark=0.0, light=0.0):
    """Une face peinte : aplat + léger dégradé (plus sombre en bas, ou éclairci en haut) + cerne."""
    g = path(d, fill=col)
    if dark:
        gr = S.lin(0, 0, 0, 1, [(0, SHADOW, 0), (1, SHADOW, dark)], units="objectBoundingBox")
        g += path(d, fill="url(#%s)" % gr)
    if light:
        gr = S.lin(0, 0, 0, 1, [(0, WHITE, light), (0.7, WHITE, 0)], units="objectBoundingBox")
        g += path(d, fill="url(#%s)" % gr)
    return g + (path(d, stroke=out, sw=sw) if sw else "")

def box(S, cam, x0, x1, y0, y1, z0, z1, col, sw=2.6, out=INK, top=None, dark=0.10, side=True):
    """Boîte alignée sur les axes : face avant (z0), dessus si la caméra est plus haute, flanc visible.
    Lumière à gauche : le flanc gauche est clair, le flanc droit dans l'ombre."""
    g = ""
    if not side:
        pass
    elif x0 > cam.cx:
        g += face(S, cam.quad([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)]), tint(col, 0.2), sw, out)
    elif x1 < cam.cx:
        g += face(S, cam.quad([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)]), shade(col, 0.26), sw, out, dark=0.12)
    if y1 < cam.cy:
        g += face(S, cam.quad([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)]), top or tint(col, 0.38), sw, out)
    g += face(S, cam.quad([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]), col, sw, out, dark=dark)
    return g

def floor_shadow(cam, x1, z0, z1, L, dz=8.0, op=0.2, y=0.0):
    """Ombre portée au sol d'un volume, vers la droite (la lumière vient de la gauche)."""
    d = cam.quad([(x1 - 2, y, z0), (x1 + L, y, z0 + dz), (x1 + L, y, z1 + dz), (x1 - 2, y, z1)])
    return path(d, fill=SHADOW, opacity=N(op), filter="url(#soft3)")

# ------------------------------------------------------------------ le chat
CAT_EYE, CAT_EYE_GLOW, CAT_SOCK = "#e9c45c", "#f7e7a6", "#f6f0e4"   # yeux jaunes ; chaussettes blanc crème


def _cat_eye(S, x, y, w, h, k, out, sw):
    """Œil jaune du chat : amande de largeur w, ouverte de h au-dessus du milieu (k = 1 grand ouvert, k ≈ 0,5 mi-clos,
    la paupière en haut), pupille fendue, un point de lumière."""
    top, bot = y - 2.0 * h * k, y + 1.6 * h
    d = "M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (N(x - w / 2), N(y), N(x), N(top), N(x + w / 2), N(y), N(x), N(bot), N(x - w / 2), N(y))
    cid = S.clip(d)
    g = path(d, fill=CAT_EYE)
    g += group(ellipse(x, y + 0.5 * h, w * 0.34, h * 0.6, fill=CAT_EYE_GLOW, opacity=".85", filter="url(#soft1)")
               + ellipse(x + 0.3, y - 0.1 * h, 2.3, h * (0.55 + 0.6 * k), fill=out)
               + circle(x - 3.0, y - 0.55 * h * k, 1.6, fill=WHITE, opacity=".95"), clip_path="url(#%s)" % cid)
    g += path(d, stroke=out, sw=sw * 0.4)
    # la paupière : le haut de l'amande, un peu plus appuyé
    g += path("M%s %s Q%s %s %s %s" % (N(x - w / 2 - 0.8), N(y + 0.4), N(x), N(top - 0.6), N(x + w / 2 + 0.8), N(y + 0.4)), stroke=out, sw=sw * 0.6)
    return g


def chat_dort(S, sw=3.0, halo=True, zzz=True, rim="#aaa5c8", zcol=None, pose="dort", with_tail=True, tail_style="pend",
              flip=False, halo_a=0.55):
    """Le chat noir fantôme, endormi en boule sur le dessus de l'horloge. Repère : y = 0 la surface où il est couché,
    x = 0 au milieu du corps ; il fait environ 200 de large. La queue pend à droite. Le bout de ses pattes arrière est
    blanc (deux chaussettes, sous la cuisse).
    pose : « dort » (yeux fermés), « yeux » (il ouvre ses yeux jaunes), « patte » (toilette : yeux mi-clos, patte avant
    droite portée à la bouche), « langue » (même pose, un coup de langue sur la patte). Le jeu fond ces images l'une
    dans l'autre (clock_cat.gd) : tout le reste est identique d'une pose à l'autre.
    tail_style : « pend » (la queue pend par-dessus le bord, l'horloge) ou « devant » (couché sur un plateau, le guichet
    depuis le 12 déc. 2026 : la queue fait le tour par devant, à plat, le bout vers les pattes avant ; une ombre douce
    le pose sur le bois). flip : celui qui pose le dessin le retourne (tête à droite) ; les reflets de la tête restent
    alors du côté gauche, celui de la lampe. halo_a : opacité du halo de fantôme."""
    col, out, cream, pink = CAT, CAT_OUT, CAT_CREAM, CAT_PINK
    light, dark = "#7c7998", "#37344a"
    body = blob([(-60, 1), (-84, -8), (-90, -34), (-66, -60), (-20, -76), (36, -80), (80, -62), (99, -28), (91, 0), (20, 3)])
    head = ell_d(-70, -36, 40, 34, -4)
    front = tail_style == "devant"
    if front:
        tail_pts = [(84, -8), (99, -2), (101, 6), (87, 11), (56, 12.5), (24, 12), (-4, 8.5), (-20, 3.5)]
        tail = taper_d(tail_pts, 15, 9)
    else:
        tail_pts = [(86, -18), (105, 0), (107, 26), (99, 50), (105, 70), (119, 76)]
        tail = taper_d(tail_pts, 17, 11)
    g = ""
    if halo and front:
        # couché sur le plateau : son ombre, sous lui et sous la queue
        g += ellipse(6, 9, 112, 13, fill=SHADOW, opacity=".34", filter="url(#soft6)")
    if halo:
        g += path(body + " " + head + " " + tail, fill=WHITE, stroke=WHITE, sw=14, opacity="%.2f" % halo_a, filter="url(#soft6)")

    def draw_tail():
        # plus claire au bout (elle s'estompe : c'est un fantôme)
        if front:
            tg = S.lin(100, 0, -24, 0, [(0, col, 1), (0.5, col, 1), (1, tint(col, 0.55), 0.8)], units="userSpaceOnUse")
            t = path(tail, fill="url(#%s)" % tg, stroke=out, sw=sw)
            return t + path(spline([(97, 1), (85, 7.5), (56, 8.5), (24, 8), (-4, 5)]), stroke=rim, sw=sw * 0.9, opacity=".55",
                            filter="url(#soft1)")
        tg = S.lin(0, -10, 0, 80, [(0, col, 1), (0.55, col, 1), (1, tint(col, 0.55), 0.75)])
        return path(tail, fill="url(#%s)" % tg, stroke=out, sw=sw) + path("M97 6 Q100 26 94 46", stroke=rim, sw=sw * 0.9,
                                                                          opacity=".55", filter="url(#soft1)")
    # la queue qui pend passe derrière le corps
    # (with_tail=False : le jeu pose cette image sur le chat endormi, qui a déjà la queue et le halo)
    if with_tail and not front:
        g += draw_tail()
    # oreilles (derrière la tête)
    g += ear_tri(-96, -56, 26, 30, -5, col, pink, out, sw) + ear_tri(-48, -60, 26, 30, 6, col, pink, out, sw)
    # corps : dos rond, liseré de lumière sur l'échine, ventre et poitrail dans l'ombre
    cid = S.clip(body)
    g += path(body, fill=col)
    g += group(ellipse(8, -86, 80, 20, rot=2, fill=light, opacity=".5", filter="url(#soft6)")
               + ellipse(30, 8, 92, 22, fill=dark, opacity=".8", filter="url(#soft6)")
               + ellipse(-38, -28, 26, 36, fill=dark, opacity=".55", filter="url(#soft6)")
               + path(spline([(-58, -58), (-20, -71), (36, -75), (77, -58), (93, -30)]), stroke=rim, sw=sw * 1.5, opacity=".75", filter="url(#soft1)"),
               clip_path="url(#%s)" % cid)
    g += path(body, stroke=out, sw=sw)
    g += path("M52 1 Q45 -27 68 -37 Q90 -37 94 -12", stroke=out, sw=sw * 0.8, opacity=".75")
    # pattes arrière, sous la cuisse : le bout est blanc (deux chaussettes), la cheville reste noire
    for x, dy in ((64, 0.0), (36, -1.0)):
        g += ellipse(x + 9, -4 + dy, 12, 8, fill=mix(col, light, 0.2), stroke=out, sw=sw * 0.8)
        g += ellipse(x, -4 + dy, 13.5, 8.5, fill=CAT_SOCK, stroke=out, sw=sw * 0.8)
        g += path("M%s %s l0 5 M%s %s l0 5" % (N(x - 4.5), N(-3 + dy), N(x + 2.5), N(-3 + dy)), stroke=out, sw=sw * 0.45, opacity=".6")
    # la queue posée par devant passe devant les pattes arrière (dans chaque image : les poses de toilette la recouvrent)
    if with_tail and front:
        g += draw_tail()
    # pattes avant repliées sous le menton (à la toilette, la droite est portée à la bouche : dessinée après la tête)
    # (à la toilette, l'avant-bras droit reste couché là, la patte remonte à la bouche : dessinée après la tête)
    licking = pose in ("patte", "langue")
    for x in (-88, -58):
        g += ellipse(x, -4, 15.5, 9, fill=mix(col, light, 0.28), stroke=out, sw=sw * 0.85)
        if not (licking and x == -58):
            g += path("M%s -3 l0 5.5 M%s -3 l0 5.5" % (N(x - 4.5), N(x + 4.5)), stroke=out, sw=sw * 0.5, opacity=".7")
    # tête posée dessus
    hid = S.clip(head)
    g += path(head, fill=col)
    head_lit = ellipse(-80, -64, 34, 12, rot=-8, fill=light, opacity=".5", filter="url(#soft3)") \
        + path("M-104 -50 Q-84 -70 -52 -66", stroke=rim, sw=sw * 1.3, opacity=".7", filter="url(#soft1)")
    if flip:   # retourné, les reflets de la tête resteraient du côté opposé à la lampe : on les retourne autour de la tête
        head_lit = '<g transform="translate(-140 0) scale(-1 1)">%s</g>' % head_lit
    g += group(head_lit + ellipse(-56, -6, 38, 12, fill=dark, opacity=".7", filter="url(#soft3)"), clip_path="url(#%s)" % hid)
    g += path(head, stroke=out, sw=sw)
    if pose == "dort":
        g += eye_arc(-88, -34, 17, 5.5, False, cream, sw * 0.95) + eye_arc(-56, -35, 17, 5.5, False, cream, sw * 0.95)
    else:
        k = 1.0 if pose == "yeux" else 0.5
        g += _cat_eye(S, -88, -35, 20, 7.5, k, out, sw) + _cat_eye(S, -55, -36, 20, 7.5, k, out, sw)
    g += nose_tri(-72, -25, 0.85, "#e9a3a5")
    g += path("M-72 -21 L-72 -18 M-80 -17 Q-76 -12 -72 -18 Q-68 -12 -64 -17", stroke=cream, sw=sw * 0.6)
    g += ellipse(-97, -24, 8, 4.5, fill="#b9778f", opacity=".5") + ellipse(-47, -25, 8, 4.5, fill="#b9778f", opacity=".5")
    for sg, x in ((-1, -92), (1, -52)):
        g += path("M%s -22 q%s -2 %s -5 M%s -18 q%s 1 %s 1" % (N(x), N(sg * 10), N(sg * 20), N(x), N(sg * 10), N(sg * 19)),
                  stroke=cream, sw=sw * 0.45, opacity=".9")
    if licking:
        # la patte avant droite remonte du poitrail jusqu'à la bouche ; au coup de langue, elle monte un peu plus
        up = 3.0 if pose == "langue" else 0.0
        px, py = -55.0, -17.0 - up
        leg = "M-44 4 Q-40 -8 %s %s L%s %s Q-54 -4 -60 4 Z" % (N(px + 10.0), N(py - 1.0), N(px - 1.0), N(py + 9.0))
        g += path(leg, fill=mix(col, light, 0.3), stroke=out, sw=sw * 0.8)
        g += ellipse(px, py, 13.5, 9.5, rot=-55, fill=mix(col, light, 0.45), stroke=out, sw=sw * 0.85)
        g += path("M%s %s Q%s %s %s %s" % (N(px - 3.0), N(py - 9.0), N(px + 5.0), N(py - 9.0), N(px + 8.0), N(py - 1.0)),
                  stroke=rim, sw=sw * 0.9, opacity=".8", filter="url(#soft1)")
        g += path("M%s %s l-5 -1 M%s %s l-5 1.5" % (N(px - 4.0), N(py - 2.0), N(px - 3.0), N(py + 3.5)), stroke=out, sw=sw * 0.45, opacity=".7")
        if pose == "langue":
            # la langue, rose, sort de la bouche et touche la patte
            g += path("M-73 -18.5 Q-75 -8 -68 -7.5 Q-62 -8 -63.5 -16 Z", fill="#ea8f9c", stroke=out, sw=sw * 0.4)
            g += path("M-68.4 -16.5 L-68.2 -10.5", stroke=shade("#ea8f9c", 0.3), sw=sw * 0.32, opacity=".8")
    if zzz:
        zc = zcol or mix(INK, WALL, 0.35)
        g += text(-36, -92, "z", 26, "Caveat", fill=zc) + text(-16, -112, "z", 34, "Caveat", fill=zc) + text(10, -136, "z", 44, "Caveat", fill=zc)
    return g

# ------------------------------------------------------------------ petits éléments
POT_SOIL_Y = -36.0      # niveau de la terre dans le pot de `plant_pot` : c'est de là que part tout ce qui pousse

def pot(S, terra="#d39074", soil="#6f574c"):
    """Pot de terre cuite vu d'un peu au-dessus, base en (0, 0) : corps, col dont on voit le dessus, ouverture sombre et
    terre au fond. Ce qui pousse se dessine APRÈS lui, en partant de la terre (y = POT_SOIL_Y) : la plante sort de
    l'ouverture, devant le bord arrière du col, et jamais de derrière le pot."""
    g = vol(S, "M-19 -30 L-15 -3 Q-14 0 -10 0 L10 0 Q14 0 15 -3 L19 -30 Z", terra, sw=2.4, dx=3, dy=3)
    # col : son dessus est une ellipse, son bandeau avant descend de 7
    g += vol(S, "M-22 -36 A22 7 0 0 1 22 -36 L22 -29 A22 7 0 0 1 -22 -29 Z", tint(terra, 0.12), sw=2.4, dx=3, dy=2)
    g += path("M-21.5 -35.4 A22 7 0 0 0 21.5 -35.4", stroke=INK, sw=1.3, opacity=".45")
    # ouverture : paroi intérieure dans l'ombre, terre un peu plus bas
    hole = ell_d(0, -36, 18, 5.3)
    cid = S.clip(hole)
    g += path(hole, fill=shade(terra, 0.42))
    g += group(ellipse(0, POT_SOIL_Y + 1.6, 17.4, 4.7, fill=soil) + ellipse(-7, POT_SOIL_Y + 3.4, 5, 1.2, fill=tint(soil, 0.25), opacity=".8")
               + ellipse(8, POT_SOIL_Y + 3.0, 3.6, 1.0, fill=tint(soil, 0.25), opacity=".7"), clip_path="url(#%s)" % cid)
    return g + path(hole, stroke=INK, sw=1.8)

def plant_pot(S, kind="langues", s=1.0):
    """Plante en pot, base du pot en (0, 0). Le pot d'abord, la plante ensuite : chaque feuille est plantée dans la terre."""
    ys = POT_SOIL_Y
    g = pot(S)
    if kind == "langues":
        for x, h, a, c in ((-5, 78, -14, "#8fbf8a"), (5, 92, 9, "#9cc48d"), (-1, 108, -3, "#86b684"), (10, 64, 22, "#a8cc98"), (-10, 56, -26, "#a8cc98")):
            # pied de la feuille : étroit, arrondi vers le bas, avec son ombre de contact sur la terre
            d = "M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (N(x - 4.2), N(ys), N(x - 9.5), N(ys - h * 0.6), N(x), N(ys - h),
                                                                 N(x + 9.5), N(ys - h * 0.6), N(x + 4.2), N(ys), N(x), N(ys + 2.2), N(x - 4.2), N(ys))
            lf = ellipse(x + 1.5, ys + 1.4, 6, 2.0, fill=SHADOW, opacity=".4")
            lf += vol(S, d, c, sw=2.2, dx=3, dy=2) + path("M%s %s L%s %s" % (N(x), N(ys - 4), N(x), N(ys + 6 - h)), stroke=tint(c, 0.5), sw=1.6, opacity=".8")
            g += rot(lf, a, x, ys)
    elif kind == "caoutchouc":
        g += ellipse(1.5, ys + 1.2, 6, 2, fill=SHADOW, opacity=".4")
        g += tube("M0 %s C-4 -62 5 -92 1 -122" % N(ys + 1), 3.2, "#7fae80", ow=1.6)
        for y, a, l, w, c in ((-50, -70, 42, 23, "#8fbf8a"), (-58, 66, 44, 24, "#9cc48d"), (-76, -50, 42, 23, "#86b684"), (-85, 47, 42, 23, "#a8cc98"),
                              (-101, -25, 38, 21, "#9cc48d"), (-108, 27, 36, 20, "#86b684"), (-120, 3, 32, 17, "#b4d4a4")):
            d = "M0 0 Q%s %s 0 %s Q%s %s 0 0 Z" % (N(w), N(-l * 0.5), N(-l), N(-w), N(-l * 0.5))
            lf = vol(S, d, c, sw=2.2, dx=3, dy=2) + line(0, -3, 0, -l * 0.8, stroke=tint(c, 0.55), sw=1.5, opacity=".85")
            g += at(lf, 0.5, y, 1.0, rot=a)
    else:
        g += ellipse(1.5, ys + 1.2, 7, 2.2, fill=SHADOW, opacity=".4")
        for a, l, c in ((-62, 46, "#8fbf8a"), (-32, 58, "#9cc48d"), (0, 64, "#86b684"), (30, 56, "#9cc48d"), (60, 44, "#a8cc98")):
            g += path("M0 %s Q%s %s %s %s" % (N(ys + 1), N(math.sin(math.radians(a)) * l * 0.4), N(ys - l * 0.7), N(math.sin(math.radians(a)) * l), N(ys - math.cos(math.radians(a)) * l)),
                      stroke="#6fa37a", sw=2.4)
            g += leaf(math.sin(math.radians(a)) * l, ys - math.cos(math.radians(a)) * l, 24, 13, a, c, 2)
    return at(g, 0, 0, s)

def sign_plate(S, x, y, w, h, label, size, col=CREAM, line_c=BRICK):
    g = vol(S, rr_d(x, y, w, h, 7), col, sw=2.6, dx=4, dy=3, t=0.16)
    g += rect(x + 6, y + 6, w - 12, h - 12, r=4, stroke=line_c, sw=2)
    for sx_, sy_ in ((x + 13, y + 13), (x + w - 13, y + 13), (x + 13, y + h - 13), (x + w - 13, y + h - 13)):
        g += circle(sx_, sy_, 2.6, fill=shade(col, 0.3), stroke=INK, sw=1.2)
    g += text(x + w / 2.0, y + h / 2.0 + size * 0.34, label, size, "Special Elite", anchor="middle")
    return g

def poster_perdu(S, w=84, h=118):
    """Affiche « Perdu ? », punaisée ; origine au centre."""
    g = rect(-w / 2 + 4, -h / 2 + 5, w, h, r=2, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    g += vol(S, rr_d(-w / 2, -h / 2, w, h, 2), CREAM, sw=2.2, dx=3, dy=3, t=0.14)
    g += text(0, -h / 2 + 30, "Perdu ?", 21, "Special Elite", anchor="middle")
    g += line(-w / 2 + 12, -h / 2 + 38, w / 2 - 12, -h / 2 + 38, stroke=INK, sw=1.6)
    # la silhouette en pointillés de ce qui manque : une clé
    key = circle(0, -6, 9, stroke=INK, sw=2, stroke_dasharray="3 3.5") + path("M0 3 L0 28 M0 20 L8 20 M0 26 L6 26", stroke=INK, sw=2, stroke_dasharray="3 3.5")
    g += at(key, 0, 0, 1.0, rot=-18)
    for i in range(1, 6):
        x = -w / 2 + i * w / 6.0
        g += line(x, h / 2 - 15, x, h / 2, stroke=INK, sw=1.2)
    g += line(-w / 2 + 6, h / 2 - 15, w / 2 - 6, h / 2 - 15, stroke=INK, sw=1.2, stroke_dasharray="2 3")
    g += circle(0, -h / 2 + 8, 4.5, fill=BRICK, stroke=INK, sw=1.8) + circle(-1.2, -h / 2 + 6.8, 1.3, fill=WHITE, opacity=".8")
    return g

def clock_dial(cx, cy, r, sw=2.2, col=CREAM, hour=4, minute=4):
    g = circle(cx, cy, r, fill=col, stroke=INK, sw=sw)
    for i in range(12):
        a = math.radians(i * 30)
        r0 = r * (0.78 if i % 3 else 0.7)
        g += line(cx + math.sin(a) * r0, cy - math.cos(a) * r0, cx + math.sin(a) * r * 0.9, cy - math.cos(a) * r * 0.9, stroke=INK, sw=sw * (0.7 if i % 3 else 1.1))
    ah = math.radians((hour % 12) * 30 + minute * 0.5)
    am = math.radians(minute * 6)
    g += line(cx, cy, cx + math.sin(ah) * r * 0.48, cy - math.cos(ah) * r * 0.48, stroke=INK, sw=sw * 1.5)
    g += line(cx, cy, cx + math.sin(am) * r * 0.72, cy - math.cos(am) * r * 0.72, stroke=INK, sw=sw * 1.05)
    return g + circle(cx, cy, r * 0.09, fill=BRICK, stroke=INK, sw=sw * 0.6)

def belt(S, cam, x0, x1, z0, z1, h, frame, rubber="#7b788e", objs=(), zo=None):
    """Tapis roulant au premier plan : flanc avec ses rouleaux, bande dont les joints fuient vers le point de fuite."""
    P = cam.p
    g = ""
    g += face(S, cam.quad([(x0, 0, z0), (x1, 0, z0), (x1, h - 8, z0), (x0, h - 8, z0)]), frame, 3, dark=0.16)
    k = cam.s(z0)
    n = int((x1 - x0) / 34.0)
    for i in range(n + 1):
        X = x0 + 17 + i * 34
        cx_, cy_ = P(X, h - 17, z0)
        g += circle(cx_, cy_, 5.6 * k, fill="#d8d3c8", stroke=INK, sw=2.4) + circle(cx_, cy_, 1.6 * k, fill=shade(frame, 0.2), stroke=INK, sw=1.4)
        g += path("M%s %s a11 11 0 0 1 9 -8" % (N(cx_ - 10), N(cy_ - 2)), stroke=WHITE, sw=2, opacity=".7")
    # bande
    top = cam.quad([(x0, h, z0), (x1, h, z0), (x1, h, z1), (x0, h, z1)])
    cid = S.clip(top)
    seams = ""
    X = x0
    while X < x1:
        a, b = P(X, h, z0), P(X, h, z1)
        seams += line(a[0], a[1], b[0], b[1], stroke=tint(rubber, 0.35), sw=2, opacity=".55")
        X += 22
    a, b = P(x0, h, (z0 + z1) / 2.0), P(x1, h, (z0 + z1) / 2.0)
    sheen = S.lin(0, P(0, h, z1)[1], 0, P(0, h, z0)[1], [(0, SHADOW, 0.22), (0.35, SHADOW, 0), (1, WHITE, 0.10)])
    g += path(top, fill=rubber) + group(seams + rect(-50, P(0, h, z1)[1], 1400, P(0, h, z0)[1] - P(0, h, z1)[1], fill="url(#%s)" % sheen), clip_path="url(#%s)" % cid)
    g += path(top, stroke=INK, sw=3)
    # rive avant et rive arrière (cornières claires)
    g += face(S, cam.quad([(x0, h - 9, z0 - 1), (x1, h - 9, z0 - 1), (x1, h + 3, z0 - 1), (x0, h + 3, z0 - 1)]), tint(frame, 0.45), 2.6)
    X = x0 + 8
    while X < x1:
        bx_, by_ = P(X, h - 3, z0 - 1)
        g += circle(bx_, by_, 3.6, fill=tint(frame, 0.7), stroke=INK, sw=1.6)
        X += 26
    g += face(S, cam.quad([(x0, h, z1), (x1, h, z1), (x1, h + 7, z1), (x0, h + 7, z1)]), tint(frame, 0.3), 2.4)
    zo = zo or (z0 + z1) / 2.0
    for sx_, fn, sc in objs:
        o = fn(S)
        by = P(0, h, zo)[1]
        g += ellipse(sx_ + 9 * sc, by + 1, o["w"] * sc * 1.05, 6.5 * sc + 2, fill=SHADOW, opacity=".34", filter="url(#soft3)")
        g += at(o["svg"], sx_, by, sc)
    return g

def ui_panel(S, note="Place de l'interface"):
    g = rect(880, 0, 400, 720, fill=PAPER, opacity=".92")
    g += line(880, 0, 880, 720, stroke=INK, sw=2, stroke_dasharray="7 7", opacity=".7")
    g += text(1080, 44, note, 24, "Patrick Hand", fill=mix(INK, PAPER, 0.25), anchor="middle")
    g += text(1080, 68, "400 px, rien d'important dessous", 18, "Patrick Hand", fill=mix(INK, PAPER, 0.4), anchor="middle")
    return g

def cat_medallion(S, cx, cy, r, light="#f6efd6", wood=WOOD, wood_d=WOOD_D):
    """Médaillon de détail : le chat en grand, sur le dessus de l'horloge."""
    cid = S.uid("c")
    S.defs.append('<clipPath id="%s"><circle cx="%s" cy="%s" r="%s"/></clipPath>' % (cid, N(cx), N(cy), N(r)))
    inner = circle(cx, cy, r, fill=light)
    inner += rect(cx - 104, cy + 70, 208, 140, fill=wood, stroke=INK, sw=3)
    inner += vol(S, rr_d(cx - 118, cy + 50, 236, 24, 6), wood_d, sw=3, dx=4, dy=3)
    inner += at(chat_dort(S, sw=3.0), cx - 5, cy + 50, 1.0)
    return group(inner, clip_path="url(#%s)" % cid) + circle(cx, cy, r, stroke=INK, sw=3)

# ------------------------------------------------------------------ la pièce
def room(S, cam, ZB, XL, XR, wall, wall_l, wall_r, wains, rail, far, pipe=True):
    """Murs du fond et des côtés, papier rayé, lambris, cimaise, plinthe : tout fuit vers le point de fuite."""
    P = cam.p
    g = rect(0, 0, 1280, 720, fill=wall)
    X = XL
    while X < XR:
        x, y, w, h = cam.fr(X, X + 16, 103, 440, ZB)
        g += rect(x, y, w, h, fill=tint(wall, 0.4), opacity=".5")
        X += 46
    g += path(cam.quad([(XL, 440, ZB), (XL, 0, ZB), (XL, 0, 300), (XL, 440, 300)]), fill=wall_l)
    Z = ZB
    while Z > 350:
        g += path(cam.quad([(XL, 103, Z), (XL, 440, Z), (XL, 440, Z - 16), (XL, 103, Z - 16)]), fill=tint(wall_l, 0.3), opacity=".45")
        Z -= 46
    g += path(cam.quad([(XR, 440, ZB), (XR, 0, ZB), (XR, 0, 300), (XR, 440, 300)]), fill=wall_r)
    if pipe:
        x, y, w, h = cam.fr(XL, XR, 318, 332, ZB)
        g += vol(S, rr_d(x - 20, y, w + 40, h, 6), "#b9c2cc", sw=2.2, dx=0, dy=5, out=far)
        for X in (XL + 150, XL + 360, XL + 570):
            cx_, cy_ = P(X, 325, ZB)
            g += rect(cx_ - 6, cy_ - 12, 12, 24, r=3, fill="#a3adb9", stroke=far, sw=2)
    x, y, w, h = cam.fr(XL, XR, 0, 95, ZB)
    g += rect(x, y, w, h, fill=wains)
    X = XL
    while X < XR:
        a, b = P(X, 0, ZB), P(X, 95, ZB)
        g += line(a[0], a[1], b[0], b[1], stroke=shade(wains, 0.3), sw=1.6, opacity=".55")
        X += 27
    g += path(cam.quad([(XL, 0, ZB), (XL, 0, 300), (XL, 95, 300), (XL, 95, ZB)]), fill=shade(wains, 0.2))
    Z = ZB
    while Z > 350:
        a, b = P(XL, 0, Z), P(XL, 95, Z)
        g += line(a[0], a[1], b[0], b[1], stroke=shade(wains, 0.42), sw=1.6, opacity=".55")
        Z -= 27
    g += path(cam.quad([(XR, 0, ZB), (XR, 0, 300), (XR, 95, 300), (XR, 95, ZB)]), fill=tint(wains, 0.15))
    for ya, yb, c in ((95, 104, rail), (0, 11, shade(rail, 0.15))):
        g += path(cam.quad([(XL, ya, ZB), (XR, ya, ZB), (XR, yb, ZB), (XL, yb, ZB)]), fill=c, stroke=far, sw=2)
        g += path(cam.quad([(XL, ya, ZB), (XL, ya, 300), (XL, yb, 300), (XL, yb, ZB)]), fill=shade(c, 0.2), stroke=far, sw=2)
        g += path(cam.quad([(XR, ya, ZB), (XR, ya, 300), (XR, yb, 300), (XR, yb, ZB)]), fill=tint(c, 0.12), stroke=far, sw=2)
    a, b = P(XL, 0, ZB), P(XL, 440, ZB)
    g += line(a[0], a[1], b[0], b[1], stroke=SHADOW, sw=5, opacity=".16", filter="url(#soft1)") + line(a[0], a[1], b[0], b[1], stroke=far, sw=1.8, opacity=".7")
    a, b = P(XR, 0, ZB), P(XR, 440, ZB)
    g += line(a[0], a[1], b[0], b[1], stroke=far, sw=1.8, opacity=".7")
    return g

def counter(S, cam, X0, X1, Z0, Z1, wood=WOOD):
    """Le guichet : ombre au sol, caisson, panneaux, plateau débordant, plaque."""
    g = floor_shadow(cam, X1, Z0, Z1, 78, 10, 0.24)
    g += box(S, cam, X0, X1, 0, 94, Z0, Z1, wood, 3, dark=0.2)
    x, y, w, h = cam.fr(X0, X1, 0, 94, Z0)
    for xa, xb in ((X0 + 8, X0 + 52), (X1 - 52, X1 - 8)):
        px, py, pw, ph = cam.fr(xa, xb, 8, 84, Z0)
        g += rect(px, py, pw, ph, r=5, fill=shade(wood, 0.14), stroke=INK, sw=2.2) + rect(px + 7, py + 7, pw - 14, ph - 14, r=3, stroke=shade(wood, 0.4), sw=1.6, opacity=".6")
    g += rect(x, y, w, 16, fill=SHADOW, opacity=".22", filter="url(#soft3)")
    g += box(S, cam, X0 - 5, X1 + 5, 94, 100, Z0 - 6, Z1 + 3, tint(wood, 0.2), 3, top=tint(wood, 0.42), dark=0.0)
    g += sign_plate(S, x + w / 2 - 138, y + 34, 276, 62, "GUICHET 404", 34)
    return g

def stamp_set(S, bx, by):
    g = ellipse(bx + 12, by + 2, 34, 6, fill=SHADOW, opacity=".25", filter="url(#soft3)")
    g += vol(S, rr_d(bx - 30, by - 10, 44, 12, 3), "#5d5870", sw=2.2, dx=3, dy=2) + rect(bx - 26, by - 12, 36, 5, r=2, fill=BRICK, stroke=INK, sw=1.6)
    g += vol(S, rr_d(bx + 22, by - 16, 20, 16, 3), WOOD_D, sw=2.2, dx=2, dy=2) + vol(S, rr_d(bx + 27, by - 34, 10, 20, 4), BRICK, sw=2.2, dx=2, dy=2)
    return g + circle(bx + 32, by - 36, 7, fill=BRICK, stroke=INK, sw=2.2)

def paper_stack(S, cam, xa, xb, za, zb, y=100.0):
    g = ""
    for k_ in range(4):
        yy = y + k_ * 1.6
        g += path(cam.quad([(xa, yy, za), (xb, yy, za), (xb, yy, zb), (xa, yy, zb)]), fill=CREAM if k_ < 3 else WHITE, stroke=INK, sw=1.6)
    a, b = cam.p(xa + 6, y + 6.4, za + 10), cam.p(xb - 6, y + 6.4, za + 10)
    return g + line(a[0], a[1], b[0], b[1], stroke=mix(INK, CREAM, 0.4), sw=1.6) + line(a[0] + 2, a[1] - 7, b[0] - 8, b[1] - 7, stroke=mix(INK, CREAM, 0.4), sw=1.6)

def bell(S, sx_, sy_):
    g = ellipse(sx_ + 8, sy_ + 1, 22, 5, fill=SHADOW, opacity=".25", filter="url(#soft3)")
    g += vol(S, ell_d(sx_, sy_ - 3, 21, 5.5), "#5d5870", sw=2.2, dx=2, dy=1)
    g += vol(S, "M%s %s A17 15 0 0 1 %s %s Z" % (N(sx_ - 17), N(sy_ - 5), N(sx_ + 17), N(sy_ - 5)), OCRE, sw=2.4, dx=3, dy=2)
    return g + circle(sx_, sy_ - 22, 3.6, fill=OCRE, stroke=INK, sw=1.8) + path("M%s %s a12 11 0 0 1 8 -8" % (N(sx_ - 11), N(sy_ - 9)), stroke=WHITE, sw=2, opacity=".8")

def drawers(S, cam, xa, xb, hh, nd, z, cab):
    g = ""
    for k_ in range(nd):
        ya, yb = 6 + k_ * (hh - 8) / nd, 6 + (k_ + 1) * (hh - 8) / nd - 4
        x, y, w, h = cam.fr(xa + 5, xb - 5, ya, yb, z)
        g += rect(x, y, w, h, r=4, fill=tint(cab, 0.22), stroke=INK, sw=2)
        g += rect(x + w / 2 - 17, y + h * 0.56, 34, 7, r=3, fill=OCRE, stroke=INK, sw=1.6)
        g += rect(x + w / 2 - 14, y + h * 0.18, 28, 11, r=2, fill=CREAM, stroke=INK, sw=1.4)
    return g

# ------------------------------------------------------------------ décor A : le sous-sol, un matin
def decor_a(S):
    cam = Cam(640, 140, 600, 220)
    P = cam.p
    ZB, XL, XR = 510.0, -400.0, 430.0
    wall, wains, rail = "#c7d7cf", tint(WOOD, 0.28), WOOD_D
    t1, t2 = "#f0e8d6", "#bccbd8"
    far = mix(INK, wall, 0.18)          # cerne un peu plus doux pour le fond
    g = room(S, cam, ZB, XL, XR, wall, mix(wall, SHADOW, 0.14), tint(wall, 0.3), wains, rail, far)

    # ---- fenêtre dans le mur de gauche (elle fuit vers le point de fuite) et carré de soleil sur le mur du fond
    z0, z1, y0, y1 = 398.0, 492.0, 126.0, 296.0
    def sun(Y0, Z0):
        t = (ZB - Z0) / 0.9
        return (XL + t, Y0 - 0.12 * t, ZB)
    zm, ym = (z0 + z1) / 2.0, (y0 + y1) / 2.0
    for za, zb in ((z0 + 4, zm - 3), (zm + 3, z1 - 4)):
        for ya, yb in ((y0 + 4, ym - 3), (ym + 3, y1 - 4)):
            g += path(cam.quad([sun(yb, za), sun(yb, zb), sun(ya, zb), sun(ya, za)]), fill="#fff3cc", opacity=".8")
    sky = S.lin(0, 20, 0, 290, [(0, tint(BLUE, 0.45), 1), (1, tint(BLUE, 0.8), 1)])
    frame_d = cam.quad([(XL, y1 + 7, z0 - 7), (XL, y1 + 7, z1 + 7), (XL, y0 - 7, z1 + 7), (XL, y0 - 7, z0 - 7)])
    glass_d = cam.quad([(XL, y1, z0), (XL, y1, z1), (XL, y0, z1), (XL, y0, z0)])
    gid = S.clip(glass_d)
    g += path(frame_d, fill=CREAM, stroke=INK, sw=2.6)
    clouds = ellipse(60, 110, 34, 13, fill=WHITE, opacity=".9") + ellipse(84, 100, 22, 12, fill=WHITE, opacity=".9") + ellipse(118, 196, 30, 11, fill=WHITE, opacity=".8")
    g += path(glass_d, fill="url(#%s)" % sky) + group(clouds, clip_path="url(#%s)" % gid) + path(glass_d, stroke=INK, sw=2.2)
    for q in ([(XL, y1, zm - 2.5), (XL, y1, zm + 2.5), (XL, y0, zm + 2.5), (XL, y0, zm - 2.5)], [(XL, ym + 3, z0), (XL, ym + 3, z1), (XL, ym - 3, z1), (XL, ym - 3, z0)]):
        g += path(cam.quad(q), fill=CREAM, stroke=INK, sw=1.8)
    g += path(cam.quad([(XL, y0 - 7, z0 - 12), (XL, y0 - 7, z1 + 12), (XL + 14, y0 - 7, z1 + 12), (XL + 14, y0 - 7, z0 - 12)]), fill=tint(CREAM, 0.4), stroke=INK, sw=2.2)
    g += path(cam.quad([(XL + 14, y0 - 7, z0 - 12), (XL + 14, y0 - 7, z1 + 12), (XL + 14, y0 - 13, z1 + 12), (XL + 14, y0 - 13, z0 - 12)]), fill=shade(CREAM, 0.22), stroke=INK, sw=2.2)

    # ---- horloge murale à dessus plat, arrêtée à 4 h 04, et le chat couché dessus, dans le soleil
    cxw = -325.0
    x, y, w, h = cam.fr(cxw - 33, cxw + 33, 168, 240, ZB)
    g += rect(x + 7, y + 6, w, h + 34, r=4, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    px, py, pw, ph = cam.fr(cxw - 17, cxw + 17, 138, 170, ZB)
    g += vol(S, rr_d(px, py, pw, ph + 4, 4), WOOD_D, sw=2.4, dx=3, dy=3)
    g += rect(px + 6, py + 7, pw - 12, ph - 9, r=3, fill=shade(WOOD_D, 0.35), stroke=INK, sw=1.6)
    g += line(px + pw / 2, py + 7, px + pw / 2 + 3, py + ph - 12, stroke=OCRE, sw=2) + circle(px + pw / 2 + 3.5, py + ph - 10, 5, fill=OCRE, stroke=INK, sw=1.6)
    g += vol(S, rr_d(x, y, w, h, 5), WOOD, sw=2.6, dx=4, dy=4)
    g += vol(S, rr_d(x - 5, y - 7, w + 10, 9, 3), WOOD_D, sw=2.4, dx=3, dy=2)
    dcx, dcy = P(cxw, 203, ZB)
    g += clock_dial(dcx, dcy, 29, 2.0) + path("M%s %s a22 22 0 0 1 14 -13" % (N(dcx - 20), N(dcy - 8)), stroke=WHITE, sw=2.2, opacity=".8")
    g += at(chat_dort(S, sw=3.0 / 0.47), dcx + 2, y - 7, 0.47)

    # ---- affiche
    ax, ay = P(-52, 200, ZB)
    g += at(poster_perdu(S), ax, ay, 1.0, rot=2)

    # ---- sol : damier qui fuit
    da, db = "", ""
    i = 0
    X = XL
    while X < XR:
        j = 0
        Z = 190.0
        while Z < ZB:
            q = cam.quad([(X, 0, Z), (min(X + 62, XR), 0, Z), (min(X + 62, XR), 0, min(Z + 62, ZB)), (X, 0, min(Z + 62, ZB))])
            if (i + j) % 2:
                da += q + " "
            else:
                db += q + " "
            Z += 62
            j += 1
        X += 62
        i += 1
    fl = S.lin(0, 399, 0, 720, [(0, SHADOW, 0.20), (0.25, SHADOW, 0.04), (1, WHITE, 0.06)])
    g += path(db, fill=t1) + path(da, fill=t2) + rect(0, 399, 1280, 321, fill="url(#%s)" % fl)

    # ---- classeurs contre le mur du fond, cartons d'archives et plante dessus
    cab = "#9fb6d2"
    g += floor_shadow(cam, 176, 452, ZB, 46, 6, 0.22)
    # le petit classeur d'abord, avec son flanc : on le voit dans l'interstice, à l'ombre du grand (sans lui, on voyait le mur)
    g += box(S, cam, 96, 176, 0, 100, 452, ZB, cab, 2.6) + drawers(S, cam, 96, 176, 100, 2, 452, cab)
    g += path(cam.quad([(96, 0, 452), (96, 100, 452), (96, 100, ZB), (96, 0, ZB)]), fill=SHADOW, opacity=".42")
    g += box(S, cam, 12, 92, 0, 135, 452, ZB, cab, 2.6) + drawers(S, cam, 12, 92, 135, 3, 452, cab)
    g += box(S, cam, 18, 58, 135, 163, 462, 500, "#dcc7a2", 2.2)
    x, y, w, h = cam.fr(18, 58, 135, 163, 462)
    g += rect(x + w / 2 - 13, y + h / 2 - 6, 26, 12, r=2, fill=CREAM, stroke=INK, sw=1.4)
    g += box(S, cam, 23, 54, 163, 185, 464, 498, tint("#dcc7a2", 0.2), 2.2)
    g += box(S, cam, 63, 88, 135, 152, 464, 498, "#c9b089", 2.2)
    pxs, pys = P(136, 100, 480)
    g += ellipse(pxs + 12, pys + 2, 26, 6, fill=SHADOW, opacity=".25", filter="url(#soft3)") + at(plant_pot(S, "langues"), pxs, pys + 2, 0.82)

    # ---- l'âme qui attend derrière le guichet
    gh = fantomes.g_renard(S)
    gx, gy = P(-150, 0, 385)
    g += at(gh["svg"], gx, 196, 0.92)

    # ---- guichet et ce qui est posé dessus, dans la flaque de lumière de la suspension
    g += counter(S, cam, -247.0, -48.0, 260.0, 330.0)
    pl = S.rad(0.5, 0.5, 0.5, [(0, "#fff0c0", 0.6), (1, "#fff0c0", 0)], units="objectBoundingBox")
    g += '<ellipse cx="%s" cy="%s" rx="150" ry="24" fill="url(#%s)"/>' % (N(P(-135, 100, 292)[0]), N(P(-135, 100, 292)[1]), pl)
    bx, by = P(-205, 100, 292)
    g += stamp_set(S, bx, by) + paper_stack(S, cam, -140, -98, 286, 314)
    sx_, sy_ = P(-72, 100, 290)
    g += bell(S, sx_, sy_)

    # ---- suspension au-dessus du guichet (premier plan haut) et son halo
    lx, ly = P(-125, 245, 300)
    glow = S.rad(lx, ly + 4, 150, [(0, "#ffe9b0", 0.5), (0.5, "#ffe9b0", 0.14), (1, "#ffe9b0", 0)])
    g += circle(lx, ly + 4, 150, fill="url(#%s)" % glow)
    g += line(lx, -10, lx, ly - 52, stroke=INK, sw=3.2)
    g += vol(S, rr_d(lx - 9, ly - 60, 18, 14, 4), "#5d5870", sw=2.4, dx=2, dy=2)
    shade_d = "M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (N(lx - 15), N(ly - 48), N(lx - 50), N(ly - 40), N(lx - 58), N(ly), N(lx + 58), N(ly),
                                                         N(lx + 50), N(ly - 40), N(lx + 15), N(ly - 48))
    g += vol(S, shade_d, BRICK, sw=3, dx=7, dy=4)
    g += ellipse(lx, ly, 58, 9.5, fill="#fbeec4", stroke=INK, sw=2.6) + ellipse(lx, ly + 1, 17, 5.5, fill=WHITE, stroke=mix(OCRE, INK, 0.3), sw=1.6)
    g += path("M%s %s Q%s %s %s %s" % (N(lx - 43), N(ly - 12), N(lx - 38), N(ly - 32), N(lx - 20), N(ly - 40)), stroke=WHITE, sw=3, opacity=".55")

    # ---- tapis roulant et objets
    ob = [(92, objets.o_lettre, 0.6), (232, objets.o_reveil, 0.62), (380, objets.o_ours, 0.72), (536, objets.o_valise, 0.8),
          (692, objets.o_haut_de_forme, 0.66), (824, objets.o_pousse, 0.66)]
    g += belt(S, cam, -330, 330, 196, 240, 42, mix(TEAL, INK, 0.12), objs=ob, zo=215)
    return g, cam

# ------------------------------------------------------------------ décor B : les archives, un soir
def decor_b(S):
    cam = Cam(600, 150, 600, 215)
    P = cam.p
    ZB, XL, XR = 520.0, -390.0, 440.0
    wall, wains, rail = "#a9b9cd", mix(WOOD_D, WOOD, 0.35), shade(WOOD_D, 0.2)
    warm = "#ffe3a3"
    far = mix(INK, wall, 0.15)
    g = room(S, cam, ZB, XL, XR, wall, mix(wall, "#e9d2ad", 0.3), mix(wall, SHADOW, 0.1), wains, rail, far)

    # ---- fenêtre de nuit sur le mur du fond : ébrasement, lune, étoiles
    wx0, wx1, wy0, wy1 = -340.0, -245.0, 132.0, 290.0
    x, y, w, h = cam.fr(wx0, wx1, wy0, wy1, ZB)
    night = S.lin(0, y, 0, y + h, [(0, "#515c88", 1), (1, "#8590b6", 1)])
    g += rect(x - 9, y - 9, w + 18, h + 18, r=3, fill=CREAM, stroke=INK, sw=2.6)
    cidw = S.uid("c")
    S.defs.append('<clipPath id="%s"><rect x="%s" y="%s" width="%s" height="%s"/></clipPath>' % (cidw, N(x), N(y), N(w), N(h)))
    mg = S.rad(x + w * 0.3, y + h * 0.26, 62, [(0, "#fff6d8", 0.55), (1, "#fff6d8", 0)])
    inside = rect(x, y, w, h, fill="url(#%s)" % night) + circle(x + w * 0.3, y + h * 0.26, 62, fill="url(#%s)" % mg)
    inside += circle(x + w * 0.3, y + h * 0.26, 17, fill="#fbf1cf", stroke=mix(OCRE, INK, 0.2), sw=1.6) + circle(x + w * 0.3 + 5, y + h * 0.26 - 4, 3.2, fill="#ecdcae") + circle(x + w * 0.3 - 6, y + h * 0.26 + 5, 2.2, fill="#ecdcae")
    for sx_, sy_, r_ in ((0.72, 0.16, 4.5), (0.84, 0.4, 3.2), (0.62, 0.62, 3.8), (0.2, 0.74, 3), (0.9, 0.8, 4), (0.44, 0.9, 2.6)):
        inside += sparkle(x + w * sx_, y + h * sy_, r_, "#fbe9b0")
    inside += path("M%s %s L%s %s L%s %s Z" % (N(x), N(y), N(x + 30), N(y), N(x), N(y + 46)), fill=WHITE, opacity=".13")
    g += group(inside, clip_path="url(#%s)" % cidw) + rect(x, y, w, h, stroke=INK, sw=2.2)
    g += rect(x + w / 2 - 3, y, 6, h, fill=CREAM, stroke=INK, sw=1.8) + rect(x, y + h * 0.5 - 3, w, 6, fill=CREAM, stroke=INK, sw=1.8)
    g += path(cam.quad([(wx0 - 14, wy0 - 8, ZB), (wx1 + 14, wy0 - 8, ZB), (wx1 + 14, wy0 - 8, ZB - 16), (wx0 - 14, wy0 - 8, ZB - 16)]), fill=tint(CREAM, 0.4), stroke=INK, sw=2.2)
    xs, ys, ws, hs = cam.fr(wx0 - 14, wx1 + 14, wy0 - 15, wy0 - 8, ZB - 16)
    g += rect(xs, ys, ws, hs, fill=shade(CREAM, 0.2), stroke=INK, sw=2.2)

    # ---- affiche
    ax, ay = P(-68, 198, ZB)
    g += at(poster_perdu(S), ax, ay, 1.0, rot=-2)

    # ---- sol : parquet dont les lames fuient, tapis
    floor = "#c7a47c"
    g += path(cam.quad([(XL, 0, ZB), (XR, 0, ZB), (XR, 0, 150), (XL, 0, 150)]), fill=floor)
    alt = ""
    X, i = XL, 0
    while X < XR:
        if i % 3 == 0:
            alt += cam.quad([(X, 0, ZB), (X + 21, 0, ZB), (X + 21, 0, 150), (X, 0, 150)]) + " "
        a, b = P(X, 0, ZB), P(X, 0, 150)
        g += line(a[0], a[1], b[0], b[1], stroke=shade(floor, 0.35), sw=1.6, opacity=".6")
        zj = 190 + (i * 97) % 130
        while zj < ZB:
            a, b = P(X, 0, zj), P(X + 21, 0, zj)
            g += line(a[0], a[1], b[0], b[1], stroke=shade(floor, 0.35), sw=1.4, opacity=".5")
            zj += 150
        X += 21
        i += 1
    g += path(alt, fill=shade(floor, 0.12), opacity=".5")
    fl = S.lin(0, 400, 0, 720, [(0, SHADOW, 0.24), (0.3, SHADOW, 0.06), (1, SHADOW, 0)])
    g += rect(0, 395, 1280, 330, fill="url(#%s)" % fl)
    rug_c = tint(BRICK, 0.18)
    rx0, rx1, rz0, rz1 = 18.0, 140.0, 318.0, 420.0
    X = rx0 + 3
    while X < rx1:
        for za_, zb_ in ((rz0, rz0 - 6), (rz1, rz1 + 5)):
            a_, b_ = P(X, 0.3, za_), P(X, 0.3, zb_)
            g += line(a_[0], a_[1], b_[0], b_[1], stroke=mix(OCRE, INK, 0.2), sw=2)
        X += 6
    g += path(cam.quad([(rx0, 0.3, rz0), (rx1, 0.3, rz0), (rx1, 0.3, rz1), (rx0, 0.3, rz1)]), fill=OCRE, stroke=INK, sw=2.4)
    g += path(cam.quad([(rx0 + 8, 0.3, rz0 + 8), (rx1 - 8, 0.3, rz0 + 8), (rx1 - 8, 0.3, rz1 - 8), (rx0 + 8, 0.3, rz1 - 8)]), fill=rug_c, stroke=mix(INK, rug_c, 0.4), sw=1.6)
    zc_ = (rz0 + rz1) / 2.0
    for xc_ in (49.0, 79.0, 109.0):
        g += path(cam.quad([(xc_ - 12, 0.3, zc_), (xc_, 0.3, zc_ + 28), (xc_ + 12, 0.3, zc_), (xc_, 0.3, zc_ - 28)]), fill=tint(OCRE, 0.3), stroke=mix(INK, rug_c, 0.4), sw=1.4)

    # ---- mur de gauche : rayonnages d'archives qui fuient vers le fond. Vrais volumes, peints du fond vers l'avant :
    #      chaque carton montre sa face côté pièce, sa tranche tournée vers nous et, sous l'horizon, son dessus.
    xf, xw = XL + 30.0, XL + 2.0
    za, zb = 330.0, 506.0
    wood_s = mix(WOOD, warm, 0.1)
    g += path(cam.quad([(xw, 0, za), (xw, 252, za), (xw, 252, zb), (xw, 0, zb)]), fill=shade(WOOD_D, 0.36))
    ups = (381.0, 440.0, 499.0)                                    # montants de 7 cm
    bays = ((za, 381.0), (388.0, 440.0), (447.0, 499.0))
    cols = ["#dcc7a2", "#cdb58d", tint(TEAL, 0.3), "#e6d6b6", tint(BRICK, 0.3), "#dcc7a2", tint(BLUE, 0.3), "#cdb58d"]
    seed = [11]
    def rnd():
        seed[0] = (seed[0] * 1103515245 + 12345) % 2147483648
        return seed[0] / 2147483648.0
    levels = (8.0, 68.0, 128.0, 188.0)
    for yb in levels:
        top = yb + 52.0
        if yb < cam.cy:        # on voit le dessus de la tablette
            g += path(cam.quad([(xw, yb, za), (xf, yb, za), (xf, yb, zb), (xw, yb, zb)]), fill=shade(wood_s, 0.16))
        if top > cam.cy:       # on voit le dessous de celle du haut
            g += path(cam.quad([(xw, top, za), (xf, top, za), (xf, top, zb), (xw, top, zb)]), fill=shade(wood_s, 0.34))
        items = []
        for z0b, z1b in bays:
            Z = z0b + 1.5
            while True:
                wbox = (10.0, 17.0, 24.0)[int(rnd() * 3)]
                hbox = 34.0 + rnd() * 15.0
                keep = rnd() > 0.15
                ci = int(rnd() * len(cols))
                if Z + wbox > z1b - 1:
                    break
                if keep:
                    items.append((Z, Z + wbox, yb, yb + hbox, mix(cols[ci], warm, 0.12), True))
                Z += wbox + 1.5
        for u in ups:
            items.append((u, u + 7.0, yb, top, wood_s, False))
        items.sort(key=lambda it: -it[0])
        for z0_, z1_, y0_, y1_, c, is_box in items:
            g += path(cam.quad([(xw, y0_, z0_), (xw, y1_, z0_), (xf, y1_, z0_), (xf, y0_, z0_)]), fill=shade(c, 0.22), stroke=INK, sw=1.6)
            if is_box and y1_ < cam.cy:
                g += path(cam.quad([(xw, y1_, z0_), (xf, y1_, z0_), (xf, y1_, z1_), (xw, y1_, z1_)]), fill=tint(c, 0.3), stroke=INK, sw=1.4)
            if is_box:
                g += path(cam.quad([(xf, y0_, z0_), (xf, y1_, z0_), (xf, y1_, z1_), (xf, y0_, z1_)]), fill=c, stroke=INK, sw=1.8)
                hh_, ww_ = y1_ - y0_, z1_ - z0_
                la, lb = (0.34, 0.66) if ww_ > 12 else (0.5, 0.8)
                g += path(cam.quad([(xf, y0_ + hh_ * la, z0_ + ww_ * 0.2), (xf, y0_ + hh_ * lb, z0_ + ww_ * 0.2), (xf, y0_ + hh_ * lb, z0_ + ww_ * 0.8), (xf, y0_ + hh_ * la, z0_ + ww_ * 0.8)]),
                          fill=CREAM, stroke=INK, sw=1.1)
    for yb in levels + (252.0,):
        g += path(cam.quad([(xf, yb - 8, za), (xf, yb, za), (xf, yb, zb), (xf, yb - 8, zb)]), fill=wood_s, stroke=INK, sw=2)
    for u in ups:
        g += path(cam.quad([(xf, 0, u), (xf, 252, u), (xf, 252, u + 7), (xf, 0, u + 7)]), fill=tint(wood_s, 0.12), stroke=INK, sw=2)

    # ---- classeurs, classeurs à levier, plante à larges feuilles (et d'abord l'ombre de l'horloge, qui passe derrière eux)
    cx0, zc = 22.0, 488.0
    x, y, w, h = cam.fr(cx0 - 33, cx0 + 33, 0, 206, zc)
    g += rect(x + 16, y + 6, w, h, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    g += floor_shadow(cam, cx0 + 33, zc, ZB, 22, 4, 0.2)
    cab = "#d8c08a"
    for xa, xb, hh in ((76, 140, 150), (144, 208, 100)):
        x, y, w, h = cam.fr(xa, xb, 0, hh, ZB)
        g += rect(x + 16, y + 4, w, h, fill=SHADOW, opacity=".18", filter="url(#soft3)")
    g += box(S, cam, 144, 208, 0, 100, 462, ZB, cab, 2.6, side=False) + drawers(S, cam, 144, 208, 100, 2, 462, cab)
    g += box(S, cam, 76, 140, 0, 150, 462, ZB, cab, 2.6) + drawers(S, cam, 76, 140, 150, 3, 462, cab)
    for k_, c in enumerate((BRICK, tint(TEAL, 0.15), OCRE, tint(BLUE, 0.2))):
        xa = 83 + k_ * 13
        g += box(S, cam, xa, xa + 11, 150, 150 + 34 - (k_ % 2) * 4, 470, 500, c, 1.8, side=False)
        x, y, w, h = cam.fr(xa, xa + 11, 150, 150 + 34 - (k_ % 2) * 4, 470)
        g += rect(x + 2.5, y + 7, w - 5, 9, r=1.5, fill=CREAM, stroke=INK, sw=1) + circle(x + w / 2, y + h - 8, 2.4, stroke=INK, sw=1.2)
    pxs, pys = P(176, 100, 486)
    g += ellipse(pxs + 12, pys + 2, 26, 6, fill=SHADOW, opacity=".25", filter="url(#soft3)") + at(plant_pot(S, "caoutchouc"), pxs, pys + 2, 0.74)

    # ---- horloge de parquet contre le mur du fond ; le chat dort tout en haut
    cx0, zc = 22.0, 488.0
    bx_, by_, bw_, bh_ = cam.fr(cx0 - 31, cx0 + 31, 0, 30, zc)
    tx_, ty_, tw_, th_ = cam.fr(cx0 - 22, cx0 + 22, 30, 140, zc)
    hx_, hy_, hw_, hh_ = cam.fr(cx0 - 31, cx0 + 31, 140, 200, zc)
    g += vol(S, rr_d(tx_, ty_, tw_, th_ + 4, 3), WOOD_D, sw=2.6, dx=4, dy=3)
    g += rect(tx_ + 9, ty_ + 12, tw_ - 18, th_ - 22, r=5, fill=shade(WOOD_D, 0.42), stroke=INK, sw=1.8)
    g += line(tx_ + tw_ / 2, ty_ + 12, tx_ + tw_ / 2 - 5, ty_ + th_ - 30, stroke=OCRE, sw=2.2) + circle(tx_ + tw_ / 2 - 5.5, ty_ + th_ - 26, 8, fill=OCRE, stroke=INK, sw=1.8)
    g += path("M%s %s l0 %s" % (N(tx_ + 13), N(ty_ + 18), N(th_ - 36)), stroke=WHITE, sw=2, opacity=".3")
    g += vol(S, rr_d(bx_, by_, bw_, bh_, 3), WOOD_D, sw=2.6, dx=4, dy=3) + rect(bx_ + 8, by_ + 8, bw_ - 16, bh_ - 15, r=3, stroke=shade(WOOD_D, 0.45), sw=1.6, opacity=".7")
    g += vol(S, rr_d(hx_, hy_, hw_, hh_ + 3, 4), WOOD_D, sw=2.6, dx=4, dy=3)
    dcx, dcy = hx_ + hw_ / 2, hy_ + hh_ / 2 + 3
    g += clock_dial(dcx, dcy, 26, 2.0, hour=4, minute=4) + path("M%s %s a20 20 0 0 1 13 -12" % (N(dcx - 18), N(dcy - 7)), stroke=WHITE, sw=2.2, opacity=".7")
    g += vol(S, rr_d(hx_ - 5, hy_ - 8, hw_ + 10, 10, 3), shade(WOOD_D, 0.12), sw=2.6, dx=3, dy=2)
    g += at(chat_dort(S, sw=3.0 / 0.44, zcol=mix(SLATE, wall, 0.3)), dcx - 1, hy_ - 8, 0.44)

    # ---- l'âme qui attend
    gh = fantomes.g_cuisinier(S)
    gx, gy = P(-128, 0, 392)
    g += at(gh["svg"], gx, 204, 0.84)

    # ---- guichet, lampe de banquier, thé, tampon, sonnette
    X0, X1, Z0, Z1 = -235.0, -40.0, 260.0, 330.0
    g += counter(S, cam, X0, X1, Z0, Z1)
    lx, ly = P(-202, 100, 292)
    pl = S.rad(0.5, 0.5, 0.5, [(0, warm, 0.85), (0.6, warm, 0.3), (1, warm, 0)], units="objectBoundingBox")
    g += '<ellipse cx="%s" cy="%s" rx="165" ry="30" fill="url(#%s)"/>' % (N(lx + 40), N(ly + 4), pl)
    bx, by = P(-128, 100, 300)
    g += stamp_set(S, bx, by)
    sx_, sy_ = P(-64, 100, 290)
    g += bell(S, sx_, sy_)
    mx_, my_ = P(-166, 100, 282)
    g += ellipse(mx_ + 12, my_ + 1, 18, 4.5, fill=SHADOW, opacity=".3", filter="url(#soft3)")
    g += path("M%s %s c14 -1 14 16 0 15" % (N(mx_ + 11), N(my_ - 20)), stroke=INK, sw=6.5) + path("M%s %s c14 -1 14 16 0 15" % (N(mx_ + 11), N(my_ - 20)), stroke=CREAM, sw=3)
    g += vol(S, "M%s %s L%s %s Q%s %s %s %s L%s %s Z" % (N(mx_ - 13), N(my_ - 26), N(mx_ - 11), N(my_ - 3), N(mx_), N(my_ + 2), N(mx_ + 11), N(my_ - 3), N(mx_ + 13), N(my_ - 26)),
             CREAM, sw=2.2, dx=3, dy=2, t=0.2, extra=rect(mx_ - 20, my_ - 18, 40, 5, fill=BLUE))
    g += ellipse(mx_, my_ - 26, 13, 4, fill="#b99a80", stroke=INK, sw=2)
    g += path("M%s %s q-6 -9 0 -17 q6 -8 0 -16 M%s %s q-5 -8 0 -15" % (N(mx_ - 3), N(my_ - 32), N(mx_ + 6), N(my_ - 34)), stroke=WHITE, sw=2.6, opacity=".75")
    # lampe de banquier
    g += ellipse(lx + 10, ly + 2, 34, 7, fill=SHADOW, opacity=".3", filter="url(#soft3)")
    g += vol(S, ell_d(lx, ly - 4, 27, 7.5), OCRE, sw=2.4, dx=3, dy=2)
    g += path("M%s %s C%s %s %s %s %s %s" % (N(lx), N(ly - 8), N(lx - 2), N(ly - 44), N(lx + 6), N(ly - 62), N(lx + 20), N(ly - 66)), stroke=INK, sw=8.5)
    g += path("M%s %s C%s %s %s %s %s %s" % (N(lx), N(ly - 8), N(lx - 2), N(ly - 44), N(lx + 6), N(ly - 62), N(lx + 20), N(ly - 66)), stroke=OCRE, sw=4)
    sh_d = "M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (N(lx - 24), N(ly - 60), N(lx - 22), N(ly - 86), N(lx + 2), N(ly - 88), N(lx + 56), N(ly - 88),
                                                      N(lx + 80), N(ly - 86), N(lx + 82), N(ly - 60))
    lightd = "M%s %s L%s %s L%s %s L%s %s Z" % (N(lx - 22), N(ly - 60), N(lx + 80), N(ly - 60), N(lx + 130), N(ly + 6), N(lx - 60), N(ly + 6))
    cone = S.lin(0, ly - 60, 0, ly + 6, [(0, warm, 0.55), (1, warm, 0.0)])
    g += path(lightd, fill="url(#%s)" % cone)
    g += vol(S, sh_d, TEAL, sw=2.8, dx=5, dy=4) + path("M%s %s Q%s %s %s %s" % (N(lx - 14), N(ly - 68), N(lx - 10), N(ly - 80), N(lx + 8), N(ly - 82)), stroke=WHITE, sw=2.6, opacity=".6")
    g += rect(lx - 26, ly - 63, 110, 6, r=3, fill=OCRE, stroke=INK, sw=2) + rect(lx + 6, ly - 58, 46, 5, r=2.5, fill="#fff6d6", stroke=mix(OCRE, INK, 0.3), sw=1.4)
    g += line(lx + 66, ly - 57, lx + 66, ly - 40, stroke=mix(OCRE, INK, 0.3), sw=1.6) + circle(lx + 66, ly - 38, 2.6, fill=OCRE, stroke=INK, sw=1.2)

    # ---- le soir : voile bleu sur toute la scène, puis la lumière de la lampe
    dusk = rect(0, 0, 1280, 720, fill="#3d4270", opacity=".17")
    glow = S.rad(lx + 30, ly - 40, 380, [(0, warm, 0.5), (0.35, warm, 0.2), (1, warm, 0)])
    g += dusk + circle(lx + 30, ly - 40, 380, fill="url(#%s)" % glow)

    # ---- tapis roulant et objets
    ob = [(96, objets.o_bougie, 0.62), (236, objets.o_montre, 0.6), (384, objets.o_boite_musique, 0.72), (536, objets.o_parapluie, 0.74),
          (690, objets.o_sablier, 0.66), (818, objets.o_bouteille, 0.6)]
    g += belt(S, cam, -330, 330, 196, 240, 42, mix(TEAL, INK, 0.12), objs=ob, zo=215)
    return g, cam

DECORS = {"a": decor_a, "b": decor_b}
