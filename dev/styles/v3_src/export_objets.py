# -*- coding: utf-8 -*-
"""Desk 404 · objets V3 -> images du jeu (art/objets/). Rendu librsvg en mémoire : aucune fenêtre, Godot n'est pas lancé.

Usage :
    python3 export_objets.py              réexporte tous les objets dessinés
    python3 export_objets.py 0 12 100     seulement ces ids
    python3 export_objets.py --liste      ce qui est dessiné, ce qui manque (rien n'est écrit)
    python3 export_objets.py --planche    écrit en plus des planches de contrôle dans DESK404_TMP (jamais dans le dépôt)

Contrat avec les dessins : chaque fonction `o_*` renvoie `O(name, emo, svg, w)`, et `name` est exactement le nom du jeu
(`ItemsData.ITEMS[i]["name"]` pour les ids 0 à 59, `item_name` du dossier pour 100 à 114). L'association se fait par ce nom :
un nom inconnu ou en double arrête l'export. Listes lues : `objets.OBJETS`, puis `objets_b.OBJETS_B` et
`objets_dossier.OBJETS_DOSSIER` quand ces modules existent (liste de fonctions, ou liste de couples (émotion, fonctions)).

Sorties. Un objet occupe une case logique de 128 × 128, que `ItemView` pose autour du centre de l'icône (60, 58) :
    art/objets/NNN.png          256 × 256 : l'objet posé sur sa ligne de sol, son ombre au sol comprise (tapis, Dossiers)
    art/objets/NNN_b.png        256 × 256 : le même, brisé (fendu en deux), montré un instant avant le départ à l'Atelier
    art/objets/grand/NNN.png    512 × 512 : l'objet seul, centré, sans ombre (l'Atelier le découpe en fragments)
Le grain de papier des planches est posé sur la couleur de l'objet, avec une graine fixe par objet : deux exports
successifs donnent les mêmes fichiers.
Les objets sombres de `LISERE` (mesurés par contraste_tapis.py) reçoivent un fin liseré clair autour de leur silhouette,
dans les trois images. Après tout export : relancer points_de_prise.py (points de prise de la pince, `ItemFlight.GRIP`).
"""
import difflib, importlib, os, random, re, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *   # noqa: E402,F401

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "art", "objets")
OUT_BIG = os.path.join(OUT, "grand")
TMP = os.environ.get("DESK404_TMP") or tempfile.gettempdir()

CELL = 128.0          # case logique (unités du jeu)
BASE_Y = 110.0        # ligne de sol dans la case : le bas de l'objet (ItemView : y = 104)
MAX_W = 100.0         # boîte de l'objet posé sur le tapis
MAX_H = 92.0
MAX_BIG = 84.0        # plus grande dimension de l'objet centré. Atelier : ± 109 px dans le carré de 270, comme l'ancien
                      # dessin ; l'anneau doré d'un objet de dossier (rayon 49) passe autour
S_MAX = 0.78          # un petit objet n'est pas grossi au-delà : son trait resterait plus épais que celui des autres
S_BIG_MAX = 0.8       # même règle pour l'Atelier (échelle médiane 0,69) : un petit dessin (dé, balle, bague) y reste un peu plus petit
CHIP = 240            # objet brisé : un éclat de moins de 240 pixels (image de 256) détaché par la cassure est retiré
MODULES = (("objets", "OBJETS"), ("objets_b", "OBJETS_B"), ("objets_dossier", "OBJETS_DOSSIER"))
# Les objets sombres, qui se perdent sur la bande du tapis (choix de l'utilisateur, 11 déc. 2026) : un fin liseré clair
# autour de leur silhouette, comme le liseré des textes posés sur le décor. Mesure : contraste_tapis.py (plus de la moitié
# de leur surface, à la taille du jeu, est plus sombre que la bande de jour ; la nuit, la bande s'assombrit encore). Le
# liseré est peint dans les trois images (posé, brisé, grand), à la même épaisseur rapportée à l'objet.
LISERE = {15: "Disque rayé", 20: "Chapeau haut-de-forme", 40: "Pipe éteinte", 46: "Monocle", 59: "Ancre",
          114: "Lampe de poche"}
LISERE_PX = 1.75      # épaisseur sur le tapis, en pixels du jeu (image posée au double : 3,5 px)
LISERE_COL = CREAM
LISERE_A = 0.88       # léger : la bande transparaît un peu
LISERE_SOLID = 200    # alpha de la silhouette pleine (comme points_de_prise.py) : le verre, un faisceau, l'ombre n'en sont pas


# ------------------------------------------------------------------ noms du jeu
def game_names():
    """{nom du jeu: id}, lu dans les données du jeu (aucune table recopiée ici)."""
    out = {}
    src = open(os.path.join(ROOT, "scripts", "data", "items_data.gd"), encoding="utf-8").read()
    body = src[src.index("const ITEMS"):src.index("]", src.index("const ITEMS"))]
    for i, m in enumerate(re.finditer(r'\{"name":\s*"([^"]*)",\s*"emotion":\s*\d\}', body)):
        out[m.group(1)] = i
    if len(out) != 60:
        sys.exit("export_objets : %d objets lus dans items_data.gd, 60 attendus." % len(out))
    src = open(os.path.join(ROOT, "scripts", "data", "dossiers_data.gd"), encoding="utf-8").read()
    n = 0
    for m in re.finditer(r'\{"id":\s*(\d+)\b.*?"item_name":\s*"([^"]*)"', src):
        if m.group(2) in out:
            sys.exit("export_objets : le nom « %s » désigne deux objets du jeu." % m.group(2))
        out[m.group(2)] = int(m.group(1))
        n += 1
    if n != 15:
        sys.exit("export_objets : %d objets de dossier lus dans dossiers_data.gd, 15 attendus." % n)
    return out


def flat(lst):
    """Liste de fonctions, quelle que soit la forme de la liste du module."""
    out = []
    for e in lst:
        if callable(e):
            out.append(e)
        elif isinstance(e, dict):
            out.extend(flat(e.values()))
        elif isinstance(e, (list, tuple)):
            out.extend(flat(e))
    return out


def catalogue():
    """{id: fonction}, par le nom que renvoie chaque fonction."""
    names = game_names()
    funcs = []
    for mod, attr in MODULES:
        try:
            m = importlib.import_module(mod)
        except ModuleNotFoundError as e:
            if e.name != mod:
                raise
            continue
        if not hasattr(m, attr):
            sys.exit("export_objets : le module %s.py existe mais ne définit pas la liste %s." % (mod, attr))
        funcs.extend((mod, f) for f in flat(getattr(m, attr)))
    out, seen = {}, {}
    for mod, f in funcs:
        name = f(Svg(10, 10))["name"]
        where = "%s.%s" % (mod, f.__name__)
        if name not in names:
            near = difflib.get_close_matches(name, list(names), 3, 0.5)
            sys.exit("export_objets : %s renvoie le nom « %s », qui n'est pas un objet du jeu.%s\n"
                     "Le nom doit être exactement celui de items_data.gd (ou item_name dans dossiers_data.gd)."
                     % (where, name, (" Noms proches : %s." % ", ".join("« %s »" % n for n in near)) if near else ""))
        if name in seen:
            sys.exit("export_objets : « %s » est dessiné deux fois (%s et %s)." % (name, seen[name], where))
        seen[name] = where
        out[names[name]] = f
    return out, names


# ------------------------------------------------------------------ rendu
def render_rgba(svg_str):
    load_fonts()
    import gi
    gi.require_version('Rsvg', '2.0')
    from gi.repository import Rsvg
    from PIL import Image
    pb = Rsvg.Handle.new_from_data(svg_str.encode("utf-8")).get_pixbuf()
    mode = "RGBA" if pb.get_has_alpha() else "RGB"
    im = Image.frombuffer(mode, (pb.get_width(), pb.get_height()), pb.get_pixels(), "raw", mode, pb.get_rowstride(), 1)
    return im.convert("RGBA")


def set_back(col):
    """Couleur « vue à travers un trou » des dessins : `BACK` de objets.py et de ses copies dans les autres modules."""
    old = {}
    for mod, _ in MODULES:
        m = sys.modules.get(mod)
        if m is not None and hasattr(m, "BACK"):
            old[mod] = m.BACK
            m.BACK = col[mod] if isinstance(col, dict) else col
    return old


def render_cut(build, scale):
    """Rend le dessin fabriqué par `build()` sur fond transparent. Un trou peint de la couleur BACK (le mur des planches :
    anse, trou de la palette) devient un vrai trou : deux rendus, BACK noir puis BACK blanc, et ce qui change de l'un à
    l'autre est ce qu'on voit à travers l'objet."""
    from PIL import ImageChops
    old = set_back("#000000")
    try:
        k = render_rgba(build().tostring(scale))
        set_back("#ffffff")
        w = render_rgba(build().tostring(scale))
    finally:
        set_back(old)
    hole = ImageChops.difference(w.convert("RGB"), k.convert("RGB")).convert("L")
    if hole.getbbox() is not None:
        k.putalpha(ImageChops.multiply(k.getchannel("A"), ImageChops.invert(hole)))
    return k


def solid_bbox(f):
    """Boîte de la silhouette pleine (halos et lueurs exclus), dans le repère du dessin (x = 0 au centre, y = 0 au sol)."""
    W, OX, OY, K = 640, 320.0, 480.0, 2.0
    S = Svg(W, W, bg="none")
    o = f(S)
    S.add(at(o["svg"], OX, OY))
    im = render_rgba(S.tostring(K))
    box = im.getchannel("A").point(lambda a: 255 if a > 110 else 0).getbbox()
    if box is None:
        sys.exit("export_objets : %s ne dessine rien." % f.__name__)
    x0, y0, x1, y1 = box
    if x0 <= 0 or y0 <= 0 or x1 >= W * K or y1 >= W * K:
        sys.exit("export_objets : %s déborde de la zone de mesure (dessin trop grand ou mal centré)." % f.__name__)
    return x0 / K - OX, y0 / K - OY, x1 / K - OX, y1 / K - OY


def grain(im, seed, coarse=1):
    """Grain de papier des planches (kit.paper_grain), posé sur la couleur seulement : l'alpha ne change pas.
    `coarse` grossit le grain pour l'image de l'Atelier, rendue deux fois plus grande pour le même objet."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    rnd = random.Random(seed)

    def noise(nw, nh, sigma):
        return Image.frombytes("L", (nw, nh), bytes(max(0, min(255, int(rnd.gauss(128.0, sigma) + 0.5))) for _ in range(nw * nh)))

    fw, fh = w // coarse, h // coarse
    n1 = noise(fw, fh, 7).filter(ImageFilter.GaussianBlur(0.4))
    n2 = noise(fw // 5 + 2, fh // 5 + 2, 5)
    n3 = noise(fw // 48 + 2, fh // 48 + 2, 4)
    rgb, a = im.convert("RGB"), im.getchannel("A")
    for nz, blur in ((n1, 0.0), (n2, 2.0 * coarse), (n3, 20.0 * coarse)):
        if nz.size != (w, h):
            nz = nz.resize((w, h), Image.BICUBIC)
        if blur:
            nz = nz.filter(ImageFilter.GaussianBlur(blur))
        rgb = ImageChops.overlay(rgb, Image.merge("RGB", (nz, nz, nz)))
    # hors de l'objet, aucune couleur : du bruit sous des pixels invisibles alourdirait les fichiers pour rien
    rgb = Image.composite(rgb, Image.new("RGB", (w, h), (0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
    rgb.putalpha(a)
    return rgb


def fit(box):
    """Échelles de l'objet : posé sur le tapis, puis centré pour l'Atelier."""
    w, h = box[2] - box[0], box[3] - box[1]
    return min(MAX_W / w, MAX_H / h, S_MAX), min(MAX_BIG / max(w, h), S_BIG_MAX)


def lisere(im, wpx, col=None, alpha=None):
    """Le fin liseré clair d'un objet sombre : la silhouette pleine de `im` (alpha ≥ LISERE_SOLID) élargie de `wpx`
    pixels, bord extérieur adouci, peinte en crème SOUS l'objet. Seulement du côté du tapis : un trou fermé (l'anneau de
    l'ancre, le trou du disque, le verre du monocle) reste tel qu'il est dessiné, on y voit toujours le tapis."""
    import math
    from PIL import Image, ImageChops, ImageDraw, ImageFilter
    col = col or LISERE_COL
    alpha = LISERE_A if alpha is None else alpha
    solid = im.getchannel("A").point(lambda v: 255 if v >= LISERE_SOLID else 0)
    # élargissement rond : la silhouette floutée, puis un seuil adouci placé à `wpx` du bord (profil d'un bord droit flouté)
    sig = max(0.7, wpx * 0.45)
    cdf = lambda d: 255.0 * 0.5 * math.erfc(d / (sig * math.sqrt(2.0)))   # valeur floutée à d pixels hors du bord
    lo, hi = cdf(wpx + 0.6), cdf(wpx - 0.6)
    ring = solid.filter(ImageFilter.GaussianBlur(sig)).point(
        lambda v: 0 if v <= lo else 255 if v >= hi else int(255.0 * (v - lo) / (hi - lo)))
    # le dehors : ce qui n'est pas la silhouette et touche le bord de l'image (4 voisins ; la case a des marges vides)
    out = solid.copy()
    ImageDraw.floodfill(out, (0, 0), 128, thresh=0)
    ring = ImageChops.lighter(ImageChops.multiply(ring, out.point(lambda v: 255 if v == 128 else 0)), solid)
    under = Image.new("RGBA", im.size, hex2rgb(col) + (0,))
    under.putalpha(ring.point(lambda v: int(v * alpha + 0.5)))
    return Image.alpha_composite(under, im)


def placed(f, box):
    """L'objet posé dans la case du tapis, au double : (l'objet seul, son ombre au sol). Lumière en haut à gauche."""
    s, _ = fit(box)
    tx, ty = CELL / 2 - s * (box[0] + box[2]) / 2.0, BASE_Y - s * box[3]

    def build():
        S = Svg(CELL, CELL, bg="none")
        S.add(at(f(S)["svg"], tx, ty, s))
        return S
    half = max(14.0, min(54.0, f(Svg(10, 10))["w"] * s * 1.05))
    S = Svg(CELL, CELL, bg="none")
    S.add(ellipse(CELL / 2 + 4.0, BASE_Y + 1.0, half, 5.5, fill=SHADOW, opacity=".34", filter="url(#soft3)"))
    return render_cut(build, 2.0), render_rgba(S.tostring(2.0))


def sprite_big(f, box):
    """Image de l'Atelier : l'objet seul, centré dans la case."""
    _, s = fit(box)

    def build():
        S = Svg(CELL, CELL, bg="none")
        S.add(at(f(S)["svg"], CELL / 2 - s * (box[0] + box[2]) / 2.0, CELL / 2 - s * (box[1] + box[3]) / 2.0, s))
        return S
    return render_cut(build, 4.0)


def islands(alpha, thr=40):
    """Morceaux d'un seul tenant (4 voisins) parmi les pixels d'alpha > thr : (étiquette de chaque pixel, taille et premier
    pixel de chaque morceau ; l'étiquette 0 est le vide)."""
    w, h = alpha.size
    px = alpha.tobytes()
    lab = [0] * (w * h)
    sizes, first = [0], [0]
    for start in range(w * h):
        if px[start] <= thr or lab[start]:
            continue
        n = len(sizes)
        lab[start] = n
        stack, count = [start], 0
        while stack:
            p = stack.pop()
            count += 1
            x = p % w
            for q in (p - w, p + w, p - 1 if x else -1, p + 1 if x < w - 1 else -1):
                if 0 <= q < w * h and px[q] > thr and not lab[q]:
                    lab[q] = n
                    stack.append(q)
        sizes.append(count)
        first.append(start)
    return lab, sizes, first


def broken(obj, seed):
    """L'objet brisé (il ne reste à l'écran qu'un instant, avant de partir à l'Atelier) : fendu de haut en bas, les deux
    moitiés qui s'écartent, la cassure soulignée à l'encre. Tout est rogné par la silhouette : rien ne flotte à côté."""
    from PIL import Image, ImageChops, ImageDraw, ImageFilter
    rnd = random.Random(seed)
    w, h = obj.size
    alpha = obj.getchannel("A")
    x0, y0, x1, y1 = alpha.point(lambda v: 255 if v > 110 else 0).getbbox()
    cx, bw, bh = (x0 + x1) / 2.0, float(x1 - x0), float(y1 - y0)
    amp = max(7.0, bw * 0.07)
    zig = []
    for k in range(7):
        t = k / 6.0
        zig.append(((1 if k % 2 else -1) * amp * rnd.uniform(0.5, 1.0) + (t - 0.5) * bw * 0.12, y0 - 8.0 + t * (bh + 16.0)))

    def inside(dx):
        """Longueur de cassure qui traverse vraiment l'objet, si elle passe à `dx` du milieu."""
        n = 0
        for (xa, ya), (xb, yb) in zip(zig, zig[1:]):
            steps = max(1, int(abs(yb - ya) / 2.0))
            for j in range(steps):
                x, y = int(cx + dx + xa + (xb - xa) * j / steps), int(ya + (yb - ya) * j / steps)
                if 0 <= x < w and 0 <= y < h and alpha.getpixel((x, y)) > 40:   # le verre d'un monocle compte aussi
                    n += 1
        return n
    # la cassure passe près du milieu, là où elle traverse le plus de matière : pas dans le vide d'un anneau, ni entre
    # les deux parties d'un objet double
    reach = int(bw * 0.22 / 4.0)
    cx += max((4.0 * d for d in range(-reach, reach + 1)), key=lambda d: inside(d) - 0.2 * abs(d))
    pts = [(cx + x, y) for x, y in zig]
    K = 3   # masques et traits dessinés trois fois plus grands puis réduits : bords lisses

    def big(p):
        return [(x * K, y * K) for x, y in p]

    def layer(draw_fn):
        im = Image.new("L", (w * K, h * K), 0)
        draw_fn(ImageDraw.Draw(im))
        return im.resize((w, h), Image.LANCZOS)

    left = [(-20.0, -20.0), (pts[0][0], -20.0)] + pts + [(pts[-1][0], h + 20.0), (-20.0, h + 20.0)]
    m_left = layer(lambda d: d.polygon(big(left), fill=255))
    edge = layer(lambda d: d.line(big(pts), fill=255, width=int(7.0 * K), joint="curve"))
    # deux petites fêlures qui partent de la cassure
    a, b = pts[2], pts[4]
    twigs = [[a, (a[0] - bw * 0.16, a[1] + bh * 0.05), (a[0] - bw * 0.24, a[1] + bh * 0.13)],
             [b, (b[0] + bw * 0.15, b[1] - bh * 0.06), (b[0] + bw * 0.22, b[1] - bh * 0.15)]]
    twig = layer(lambda d: [d.line(big(t), fill=215, width=int(2.4 * K), joint="curve") for t in twigs])
    marks = ImageChops.lighter(edge, twig)
    ink = Image.new("RGB", (w, h), hex2rgb(INK))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    whole_lab, whole_sizes, _ = islands(alpha)
    for mask, ang, shift in ((m_left, 2.6, (-4.0, 0.0)), (ImageChops.invert(m_left), -3.4, (5.0, 1.0))):
        pa = ImageChops.multiply(alpha, mask)
        # une cassure qui longe un bord en détache des éclats minuscules, qui flotteraient à côté de l'objet : on les
        # retire (un petit élément entier du dessin, comme une perle de chaîne, n'est pas un éclat : il reste)
        lab, sizes, first = islands(pa)
        chips = {n for n in range(1, len(sizes)) if sizes[n] < CHIP and sizes[n] < whole_sizes[whole_lab[first[n]]]}
        if chips:
            keep = Image.frombytes("L", (w, h), bytes(0 if n in chips else 255 for n in lab)).filter(ImageFilter.MinFilter(5))
            pa = ImageChops.multiply(pa, keep)
        rgb = Image.composite(ink, obj.convert("RGB"), ImageChops.multiply(marks, pa))
        rgb.putalpha(pa)
        piece = rgb.rotate(ang, resample=Image.BICUBIC, center=(cx, float(y1)), translate=shift)
        out = Image.alpha_composite(out, piece)
    return out


def export(ids=None, planche=False):
    from PIL import Image
    cat, names = catalogue()
    todo = sorted(cat) if not ids else ids
    for i in todo:
        if i not in cat:
            sys.exit("export_objets : l'objet %d n'est pas encore dessiné." % i)
    os.makedirs(OUT_BIG, exist_ok=True)
    made = []
    by_id = {v: k for k, v in names.items()}
    for i, nm in LISERE.items():
        if by_id.get(i) != nm:
            sys.exit("export_objets : LISERE annonce « %s » pour l'objet %d, qui est « %s »." % (nm, i, by_id.get(i)))
    for i in todo:
        f = cat[i]
        box = solid_bbox(f)
        obj, shadow = placed(f, box)
        big = sprite_big(f, box)
        if i in LISERE:
            # même épaisseur rapportée au dessin dans les trois images : LISERE_PX sur le tapis, autant de fois plus dans
            # l'image de l'Atelier que l'objet y est agrandi (l'image brisée est découpée dans l'image posée)
            s, s_big = fit(box)
            obj = lisere(obj, LISERE_PX * 2.0)
            big = lisere(big, LISERE_PX * 4.0 * s_big / s)
        obj = grain(obj, 4040 + i)
        a = Image.alpha_composite(shadow, obj)
        c = Image.alpha_composite(shadow, broken(obj, 1212 + i))
        b = grain(big, 8080 + i, coarse=2)
        a.save(os.path.join(OUT, "%03d.png" % i), optimize=True)
        c.save(os.path.join(OUT, "%03d_b.png" % i), optimize=True)
        b.save(os.path.join(OUT_BIG, "%03d.png" % i), optimize=True)
        made.append((i, f, box, a, b, c))
        print("%03d  %-34s %-18s boîte %3.0f × %3.0f  échelles %.2f / %.2f%s" % (
            i, f(Svg(10, 10))["name"], f.__name__, box[2] - box[0], box[3] - box[1], *fit(box),
            "  liseré" if i in LISERE else ""))
    print("%d objet(s) exporté(s) dans %s" % (len(made), os.path.relpath(OUT, ROOT)))
    report(cat, names)
    if planche:
        control_sheets(made)


def report(cat, names):
    missing = sorted(set(names.values()) - set(cat))
    print("dessinés : %d / %d" % (len(cat), len(names)))
    if missing:
        by_id = {v: k for k, v in names.items()}
        print("manquent : " + ", ".join("%d %s" % (i, by_id[i]) for i in missing))


def control_sheets(made):
    """Planches de contrôle (hors dépôt) : les objets à la taille du tapis sur la couleur de la bande, puis en grand."""
    from PIL import Image
    cols = 10
    rows = (len(made) + cols - 1) // cols
    for name, k, pick, bg in (("objets_tapis_1x.png", 128, 3, (123, 120, 142)), ("objets_tapis_2x.png", 256, 3, (236, 230, 216)),
                              ("objets_grand.png", 256, 4, (236, 230, 216)), ("objets_brises_1x.png", 128, 5, (123, 120, 142)),
                              ("objets_brises_2x.png", 256, 5, (236, 230, 216))):
        sheet = Image.new("RGB", (cols * k, rows * k), bg)
        for n, row in enumerate(made):
            im = row[pick]
            if im.size[0] != k:
                im = im.resize((k, k), Image.LANCZOS)
            sheet.paste(im, ((n % cols) * k, (n // cols) * k), im)
        sheet.save(os.path.join(TMP, name))
        print("contrôle : %s" % os.path.join(TMP, name))


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--liste" in args:
        report(*catalogue())
    else:
        export([int(a) for a in args if not a.startswith("--")] or None, "--planche" in args)
