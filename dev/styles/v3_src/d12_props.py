# -*- coding: utf-8 -*-
"""Desk 404 · propositions d12 (copie privée de l'agent, jamais reportée telle quelle dans le dépôt) :
  - trois tableaux « Bourse et salle d'attente » pour la façade du guichet (volets de gare, ardoise de marché, prenez un
    numéro) ;
  - deux stagiaires qui tiennent la poire (perché sur le classeur, la main derrière le guichet).

Mêmes outils que `export_decor.py` (rendu librsvg au double de la taille du jeu, grain de papier à graine fixe), mais
une sortie à part : art/propositions/*.png et la table GÉNÉRÉE scripts/art/d12_art.gd. Ne touche ni à art/decor ni à
decor_data.gd.

    python3 d12_props.py            tout (images + table + aperçu dev/d12_apercu.png)
"""
import math, os, sys
from kit import *
import decor_jeu as dj
import export_decor as ed
import squelettes as sq

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "propositions")
DATA_GD = os.path.join(REPO, "scripts", "art", "d12_art.gd")
K = ed.K

PIECES = {}

# ------------------------------------------------------------------ palette (celle du jeu)
SAGE = "#8dbb97"
EMO_COL = [OCRE, BLUE, LILAC, SAGE]          # 0 joie, 1 regret, 2 fierté, 3 espoir (ItemsData.EMOTIONS)
FRAME = dj.FRAME                              # métal peint du tapis
METAL = dj.METAL
BOARD = mix(SLATE, INK, 0.35)                 # caisson sombre des volets
FLAP = mix(SLATE, INK, 0.18)                  # volet sombre
CHALKBOARD = mix(mix(SLATE, TEAL, 0.32), INK, 0.22)   # ardoise : gris-vert sombre, jamais noir
CHALK = "#f3eee2"
KRAFT = mix(WOOD, CREAM, 0.42)
ENAMEL = mix(tint(TEAL, 0.6), CREAM, 0.42)   # émail « vert d'eau » : pas de grande plaque blanche sur la façade
BRASS = mix(OCRE, WOOD_D, 0.35)

# ------------------------------------------------------------------ rendu et enregistrement


def save(name, im, box, seed, extra=None):
    os.makedirs(OUT, exist_ok=True)
    crop = ed.grain(im.crop(box), seed)
    crop.save(os.path.join(OUT, name + ".png"), optimize=True)
    entry = {"rect": (box[0] / K, box[1] / K, (box[2] - box[0]) / K, (box[3] - box[1]) / K)}
    if extra:
        entry.update(extra)
    PIECES[name] = entry
    return crop


def placed(name, fn, seed):
    """Dessiné à sa place dans la scène (880 × 720) : rogné, sa position est celle du jeu."""
    im = ed.draw(fn, dj.W, dj.H)
    bb = ed.bbox(im)
    if bb is None:
        sys.exit("d12_props : %s ne dessine rien." % name)
    return save(name, im, ed.snap(bb), seed)


def floating(name, fn, seed, size=(120, 120), org=None):
    """Dessiné autour de l'origine (0, 0) : le jeu le pose où il veut. On retient où tombe l'origine dans l'image.
    `org` : où mettre l'origine dans la toile de rendu (le milieu par défaut)."""
    ox, oy = org if org else (size[0] / 2.0, size[1] / 2.0)
    im = ed.draw(lambda S: at(fn(S), ox, oy), size[0], size[1])
    bb = ed.bbox(im)
    if bb is None:
        sys.exit("d12_props : %s ne dessine rien." % name)
    if bb[0] <= 0 or bb[1] <= 0 or bb[2] >= size[0] * K or bb[3] >= size[1] * K:
        sys.exit("d12_props : %s sort de sa toile." % name)
    box = ed.snap(bb)
    return save(name, im, box, seed, {"origin": (ox - box[0] / K, oy - box[1] / K)})


# ------------------------------------------------------------------ signes des émotions (comme les motes de l'âme)
def sign_path(e, r):
    """Contour du signe de l'émotion `e`, centré en (0, 0), d'environ 2r de haut."""
    if e == 0:     # étincelle à quatre branches
        t = r * 0.3
        return poly([(0, -r), (t, -t), (r, 0), (t, t), (0, r), (-t, t), (-r, 0), (-t, -t)])
    if e == 1:     # goutte
        return "M0 %s Q%s %s %s %s A%s %s 0 1 1 %s %s Q%s %s 0 %s Z" % (
            N(-r), N(r * 0.28), N(-r * 0.45), N(r * 0.66), N(r * 0.12), N(r * 0.68), N(r * 0.68), N(-r * 0.66), N(r * 0.12),
            N(-r * 0.28), N(-r * 0.45), N(-r))
    if e == 2:     # losange
        return poly([(0, -r), (r * 0.68, 0), (0, r), (-r * 0.68, 0)])
    # feuille (penchée), nervure dessinée à part
    return "M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (N(-r * 0.78), N(r * 0.62), N(-r * 0.7), N(-r * 0.75), N(r * 0.78), N(-r * 0.7),
                                                  N(r * 0.66), N(r * 0.72), N(-r * 0.78), N(r * 0.62))


def sign(S, e, r=6.5, sw=1.5):
    col = EMO_COL[e]
    g = vol(S, sign_path(e, r), col, sw=sw, dx=1.2, dy=1.0, t=0.22)
    if e == 3:
        g += path("M%s %s Q%s %s %s %s" % (N(-r * 0.5), N(r * 0.38), N(0), N(-r * 0.05), N(r * 0.45), N(-r * 0.42)),
                  stroke=shade(col, 0.4), sw=1.1)
    if e == 1:
        g += ellipse(-r * 0.25, r * 0.15, r * 0.14, r * 0.22, rot=20, fill=WHITE, opacity=".8")
    return g


def heart_path(r):
    f = lambda a, b: "%s %s" % (N(a * r), N(b * r))
    return ("M%s C%s %s %s C%s %s %s C%s %s %s C%s %s %s Z" %
            (f(0, 0.9), f(-1.1, 0.1), f(-1.0, -0.85), f(-0.5, -0.85), f(-0.15, -0.85), f(0, -0.6), f(0, -0.38),
             f(0, -0.6), f(0.15, -0.85), f(0.5, -0.85), f(1.0, -0.85), f(1.1, 0.1), f(0, 0.9)))


def heart(S, r=5.5, col=BRICK, sw=1.4):
    return vol(S, heart_path(r), col, sw=sw, dx=1.0, dy=0.8, t=0.2) + ellipse(-r * 0.42, -r * 0.4, r * 0.2, r * 0.13, rot=-30, fill=WHITE, opacity=".75")


def dossier_tab(S):
    """Marque-page brique d'un dossier prioritaire (repère : milieu du haut)."""
    d = "M-4.5 0 L4.5 0 L4.5 12 L0 9 L-4.5 12 Z"
    return vol(S, d, BRICK, sw=1.3, dx=1.0, dy=1.0, t=0.2)


# ================================================================== V1 · volets de gare
V1 = dict(x=546.0, y=487.0, w=252.0, h=70.0)
V1_TOP = (494.0, 18.0)          # rangée des cours : haut, hauteur des volets
V1_BOT = (516.0, 37.0)          # rangée des âmes
V1_GROUP_X = (552.5, 611.5, 674.5, 733.5)   # départ de chaque groupe de 57 px (J E | R F)
V1_DIVIDER = 671.5
V1_SLOT_X = (553.0, 613.0, 673.0, 733.0)    # départ de chaque case d'âme (57 de large)
V1_SLOT_W = 57.0


def v1_cadre(S):
    x, y, w, h = V1["x"], V1["y"], V1["w"], V1["h"]
    g = rect(x + 3, y + 4, w, h, r=7, fill=SHADOW, opacity=".28", filter="url(#soft3)")
    g += vol(S, rr_d(x, y, w, h, 7.0), FRAME, sw=2.4, dx=2.5, dy=2.5, t=0.2)
    g += path(rr_d(x + 4.5, y + 4.5, w - 9.0, h - 9.0, 4.0), fill=BOARD, stroke=INK, sw=1.6)
    g += rect(x + 4.5, y + 4.5, w - 9.0, 4.0, r=2.0, fill=SHADOW, opacity=".35", filter="url(#soft1)")
    # entre les deux rangées : une baguette de métal
    g += rect(x + 5.0, 513.0, w - 10.0, 2.2, fill=shade(FRAME, 0.15), opacity=".9")
    # entre les deux familles (J E | R F) : un montant riveté
    mx = V1_DIVIDER
    g += rect(mx - 1.6, y + 5.0, 3.2, 8.0 + V1_TOP[1], fill=shade(FRAME, 0.1), stroke=INK, sw=1.0)
    # le « × » imprimé devant chaque cours
    for gx in V1_GROUP_X:
        g += text(gx + 17.2, 507.5, "×", 9.5, "Special Elite", fill=tint(CREAM, 0.1), opacity=".85")
    for sx, sy in ((x + 3.6, y + 3.6), (x + w - 3.6, y + 3.6), (x + 3.6, y + h - 3.6), (x + w - 3.6, y + h - 3.6)):
        g += dj._screw(sx, sy, 1.7, FRAME)
    return g


def v1_flap(w, h, col, line_col, r=2.0):
    """Un volet : deux moitiés, une fente au milieu, l'ombre de la moitié haute sur la basse."""
    def fn(S):
        g = vol(S, rr_d(0, 0, w, h, r), col, sw=1.2, dx=1.0, dy=1.0, t=0.18)
        g += rect(0.6, h / 2.0 - 0.1, w - 1.2, 1.6, fill=SHADOW, opacity=".35")
        g += line(0.8, h / 2.0, w - 0.8, h / 2.0, stroke=line_col, sw=0.9)
        g += circle(1.6, h / 2.0, 0.9, fill=INK) + circle(w - 1.6, h / 2.0, 0.9, fill=INK)
        return g
    return fn


def v1_flap_piece(name, w, h, col, line_col, seed, r=2.0):
    # repère : coin haut gauche du volet
    floating(name, lambda S: at(v1_flap(w, h, col, line_col, r)(S), -w / 2.0, -h / 2.0), seed, (int(w + 24), int(h + 24)))
    PIECES[name]["origin"] = (PIECES[name]["origin"][0] - w / 2.0, PIECES[name]["origin"][1] - h / 2.0)


# ================================================================== V2 · ardoise de marché
V2 = dict(x=546.0, y=487.0, w=252.0, h=70.0)
V2_STRING_Y = 520.0
V2_TAG_X = (582.0, 640.0, 698.0, 756.0)     # milieu de chaque étiquette
V2_RATE_X = (556.0, 614.0, 678.0, 736.0)    # départ de chaque cours écrit à la craie


def v2_string_y(x):
    """Hauteur de la ficelle à l'abscisse x (elle pend un peu entre ses deux clous)."""
    x0, x1 = 556.0, 788.0
    t = (x - x0) / (x1 - x0)
    return V2_STRING_Y - 2.0 + 5.0 * 4.0 * t * (1.0 - t)


def v2_ardoise(S):
    x, y, w, h = V2["x"], V2["y"], V2["w"], V2["h"]
    g = rect(x + 3, y + 4, w, h, r=5, fill=SHADOW, opacity=".3", filter="url(#soft3)")
    g += vol(S, rr_d(x, y, w, h, 5.0), WOOD, sw=2.4, dx=2.5, dy=2.5, t=0.22)
    # fil du bois du cadre
    for k_ in range(3):
        g += line(x + 12 + k_ * 70, y + 2.2, x + 50 + k_ * 70, y + 2.2, stroke=shade(WOOD, 0.3), sw=0.8, opacity=".5")
    g += path(rr_d(x + 5.0, y + 5.0, w - 10.0, h - 10.0, 2.5), fill=CHALKBOARD, stroke=INK, sw=1.6)
    # traces de craie effacée (nuages pâles)
    cid = S.clip(rr_d(x + 5.0, y + 5.0, w - 10.0, h - 10.0, 2.5))
    smudge = ""
    for (sx, sy, rx, ry, op) in ((600, 505, 40, 7, 0.10), (690, 530, 55, 8, 0.08), (760, 500, 30, 6, 0.09), (575, 540, 28, 6, 0.07)):
        smudge += ellipse(sx, sy, rx, ry, rot=-6, fill=CHALK, opacity=N(op), filter="url(#soft3)")
    smudge += rect(x + 5.0, y + 5.0, w - 10.0, 3.0, fill=SHADOW, opacity=".35", filter="url(#soft1)")
    g += group(smudge, clip_path="url(#%s)" % cid)
    # la ficelle et ses deux clous
    pts = [(xx, v2_string_y(xx)) for xx in range(556, 789, 8)] + [(788.0, v2_string_y(788.0))]
    g += path("M" + " L".join("%s %s" % (N(px), N(py)) for px, py in pts), stroke=INK, sw=2.4)
    g += path("M" + " L".join("%s %s" % (N(px), N(py)) for px, py in pts), stroke=tint(KRAFT, 0.2), sw=1.1)
    for nx in (556.0, 788.0):
        g += circle(nx, v2_string_y(nx), 2.4, fill=METAL, stroke=INK, sw=1.0) + circle(nx - 0.6, v2_string_y(nx) - 0.6, 0.8, fill=WHITE, opacity=".7")
    # la rigole à craie en bas du cadre, avec un bâton de craie
    g += vol(S, rr_d(x + 30, y + h - 6.0, 60.0, 4.2, 1.5), shade(WOOD, 0.1), sw=1.2, dx=1, dy=1, t=0.2)
    g += rect(x + 44, y + h - 8.2, 14.0, 3.4, r=1.5, fill=CHALK, stroke=INK, sw=0.9)
    return g


def v2_tag(col, rim=None):
    """Étiquette de kraft, pendue par son œillet ; repère : milieu du haut (là où mord la pince)."""
    def fn(S):
        w, h = 44.0, 33.0
        d = "M%s 0 L%s 0 L%s 6 L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s L%s 6 Z" % (
            N(-w / 2 + 6), N(w / 2 - 6), N(w / 2), N(w / 2), N(h - 3), N(w / 2), N(h), N(w / 2 - 3), N(h),
            N(-w / 2 + 3), N(h), N(-w / 2), N(h), N(-w / 2), N(h - 3), N(-w / 2))
        g = path(d, fill=SHADOW, opacity=".35", filter="url(#soft1)", transform="translate(1.5 2)")
        g += vol(S, d, col, sw=1.3, dx=1.2, dy=1.2, t=0.16)
        if rim:
            g += path("M%s 3 L%s 3 L%s 7 L%s %s L%s %s L%s 7 Z" % (N(-w / 2 + 7), N(w / 2 - 7), N(w / 2 - 2.5), N(w / 2 - 2.5),
                                                                  N(h - 2.5), N(-w / 2 + 2.5), N(h - 2.5), N(-w / 2 + 2.5)),
                      stroke=rim, sw=1.2, opacity=".9")
        g += circle(-w / 2 + 6.5, 5.5, 2.4, fill=tint(col, 0.35), stroke=INK, sw=0.9) + circle(-w / 2 + 6.5, 5.5, 1.0, fill=CHALKBOARD)
        return g
    return fn


def v2_pince(S):
    """Pince à linge en bois, de face ; repère : là où elle mord le bord de l'étiquette."""
    g = vol(S, rr_d(-3.4, -9.0, 6.8, 15.0, 2.2), tint(WOOD, 0.18), sw=1.2, dx=1.0, dy=1.0, t=0.2)
    g += line(0, -8.0, 0, 5.0, stroke=shade(WOOD, 0.3), sw=0.9)
    g += rect(-3.9, -3.4, 7.8, 2.6, r=1.0, fill=mix(METAL, CREAM, 0.25), stroke=INK, sw=0.9)
    return g


def chalk_stroke(d, sw=2.2, col=CHALK, op=0.9):
    """Trait de craie : un cœur plein, un halo poudreux, quelques manques."""
    g = path(d, stroke=col, sw=sw + 1.6, opacity=N(op * 0.25), filter="url(#soft1)")
    g += path(d, stroke=col, sw=sw, opacity=N(op))
    g += path(d, stroke=CHALKBOARD, sw=sw * 0.35, opacity=".28", stroke_dasharray="1.2 3.1")
    return g


def chalk_sign(e):
    col = tint(EMO_COL[e], 0.38)
    def fn(S):
        r = 5.8
        d = sign_path(e, r)
        g = path(d, fill=col, opacity=".55") + chalk_stroke(d, 1.5, col, 0.95)
        if e == 3:
            g += chalk_stroke("M%s %s Q0 0 %s %s" % (N(-r * 0.5), N(r * 0.38), N(r * 0.45), N(-r * 0.42)), 0.9, col, 0.9)
        return g
    return fn


def chalk_arrow(kind):
    def fn(S):
        if kind == "haut":
            col = tint(SAGE, 0.3)
            return chalk_stroke("M-4.5 4 L3.5 -4", 1.7, col) + chalk_stroke("M-0.6 -4.6 L3.8 -4.2 L3.4 0.4", 1.7, col)
        if kind == "bas":
            col = tint(BRICK, 0.3)
            return chalk_stroke("M-4.5 -4 L3.5 4", 1.7, col) + chalk_stroke("M-0.6 4.6 L3.8 4.2 L3.4 -0.4", 1.7, col)
        return chalk_stroke("M-5 0.3 L4 -0.3", 1.6, CHALK) + chalk_stroke("M1.2 -2.8 L4.4 -0.3 L1.4 2.4", 1.6, CHALK)
    return fn


def chalk_heart(S):
    col = tint(BRICK, 0.35)
    return path(heart_path(4.6), fill=col, opacity=".45") + chalk_stroke(heart_path(4.6), 1.4, col)


def chalk_circle(S):
    """Rond de craie autour d'une étiquette (survol)."""
    pts = arc_pts(0, 0, 29.0, 20.5, -100, 262, 26, rot=-4)
    d = "M" + " L".join(pt(p) for p in pts)
    return chalk_stroke(d, 1.6, tint(LILAC, 0.45), 0.95)


def chalk_underline(S):
    return chalk_stroke("M-24 0.8 Q0 -1.6 24 0.4", 1.5, tint(LILAC, 0.45), 0.95)


# ================================================================== V3 · prenez un numéro
V3 = dict(x=546.0, y=487.0, w=252.0, h=70.0)
V3_CELL_X = (552.0, 611.0, 674.0, 733.0)    # départ de chaque case de cours (59 px ; J E | R F)
V3_DIVIDER = 671.5
V3_DIAL = [(cx + 16.0, 510.0) for cx in V3_CELL_X]   # pivot de chaque cadran
V3_DIAL_R = 12.0
V3_RAIL_Y = 518.5
V3_TICKET_X = (582.0, 640.0, 698.0, 756.0)
V3_A0, V3_A1 = 200.0, 340.0      # arc des cadrans (degrés, sens horaire depuis l'est : de gauche à droite par le haut)


def dial_pt(cx, cy, r, a):
    return (cx + math.cos(math.radians(a)) * r, cy + math.sin(math.radians(a)) * r)


def v3_plaque(S):
    x, y, w, h = V3["x"], V3["y"], V3["w"], V3["h"]
    g = rect(x + 3, y + 4, w, h, r=9, fill=SHADOW, opacity=".28", filter="url(#soft3)")
    g += vol(S, rr_d(x, y, w, h, 9.0), tint(FRAME, 0.1), sw=2.4, dx=2.5, dy=2.5, t=0.2)
    g += vol(S, rr_d(x + 3.5, y + 3.5, w - 7.0, h - 7.0, 6.5), ENAMEL, sw=1.4, dx=2.0, dy=2.0, t=0.1)
    g += gloss(x + 30, y + 9, 16, 2.2, rot=-3, op=0.5)
    # séparation des deux familles
    g += line(V3_DIVIDER, y + 8.0, V3_DIVIDER, 514.0, stroke=mix(INK, ENAMEL, 0.55), sw=1.0, stroke_dasharray="2 2.4")
    for i, (cx, cy) in enumerate(V3_DIAL):
        e = (0, 3, 1, 2)[i]
        col = EMO_COL[e]
        R = V3_DIAL_R
        # boîtier du cadran (demi-lune)
        a, b = dial_pt(cx, cy, R + 3.0, 180), dial_pt(cx, cy, R + 3.0, 360)
        dd = "M%s A%s %s 0 0 1 %s L%s Z" % (pt(a), N(R + 3.0), N(R + 3.0), pt(b), pt(a))
        g += vol(S, dd, tint(CREAM, 0.5), sw=1.3, dx=1.0, dy=1.0, t=0.12)
        # arc de couleur : clair au bas du cours, franc au haut
        for k_ in range(3):
            a0 = V3_A0 + (V3_A1 - V3_A0) * k_ / 3.0
            a1 = V3_A0 + (V3_A1 - V3_A0) * (k_ + 1) / 3.0 - 2.0
            p0, p1 = dial_pt(cx, cy, R - 2.2, a0), dial_pt(cx, cy, R - 2.2, a1)
            g += path("M%s A%s %s 0 0 1 %s" % (pt(p0), N(R - 2.2), N(R - 2.2), pt(p1)), stroke=tint(col, 0.5 - k_ * 0.25), sw=3.0, stroke_linecap="butt")
        for k_ in range(5):
            aa = V3_A0 + (V3_A1 - V3_A0) * k_ / 4.0
            p0, p1 = dial_pt(cx, cy, R - 5.6, aa), dial_pt(cx, cy, R - 4.0, aa)
            g += line(p0[0], p0[1], p1[0], p1[1], stroke=INK, sw=0.8, opacity=".6")
        g += line(cx - R - 2.0, cy, cx + R + 2.0, cy, stroke=INK, sw=1.2)
    # le rail de laiton et ses crochets
    g += rect(x + 9.0, V3_RAIL_Y - 2.4, w - 18.0, 4.2, r=2.1, fill=SHADOW, opacity=".3", filter="url(#soft1)", transform="translate(1 1.5)")
    g += vol(S, rr_d(x + 9.0, V3_RAIL_Y - 2.4, w - 18.0, 4.2, 2.1), BRASS, sw=1.2, dx=1.0, dy=1.0, t=0.22)
    for tx in V3_TICKET_X:
        g += circle(tx, V3_RAIL_Y - 0.3, 1.7, fill=tint(BRASS, 0.3), stroke=INK, sw=0.9)
    for sx in (x + 9.0, x + w - 9.0):
        g += dj._screw(sx, V3_RAIL_Y - 0.3, 1.9, BRASS)
    return g


def v3_aiguille(S):
    """L'aiguille d'un cadran, couchée vers la droite (0°) ; repère : son pivot."""
    d = "M-2.2 0 Q-2.2 -1.6 0 -1.6 L10.5 -0.4 Q11.4 0 10.5 0.4 L0 1.6 Q-2.2 1.6 -2.2 0 Z"
    g = path(d, fill=BRICK, stroke=INK, sw=0.9)
    return g + circle(0, 0, 2.2, fill=INK) + circle(-0.5, -0.5, 0.8, fill=WHITE, opacity=".6")


def v3_ticket(col, band=None):
    """Ticket de « prenez un numéro », pendu à son crochet ; repère : le trou du crochet (milieu du haut)."""
    def fn(S):
        w, h = 46.0, 36.0
        n = 11
        teeth = [(-w / 2 + w * k_ / n, (1.5 if k_ % 2 else 0.0)) for k_ in range(n + 1)]   # bord haut arraché du rouleau
        d = "M" + " L".join(pt(p) for p in teeth) + " L%s %s L%s %s Z" % (N(w / 2), N(h), N(-w / 2), N(h))
        g = path(d, fill=SHADOW, opacity=".33", filter="url(#soft1)", transform="translate(1.6 2)")
        g += vol(S, d, col, sw=1.2, dx=1.2, dy=1.2, t=0.14)
        if band:
            cid = S.clip(d)
            g += group(rect(-w / 2, h - 5.0, w, 5.0, fill=band) + line(-w / 2, h - 5.0, w / 2, h - 5.0, stroke=INK, sw=0.9),
                       clip_path="url(#%s)" % cid)
            g += path(d, stroke=INK, sw=1.2)
        g += circle(0, 4.4, 2.0, fill=tint(col, 0.4), stroke=INK, sw=0.9) + circle(0, 4.4, 0.8, fill=ENAMEL)
        g += line(-w / 2 + 3, 8.4, w / 2 - 3, 8.4, stroke=mix(INK, col, 0.55), sw=0.8, stroke_dasharray="1.4 1.8")
        return g
    return fn


def v3_distributeur(S):
    """Le distributeur de tickets, posé au bout droit du guichet (à droite de la tasse)."""
    bx, by = 818.0, 427.0       # milieu du pied
    g = ellipse(bx + 5, by + 1, 15, 3.4, fill=SHADOW, opacity=".28", filter="url(#soft1)")
    g += vol(S, ell_d(bx, by - 1.2, 9.5, 2.6), METAL, sw=1.4, dx=1, dy=1, t=0.2)
    g += vol(S, rr_d(bx - 2.2, by - 15.0, 4.4, 14.0, 1.6), METAL, sw=1.3, dx=1, dy=1, t=0.2)
    # la tête ronde, rouge brique, et sa fente
    g += vol(S, ell_d(bx, by - 25.0, 12.5, 11.5), BRICK, sw=1.8, dx=2.0, dy=2.0, t=0.22)
    g += gloss(bx - 5.0, by - 31.0, 3.4, 1.8, rot=-30, op=0.7)
    g += vol(S, rr_d(bx - 7.5, by - 25.5, 15.0, 3.6, 1.6), shade(BRICK, 0.55), sw=1.0, dx=0.6, dy=0.6, t=0.2)
    # le ticket qui dépasse
    d = "M%s %s L%s %s L%s %s L%s %s Z" % (N(bx - 5.5), N(by - 23.0), N(bx + 5.5), N(by - 23.0), N(bx + 6.5), N(by - 15.5), N(bx - 4.5), N(by - 15.5))
    g += vol(S, d, tint(OCRE, 0.55), sw=1.0, dx=0.6, dy=0.6, t=0.12)
    g += line(bx - 2.5, by - 19.0, bx + 3.0, by - 19.0, stroke=INK, sw=0.8, opacity=".6")
    return g


# ================================================================== B1 · le rêveur perché sur le classeur
B1_SEAT = (864.5, 296.0)     # sous le bassin, au bord avant du dessus du petit classeur, à droite de la plante
B1_K = 0.37                  # unités du squelette -> px du jeu (0,5 = échelle de l'Atelier)
B1_CABLE_X = 852.0
B1_UP = 35.0                 # le haut du corps debout, remonté : le bassin posé sur le siège


def b1_cx():
    """Le câble, en unités du squelette, depuis le milieu du corps."""
    return (B1_CABLE_X - B1_SEAT[0]) / B1_K


def b1_jambes():
    """Assis au bord : cuisses vers nous (raccourcies), tibias qui pendent."""
    o = sq.Os()
    for sg in (-1, 1):
        hip, knee, ankle = (sg * 7.4, -2.0), (sg * 9.6, 5.0), (sg * 10.6, 30.0)
        o.shaft(hip, knee, 6.6).shaft(knee, ankle, 6.0, bend=sg * 1.2).knob(knee, 5.0)
        o.oval((sg * 12.2, 34.0), 7.6, 4.6, rot=sg * 6)
    return o.svg()


def b1_hand_y(pose):
    return -24.0 if pose == "dort" else -58.0


def b1_corps(S, pose):
    """Le corps assis (repère : sous le bassin), en unités du squelette. pose : « dort » ou « tient »."""
    up = B1_UP
    g = b1_jambes()
    g += at(sq.bassin(S) + sq.cage(S), 0, up)
    o = sq.Os()
    hx = b1_cx() + 1.0
    if pose == "dort":
        # la main gauche posée mollement sur le câble, la droite sur la cuisse
        sq.bras((-20, -77 + up), (-30.0, -64 + up), (hx, b1_hand_y(pose)), o, main=False)
        sq.bras((20, -77 + up), (25.0, -61 + up), (16.0, -11.0), o)
    else:
        # il tire : la main gauche serrée sur le câble au-dessus de l'épaule, la droite en appui sur le classeur
        sq.bras((-20, -77 + up), (-33.0, -80 + up), (hx, b1_hand_y(pose)), o, main=False)
        sq.bras((20, -77 + up), (28.0, -62 + up), (25.0, -2.0), o)
    return g + o.svg()


def b1_poing(pose):
    """Le poing fermé sur le câble, dessiné par-dessus le câble (repère : sous le bassin)."""
    hx, hy = b1_cx() + 1.0, b1_hand_y(pose)
    o = sq.Os()
    o.oval((hx, hy), 7.2, 6.0)
    g = o.svg()
    for k_ in range(3):
        g += line(hx - 3.8 + k_ * 3.8, hy - 4.0, hx - 3.8 + k_ * 3.8, hy + 3.6, stroke=mix(INK, sq.BONE, 0.45), sw=1.4)
    return g


def b1_tete(S, pose):
    """La tête du rêveur, crayon scotché à la tempe GAUCHE (côté câble) : la droite touche le bord de la scène."""
    cr = group(sq.crayon(), transform="translate(-33.5 -40) rotate(-24) scale(-1 1)")
    if pose == "dort":
        return sq.crane(S, "mi-clos", "o", front=cr)
    return sq.crane(S, "decides", "dents", front=cr)


# ================================================================== B2 · la main derrière le guichet
B2_EDGE_X = 825.5          # bord droit de la façade : l'avant-bras sort de derrière
BTN = (852.0, 490.0)


def b2_main(S, pose):
    """Main d'os sortie de derrière le guichet : elle tient la poire par son flanc gauche, trois doigts repliés sur la
    face, le pouce dessous ; l'index sur le bouton (« appuie ») ou replié contre la poire (« repos »). Rien ne passe sur le
    voyant de marche (852, 524)."""
    cid = S.clip("M%s 380 L900 380 L900 600 L%s 600 Z" % (N(B2_EDGE_X), N(B2_EDGE_X)))
    o = sq.Os(ow=1.7)
    o.shaft((810.0, 523.0), (829.5, 517.5), 3.6, bend=-0.5)
    o.shaft((810.0, 530.0), (829.5, 523.5), 3.0, bend=0.4)
    o.knob((829.5, 520.5), 3.0)
    g = group(o.svg(), clip_path="url(#%s)" % cid)
    # le dos de la main
    palm = "M830 509 Q834.5 504.5 840.5 505.5 Q843.5 506.5 843.5 510.5 L843 522 Q842 527.5 836.5 527.5 Q831 527 830 522.5 Q829 515.5 830 509 Z"
    g += vol(S, palm, sq.BONE, sw=1.7, dx=1.4, dy=1.2, t=0.27)
    for k_ in range(3):
        g += path("M%s 508.5 Q%s 514 %s 523" % (N(833.2 + k_ * 3.1), N(834.2 + k_ * 3.1), N(833.8 + k_ * 3.0)),
                  stroke=mix(INK, sq.BONE, 0.5), sw=0.9)
    # trois doigts repliés sur la face de la poire (majeur, annulaire, auriculaire)
    f = sq.Os(ow=1.5)
    for y0 in (511.5, 517.0, 522.5):
        a = (842.0, y0)
        b = (845.0, y0 + 0.8)
        c = (844.6, y0 + 4.0)
        f.shaft(a, b, 3.0).shaft(b, c, 2.6).knob(a, 2.1).knob(b, 1.8)
    g += f.svg()
    # le pouce, replié sous la main
    t = sq.Os(ow=1.5)
    t.shaft((832.5, 526.5), (837.5, 531.0), 3.0).shaft((837.5, 531.0), (842.5, 531.0), 2.7).knob((837.5, 531.0), 1.9)
    g += t.svg()
    # l'index
    ix = sq.Os(ow=1.5)
    if pose == "appuie":
        p0, p1, p2 = (841.0, 506.0), (845.5, 498.5), (850.5, 492.0)
        ix.shaft(p0, p1, 3.1).shaft(p1, p2, 2.9).knob(p0, 2.2).knob(p1, 1.9).knob(p2, 2.6)
    else:
        p0, p1, p2 = (841.0, 506.0), (845.5, 503.0), (846.0, 507.0)
        ix.shaft(p0, p1, 3.1).shaft(p1, p2, 2.9).knob(p0, 2.2).knob(p1, 1.9).knob(p2, 2.1)
    g += ix.svg()
    return g


# ------------------------------------------------------------------ B2 bis · le doigt refait (planche du 9 déc. 2026)
def doigt(pts, widths, ow=1.45, tip=True):
    """Un doigt d'os en phalanges séparées. pts : la jointure, les articulations, puis le bout ; widths : la largeur de
    chaque phalange, de la base au bout. Chaque phalange est un petit os rond à deux têtes, avec SON cerne, posée sur la
    précédente : les articulations se lisent (une rotule entre deux os courts), et le bout s'arrondit comme une pulpe,
    à peine plus large que l'os (jamais une boule au bout d'un bâton)."""
    g = ""
    n = len(pts) - 1
    for i in range(n):
        a, b, w = pts[i], pts[i + 1], widths[i]
        o = sq.Os(ow=ow)
        o.shaft(a, b, w)
        o.knob(a, w * 0.5 + 0.5)
        o.knob(b, w * 0.5 + (0.15 if (i == n - 1 and tip) else 0.35))
        g += o.svg()
    return g


B2V2_INDEX = {
    # jointure, 1re articulation, 2e articulation, bout : trois phalanges de plus en plus courtes, le bout recourbé
    "appuie": [(841.0, 506.0), (843.6, 499.4), (846.9, 495.0), (850.3, 492.6)],
    "repos": [(841.0, 506.0), (844.0, 500.8), (847.8, 500.9), (848.7, 504.6)],
}


def b2_main_v2(S, pose):
    """Version A de la planche du doigt : la main actuelle (b2_main), mais chaque doigt en vraies phalanges. L'index
    (trois phalanges) appuie sur le bouton du bout recourbé, ou se replie en crochet au repos ; les trois doigts repliés
    et le pouce montrent eux aussi leurs articulations. Un squelette mignon : os ronds et courts, rien de pointu."""
    cid = S.clip("M%s 380 L900 380 L900 600 L%s 600 Z" % (N(B2_EDGE_X), N(B2_EDGE_X)))
    o = sq.Os(ow=1.7)
    o.shaft((810.0, 523.0), (829.5, 517.5), 3.6, bend=-0.5)
    o.shaft((810.0, 530.0), (829.5, 523.5), 3.0, bend=0.4)
    o.knob((829.5, 520.5), 3.0)
    g = group(o.svg(), clip_path="url(#%s)" % cid)
    palm = "M830 509 Q834.5 504.5 840.5 505.5 Q843.5 506.5 843.5 510.5 L843 522 Q842 527.5 836.5 527.5 Q831 527 830 522.5 Q829 515.5 830 509 Z"
    g += vol(S, palm, sq.BONE, sw=1.7, dx=1.4, dy=1.2, t=0.27)
    for k_ in range(3):
        g += path("M%s 508.5 Q%s 514 %s 523" % (N(833.2 + k_ * 3.1), N(834.2 + k_ * 3.1), N(833.8 + k_ * 3.0)),
                  stroke=mix(INK, sq.BONE, 0.5), sw=0.9)
    # trois doigts repliés sur la face de la poire : deux phalanges visibles chacun, le pli en rotule
    for y0 in (511.5, 517.0, 522.5):
        g += doigt([(842.0, y0), (845.2, y0 + 0.7), (844.7, y0 + 3.9)], (2.9, 2.5), ow=1.4)
    # le pouce, replié sous la main : deux phalanges
    g += doigt([(832.5, 526.5), (837.3, 530.6), (842.4, 531.0)], (3.0, 2.7))
    # l'index : trois phalanges
    g += doigt(B2V2_INDEX[pose], (3.3, 3.0, 2.7))
    return g


# ================================================================== tout
def export_all():
    # communs
    for e in range(4):
        floating("signe_%d" % e, lambda S, e=e: sign(S, e), 7100 + e, (40, 40))
    floating("coeur", lambda S: heart(S), 7110, (40, 40))
    floating("ruban_dossier", dossier_tab, 7111, (40, 40))
    # V1
    placed("v1_cadre", v1_cadre, 7200)
    v1_flap_piece("v1_volet_signe", 15.0, V1_TOP[1], FLAP, mix(INK, FLAP, 0.3), 7201)
    v1_flap_piece("v1_volet_chiffre", 10.0, V1_TOP[1], FLAP, mix(INK, FLAP, 0.3), 7202)
    v1_flap_piece("v1_volet_tendance", 10.0, V1_TOP[1], FLAP, mix(INK, FLAP, 0.3), 7203)
    v1_flap_piece("v1_volet_ame", 40.0, V1_BOT[1], tint(CREAM, 0.1), mix(INK, CREAM, 0.45), 7204, 2.5)
    v1_flap_piece("v1_volet_ame_signe", 15.0, V1_BOT[1], FLAP, mix(INK, FLAP, 0.3), 7205)
    v1_flap_piece("v1_volet_vide", 57.0, V1_BOT[1], mix(FLAP, BOARD, 0.5), mix(INK, FLAP, 0.3), 7206)
    # V2
    placed("v2_ardoise", v2_ardoise, 7300)
    floating("v2_etiquette", lambda S: v2_tag(KRAFT)(S), 7301, (80, 70), (40, 14))
    floating("v2_etiquette_dossier", lambda S: v2_tag(tint(CREAM, 0.2), BRICK)(S), 7302, (80, 70), (40, 14))
    floating("v2_pince", v2_pince, 7303, (30, 40))
    for e in range(4):
        floating("v2_craie_signe_%d" % e, chalk_sign(e), 7310 + e, (40, 40))
    for k_ in ("haut", "bas", "plat"):
        floating("v2_craie_" + k_, chalk_arrow(k_), 7320 + len(k_), (40, 40))
    floating("v2_craie_coeur", chalk_heart, 7330, (40, 40))
    floating("v2_craie_cercle", chalk_circle, 7331, (90, 70))
    floating("v2_craie_trait", chalk_underline, 7332, (70, 30))
    # V3
    placed("v3_plaque", v3_plaque, 7400)
    floating("v3_aiguille", v3_aiguille, 7401, (40, 30))
    for e in range(4):
        floating("v3_ticket_%d" % e, lambda S, e=e: v3_ticket(tint(EMO_COL[e], 0.62), tint(EMO_COL[e], 0.05))(S), 7410 + e, (80, 70), (40, 14))
    floating("v3_ticket_dossier", lambda S: v3_ticket(tint(CREAM, 0.3), BRICK)(S), 7415, (80, 70), (40, 14))
    placed("v3_distributeur", v3_distributeur, 7420)
    # B1 : repère des corps et des poings = sous le bassin ; tête = le cou
    for pose in ("dort", "tient"):
        floating("b1_corps_" + pose, lambda S, p=pose: at(b1_corps(S, p), 0, 0, B1_K), 7500 + len(pose), (90, 90), (45, 55))
        floating("b1_poing_" + pose, lambda S, p=pose: at(b1_poing(p), 0, 0, B1_K), 7510 + len(pose), (90, 90), (45, 55))
        floating("b1_tete_" + pose, lambda S, p=pose: at(b1_tete(S, p), 0, 0, B1_K), 7520 + len(pose), (70, 60), (35, 45))
    # B2
    for pose in ("repos", "appuie"):
        placed("b2_main_" + pose, lambda S, p=pose: b2_main(S, p), 7600 + len(pose))


def gd(v):
    if isinstance(v, float):
        s = "%.2f" % v
        s = s.rstrip("0").rstrip(".") if "." in s else s
        return s if "." in s else s + ".0"
    return str(v)


def write_data():
    lines = ["class_name D12Art", "extends RefCounted",
             "## GÉNÉRÉ par `dev/styles/v3_src/d12_props.py` (propositions d12, copie privée) : ne pas modifier à la main.",
             "## Images de `res://art/propositions/`, au double de la taille logique. rect : place dans la scène (morceaux posés)",
             "## ou taille (morceaux flottants) ; origin : où tombe le repère du morceau dans l'image (px logiques).",
             "", 'const DIR := "res://art/propositions/"', "", "const PIECES := {"]
    for name in sorted(PIECES):
        p = PIECES[name]
        x, y, w, h = p["rect"]
        s = '\t"%s": {"rect": Rect2(%s, %s, %s, %s)' % (name, gd(float(x)), gd(float(y)), gd(float(w)), gd(float(h)))
        if "origin" in p:
            s += ', "origin": Vector2(%s, %s)' % (gd(float(p["origin"][0])), gd(float(p["origin"][1])))
        lines.append(s + "},")
    lines += ["}", "",
              "const B1_SEAT := Vector2(%s, %s)" % (gd(B1_SEAT[0]), gd(B1_SEAT[1])),
              "const B1_NECK := Vector2(0.0, %s)   # le cou, depuis le siège (px)" % gd(-(84.0 - B1_UP) * B1_K),
              "const B1_K := %s" % gd(B1_K),
              "const V2_STRING_Y := %s" % gd(V2_STRING_Y),
              "const V1_GROUP_X := [%s]" % ", ".join(gd(v) for v in V1_GROUP_X),
              "const V1_SLOT_X := [%s]" % ", ".join(gd(v) for v in V1_SLOT_X),
              "const V2_RATE_X := [%s]" % ", ".join(gd(v) for v in V2_RATE_X),
              "const V2_TAG_X := [%s]" % ", ".join(gd(v) for v in V2_TAG_X),
              "const V3_CELL_X := [%s]" % ", ".join(gd(v) for v in V3_CELL_X),
              "const V3_TICKET_X := [%s]" % ", ".join(gd(v) for v in V3_TICKET_X),
              "const V3_DIAL_Y := %s" % gd(V3_DIAL[0][1]),
              "const V3_RAIL_Y := %s" % gd(V3_RAIL_Y),
              "const V3_A0 := %s" % gd(V3_A0), "const V3_A1 := %s" % gd(V3_A1), ""]
    with open(DATA_GD, "w") as fh:
        fh.write("\n".join(lines))


if __name__ == "__main__":
    export_all()
    write_data()
    print("d12_props : %d morceaux dans %s" % (len(PIECES), OUT))
