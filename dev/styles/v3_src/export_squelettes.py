# -*- coding: utf-8 -*-
"""Desk 404 · stagiaires squelettes V3 -> images du jeu (art/atelier/) et table `scripts/art/intern_roster.gd`.
Rendu librsvg en mémoire : aucune fenêtre, Godot n'est pas lancé.

Usage :
    python3 export_squelettes.py             écrit les images et la table
    python3 export_squelettes.py --check     n'écrit rien : liste ce qui serait exporté
    python3 export_squelettes.py --planche   écrit aussi dev/styles/planche_v3_squelettes.png

Sorties, au double de la taille logique (2 unités de dessin de squelettes.py = 1 px du jeu = 2 px d'image), fond transparent,
rognées au plus juste sur des pixels pairs (le pivot de chaque pièce tombe donc sur un demi-px logique au pire) :
    ombre.png                       l'ombre au sol, commune
    bras_haut.png, avant_bras.png   le bras qui travaille, commun (pivots : épaule, coude)
    <id>_tete.png                   la tête (pivot : le cou)
    <id>_repos.png, <id>_travail.png   le corps dans ses deux poses (pivot : le milieu des pieds)
    mini_crane.png                  le petit crâne des lignes d'étage
    note.png                        la note qui s'envole du casque de la mélomane (pivot : la tête de la note)
Le grain de papier des planches est posé sur la couleur seulement, avec une graine fixe par image (son rang dans la liste :
on ajoute toujours à la fin) : deux exports successifs donnent les mêmes fichiers, à quelques pixels près d'une machine à
l'autre (librsvg). Pour ne pas toucher aux images déjà commitées, `git checkout` dessus après l'export : la table ne change
pas (le grain ne touche pas l'alpha).
"""
import math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *            # noqa: E402,F401
import squelettes as sq      # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "art", "atelier")
ROSTER_GD = os.path.join(ROOT, "scripts", "art", "intern_roster.gd")
TEX = 2.0            # px d'image par px logique
U = 0.5              # px logiques par unité de dessin
CW, CH = 400, 400    # toile de rendu, en unités de dessin (rognée ensuite)
OX, OY = 200, 260    # origine du dessin dans la toile
PAD = 2              # marge autour du rognage, en px d'image
MINI_W = 17.0        # largeur logique du petit crâne (dessiné sur 40 unités) : les lignes d'étage les espacent de 20 px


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


def grain(im, seed):
    """Grain de papier des planches (kit.paper_grain), posé sur la couleur seulement : l'alpha ne change pas."""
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
    # hors du dessin, aucune couleur : du bruit sous des pixels invisibles alourdirait les fichiers pour rien
    rgb = Image.composite(rgb, Image.new("RGB", (w, h), (0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
    rgb.putalpha(a)
    return rgb


def enveloppe(im, thr, n=16):
    """Polygone convexe qui contient tous les pixels d'alpha > thr : l'intersection de n demi-plans d'appui. Un peu plus
    large que l'enveloppe convexe exacte, jamais plus étroit. Sommets en px d'image."""
    a = im.getchannel("A")
    w, h = a.size
    px = a.load()
    pts = []
    for y in range(h):
        xs = [x for x in range(w) if px[x, y] > thr]
        if xs:
            pts += [(xs[0], y), (xs[0], y + 1), (xs[-1] + 1, y), (xs[-1] + 1, y + 1)]
    dirs = [(math.cos(2 * math.pi * i / n), math.sin(2 * math.pi * i / n)) for i in range(n)]
    sup = [max(x * c + y * s_ for x, y in pts) for c, s_ in dirs]
    out = []
    for i in range(n):
        (c0, s0), (c1, s1), h0, h1 = dirs[i], dirs[(i + 1) % n], sup[i], sup[(i + 1) % n]
        det = c0 * s1 - s0 * c1
        out.append(((h0 * s1 - s0 * h1) / det, (c0 * h1 - h0 * c1) / det))
    return out


def piece(build, scale=1.0, with_grain=True, seed=0):
    """Rend une pièce (build(S) -> svg dans son repère), la rogne, et renvoie (image, taille logique, pivot logique,
    enveloppe convexe en px logiques depuis le pivot)."""
    S = Svg(CW, CH, bg="none")
    S.add(at(build(S), OX, OY))
    k = scale                                   # px d'image par unité de dessin
    im = render_rgba(S.tostring(k))
    box = im.getchannel("A").point(lambda v: 255 if v > 2 else 0).getbbox()
    if box is None:
        sys.exit("export_squelettes : une pièce ne dessine rien.")
    x0, y0, x1, y1 = box
    x0, y0 = (x0 - PAD) // 2 * 2, (y0 - PAD) // 2 * 2
    x1, y1 = -(-(x1 + PAD) // 2) * 2, -(-(y1 + PAD) // 2) * 2
    if x0 < 0 or y0 < 0 or x1 > im.size[0] or y1 > im.size[1]:
        sys.exit("export_squelettes : une pièce déborde de la toile de rendu.")
    im = im.crop((x0, y0, x1, y1))
    if with_grain:
        im = grain(im, seed)
    size = ((x1 - x0) / TEX, (y1 - y0) / TEX)
    origin = ((OX * k - x0) / TEX, (OY * k - y0) / TEX)
    # l'ombre est un dégradé : on compte son cœur ; les autres pièces, tout ce qui se voit
    hull = [(x / TEX - origin[0], y / TEX - origin[1]) for x, y in enveloppe(im, 8 if with_grain else 40)]
    return im, size, origin, hull


def hauteur(f):
    """Hauteur d'un personnage au repos (des pieds au sommet du crâne), en px logiques, à l'échelle 1."""
    S = Svg(CW, CH, bg="none")
    p = f(S, "repos")
    S.add(at(p["tete"], OX + p["cou"][0], OY + p["cou"][1], rot=p["tilt"]))
    box = render_rgba(S.tostring(1.0)).getchannel("A").point(lambda v: 255 if v > 110 else 0).getbbox()
    return (OY - box[1]) * U


# ------------------------------------------------------------------ export
def collect():
    """[(nom du fichier sans extension, fonction build, échelle, grain)] et la description des personnages."""
    parts = [("ombre", lambda S: sq.p_ombre(S), 1.0, False),
             ("bras_haut", lambda S: sq.p_bras_haut(S), 1.0, True),
             ("avant_bras", lambda S: sq.p_avant_bras(S), 1.0, True),
             ("mini_crane", lambda S: sq.p_mini(S), MINI_W * TEX / 40.0, True)]
    persos = []
    for f in sq.STAGIAIRES:
        p = f(Svg(10, 10), "repos")
        ident = p["id"]
        parts.append((ident + "_tete", lambda S, f=f: f(S, "repos")["tete"], 1.0, True))
        parts.append((ident + "_repos", lambda S, f=f: f(S, "repos")["corps"], 1.0, True))
        parts.append((ident + "_travail", lambda S, f=f: f(S, "travail")["corps"], 1.0, True))
        if p["cou"] != sq.COU:
            sys.exit("export_squelettes : %s déplace le cou ; la table du jeu suppose un cou commun (COU)." % ident)
        persos.append(dict(id=ident, label=p["name"], scale=p["echelle"], tilt=p["tilt"], bored=p["ennui"], height=hauteur(f),
                           manie=p.get("manie", "")))
    parts.append(("note", lambda S: sq.p_note(S), 1.0, True))   # à la fin : les autres pièces gardent leur graine
    return parts, persos


def num(v):
    v = round(float(v), 2)
    return "%d" % v if v == int(v) else ("%s" % v)


def flt(v):
    """Un nombre seul s'écrit toujours en flottant (2.0, pas 2) : le jeu le lit comme un float."""
    v = round(float(v), 2)
    return "%.1f" % v if v == int(v) else ("%s" % v)


def vec(p):
    return "Vector2(%s, %s)" % (num(p[0]), num(p[1]))


def write_roster(table, persos):
    tip = sq.pol((0.0, sq.L2), sq.BETA, sq.LB)
    out = ['class_name InternRoster', 'extends RefCounted',
           '## GÉNÉRÉ par `dev/styles/v3_src/export_squelettes.py` : ne pas modifier à la main, relancer l\'export.',
           '## Les stagiaires squelettes de l\'Atelier (style V3) : des pantins en pièces rigides, images de `res://art/atelier/`',
           '## au double de la taille logique. Toutes les mesures sont en px logiques (écran de 1280 × 720).',
           '## PARTS : par image, sa taille, la position de son pivot dans l\'image (pieds, cou, épaule ou coude selon la pièce)',
           '## et `hull`, un polygone convexe qui contient tout ce qui s\'y voit (depuis le pivot ; sert aux tests de mise en page).',
           '## INTERNS : par personnage (images `<id>_tete`, `<id>_repos`, `<id>_travail`), son échelle, l\'inclinaison de sa tête',
           '## au repos (degrés), sa hauteur des pieds au sommet du crâne (à l\'échelle 1), `bored` pour celui qui s\'ennuie, et',
           '## `quirk`, son petit geste en attendant (« musique » : la tête bat la mesure, une note s\'envole ; "" : aucun).',
           '## Les cinq premiers d\'abord, puis les cinq suivants (on ajoute toujours à la fin).',
           '## ROW : qui occupe chaque place de la rangée, une par niveau de l\'Atelier : les dix, chacun une fois.',
           '## Angles du bras en degrés : 0 = pendant vers le bas, positif = sens horaire à l\'écran.',
           '',
           'const DIR := "res://art/atelier/"',
           'const TEX_SCALE := %s' % flt(TEX),
           'const NECK := %s   # pivot de la tête, depuis le milieu des pieds' % vec((sq.COU[0] * U, sq.COU[1] * U)),
           'const SHOULDER := %s   # pivot du bras qui travaille, depuis le milieu des pieds' % vec((sq.EPAULE[0] * U, sq.EPAULE[1] * U)),
           'const ELBOW := %s   # le coude, depuis l\'épaule, bras à 0°' % vec((0.0, sq.L1 * U)),
           'const BRUSH_TIP := %s   # le bout du pinceau, depuis le coude, avant-bras à 0°' % vec((tip[0] * U, tip[1] * U)),
           'const DIP := %s   # (bras, avant-bras) : le pinceau touche la colle du pot' % vec(sq.TREMPE),
           'const STROKE := %s   # (bras, avant-bras) : le pinceau dressé sur le côté' % vec(sq.GESTE),
           'const BEAT := %s   # battement de l\'avant-bras autour de STROKE' % flt(sq.BATTEMENT),
           '',
           'const PARTS := {']
    for name, (size, origin, hull) in table.items():
        out.append('\t"%s": {"size": %s, "origin": %s,' % (name, vec(size), vec(origin)))
        out.append('\t\t"hull": [%s]},' % ", ".join("Vector2(%s, %s)" % (num(round(x, 1)), num(round(y, 1))) for x, y in hull))
    out += ['}', '', 'const INTERNS := [']
    for p in persos:
        out.append('\t{"id": "%s", "label": "%s", "scale": %s, "tilt": %s, "height": %s, "bored": %s, "quirk": "%s"},' % (
            p["id"], p["label"], flt(p["scale"]), flt(p["tilt"]), flt(p["height"]), "true" if p["bored"] else "false",
            p["manie"]))
    out += [']', '', 'const ROW := [%s]' % ", ".join("%d" % i for i in sq.RANGEE), '']
    with open(ROSTER_GD, "w", encoding="utf-8") as fh:
        fh.write("\n".join(out))


def check_row(persos):
    row = sq.RANGEE
    gis = [i for i, p in enumerate(persos) if p["id"] == "deleguee"]
    if len(gis) != 1 or row.count(gis[0]) != 1:
        sys.exit("export_squelettes : la déléguée doit occuper exactement une place de la rangée.")
    if any(a == b for a, b in zip(row, row[1:])) or any(i < 0 or i >= len(persos) for i in row):
        sys.exit("export_squelettes : la rangée contient deux voisins identiques ou un personnage inconnu.")
    if sorted(row) != list(range(len(persos))):
        sys.exit("export_squelettes : chaque stagiaire doit avoir sa place dans la rangée, une seule.")


PLUS_GRAND = 72.5   # le zélé, le plus grand des cinq premiers (px, à son échelle) : au recollage, personne ne monte plus haut


def check_heights(persos):
    for p in persos:
        if p["height"] * p["scale"] > PLUS_GRAND + 0.05:
            sys.exit("export_squelettes : %s mesure %.1f px à son échelle, plus que le zélé (%.1f) : au recollage, sa tête "
                     "monterait jusqu'aux textes de la barre. Baisse son échelle." % (p["id"], p["height"] * p["scale"], PLUS_GRAND))


def export(write=True):
    parts, persos = collect()
    check_row(persos)
    check_heights(persos)
    if write:
        os.makedirs(OUT, exist_ok=True)
    table = {}
    for n, (name, build, scale, with_grain) in enumerate(parts):
        im, size, origin, hull = piece(build, scale, with_grain, 4040 + n)
        table[name] = (size, origin, hull)
        if write:
            im.save(os.path.join(OUT, name + ".png"), optimize=True)
        print("%-18s %3d × %-3d px   taille %5.1f × %-5.1f   pivot %5.1f, %-5.1f" % (
            name, im.size[0], im.size[1], size[0], size[1], origin[0], origin[1]))
    for p in persos:
        print("%-10s échelle %.2f  tête %+.0f°  hauteur %.1f px (%.1f à son échelle)%s" % (
            p["id"], p["scale"], p["tilt"], p["height"], p["height"] * p["scale"], "  s'ennuie" if p["bored"] else ""))
    if write:
        write_roster(table, persos)
        print("%d image(s) dans %s, table %s" % (len(parts), os.path.relpath(OUT, ROOT), os.path.relpath(ROSTER_GD, ROOT)))
    return table, persos


if __name__ == "__main__":
    args = sys.argv[1:]
    export(write="--check" not in args)
    if "--planche" in args and "--check" not in args:
        sq.planche()
        print("planche ok")
