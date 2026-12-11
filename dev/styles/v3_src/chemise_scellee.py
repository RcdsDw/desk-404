# -*- coding: utf-8 -*-
"""Desk 404 · les dossiers scellés du classeur -> art/dossiers/chemise_0.png, chemise_1.png, chemise_2.png.

Un dossier prioritaire pas encore restauré est une chemise de papier kraft, fermée par une ficelle et un cachet de cire
prune frappé « 404 » (le sceau du bureau). Rien sur la chemise ne dit l'objet du dossier : les quinze chemises se
ressemblent, seules changent la place de l'onglet (à gauche, au milieu, à droite, comme dans un vrai tiroir), la ficelle
et l'angle du cachet. Quelques feuilles dépassent à peine en haut : il y a quelque chose dedans, on ne sait pas quoi.

Le jeu écrit par-dessus le numéro du dossier et la note « À rendre à l'Atelier » (DossiersView), dans les zones
TEXT_ZONES : le kraft y reste uni, sans fibre sombre. L'encre de ces mots (DossiersView.kraft_ink) y est mesurée par
dev/a11y_test sur les pixels mêmes de ces images.

Cadre : la fiche du classeur, 148 × 170 px du jeu (DossiersView._card_rect), image au double. Lumière en haut à gauche,
ombre violette portée. Cire prune (lilas soutenu mêlé de brique, assombri) : ni le rouge des tampons, ni le sceau rond
festonné à rubans de la monnaie (Sceaux d'Éternité).

Usage :
    python3 chemise_scellee.py              écrit les trois images dans art/dossiers/
    python3 chemise_scellee.py --planche    écrit aussi une planche de contrôle dans DESK404_TMP (jamais dans le dépôt)

Rendu en mémoire par librsvg : aucune fenêtre. Grain et fibres à graine fixe : deux exports donnent les mêmes fichiers.
"""
import math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *   # noqa: E402,F401

REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "dossiers")
K = 2                            # pixels d'image par pixel du jeu
W, H = 148, 170                  # une fiche du classeur
KRAFT = "#d8b793"                # Sketch.WOOD_LIGHT : le kraft
KRAFT_BACK = shade(KRAFT, 0.16)  # le dos de la chemise, derrière
TWINE = mix(CREAM, WOOD, 0.36)   # ficelle de coton écru
TWIST = mix(TWINE, WOOD_D, 0.55) # la torsion de la ficelle
WAX = shade(mix("#7f7698", BRICK, 0.3), 0.3)   # cire prune : ACCENT mêlé de brique, assombri
X0, X1 = 3.0, 139.0              # le devant de la chemise ; le dos dépasse de 2 px à droite
TOP_BACK, TOP_FRONT, BOTTOM = 8.0, 13.0, 160.0
TAB_W, TAB_H = 46.0, 6.0         # l'onglet, sur le dos
# zones où le jeu écrit (x, y, largeur, hauteur, repère de la fiche) : numéro tapé en haut (ligne de base 27), note au
# crayon en bas (ligne de base 151) ; voir DossiersView._draw_card
TEXT_ZONES = ((10.0, 14.0, 124.0, 18.0), (10.0, 132.0, 124.0, 26.0))
SEAL_R = 19.0                    # rayon de la goutte de cire
# une chemise par place d'onglet : (x de l'onglet, hauteur de la ficelle, décalage du cachet, angle du cachet, graine)
VARIANTS = (
    (12.0, 95.0, -1.0, -9.0, 11),
    (50.0, 93.0, 2.0, 7.0, 23),
    (84.0, 96.0, 0.0, -3.0, 37),
)


def back_d(tab_x):
    """Le dos de la chemise et son onglet, d'un seul tenant."""
    x0, x1, y0, y1 = X0 + 1.0, X1 + 2.0, TOP_BACK, BOTTOM - 1.0
    t0, t1, yt = tab_x, tab_x + TAB_W, TOP_BACK - TAB_H
    return " ".join([
        "M%s %s" % (N(x0), N(y0 + 4)),
        "Q%s %s %s %s" % (N(x0), N(y0), N(x0 + 4), N(y0)),
        "L%s %s" % (N(t0), N(y0)),
        "C%s %s %s %s %s %s" % (N(t0 + 2.5), N(y0), N(t0 + 2.5), N(yt), N(t0 + 6.5), N(yt)),
        "L%s %s" % (N(t1 - 6.5), N(yt)),
        "C%s %s %s %s %s %s" % (N(t1 - 2.5), N(yt), N(t1 - 2.5), N(y0), N(t1), N(y0)),
        "L%s %s" % (N(x1 - 4), N(y0)),
        "Q%s %s %s %s" % (N(x1), N(y0), N(x1), N(y0 + 4)),
        "L%s %s" % (N(x1), N(y1 - 4)),
        "Q%s %s %s %s" % (N(x1), N(y1), N(x1 - 4), N(y1)),
        "L%s %s" % (N(x0 + 4), N(y1)),
        "Q%s %s %s %s Z" % (N(x0), N(y1), N(x0), N(y1 - 4)),
    ])


def front_d():
    return rr_d(X0, TOP_FRONT, X1 - X0, BOTTOM - TOP_FRONT, 4.0)


def in_text(x, y, pad=2.0):
    return any(zx - pad <= x <= zx + zw + pad and zy - pad <= y <= zy + zh + pad for zx, zy, zw, zh in TEXT_ZONES)


def fibers(rnd):
    """Fibres du kraft : de courts traits plus sombres ou plus clairs, jamais sombres là où le jeu écrit."""
    g = ""
    for _ in range(120):
        x, y = rnd.uniform(X0 + 2, X1 - 2), rnd.uniform(TOP_FRONT + 2, BOTTOM - 2)
        a = math.radians(rnd.uniform(0, 180))
        ln = rnd.uniform(1.6, 5.0)
        dark = rnd.random() < 0.55 and not in_text(x, y)
        col = shade(KRAFT, 0.32) if dark else tint(KRAFT, 0.45)
        g += line(x, y, x + math.cos(a) * ln, y + math.sin(a) * ln, stroke=col, sw=0.55, opacity=N(rnd.uniform(0.25, 0.5)))
    # quelques taches de fibres plus grosses, loin des mots
    for _ in range(9):
        x, y = rnd.uniform(X0 + 6, X1 - 6), rnd.uniform(TOP_FRONT + 6, BOTTOM - 6)
        if not in_text(x, y, 6.0):
            g += ellipse(x, y, rnd.uniform(0.6, 1.3), rnd.uniform(0.4, 0.8), rot=rnd.uniform(0, 180), fill=shade(KRAFT, 0.3), opacity=".35")
    return g


def twine_d(y):
    return "M%s %s C%s %s %s %s %s %s" % (N(X0 - 0.5), N(y - 1.0), N(X0 + 42), N(y + 1.2), N(X1 - 42), N(y + 2.0), N(X1 + 0.5), N(y + 0.6))


def cord(d, sw=2.6):
    """Ficelle torsadée : cerne, fil écru, torsion en petits traits sombres."""
    return (path(d, stroke=INK, sw=sw + 1.4) + path(d, stroke=TWINE, sw=sw)
            + path(d, stroke=TWIST, sw=sw, stroke_dasharray="0.8 2.1"))


def ends(sx, sy):
    """Les deux bouts de ficelle qui sortent sous le cachet, effilochés."""
    g = ""
    for (x0, y0), (c1, c2), (x1, y1) in (((sx - 3, sy + 4), ((-4, 15), (-11, 21)), (sx - 13, sy + 30)),
                                         ((sx + 3, sy + 4), ((5, 13), (4, 21)), (sx + 10, sy + 28))):
        d = "M%s %s C%s %s %s %s %s %s" % (N(x0), N(y0), N(x0 + c1[0]), N(y0 + c1[1]), N(x0 + c2[0]), N(y0 + c2[1]), N(x1), N(y1))
        g += cord(d, 2.1)
        for k in (-1, 0, 1):
            g += line(x1, y1, x1 + k * 1.6, y1 + 3.2, stroke=TWINE, sw=0.8)
    return g


def seal(S, sx, sy, ang, rnd):
    """Le cachet de cire : une goutte écrasée aux bords irréguliers, l'empreinte ronde du sceau un peu en creux, « 404 »
    en relief (reflet en haut à gauche, ombre en bas à droite), un éclat de lumière sur la cire."""
    n = 18
    drips = set(rnd.sample(range(n), 3))
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        r = SEAL_R * (1 + rnd.uniform(-0.05, 0.06)) + (rnd.uniform(2.0, 3.6) if i in drips else 0.0)
        pts.append((sx + r * math.cos(a), sy + r * math.sin(a)))
    d = blob(pts)
    ri = SEAL_R * 0.68                 # l'empreinte du sceau
    g = path(d, fill=SHADOW, opacity=".32", filter="url(#soft1)", transform="translate(1.5 2.2)")   # épaisseur de la cire
    g += vol(S, d, WAX, sw=2.1, dx=2.6, dy=2.6, t=0.3)
    g += circle(sx, sy, ri, fill=shade(WAX, 0.1), stroke=shade(WAX, 0.48), sw=1.4)
    # creux de l'empreinte : la paroi en haut à gauche est dans l'ombre, celle d'en bas à droite prend la lumière
    g += path(spline(arc_pts(sx, sy, ri - 1.3, ri - 1.3, 160, 290, 8)), stroke=shade(WAX, 0.4), sw=1.5)
    g += path(spline(arc_pts(sx, sy, ri - 1.3, ri - 1.3, -20, 110, 8)), stroke=tint(WAX, 0.32), sw=1.2)
    fs, base = SEAL_R * 0.57, sy + SEAL_R * 0.2
    emb = (text(sx - 0.5, base - 0.5, "404", fs, "Special Elite", fill=tint(WAX, 0.4), anchor="middle")
           + text(sx + 0.55, base + 0.55, "404", fs, "Special Elite", fill=shade(WAX, 0.55), anchor="middle")
           + text(sx, base, "404", fs, "Special Elite", fill=WAX, anchor="middle"))
    g += rot(emb, ang, sx, sy)
    g += ellipse(sx - SEAL_R * 0.58, sy - SEAL_R * 0.64, 3.6, 1.6, rot=-40, fill=WHITE, opacity=".45")   # éclat de la cire
    return g


def chemise(S, tab_x, ty, sdx, ang, seed):
    rnd = random.Random(seed)
    sx, sy = (X0 + X1) / 2 + sdx, ty + 1.2
    g = ""
    # ombre violette portée sous toute la chemise
    g += path(back_d(tab_x) + " " + front_d(), fill=SHADOW, opacity=".26", filter="url(#soft2)", transform="translate(2 3)")
    # le dos et son onglet
    g += vol(S, back_d(tab_x), KRAFT_BACK, sw=1.6, dx=2.0, dy=2.0, t=0.14)
    # les feuilles du dossier dépassent à peine en haut, entre le dos et le devant
    g += path("M%s %s C%s %s %s %s %s %s" % (N(X0 + 6), N(TOP_FRONT - 2.6), N(X0 + 50), N(TOP_FRONT - 3.2), N(X1 - 50), N(TOP_FRONT - 2.4), N(X1 - 8), N(TOP_FRONT - 2.9)),
              stroke=shade(CREAM, 0.3), sw=2.2)
    g += path("M%s %s C%s %s %s %s %s %s" % (N(X0 + 6), N(TOP_FRONT - 2.6), N(X0 + 50), N(TOP_FRONT - 3.2), N(X1 - 50), N(TOP_FRONT - 2.4), N(X1 - 8), N(TOP_FRONT - 2.9)),
              stroke=CREAM, sw=1.2)
    # le devant : kraft, pli du dos à gauche, fibres, filet imprimé sous le numéro
    spine = rect(X0, TOP_FRONT, 5.0, BOTTOM - TOP_FRONT, fill=tint(KRAFT, 0.3), opacity=".5")
    spine += line(X0 + 5.5, TOP_FRONT + 2, X0 + 5.5, BOTTOM - 2, stroke=shade(KRAFT, 0.3), sw=0.8, opacity=".55")
    rule = line(22, 33.5, 120, 33.5, stroke=shade(KRAFT, 0.42), sw=0.9, opacity=".7")
    g += vol(S, front_d(), KRAFT, sw=2.0, dx=3.0, dy=3.0, t=0.13, extra=spine + fibers(rnd) + rule)
    # la ficelle, ses bouts, le cachet
    g += cord(twine_d(ty))
    g += ends(sx, sy)
    g += seal(S, sx, sy, ang, rnd)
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
    """Grain de papier (comme capsule.grain) : un grain par pixel du jeu, posé sur la couleur seulement."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    rnd = random.Random(seed)

    def noise(nw, nh, sigma):
        a = sigma * math.sqrt(3.0)
        lut = [max(0, min(255, int(128.0 + (v - 127.5) / 127.5 * a + 0.5))) for v in range(256)]
        return Image.frombytes("L", (nw, nh), rnd.randbytes(nw * nh)).point(lut)

    fw, fh = (w + K - 1) // K, (h + K - 1) // K
    layers = ((noise(fw, fh, 6), 0.4 * K), (noise(fw // 5 + 2, fh // 5 + 2, 4), 2.0 * K), (noise(fw // 48 + 2, fh // 48 + 2, 4), 20.0 * K))
    rgb, a = im.convert("RGB"), im.getchannel("A")
    for nz, blur in layers:
        nz = nz.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(blur))
        rgb = ImageChops.overlay(rgb, Image.merge("RGB", (nz, nz, nz)))
    rgb = Image.composite(rgb, Image.new("RGB", (w, h), (0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
    rgb.putalpha(a)
    return rgb


def draw(v):
    S = Svg(W, H, bg="none")
    S.defs.append('<filter id="soft2" x="-10%" y="-10%" width="120%" height="120%"><feGaussianBlur stdDeviation="1.6"/></filter>')
    S.add(chemise(S, *VARIANTS[v]))
    return grain(rasterize(S.tostring(K)), 9100 + VARIANTS[v][4])


def export():
    os.makedirs(OUT, exist_ok=True)
    made = []
    for v in range(len(VARIANTS)):
        im = draw(v)
        a = im.getchannel("A")
        w, h = im.size
        edge = max(max(a.crop((0, 0, w, 1)).getdata()), max(a.crop((0, h - 1, w, h)).getdata()),
                   max(a.crop((0, 0, 1, h)).getdata()), max(a.crop((w - 1, 0, w, h)).getdata()))
        if edge > 24:
            sys.exit("chemise_scellee : la chemise %d touche le bord de son cadre (alpha %d)." % (v, edge))
        name = "chemise_%d.png" % v
        im.save(os.path.join(OUT, name), optimize=True)
        made.append(im)
        print("%s : %d × %d px (fiche %d × %d)" % (name, w, h, W, H))
    return made


def planche(made):
    """Planche de contrôle : les trois chemises sur le papier du classeur, à la taille du jeu et au double."""
    from PIL import Image
    tmp = os.environ.get("DESK404_TMP")
    if not tmp:
        sys.exit("chemise_scellee : --planche demande DESK404_TMP (un dossier hors du dépôt).")
    bg = hex2rgb(CREAM) + (255,)
    sheet = Image.new("RGBA", (40 + 3 * (W * K + 20), 60 + H * K + 40 + H), hex2rgb(PAPER) + (255,))
    for v, im in enumerate(made):
        big = Image.alpha_composite(Image.new("RGBA", im.size, bg), im)
        sheet.paste(big, (20 + v * (W * K + 20), 20))
        small = big.resize((W, H), Image.LANCZOS)
        sheet.paste(small, (20 + v * (W + 12), 40 + H * K))
    out = os.path.join(tmp, "chemises_planche.png")
    sheet.convert("RGB").save(out)
    print("planche :", out)


if __name__ == "__main__":
    m = export()
    if "--planche" in sys.argv:
        planche(m)
