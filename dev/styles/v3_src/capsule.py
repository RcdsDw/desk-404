# -*- coding: utf-8 -*-
"""Desk 404 · la capsule de remerciement (étage Tubes) -> art/capsule/capsule.png et art/capsule/ombre.png.

Une cartouche de tube pneumatique couchée sur le guichet : deux embouts de laiton bombés, une bague de feutre à chaque
jonction, et entre les deux un cylindre de verre où l'on voit un papier roulé. Rien d'écrit dessus. Lumière en haut à
gauche. Dossier à part : export_decor.py efface de art/decor/ toute image qu'il n'a pas produite.

Le jeu la fait tomber du tuyau du plafond : l'ombre au sol est donc une image à part (même cadre que la capsule), qu'il
ne montre qu'une fois la capsule posée. Les deux images ont la même taille ; leur milieu est le milieu de la zone de clic
de la capsule (`CapsuleTray.SLOTS` : jusqu'à trois capsules attendent en rang au bord du guichet).

Usage :
    python3 capsule.py              écrit les deux images dans art/capsule/
    python3 capsule.py --planche    écrit aussi une planche de contrôle dans DESK404_TMP (jamais dans le dépôt)

Rendu en mémoire par librsvg : aucune fenêtre. Grain de papier à graine fixe : deux exports donnent les mêmes fichiers.
"""
import math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *   # noqa: E402,F401

REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "capsule")
K = 2                          # pixels d'image par pixel du jeu (DecorData.TEX_SCALE)
SCALE = 1.5                    # 11 déc. 2026 : une fois et demie le dessin d'origine (38 × 17 px du jeu, on la ratait)
W, H = 84, 51                  # cadre commun des deux images, en pixels du jeu
CX, CY = 42.0, 22.5            # milieu de la capsule dans le cadre
TILT = -4.0                    # couchée un peu de travers, comme posée à la main
# Les mesures ci-dessous sont celles du dessin d'origine : `draw` agrandit le tout de SCALE, traits compris.

BRASS = OCRE
FELT = BRICK
GLASS = tint(TEAL, 0.5)        # le verre des objets (bouteille) : sarcelle pâle, en transparence
ROLL = CREAM

X_GLASS = 9.0                  # demi-longueur du verre
R_GLASS = 5.6                  # rayon du verre, un peu en retrait des embouts
RING_W = 2.6                   # bague de feutre, à cheval sur la jonction du verre et du laiton
L_CAP = 7.6                    # longueur d'un embout de laiton (dôme compris), au-delà de la bague
R_CAP = 6.4                    # rayon des embouts
DOME = 3.4                     # longueur du dôme


def cap_d(side):
    """Embout de laiton : un court cylindre fermé par un dôme. side = -1 (gauche) ou 1 (droite)."""
    x0 = side * X_GLASS
    x1 = side * (X_GLASS + RING_W / 2 + L_CAP - DOME)   # début du dôme
    tip = side * (X_GLASS + RING_W / 2 + L_CAP)
    sweep = 0 if side < 0 else 1
    return "M%s %s L%s %s A%s %s 0 0 %d %s %s L%s %s Z" % (
        N(x0), N(-R_CAP), N(x1), N(-R_CAP), N(abs(tip - x1)), N(R_CAP), sweep, N(x1), N(R_CAP), N(x0), N(R_CAP))


def capsule(S):
    """La capsule seule, (0, 0) en son milieu."""
    g = ""
    # le verre : sa paroi du fond (teintée), le papier roulé dedans, sa paroi de devant (à peine teintée), son cerne
    glass = rr_d(-X_GLASS - 1.0, -R_GLASS, 2 * X_GLASS + 2.0, 2 * R_GLASS, 1.4)
    g += path(glass, fill=GLASS, opacity=".5")
    g += path("M%s %s L%s %s" % (N(-X_GLASS), N(R_GLASS - 1.3), N(X_GLASS), N(R_GLASS - 1.3)), stroke=shade(GLASS, 0.3), sw=1.6, opacity=".5")
    edge = path("M%s 1.0 C-3 0.1 3 1.6 %s 0.4" % (N(-X_GLASS + 0.5), N(X_GLASS - 0.5)), stroke=shade(ROLL, 0.42), sw=1.0)
    roll = rr_d(-X_GLASS + 0.2, -3.4, 2 * X_GLASS - 0.4, 6.8, 2.4)
    g += vol(S, roll, ROLL, out=shade(ROLL, 0.5), sw=0.9, dx=0.5, dy=1.3, t=0.18, extra=edge)
    g += path(glass, fill=GLASS, opacity=".14") + path(glass, stroke=INK, sw=1.7)
    g += path("M%s -3.7 L%s -3.7" % (N(-X_GLASS + 0.6), N(X_GLASS - 2.4)), stroke=WHITE, sw=1.5, opacity=".9")
    g += path("M%s 3.8 L%s 3.8" % (N(X_GLASS - 5.0), N(X_GLASS - 1.4)), stroke=WHITE, sw=0.9, opacity=".6")
    # les embouts de laiton, leur reflet, puis la bague de feutre qui cache la jonction
    for side in (-1, 1):
        g += vol(S, cap_d(side), BRASS, sw=1.8, dx=0.9, dy=2.0, t=0.24)
        hx0, hx1 = sorted((side * (X_GLASS + RING_W / 2 + 1.0), side * (X_GLASS + RING_W / 2 + L_CAP - 1.6)))
        g += path("M%s -4.0 L%s -4.0" % (N(hx0), N(hx1)), stroke=WHITE, sw=1.3, opacity=".8")
        fx = side * X_GLASS
        felt = rr_d(fx - RING_W / 2, -R_CAP - 0.6, RING_W, 2 * R_CAP + 1.2, 1.0)
        g += vol(S, felt, FELT, sw=1.4, dx=0.4, dy=1.5, t=0.22)
    return rot(g, TILT, 0.0, 0.0)


def ground_shadow(S):
    """Son ombre sur le plateau, décalée vers la droite (lumière en haut à gauche)."""
    return ellipse(2.5, R_CAP + 1.4, X_GLASS + RING_W / 2 + L_CAP + 0.5, 2.6, fill=SHADOW, opacity=".30", filter="url(#soft3)")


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
    """Grain de papier du décor (comme export_decor.grain) : un grain par pixel du jeu, posé sur la couleur seulement."""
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


def draw(fn):
    S = Svg(W, H, bg="none")
    S.add(at(fn(S), CX, CY, s=SCALE))
    return rasterize(S.tostring(K))


def export():
    os.makedirs(OUT, exist_ok=True)
    cap = grain(draw(capsule), 7301)
    box = cap.getchannel("A").getbbox()
    if box is None or box[0] <= 0 or box[1] <= 0 or box[2] >= W * K or box[3] >= H * K:
        sys.exit("capsule : le dessin sort de son cadre.")
    shadow = draw(ground_shadow)       # pas de grain : un flou n'en a pas besoin
    cap.save(os.path.join(OUT, "capsule.png"), optimize=True)
    shadow.save(os.path.join(OUT, "ombre.png"), optimize=True)
    print("capsule : %d × %d px (jeu %d × %d), dessin %d × %d px du jeu" % (
        W * K, H * K, W, H, (box[2] - box[0]) // K, (box[3] - box[1]) // K))
    return cap, shadow


def planche(cap, shadow):
    """Planche de contrôle : la capsule sur le bois du guichet, à la taille du jeu et en grand."""
    from PIL import Image
    tmp = os.environ.get("DESK404_TMP")
    if not tmp:
        sys.exit("capsule : --planche demande DESK404_TMP (un dossier hors du dépôt).")
    desk = tint(WOOD, 0.42)
    one = Image.new("RGBA", cap.size, hex2rgb(desk) + (255,))
    one = Image.alpha_composite(Image.alpha_composite(one, shadow), cap)
    big = one.resize((one.width * 3, one.height * 3), Image.LANCZOS)
    small = one.resize((one.width // K, one.height // K), Image.LANCZOS)
    sheet = Image.new("RGBA", (big.width + small.width + 60, big.height + 40), hex2rgb(PAPER) + (255,))
    sheet.paste(big, (20, 20))
    sheet.paste(small, (big.width + 40, 20 + big.height // 2 - small.height // 2))
    out = os.path.join(tmp, "capsule_planche.png")
    sheet.convert("RGB").save(out)
    print("planche :", out)


if __name__ == "__main__":
    c, s = export()
    if "--planche" in sys.argv:
        planche(c, s)
