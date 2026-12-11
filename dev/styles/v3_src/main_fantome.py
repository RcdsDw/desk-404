# -*- coding: utf-8 -*-
"""Desk 404 · la main fantôme de la bande-annonce -> art/bande_annonce/main.png.

Une main de fantôme qui montre les gestes du jeu (bande-annonce d'une nouvelle partie, `Trailer`) : l'index tendu vers
le haut et un peu vers la gauche, les trois autres doigts repliés, le pouce le long du bord gauche. Blanc lilas très
pâle, ombre lilas en bas à droite, liseré de lumière en haut à gauche (lumière en haut à gauche, comme partout), un halo
blanc autour ; le poignet s'efface en lobes, comme l'ourlet des âmes. Cerne à l'encre.

Le bout de l'index est le point d'action : `Trailer.HAND_TIP` (pixels du jeu, dans l'image) doit valoir TIP ci-dessous.

Usage :
    python3 main_fantome.py              écrit art/bande_annonce/main.png
    python3 main_fantome.py --planche    écrit aussi une planche de contrôle dans DESK404_TMP (jamais dans le dépôt)

Rendu en mémoire par librsvg : aucune fenêtre. Grain de papier à graine fixe : deux exports donnent le même fichier.
"""
import math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *   # noqa: E402,F401

REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "bande_annonce")
K = 2                          # pixels d'image par pixel du jeu (DecorData.TEX_SCALE)
W, H = 108, 124                # cadre, en pixels du jeu
TIP = (30.0, 20.0)             # le bout de l'index dans le cadre : le point d'action
TILT = -22.0                   # l'index penche vers la gauche : la main vient d'en bas à droite
SW = 2.1                       # cerne à l'encre

GHOST = mix(WHITE, LILAC, 0.16)       # blanc lilas très pâle
SHADE = mix(LILAC, SHADOW, 0.25)      # l'ombre tire vers le violet-brun commun
LIGHT = WHITE


def rr(x, y, w, h, r):
    return rr_d(x, y, w, h, r)


# Repère local : le bout de l'index en (0, 0), l'index vers le haut (y vers le bas).
def base_d():
    """L'index, la paume et le poignet : une seule silhouette (un seul contour, sans arête intérieure)."""
    return ("M-6.6 6.6 A6.6 6.6 0 0 1 6.6 6.6 L6.6 30 L11.5 30 C17 30 21.5 34 21.5 40 L21.5 58 C21.5 61 20 62 18.5 63 "
            "L18.8 86 C14 91.5 10.5 85.5 6 90.5 C1.5 95.5 -2.5 86 -7.8 91 L-7.5 63 C-9 62 -9.5 60 -9.5 58 L-9.5 40 "
            "C-9.5 34 -8 31 -6.6 30 Z")


# Les trois doigts repliés, couchés en travers de la paume, du petit doigt (dessous) au majeur (devant).
FINGERS = [rr(2.0, 49.0, 18.0, 9.6, 4.8), rr(2.0, 39.4, 21.4, 11.2, 5.6), rr(2.0, 28.4, 23.6, 12.4, 6.2)]


def thumb_d():
    """Le pouce, posé le long du bord gauche de la paume, un peu écarté vers le haut."""
    return "M-9.6 60 C-14.5 55 -16.2 47 -14.6 41.5 C-13.4 37.6 -8.6 37.4 -7.6 41.4 C-6.8 44.8 -6.2 50 -3.2 55 Z"


def piece(S, d, shade_w=7.0, light_w=4.0, off=2.4):
    """Un morceau peint : blanc lilas, ombre en bas à droite, liseré de lumière en haut à gauche, cerne à l'encre."""
    cid = S.clip(d)
    g = path(d, fill=GHOST)
    inner = group(path(d, stroke=SHADE, sw=shade_w, opacity=".5", filter="url(#soft1)"), transform="translate(%s %s)" % (N(off), N(off * 0.8)))
    inner += group(path(d, stroke=LIGHT, sw=light_w, opacity=".95", filter="url(#soft1)"), transform="translate(%s %s)" % (N(-off * 0.7), N(-off * 0.7)))
    g += group(inner, clip_path="url(#%s)" % cid)   # (le rognage ne suit pas les décalages : groupe à part)
    return g + path(d, stroke=INK, sw=SW)


def hand(S):
    every = base_d() + " " + " ".join(FINGERS) + " " + thumb_d()
    g = ""
    # halo blanc : la main se détache sur le mur, le tapis et la colonne
    g += path(every, fill=WHITE, stroke=WHITE, sw=9, opacity=".55", filter="url(#soft6)")
    g += piece(S, base_d(), shade_w=9.0, light_w=5.0, off=3.0)
    for d in FINGERS:
        g += piece(S, d)
    g += piece(S, thumb_d(), shade_w=6.0, light_w=3.0, off=2.0)
    # l'ongle de l'index : un petit reflet
    g += ellipse(-1.6, 5.4, 2.0, 3.0, rot=-8, fill=WHITE, opacity=".85")
    # le poignet s'efface en descendant (comme l'ourlet des âmes)
    gm = S.lin(0, 60, 0, 94, [(0, "#fff", 1), (0.55, "#fff", 0.55), (1, "#fff", 0)])
    mk = S.uid("m")
    S.defs.append('<mask id="%s" maskUnits="userSpaceOnUse" x="-60" y="-40" width="160" height="180">'
                  '<rect x="-60" y="-40" width="160" height="180" fill="url(#%s)"/></mask>' % (mk, gm))
    return group(g, mask="url(#%s)" % mk)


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
    """Grain de papier du décor (comme capsule.grain) : un grain par pixel du jeu, posé sur la couleur seulement."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    rnd = random.Random(seed)

    def noise(nw, nh, sigma):
        a = sigma * math.sqrt(3.0)
        lut = [max(0, min(255, int(128.0 + (v - 127.5) / 127.5 * a + 0.5))) for v in range(256)]
        return Image.frombytes("L", (nw, nh), rnd.randbytes(nw * nh)).point(lut)

    fw, fh = (w + K - 1) // K, (h + K - 1) // K
    layers = ((noise(fw, fh, 6), 0.4 * K), (noise(fw // 5 + 2, fh // 5 + 2, 4), 2.0 * K))
    rgb, a = im.convert("RGB"), im.getchannel("A")
    for nz, blur in layers:
        nz = nz.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(blur))
        rgb = ImageChops.overlay(rgb, Image.merge("RGB", (nz, nz, nz)))
    rgb.putalpha(a)
    return rgb


def draw():
    S = Svg(W, H, bg="none")
    S.add(at(rot(hand(S), TILT, 0.0, 0.0), TIP[0], TIP[1]))
    return rasterize(S.tostring(K))


def export():
    os.makedirs(OUT, exist_ok=True)
    im = grain(draw(), 4041)
    box = im.getchannel("A").getbbox()
    if box is None or box[0] <= 0 or box[1] <= 0 or box[2] >= W * K or box[3] >= H * K:
        sys.exit("main fantôme : le dessin sort de son cadre (%s)." % (box,))
    im.save(os.path.join(OUT, "main.png"), optimize=True)
    print("main fantôme : %d × %d px (jeu %d × %d), bout de l'index en %s" % (W * K, H * K, W, H, TIP))
    return im


def planche(im):
    """Planche de contrôle : la main sur le mur, sur le tapis et sur la colonne, à la taille du jeu et en grand."""
    from PIL import Image, ImageDraw
    tmp = os.environ.get("DESK404_TMP")
    if not tmp:
        sys.exit("main fantôme : --planche demande DESK404_TMP (un dossier hors du dépôt).")
    tiles = []
    for bg in (WALL, "#5a4e4a", PAPER):
        t = Image.new("RGBA", im.size, hex2rgb(bg) + (255,))
        t = Image.alpha_composite(t, im)
        d = ImageDraw.Draw(t)
        x, y = TIP[0] * K, TIP[1] * K
        d.line((x - 6, y, x + 6, y), fill=(200, 40, 40, 255))
        d.line((x, y - 6, x, y + 6), fill=(200, 40, 40, 255))
        tiles.append(t)
    big = [t.resize((t.width * 2, t.height * 2), Image.LANCZOS) for t in tiles]
    small = [t.resize((t.width // K, t.height // K), Image.LANCZOS) for t in tiles]
    sheet = Image.new("RGBA", (sum(b.width for b in big) + 40 * 4, big[0].height + small[0].height + 60), hex2rgb(PAPER) + (255,))
    x = 20
    for b, s in zip(big, small):
        sheet.paste(b, (x, 20))
        sheet.paste(s, (x, 40 + b.height))
        x += b.width + 40
    out = os.path.join(tmp, "main_fantome_planche.png")
    sheet.convert("RGB").save(out)
    print("planche :", out)


if __name__ == "__main__":
    m = export()
    if "--planche" in sys.argv:
        planche(m)
