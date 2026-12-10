# -*- coding: utf-8 -*-
"""Desk 404 · petites images du soir pour les mini-jeux de réparation de l'Atelier (style V3) -> images du jeu.
Même main que export_atelier_outils.py : même trait, mêmes volumes, même grain. Rendu librsvg en mémoire : aucune
fenêtre, Godot n'est pas lancé.

Usage :
    python3 export_atelier_soir.py <dossier_sortie>             écrit les PNG et pivots.json
    python3 export_atelier_soir.py <dossier_sortie> --planche   écrit aussi _planche.png (bois moyen et papier)

Sorties, au double de la taille logique (1 unité de dessin = 1 px d'image = 0,5 px du jeu), fond transparent, sans
ombre portée (le jeu la dessine), rognées au plus juste (2 px de marge, sur des pixels pairs) ou dans un cadre fixe
centré sur le pivot (le pli). Le grain de papier est posé sur la couleur seulement, avec une graine fixe par image :
deux exports successifs donnent les mêmes fichiers.
pivots.json : {"nom": {"w": largeur, "h": hauteur, "pivot": [x, y]}} en px d'image.
Lumière en haut à gauche, comme les objets trouvés.
"""
import json, math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *            # noqa: E402,F401

TEX = 2.0            # px d'image par px logique
CW, CH = 560, 560    # toile de rendu (rognée ensuite)
OX, OY = 280, 280    # origine du dessin dans la toile : le pivot de chaque pièce
PAD = 2              # marge autour du rognage, en px d'image
GRAINE = 5290

OS = "#f7f1e2"                                           # l'os de la main du joueur : crème, jamais blanc pur
BORDEAUX = mix(mix(BRICK, SHADOW, 0.36), CREAM, 0.10)    # toile bordeaux poussiéreuse
TISSU = mix(mix(BLUE, SLATE, 0.30), CREAM, 0.25)         # manche bleu-gris passé


# ------------------------------------------------------------------ petites aides
def hl(d, sw=3.0, op=0.7):
    return path(d, stroke=WHITE, sw=sw, opacity=N(op))


def ech(g, s):
    """Met un dessin à l'échelle autour de son pivot."""
    return group(g, transform="scale(%.3f)" % s)


# ------------------------------------------------------------------ le dictionnaire
def o_dictionnaire(S):
    """Gros vieux dictionnaire, vu de dessus en léger trois-quarts : la couverture de toile, le dos sombre à gauche
    avec ses trois nerfs, l'épaisseur des pages en bas et à droite, un ruban marque-page. Pivot : centre de la couverture."""
    couv, dos = BORDEAUX, shade(BORDEAUX, 0.30)
    flanc = shade(couv, 0.36)                          # tranche des cartons, bout du dos
    T = (30.0, 50.0)                                   # l'épaisseur du livre, à l'écran
    x0, y0, x1, y1 = -126.0, -81.0, 126.0, 81.0        # le plat du dessus
    xd = x0 + 36.0                                     # la charnière : limite du dos et du plat
    d_couv = rr_d(x0, y0, x1 - x0, y1 - y0, 8)

    def tr(k):
        return "translate(%s %s)" % (N(T[0] * k), N(T[1] * k))

    def Q(x, y, k):
        return (x + T[0] * k, y + T[1] * k)

    def bloc(k_a, k_b):
        n = max(2, int(round((k_b - k_a) * T[1])))
        ks = [k_a + (k_b - k_a) * i / float(n) for i in range(n + 1)]
        return ("".join(path(d_couv, fill=INK, stroke=INK, sw=5.6, transform=tr(k)) for k in ks)
                + "".join(path(d_couv, fill=flanc, transform=tr(k)) for k in ks))

    k0, k1 = 0.11, 0.89                                # sous le carton du dessus, sur le carton du dessous
    g = bloc(0.0, 1.0)
    g += path(d_couv, stroke=INK, sw=1.6, opacity=".8", transform=tr(k1))
    g += path(d_couv, fill=tint(flanc, 0.12), opacity=".5", transform=tr(k1))
    # le bloc des pages, en retrait des cartons
    xp0, xp1, yp0, yp1 = x0 + 19.0, x1 - 7.0, y0 + 7.0, y1 - 7.0
    papier = mix(CREAM, WOOD, 0.16)
    bas = poly([Q(xp0, yp1, k0), Q(xp1, yp1, k0), Q(xp1, yp1, k1), Q(xp0, yp1, k1)])
    droite = poly([Q(xp1, yp0, k0), Q(xp1, yp1, k0), Q(xp1, yp1, k1), Q(xp1, yp0, k1)])
    g += path(bas, fill=papier, stroke=INK, sw=2.0) + path(droite, fill=shade(papier, 0.13), stroke=INK, sw=2.0)
    feuilles = ""
    for i, k in enumerate((0.21, 0.29, 0.36, 0.45, 0.52, 0.61, 0.68, 0.76, 0.82)):
        a, b, c = Q(xp0 + 2, yp1, k), Q(xp1, yp1, k), Q(xp1, yp0 + 2, k)
        feuilles += path("M%s L%s L%s" % (pt(a), pt(b), pt(c)), stroke=mix(papier, WOOD_D, 0.7), sw=1.0 + 0.3 * (i % 2),
                         opacity=".5" if i % 3 else ".75")
    a, b, c = Q(xp0, y1, k0), Q(x1, y1, k0), Q(x1, yp0, k0)
    sous = path("M%s L%s L%s" % (pt(a), pt(b), pt(c)), stroke=SHADOW, sw=13, opacity=".3", filter="url(#soft3)")
    g += group(feuilles + sous, clip_path="url(#%s)" % S.clip(bas + " " + droite))
    g += path("M%s L%s" % (pt(Q(xp1, yp1, k0)), pt(Q(xp1, yp1, k1))), stroke=INK, sw=1.6, opacity=".7")
    # le ruban marque-page : il sort d'entre les pages et pend sous le livre
    ruban = mix(OCRE, WOOD, 0.28)
    rd = "M60.5 100 Q61 124 63.5 144 L69 137.5 L75.5 143 Q73 123 72 100 Z"
    pli = path("M59 123 L76 126", stroke=shade(ruban, 0.4), sw=1.4, opacity=".55")
    g += vol(S, rd, ruban, sw=2.2, dx=2.4, dy=1.0, t=0.26, extra=pli)
    # le carton du dessus et son plat de toile
    g += bloc(0.0, k0)
    hd = y1 - y0
    motifs = rect(x0 - 6, y0 - 6, xd - x0 + 6, hd + 12, fill=dos)
    motifs += ellipse(x1 - 26, y1 - 18, 30, 15, fill=tint(couv, 0.35), opacity=".3", filter="url(#soft6)")
    motifs += ellipse(xd + 30, y0 + 16, 26, 12, fill=tint(couv, 0.35), opacity=".26", filter="url(#soft6)")
    motifs += line(xd, y0 - 4, xd, y1 + 4, stroke=shade(dos, 0.36), sw=2.6, opacity=".85")
    motifs += line(xd + 2.6, y0 - 4, xd + 2.6, y1 + 4, stroke=tint(couv, 0.4), sw=1.4, opacity=".5")
    for y in (-50.0, 0.0, 50.0):                       # les nerfs du dos
        motifs += rect(x0 - 6, y - 5, xd - x0 + 4, 10, fill=tint(dos, 0.3))
        motifs += line(x0 - 4, y + 6, xd - 2.5, y + 6, stroke=shade(dos, 0.5), sw=2.4, opacity=".9")
        motifs += line(x0 + 4, y - 3.6, xd - 5, y - 3.6, stroke=WHITE, sw=1.6, opacity=".4")
    cadre = rr_d(xd + 12, y0 + 11, x1 - xd - 24, hd - 22, 5)
    motifs += path(cadre, stroke=shade(couv, 0.34), sw=1.9, opacity=".62")
    motifs += path(cadre, stroke=tint(couv, 0.45), sw=1.2, opacity=".42", transform="translate(-1.1 -1.3)")
    g += vol(S, d_couv, couv, sw=2.8, dx=6, dy=5, t=0.22, extra=motifs)
    # l'étiquette crème et ses deux traits de crayon
    ex, ey, ew, eh = -32.0, -54.0, 102.0, 50.0
    g += rect(ex + 2, ey + 3, ew, eh, r=4, fill=SHADOW, opacity=".28", filter="url(#soft1)")
    g += rect(ex, ey, ew, eh, r=4, fill=CREAM, stroke=INK, sw=2.2)
    g += rect(ex + 5, ey + 5, ew - 10, eh - 10, r=2, stroke=mix(BRICK, CREAM, 0.25), sw=1.3, opacity=".6")
    g += path("M-16 -34.5 Q18 -37.5 54 -34", stroke=INK, sw=2.6, opacity=".62")
    g += path("M-6 -21 Q20 -23 42 -20.5", stroke=INK, sw=1.9, opacity=".5")
    return g, {}


# ------------------------------------------------------------------ la main à plat
def o_main_plate(S, manche=True):
    """La main du joueur (os crème, comme main_appuie) posée à plat, vue de dessus, doigts presque joints, qui pointe
    en haut à gauche ; l'avant-bras part en bas à droite, dans un bout de manche si manche est vrai.
    Pivot : le centre de la paume."""
    ang = -30.0

    def R(p):
        return rot_pt(p, ang)

    def os_d(a, b, w, k=0.91):
        """Un os court et rond de a vers b (repère de la main dressée), à peine cintré au milieu."""
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        ux, uy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        h = w / 2.0
        e = min(0.72 * h, 0.3 * L)
        sn = [(e, -h), (L / 2.0, -h * k), (L - e, -h), (L - 0.1 * h, -0.62 * h), (L, 0), (L - 0.1 * h, 0.62 * h),
              (L - e, h), (L / 2.0, h * k), (e, h), (0.1 * h, 0.62 * h), (0, 0), (0.1 * h, -0.62 * h)]
        return blob([R((a[0] + ux * s - uy * n, a[1] + uy * s + ux * n)) for s, n in sn])

    def os(a, b, w, k=0.91):
        return vol(S, os_d(a, b, w, k), OS, sw=2.6, dx=3.0, dy=3.4, t=0.26)

    def doigt(base, lean, longueurs, w):
        dx, dy = math.sin(math.radians(lean)), -math.cos(math.radians(lean))
        s, a = "", base
        for i, l in enumerate(longueurs):
            b = (a[0] + dx * l, a[1] + dy * l)
            s += os(a, b, w - 0.7 * i)
            a = b
        return s

    g = ""
    # l'avant-bras : deux os côte à côte
    g += os((-10.5, 30.0), (-10.5, 88.0), 16.0, 0.84) + os((10.0, 30.0), (10.0, 88.0), 14.0, 0.84)
    if manche:
        corps = blob([R(p) for p in [(-29, 64), (0, 61), (29, 64), (31, 78), (31, 89), (25, 92), (0, 93), (-25, 92),
                                     (-31, 89), (-31, 78)]])
        g += vol(S, corps, TISSU, sw=2.6, dx=4, dy=4, t=0.24)
        poignet = blob([R(p) for p in [(-32, 53), (-28, 49.5), (0, 48), (28, 49.5), (32, 53), (33, 62), (32, 68),
                                       (28, 70.5), (0, 71.5), (-28, 70.5), (-32, 68), (-33, 62)]])
        g += vol(S, poignet, tint(TISSU, 0.3), sw=2.6, dx=4, dy=4, t=0.22)
        bx, by = R((-19.0, 60.0))
        g += circle(bx, by, 3.4, fill=CREAM, stroke=INK, sw=1.5)
    # le pouce, glissé sous le bord de la paume
    pouce = [(-20.0, 22.0), (-38.0, 6.0), (-47.5, -14.0), (-50.5, -32.0)]
    for i in range(3):
        g += os(pouce[i], pouce[i + 1], 17.0 - 1.0 * i)
    # la paume : un seul galet rond
    paume = blob([R(p) for p in [(-33, -17), (-26, -29), (0, -32), (26, -28), (33, -13), (31, 10), (25, 29), (10, 36),
                                 (-10, 36), (-24, 30), (-31, 12)]])
    g += vol(S, paume, OS, sw=2.6, dx=4.5, dy=5.0, t=0.26)
    # les quatre doigts, de l'index à l'auriculaire
    g += doigt((24.5, -18.0), 7.0, (23.0, 17.0, 14.0), 14.0)
    g += doigt((-25.0, -20.0), -6.0, (28.0, 21.0, 17.0), 15.5)
    g += doigt((8.5, -24.0), 2.0, (29.0, 22.0, 17.0), 15.5)
    g += doigt((-8.5, -25.0), -2.0, (31.0, 24.0, 18.0), 16.0)
    return ech(g, 1.17), {}


def o_main_plate_nue(S):
    """La même main, sans manche : l'avant-bras nu, comme main_appuie."""
    return o_main_plate(S, manche=False)


# ------------------------------------------------------------------ le pli de papier
def o_pli_bosse(S):
    """Petit pli de papier à poser sur une lettre : une arête claire courte, une ombre douce d'un côté, trois petites
    rides ; pas de cerne, les bords fondent vers la transparence. Pivot : le centre."""
    creux = mix(WOOD_D, SHADOW, 0.4)
    gid = S.rad(0, 0, 56, [(0, mix(CREAM, WHITE, 0.5), 0.7), (0.55, CREAM, 0.42), (1, CREAM, 0)], tr="scale(1 0.6)")
    g = ellipse(0, 0, 56, 33.6, fill="url(#%s)" % gid)
    arete = "M-31 9 Q-8 -8 28 -11"
    g += path(arete, stroke=SHADOW, sw=9, opacity=".32", transform="translate(2.5 6)", filter="url(#soft3)")
    g += path(arete, stroke=WHITE, sw=5.5, opacity=".6", transform="translate(-1.2 -3)", filter="url(#soft1)")
    g += path(arete, stroke=creux, sw=1.4, opacity=".5", transform="translate(0.8 2)")
    g += path(taper_d([(-31, 9), (-18, 0.5), (-2, -6.2), (14, -9.6), (28, -11)], 3.2, 1.2), fill=WHITE, opacity=".95")
    for d in ("M-42 -5 Q-36 -12 -27 -13", "M12 9 Q24 13 37 8", "M31 -23 Q39 -21 44 -14"):
        g += path(d, stroke=creux, sw=1.3, opacity=".42")
        g += path(d, stroke=WHITE, sw=1.5, opacity=".75", transform="translate(-0.8 -1.7)")
    return g, {}


# (nom, dessin, cadre fixe en px d'image centré sur le pivot, ou None pour rogner au plus juste)
PIECES = [
    ("dictionnaire", o_dictionnaire, None),
    ("main_plate", o_main_plate, None),
    ("main_plate_nue", o_main_plate_nue, None),
    ("pli_bosse", o_pli_bosse, (128, 80)),
]


# ------------------------------------------------------------------ rendu
def render_rgba(svg_str):
    import gi
    gi.require_version('Rsvg', '2.0')
    from gi.repository import Rsvg
    from PIL import Image
    pb = Rsvg.Handle.new_from_data(svg_str.encode("utf-8")).get_pixbuf()
    mode = "RGBA" if pb.get_has_alpha() else "RGB"
    im = Image.frombuffer(mode, (pb.get_width(), pb.get_height()), pb.get_pixels(), "raw", mode, pb.get_rowstride(), 1)
    return im.convert("RGBA")


def grain(im, seed):
    """Grain de papier des planches, posé sur la couleur seulement : l'alpha ne change pas (comme export_squelettes)."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    rnd = random.Random(seed)

    def noise(nw, nh, sigma):
        return Image.frombytes("L", (nw, nh), bytes(max(0, min(255, int(rnd.gauss(128.0, sigma) + 0.5))) for _ in range(nw * nh)))

    rgb, a = im.convert("RGB"), im.getchannel("A")
    for nz, blur in ((noise(w, h, 6).filter(ImageFilter.GaussianBlur(0.4)), 0.0), (noise(w // 5 + 2, h // 5 + 2, 4), 2.0)):
        if nz.size != (w, h):
            nz = nz.resize((w, h), Image.BICUBIC)
        if blur:
            nz = nz.filter(ImageFilter.GaussianBlur(blur))
        rgb = ImageChops.overlay(rgb, Image.merge("RGB", (nz, nz, nz)))
    rgb = Image.composite(rgb, Image.new("RGB", (w, h), (0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
    rgb.putalpha(a)
    return rgb


def piece(build, seed, cadre=None):
    """Rend une pièce (build(S) -> (svg, points nommés) dans le repère du pivot), la rogne, pose le grain.
    Renvoie (image, pivot en px d'image, points nommés en px d'image)."""
    S = Svg(CW, CH, bg="none")
    svg, extra = build(S)
    S.add(at(svg, OX, OY))
    im = render_rgba(S.tostring(1.0))
    box = im.getchannel("A").point(lambda v: 255 if v > 2 else 0).getbbox()
    if box is None:
        sys.exit("export_atelier_soir : une pièce ne dessine rien.")
    x0, y0, x1, y1 = box
    if cadre:
        fx0, fy0 = OX - cadre[0] // 2, OY - cadre[1] // 2
        fx1, fy1 = fx0 + cadre[0], fy0 + cadre[1]
        if x0 < fx0 or y0 < fy0 or x1 > fx1 or y1 > fy1:
            sys.exit("export_atelier_soir : une pièce déborde de son cadre fixe.")
        x0, y0, x1, y1 = fx0, fy0, fx1, fy1
    else:
        x0, y0 = (x0 - PAD) // 2 * 2, (y0 - PAD) // 2 * 2
        x1, y1 = -(-(x1 + PAD) // 2) * 2, -(-(y1 + PAD) // 2) * 2
    if x0 < 0 or y0 < 0 or x1 > im.size[0] or y1 > im.size[1]:
        sys.exit("export_atelier_soir : une pièce déborde de la toile de rendu.")
    im = grain(im.crop((x0, y0, x1, y1)), seed)
    pts = {k: [round(OX + p[0] - x0, 1), round(OY + p[1] - y0, 1)] for k, p in extra.items()}
    return im, [OX - x0, OY - y0], pts


def planche(images, out_png):
    """Planche-contact : toutes les images sur un fond bois moyen puis sur un fond papier."""
    from PIL import Image
    marge, larg = 18, 1180
    rows, row, x = [], [], marge
    for name, im in images:
        if row and x + im.size[0] + marge > larg:
            rows.append(row)
            row, x = [], marge
        row.append(im)
        x += im.size[0] + marge
    rows.append(row)
    band_h = sum(max(i.size[1] for i in r) + marge for r in rows) + marge
    sheet = Image.new("RGB", (larg, band_h * 2), WOOD)
    for n, bg in enumerate((WOOD, PAPER)):
        band = Image.new("RGBA", (larg, band_h), bg)
        y = marge
        for r in rows:
            hmax = max(i.size[1] for i in r)
            x = marge
            for i in r:
                band.alpha_composite(i, (x, y + (hmax - i.size[1]) // 2))
                x += i.size[0] + marge
            y += hmax + marge
        sheet.paste(band.convert("RGB"), (0, n * band_h))
    sheet.save(out_png)


def export(out_dir, with_planche=False):
    os.makedirs(out_dir, exist_ok=True)
    table, images = {}, []
    for n, (name, build, cadre) in enumerate(PIECES):
        im, pivot, pts = piece(build, GRAINE + n, cadre)
        im.save(os.path.join(out_dir, name + ".png"), optimize=True)
        entry = {"w": im.size[0], "h": im.size[1], "pivot": pivot}
        entry.update(pts)
        table[name] = entry
        images.append((name, im))
        print("%-16s %3d × %-3d px   (logique %5.1f × %-5.1f)   pivot %s%s" % (
            name, im.size[0], im.size[1], im.size[0] / TEX, im.size[1] / TEX, pivot,
            "".join("   %s %s" % (k, v) for k, v in pts.items())))
    with open(os.path.join(out_dir, "pivots.json"), "w", encoding="utf-8") as fh:
        json.dump(table, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    if with_planche:
        planche(images, os.path.join(out_dir, "_planche.png"))
    print("%d image(s) et pivots.json dans %s%s" % (len(PIECES), out_dir, " (+ _planche.png)" if with_planche else ""))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) != 1:
        sys.exit("usage : python3 export_atelier_soir.py <dossier_sortie> [--planche]")
    export(args[0], "--planche" in sys.argv[1:])
