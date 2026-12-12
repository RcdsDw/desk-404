# -*- coding: utf-8 -*-
"""Desk 404 · la chemise du prochain Dossier Prioritaire -> art/directeur/chemise_0.png … chemise_4.png.

Une chemise de carton kraft posée sur la pile de formulaires du petit classeur (depuis le 12 déc. 2026 : la pile a quitté
le guichet, le chat dort à sa place), vue comme la pile (un peu d'en haut, à droite du point de fuite : la face du dessus
est un parallélogramme dont le bord de devant est décalé vers la droite). Elle se remplit à mesure que les âmes sont
servies (`DossierFolder`, cinq états) :
    0  vide : les deux rabats l'un sur l'autre ;
    1  une feuille glissée dedans, qui dépasse à droite ;
    2  deux feuilles ;
    3  trois feuilles, la chemise gonfle ;
    4  presque complète : nouée d'une ficelle et cachetée de cire brique (« il arrive bientôt »).
Rien d'écrit : l'étiquette est vierge, rien ne dit qui sera dedans. Lumière en haut à gauche. Dossier à part (art/directeur/)
: export_decor.py efface de art/decor/ toute image qu'il n'a pas produite.

Le cadre des cinq images est le même (`FRAME`, en pixels du jeu, comme `DossierFolder.FRAME`) : le jeu les pose telles
quelles à leur place. Le dessin est fait à la taille de l'ancienne chemise du guichet, dans son repère (`P`, `F`), puis
réduit d'un bloc (`SC`) et posé sur la pile (`ORIGIN`) : traits, cachet et épaisseurs gardent leurs proportions.

Usage :
    python3 chemise_dossier.py              écrit les cinq images dans art/directeur/
    python3 chemise_dossier.py --planche    écrit aussi une planche de contrôle dans DESK404_TMP (jamais dans le dépôt)

Rendu en mémoire par librsvg : aucune fenêtre. Grain de papier à graine fixe : deux exports donnent les mêmes fichiers.
"""
import math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *   # noqa: E402,F401

REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "directeur")
K = 2                              # pixels d'image par pixel du jeu (DecorData.TEX_SCALE)
FX, FY, W, H = 758, 268, 84, 30   # cadre commun, en pixels du jeu (DossierFolder.FRAME)

KRAFT = mix(WOOD, OCRE, 0.12)      # carton kraft : plus soutenu que les cartons du décor
KRAFT_LIT = tint(KRAFT, 0.08)
SHEET = CREAM
WAX = BRICK
STRING = mix(CREAM, WOOD, 0.25)

# Empreinte de la chemise (sa face du dessous) sur la pile, dans le repère du dessin (avant la réduction SC) : bord du
# fond, puis bord de devant. Pente des côtés : celle de la pile du petit classeur (le bas avance de 1,07 px vers la
# droite par pixel descendu : à droite du point de fuite).
BACK_Y, FRONT_Y = 0.0, 14.9
BACK_X0, WIDTH = 0.0, 68.0
SKEW = 1.07
THICK = [2.0, 3.0, 3.8, 4.6, 5.0]  # épaisseur de la chemise selon l'état
# Sur la pile du petit classeur (pieces_decor.PILE, rentrée de 3 à 4 cm) : coin gauche du bord du fond, en pixels du
# jeu, et réduction du dessin (la profondeur du classeur, plus loin que le guichet).
ORIGIN = (765.5, 279.9)
SC = 0.72


def P(u, v, t):
    """Point de la face du dessus : u de gauche (0) à droite (1), v du fond (0) au devant (1), chemise d'épaisseur t."""
    y = BACK_Y + (FRONT_Y - BACK_Y) * v
    x = BACK_X0 + WIDTH * u + SKEW * (y - BACK_Y)
    return (x, y - t)


def F(u, v, dz=0.0):
    """Point de l'empreinte (sur la pile), relevé de dz."""
    y = BACK_Y + (FRONT_Y - BACK_Y) * v
    x = BACK_X0 + WIDTH * u + SKEW * (y - BACK_Y)
    return (x, y - dz)


def quad(a, b, c, d):
    return poly([a, b, c, d])


def sheet_out(t, dz, du, dv, ang):
    """Une feuille glissée dans la chemise, qui dépasse du côté droit : relevée de dz, poussée de du vers la droite,
    décalée de dv vers le devant, un peu tournée (ang, degrés)."""
    v0, v1 = 0.18 + dv, 0.86 + dv
    a, b = F(0.80, v0, dz), F(1.0 + du, v0, dz)
    c, d = F(1.0 + du, v1, dz), F(0.80, v1, dz)
    cx, cy = (a[0] + c[0]) / 2.0, (a[1] + c[1]) / 2.0
    pts = [rot_pt(p, ang, (cx, cy)) for p in (a, b, c, d)]
    g = path(poly(pts), fill=SHEET, stroke=INK, sw=1.2)
    # deux lignes d'écriture, sans texte lisible
    for k in (0.35, 0.62):
        p0 = rot_pt(F(1.0 + du * 0.25, v0 + (v1 - v0) * k, dz), ang, (cx, cy))
        p1 = rot_pt(F(1.0 + du * 0.8, v0 + (v1 - v0) * k, dz), ang, (cx, cy))
        g += line(p0[0], p0[1], p1[0], p1[1], stroke=mix(INK, SHEET, 0.55), sw=0.8)
    return g


def folder(S, state):
    t = THICK[state]
    g = ""
    # ombre douce sur la pile, à droite et devant (lumière en haut à gauche)
    g += path(quad(F(0.04, 0.10, -1.5), F(1.06, 0.10, -1.5), F(1.06, 1.12, -1.5), F(0.04, 1.12, -1.5)),
              fill=SHADOW, opacity=".22", filter="url(#soft1)")
    # feuilles qui dépassent à droite (sous le rabat du dessus)
    sheets = [(t * 0.45, 0.10, 0.00, 2.0), (t * 0.62, 0.16, 0.05, -3.0), (t * 0.30, 0.07, -0.06, 5.0)]
    for i in range(min(state, 3)):
        dz, du, dv, ang = sheets[i]
        g += sheet_out(t, dz, du, dv, ang)
    # le rabat du dessous : sa tranche, à peine visible au bas du devant
    g += path(quad(F(0, 1, 0.0), F(1, 1, 0.0), F(1, 1, 1.2), F(0, 1, 1.2)), fill=shade(KRAFT, 0.2), stroke=INK, sw=1.2)
    # les feuilles entre les rabats : bande crème sur le devant et à droite, d'autant plus épaisse que la chemise est pleine
    if state >= 1:
        band = poly([F(0.02, 1, 1.1), F(1, 1, 1.1), F(1, 0.02, 1.1), F(1, 0.02, t - 0.8), F(1, 1, t - 0.8), F(0.02, 1, t - 0.8)])
        g += path(band, fill=SHEET, stroke=INK, sw=1.0)
        for k in range(1, state + 1):   # les tranches des feuilles
            z = 1.1 + (t - 1.9) * k / (state + 1.0)
            a, b = F(0.05, 1, z), F(0.98, 1, z)
            g += line(a[0], a[1], b[0], b[1], stroke=mix(INK, SHEET, 0.6), sw=0.6)
    # le rabat du dessus : face du dessus (volume gouache), et sa tranche devant et à droite
    top = quad(P(0, 0, t), P(1, 0, t), P(1, 1, t), P(0, 1, t))
    front_edge = quad(P(0, 1, t), P(1, 1, t), P(1, 1, t - 1.1), P(0, 1, t - 1.1))
    right_edge = quad(P(1, 0, t), P(1, 1, t), P(1, 1, t - 1.1), P(1, 0, t - 1.1))
    g += path(front_edge, fill=shade(KRAFT, 0.3), stroke=INK, sw=1.2)
    g += path(right_edge, fill=shade(KRAFT, 0.4), stroke=INK, sw=1.2)
    # l'encoche du rabat (on glisse le pouce) et l'étiquette vierge, deux traits pâles
    notch = P(0.5, 1, t)
    extra = path("M%s %s A3 2 0 0 0 %s %s" % (N(notch[0] - 3.2), N(notch[1]), N(notch[0] + 3.2), N(notch[1])),
                 fill=shade(KRAFT, 0.18), stroke=shade(KRAFT, 0.45), sw=0.9)
    lab = quad(P(0.10, 0.22, t), P(0.44, 0.22, t), P(0.44, 0.68, t), P(0.10, 0.68, t))
    extra += path(lab, fill=tint(CREAM, 0.2), stroke=mix(INK, KRAFT, 0.35), sw=0.9)
    for k in (0.38, 0.54):
        a, b = P(0.14, k, t), P(0.38, k, t)
        extra += line(a[0], a[1], b[0], b[1], stroke=mix(INK, CREAM, 0.6), sw=0.7)
    # reflet du bord de fond (la lumière vient du haut à gauche)
    a, b = P(0.03, 0.06, t), P(0.6, 0.06, t)
    extra += line(a[0], a[1], b[0], b[1], stroke=WHITE, sw=0.9, opacity=".55")
    g += vol(S, top, KRAFT_LIT, sw=1.6, dx=1.1, dy=1.0, t=0.2, extra=extra)
    if state >= 4:
        # nouée : une ficelle qui fait le tour, et le cachet de cire posé dessus
        a, b = P(0.66, 0, t), P(0.66, 1, t)
        c = F(0.66, 1, 1.0)
        g += path("M%s %s L%s %s L%s %s" % (N(a[0]), N(a[1]), N(b[0]), N(b[1]), N(c[0]), N(c[1])),
                  stroke=INK, sw=2.0) + path("M%s %s L%s %s L%s %s" % (N(a[0]), N(a[1]), N(b[0]), N(b[1]), N(c[0]), N(c[1])),
                                              stroke=STRING, sw=1.0)
        s = P(0.66, 0.56, t)
        drip = blob([(s[0] - 4.6, s[1] - 0.6), (s[0] - 2.2, s[1] - 3.6), (s[0] + 2.0, s[1] - 3.9), (s[0] + 4.8, s[1] - 0.9),
                     (s[0] + 4.0, s[1] + 2.9), (s[0] + 0.4, s[1] + 3.8), (s[0] - 3.6, s[1] + 2.8)])
        g += vol(S, drip, WAX, sw=1.3, dx=0.9, dy=0.9, t=0.26)
        g += ellipse(s[0] + 0.2, s[1], 2.3, 1.8, fill="none", stroke=shade(WAX, 0.35), sw=0.9)
        g += circle(s[0] - 1.6, s[1] - 1.9, 0.8, fill=WHITE, opacity=".7")
    return g


# ------------------------------------------------------------------ rendu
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


def grain(im, seed):
    """Grain de papier du décor (comme capsule.py) : un grain par pixel du jeu, posé sur la couleur seulement."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    rnd = random.Random(seed)

    def noise(nw, nh, sigma):
        a = sigma * math.sqrt(3.0)
        lut = [max(0, min(255, int(128.0 + (v - 127.5) / 127.5 * a + 0.5))) for v in range(256)]
        return Image.frombytes("L", (nw, nh), rnd.randbytes(nw * nh)).point(lut)

    fw, fh = (w + K - 1) // K, (h + K - 1) // K
    layers = ((noise(fw, fh, 7), 0.4 * K), (noise(fw // 5 + 2, fh // 5 + 2, 5), 2.0 * K), (noise(fw // 48 + 2, fh // 48 + 2, 4), 20.0 * K))
    rgb, a = im.convert("RGB"), im.getchannel("A")
    for nz, blur in layers:
        nz = nz.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(blur))
        rgb = ImageChops.overlay(rgb, Image.merge("RGB", (nz, nz, nz)))
    rgb = Image.composite(rgb, Image.new("RGB", (w, h), (0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
    rgb.putalpha(a)
    return rgb


def draw(state):
    S = Svg(W, H, bg="none")
    S.add(at(folder(S, state), ORIGIN[0] - FX, ORIGIN[1] - FY, SC))   # réduit d'un bloc, posé sur la pile, dans le cadre
    return rasterize(S.tostring(K))


def export():
    os.makedirs(OUT, exist_ok=True)
    out = []
    for state in range(5):
        im = grain(draw(state), 4040 + state)
        box = im.getchannel("A").getbbox()
        if box is None or box[0] <= 0 or box[1] <= 0 or box[2] >= W * K or box[3] >= H * K:
            sys.exit("chemise %d : le dessin sort de son cadre (%s)." % (state, box))
        top = FY + box[1] / float(K)
        im.save(os.path.join(OUT, "chemise_%d.png" % state), optimize=True)
        print("chemise_%d : %d × %d px (jeu %d × %d), dessin x %.1f..%.1f, y %.1f..%.1f du jeu" % (
            state, W * K, H * K, W, H, FX + box[0] / K, FX + box[2] / K, top, FY + box[3] / K))
        out.append(im)
    return out


def planche(images):
    """Planche de contrôle : les cinq états sur le bois du guichet, à la taille du jeu et en grand."""
    from PIL import Image
    tmp = os.environ.get("DESK404_TMP")
    if not tmp:
        sys.exit("chemise : --planche demande DESK404_TMP (un dossier hors du dépôt).")
    desk = tint(WOOD, 0.42)
    big_w, big_h = W * K * 2, H * K * 2
    sheet = Image.new("RGBA", (big_w + 40, (big_h + 20) * len(images) + 20), hex2rgb(PAPER) + (255,))
    for i, im in enumerate(images):
        one = Image.alpha_composite(Image.new("RGBA", im.size, hex2rgb(desk) + (255,)), im)
        sheet.paste(one.resize((big_w, big_h), Image.LANCZOS), (20, 20 + i * (big_h + 20)))
    out = os.path.join(tmp, "chemise_planche.png")
    sheet.convert("RGB").save(out)
    print("planche :", out)


if __name__ == "__main__":
    imgs = export()
    if "--planche" in sys.argv:
        planche(imgs)
