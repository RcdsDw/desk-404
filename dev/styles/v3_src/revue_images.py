# -*- coding: utf-8 -*-
"""Desk 404 · revue des images du décor (12 déc. 2026) : ce qu'on voit à travers, là où rien ne devrait se voir.

Chaque image est posée sur un fond criard (magenta) ; on y cherche deux défauts :
  - un voile : des pixels à demi transparents À L'INTÉRIEUR d'une forme : un carton, un meuble, un cadre par lesquels
    on verrait ce qui est derrière (voir `enfermes`) ; le bord adouci d'un vrai jour ne compte pas ;
  - un jour enfermé : un trou vide qu'on ne rejoint pas depuis le bord de l'image (voir `jours`), plus grand que
    `JOUR` pixels (`JOUR_MEUBLE` pour un meuble, `MEUBLES`) : un meuble ouvert par où l'on voit le mur, comme le
    chariot des Archives avant le 12 déc. (4200 pixels). Les jours ouverts (entre deux pieds, sous une étagère) ne
    sont pas enfermés : ils ne comptent pas.
Ce qui est fait pour laisser voir (verre, lueurs, ombres douces, vapeur, l'anse d'une tasse, les ficelles d'un mobile)
est listé dans `PERMIS` et `JOURS_PERMIS`, avec la raison. Le même garde-fou tourne avec les tests du jeu
(dev/dessins_test : mêmes seuils, mêmes listes ; changer l'un, c'est changer l'autre).
Ce que l'alpha ne dit pas (un trait qui passe par-dessus ce qui devrait le cacher, deux objets qui se traversent) se voit
sur les planches de revue (`--planches`) : toutes les images, chacune sur le fond criard.

Deux sources :
  - toutes les images à transparence de `art/decor/` (sous-dossiers compris) ;
  - les dessins cuits dans les fonds opaques (fond_haut, fond_bas, coin_fond) : rendus seuls, à leur place, par leur
    fonction de dessin (`DESSINS`), puisque dans le fond on ne voit plus leur transparence.

Usage :
    python3 revue_images.py                 la liste des défauts ; gros plans dans visuels/decor/revue/ (si le dossier existe)
    python3 revue_images.py --sortie DIR    gros plans dans DIR
    python3 revue_images.py --planches      en plus, les planches de revue (toutes les images sur le fond criard)
    python3 revue_images.py --verifier      code de sortie 1 s'il reste un défaut (hors PERMIS, JOURS_PERMIS)

Revue du 12 déc. 2026 (avant corrections) : le chariot des Archives (coin_archives_1) : le flanc gauche du carton de
droite est peint par-dessus le carton de gauche (à droite du point de fuite, les boîtes se peignent de droite à gauche) :
les deux cartons ont l'air de se traverser, et le chariot ouvert laisse voir les pieds du portemanteau ; la porte
(porte/devant) : le haut du pot à crayons passait devant elle. Le reste : bords adoucis, ombres, voulu (PERMIS).
Après corrections (même jour) : le chariot a un fond et deux flancs pleins (plus aucun jour enfermé), le pot à crayons
a quitté le guichet ; 120 images et dessins revus, aucun défaut, les planches vues à l'œil.

Aucune fenêtre : rendu en mémoire (librsvg), Pillow seulement.
"""
import os, sys
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
ART = os.path.join(REPO, "art", "decor")
VISUELS = os.path.abspath(os.path.join(REPO, "..", "visuels", "decor", "revue"))
PLEIN = 250              # alpha à partir duquel un pixel est plein
VOILE = (24, 250)        # un pixel dans une forme dont l'alpha est dans cet intervalle laisse voir ce qui est derrière
BORD = 2                 # bord adouci d'une forme (pixels de l'image au double) : ni plein ni vide, normalement
SEUIL = 12               # nombre de pixels (image au double) en dessous duquel on ne signale rien (bords d'antialiasing)
CRIARD = (255, 0, 200, 255)

# Images (ou dessins) faites pour laisser voir : verre, lueurs, ombres, vapeur, ciel. Nom de fichier sans extension, ou
# préfixe suivi de « * ».
PERMIS = {
    "halo_lampe": "lueur de la suspension",
    "flaque": "flaque de lumière sur le guichet",
    "soleil_mur": "carré de soleil sur le mur",
    "vapeur": "vapeur de la tasse",
    "z": "les « z » du chat",
    "vitrage": "la vitre (le ciel se pose dessous)",
    "etoiles_*": "étoiles",
    "nuage_*": "nuages",
    "ciel_*": "ciel",
    "lune": "lune et sa lueur",
    "soleil": "soleil et sa lueur",
    "coin_raccord": "raccord en fondu entre la pièce et le coin",
    "ombre_*": "ombres de la file d'attente",
    "capsule_passe": "capsule qui passe dans le tube (verre)",
    "tubes_devant_*": "reflet sur le verre du tube",
    "chat": "la queue du chat fantôme s'estompe au bout (voulu)",
    "chat_*": "la queue du chat fantôme s'estompe au bout (voulu)",
    # revue du 12 déc. 2026, vus à l'œil : rien qu'on traverse du regard
    "tri_2": "l'intérieur des trombones (fil fin, bord adouci)",
    "tri_3": "l'intérieur des trombones (fil fin, bord adouci)",
    "tri_4": "l'intérieur des trombones (fil fin, bord adouci)",
    "amours_3": "l'ombre douce de l'enveloppe sur la tige de la rose",
    "amours_4": "l'ombre douce de l'enveloppe sur la tige de la rose",
    "archives_4": "le jour fin entre deux boîtes de la seconde planche",
    # la porte de sortie (art/decor/sortie/, agent sortie, 12 déc. 2026)
    "halo": "lueur de la porte de sortie ouverte",
    "cadre": "le seuil de la porte de sortie, adouci au bas de l'image",
}

JOUR = 400               # le plus grand jour enfermé permis sans raison (pixels de l'image au double : 10 × 10 à l'écran)
JOUR_MEUBLE = 40         # pour un meuble : rien de plus qu'une poussière (3 × 3 à l'écran, là où deux traits se croisent)
# Les meubles et les gros objets : rien ne doit se voir au travers. Les pièces du décor qui arrivent en cours de partie
# (DecorPiecesData.PIECES : dev/dessins_test vérifie qu'elles y sont toutes), et les décos d'étage du coin qui en sont.
MEUBLES = ("horloge", "boite_cles", "cadre_carte", "classeur_petit", "classeur_petit_bas", "plante_classeur",
           "classeur_grand", "cartons", "carton", "affiche", "fontaine", "liege", "paillasson", "portemanteau",
           "coin_archives_1", "coin_tri_1", "coin_accueil_1")
# Les jours enfermés faits pour laisser voir, plus grands que JOUR.
JOURS_PERMIS = {
    "vitrage": "la vitre : le ciel se voit au travers",
    "reves_*": "entre deux ficelles du mobile, au-dessus du nuage",
    "cadre": "l'ouverture de la porte de sortie : le battant et la lumière, images à part, se voient au travers",
}


def permis(name, table=PERMIS):
    for k, why in table.items():
        if k.endswith("*") and name.startswith(k[:-1]) or k == name:
            return why
    return None


def jours(im):
    """Les jours enfermés d'une image : les trous (alpha < 128) qu'on ne rejoint pas depuis le bord de l'image, chacun
    d'un seul tenant (voisins par les côtés). Rend le plus grand (en pixels), leur somme, la boîte du plus grand et le
    masque de tous."""
    from PIL import Image, ImageDraw
    a = im.getchannel("A")
    w, h = a.size
    m = Image.new("L", (w + 2, h + 2), 0)
    m.paste(a.point(lambda v: 255 if v >= 128 else 0), (1, 1))
    ImageDraw.floodfill(m, (0, 0), 128, thresh=0)
    tous = m.crop((1, 1, w + 1, h + 1)).point(lambda v: 255 if v == 0 else 0)
    reste = tous.copy()
    best, total, box = 0, 0, None
    while True:
        bb = reste.getbbox()
        if bb is None:
            break
        px = reste.load()
        seed = next((x, y) for y in range(bb[1], bb[3]) for x in range(bb[0], bb[2]) if px[x, y] == 255)
        ImageDraw.floodfill(reste, seed, 100, thresh=0)
        un = reste.point(lambda v: 255 if v == 100 else 0)
        n = un.histogram()[255]
        total += n
        if n > best:
            best, box = n, un.getbbox()
        reste = reste.point(lambda v: 0 if v == 100 else v)
    return best, total, box, tous


def enfermes(im):
    """Masque (mode L) des pixels à demi transparents À L'INTÉRIEUR d'une forme, et leur nombre. La forme : ce qui est
    au moins à moitié couvert (alpha ≥ 128), ses trous bouchés (ce qu'on ne rejoint pas depuis le bord), rongée de
    BORD pixels (le bord adouci d'un dessin est à demi transparent, normalement). Dedans, un pixel ni plein ni vide
    (VOILE) laisse voir ce qui est derrière : un carton, un meuble qu'on traverse du regard. Les vrais jours (entre deux
    montants, sous une étagère) sont vides : ils ne comptent pas."""
    from PIL import Image, ImageDraw, ImageChops, ImageFilter
    a = im.getchannel("A")
    w, h = a.size
    p = BORD + 1                                     # marge autour : le bord de l'image est le dehors
    couvert = a.point(lambda v: 255 if v >= 128 else 0)
    # trous bouchés : on remplit depuis le bord ce qui n'est pas couvert ; ce qui reste à 0 est enfermé
    m = Image.new("L", (w + 2 * p, h + 2 * p), 0)
    m.paste(couvert, (p, p))
    ImageDraw.floodfill(m, (0, 0), 128, thresh=0)
    forme = m.point(lambda v: 0 if v == 128 else 255)
    dedans = forme.filter(ImageFilter.MinFilter(2 * BORD + 1)).crop((p, p, w + p, h + p))
    # le bord adouci d'un vrai jour (entre deux ficelles, dans un trombone) n'est pas un voile : on écarte ce qui touche
    # (à BORD près) un pixel vide
    vide = a.point(lambda v: 255 if v < VOILE[0] else 0).filter(ImageFilter.MaxFilter(2 * BORD + 1))
    voile = a.point(lambda v: 255 if VOILE[0] <= v < PLEIN else 0)
    out = ImageChops.multiply(ImageChops.multiply(dedans, voile), ImageChops.invert(vide))
    n = sum(1 for v in out.getdata() if v)
    return out, n


def planche(name, im, mask, out_dir):
    """Gros plan : l'image sur fond criard, les pixels fautifs en vert vif, cadrés sur leur boîte (avec une marge)."""
    from PIL import Image
    bb = mask.getbbox()
    if bb is None:
        return None
    m = 24
    box = (max(0, bb[0] - m), max(0, bb[1] - m), min(im.width, bb[2] + m), min(im.height, bb[3] + m))
    bg = Image.new("RGBA", im.size, CRIARD)
    bg.alpha_composite(im)
    left = bg.crop(box)
    hi = bg.copy()
    hi.paste((0, 255, 60, 255), (0, 0), mask)
    right = hi.crop(box)
    k = max(1, min(4, int(420 / max(left.width, left.height))))
    left = left.resize((left.width * k, left.height * k), Image.NEAREST)
    right = right.resize((right.width * k, right.height * k), Image.NEAREST)
    sheet = Image.new("RGBA", (left.width * 2 + 12, left.height), (40, 40, 40, 255))
    sheet.paste(left, (0, 0))
    sheet.paste(right, (left.width + 12, 0))
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, name.replace("/", "_") + ".png")
    sheet.convert("RGB").save(path)
    return path


def images():
    """(nom, chemin) de toutes les images à transparence de art/decor/."""
    out = []
    for root, _dirs, files in os.walk(ART):
        for f in sorted(files):
            if f.endswith(".png"):
                rel = os.path.relpath(os.path.join(root, f), ART)
                out.append((rel[:-4], os.path.join(root, f)))
    return sorted(out)


def dessins():
    """Ce qui est cuit dans les fonds opaques, rendu seul à sa place : (nom, fonction, largeur de toile)."""
    import decor_jeu as dj
    import decor
    out = []
    for name in ("cabinets", "cabinet_plant", "clock", "desk", "button_mount", "lamp_local"):
        if hasattr(dj, name):
            out.append(("dessin/" + name, getattr(dj, name), dj.W))
    # les petits objets du guichet, chacun à sa place d'avant le 12 déc. 2026 (dessins encore là, même s'ils ne sont
    # plus posés) : on voit ainsi ce que chacun laissait voir à travers
    out += [
        ("dessin/tampon_encreur", lambda S: decor.stamp_set(S, dj.STAMP[0], dj.STAMP[1]), dj.W),
        ("dessin/pile_papiers", lambda S: decor.paper_stack(S, dj.CAM, -95, -60, 259, 279), dj.W),
        ("dessin/sonnette", lambda S: decor.bell(S, dj.BELL[0], dj.BELL[1]), dj.W),
        ("dessin/pot_crayons", lambda S: at(dj.pencil_cup(S), *dj.SPOT_B), dj.W),
        ("dessin/loupe", lambda S: at(dj.loupe(S), *dj.SPOT_A), dj.W),
        ("dessin/carte_postale", lambda S: at(dj.postcard(S), dj.POSTCARD[0], dj.POSTCARD[1], 1.0, rot=-6), dj.W),
        ("dessin/affiche", lambda S: at(decor.poster_perdu(S), 200, 200), dj.W),
    ]
    try:
        import coin_attente as ca
    except ImportError:
        ca = None
    if ca is not None:
        for name in ("board", "fountain", "rug", "chairs", "coat_rack", "pipe"):
            if hasattr(ca, name):
                out.append(("dessin/coin_" + name, getattr(ca, name), ca.W))
    try:
        import pieces_decor as pd
        for p in pd.PIECES:
            out.append(("dessin/piece_" + p["id"], p["draw"], pd.canvas_w(p)))
    except ImportError:
        pass
    return out


def revue(out_dir=None):
    from PIL import Image
    import export_decor as ed
    rows = []
    for name, path in images():
        im = Image.open(path).convert("RGBA")
        if im.getchannel("A").getextrema()[0] >= PLEIN:
            continue                                   # image opaque (fonds) : vue par ses dessins, plus bas
        mask, n = enfermes(im)
        rows.append((name, n, mask.getbbox(), permis(os.path.basename(name)), im, mask))
    for name, fn, w in dessins():
        im = ed.draw(fn, w, ed.H)
        mask, n = enfermes(im)
        rows.append((name, n, mask.getbbox(), permis(name.split("/")[-1]), im, mask))
    defauts = []
    k = ed.K
    for name, n, bb, why, im, mask in rows:
        # un jour enfermé : un trou vide dans la forme, par où l'on voit ce qui est derrière
        base = name.split("/")[-1]
        jour, _total, jb, trous = jours(im)
        if jour > (JOUR_MEUBLE if base in MEUBLES else JOUR):
            jzone = "x %d..%d, y %d..%d" % (jb[0] // k, jb[2] // k, jb[1] // k, jb[3] // k)
            jwhy = permis(base, JOURS_PERMIS)
            if jwhy:
                print("permis  %-34s jour %5d px  %s  (%s)" % (name, jour, jzone, jwhy))
            else:
                sheet = planche(name + "_jour", im, trous, out_dir) if out_dir else None
                print("DÉFAUT  %-34s jour enfermé de %d px  %s%s" % (name, jour, jzone, ("  -> " + sheet) if sheet else ""))
                defauts.append(name)
        if n < SEUIL:
            continue
        zone = "x %d..%d, y %d..%d" % (bb[0] // k, bb[2] // k, bb[1] // k, bb[3] // k) if bb else ""
        if why:
            print("permis  %-34s %6d px  %s  (%s)" % (name, n, zone, why))
            continue
        sheet = planche(name, im, mask, out_dir) if out_dir else None
        print("DÉFAUT  %-34s %6d px  %s%s" % (name, n, zone, ("  -> " + sheet) if sheet else ""))
        defauts.append(name)
    print("%d images et dessins revus, %d défaut(s)" % (len(rows), len(defauts)))
    return defauts


def planches(out_dir, cell=260, cols=6):
    """Toutes les images à transparence, chacune sur le fond criard, en planches de 6 × 4 : pour la revue à l'œil
    (traits qui passent par-dessus ce qui devrait les cacher, objets qui se traversent, ce que l'alpha ne dit pas)."""
    from PIL import Image, ImageDraw
    items = []
    for name, path in images():
        im = Image.open(path).convert("RGBA")
        if im.getchannel("A").getextrema()[0] >= PLEIN or permis(os.path.basename(name)):
            continue
        items.append((name, im))
    rows = 4
    n_sheet = 0
    for start in range(0, len(items), cols * rows):
        chunk = items[start:start + cols * rows]
        sheet = Image.new("RGBA", (cols * cell, rows * (cell + 18)), (40, 40, 40, 255))
        dr = ImageDraw.Draw(sheet)
        for i, (name, im) in enumerate(chunk):
            k = min(1.0, (cell - 8) / max(im.width, im.height))
            th = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
            bg = Image.new("RGBA", (cell - 8, cell - 8), CRIARD)
            bg.alpha_composite(th, ((bg.width - th.width) // 2, (bg.height - th.height) // 2))
            x, y = (i % cols) * cell + 4, (i // cols) * (cell + 18) + 4
            sheet.paste(bg, (x, y))
            dr.text((x, y + cell - 6), name, fill=(240, 240, 240, 255))
        n_sheet += 1
        sheet.convert("RGB").save(os.path.join(out_dir, "planche_%02d.png" % n_sheet))
    print("%d planches de revue dans %s" % (n_sheet, out_dir))


def main(argv):
    out_dir = None
    if "--sortie" in argv:
        out_dir = argv[argv.index("--sortie") + 1]
    elif os.path.isdir(os.path.dirname(VISUELS)):
        out_dir = VISUELS
    defauts = revue(out_dir)
    if "--planches" in argv and out_dir:
        os.makedirs(out_dir, exist_ok=True)
        planches(out_dir)
    if "--verifier" in argv and defauts:
        sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[1:])
