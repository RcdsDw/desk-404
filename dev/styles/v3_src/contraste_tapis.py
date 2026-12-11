# -*- coding: utf-8 -*-
"""Desk 404 · contraste des objets sur le tapis : quels objets sombres se perdent sur la bande de caoutchouc ?

Usage (dans WSL, après `source ~/xroot/xenv.sh`, depuis ce dossier) :
    python3 contraste_tapis.py            classement des 75 objets, du plus sombre au plus clair
    python3 contraste_tapis.py --planche  écrit aussi dans DESK404_TMP la planche des objets sur la bande, jour et nuit

Mesures (11 déc. 2026). Chaque objet est rendu comme par export_objets.py (posé, grain compris), SANS son liseré ni son
ombre au sol, puis réduit à la taille du jeu (case de 128 px) ; ses pixels pleins (alpha ≥ 200) sont comparés à la bande :
  - la bande : les pixels de art/decor/fond_bas.png où les objets sont posés (y écran 592 à 672), médiane de leur
    luminance, teintés par l'heure (`"room"` de DecorData.MOMENTS, lus dans scripts/art/decor_data.gd). Les objets, eux,
    ne sont jamais teintés (ils sont dans Counter.belt_clip, hors de la couche teintée) : la nuit, la bande s'assombrit et
    bleuit, pas l'objet ;
  - « sombre » : la part de la surface de l'objet plus sombre que la bande de jour (luminance relative WCAG) ;
  - « méd. » : la luminance médiane de l'objet, et son contraste WCAG avec la bande à chaque heure.
Un objet est sombre quand plus de la moitié de sa surface est plus sombre que la bande de jour (sa médiane passe sous
celle de la bande) : son cerne d'encre ne le détache plus du caoutchouc, et la nuit (bande assombrie) le contraste tombe
sous 1,5:1. Ce sont les objets de `LISERE` (export_objets.py), qui reçoivent un fin liseré clair.
"""
import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import export_objets as E   # noqa: E402

ROOT = E.ROOT
TMP = E.TMP
BAND_Y = (592.0, 672.0)        # écran : là où les objets touchent la bande (sol des objets à y ≈ 655)
FOND_BAS_Y = 388.0             # DecorData.PIECES["fond_bas"] : origine de l'image (deux fois plus fine que l'écran)
SOLID = 200                    # alpha d'un pixel plein (comme points_de_prise.py) : ni l'ombre ni le verre


def lin(v):
    v /= 255.0
    return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4


def lum(c):
    return 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2])


def ratio(a, b):
    return (max(a, b) + 0.05) / (min(a, b) + 0.05)


def moments():
    """{moment: (r, g, b)} : la teinte de la pièce à chaque heure, lue dans decor_data.gd (aucune valeur recopiée)."""
    src = open(os.path.join(ROOT, "scripts", "art", "decor_data.gd"), encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'"(\w+)": \{"room": Color\(([\d.]+), ([\d.]+), ([\d.]+)\)', src):
        out[m.group(1)] = tuple(float(m.group(i)) for i in (2, 3, 4))
    if "jour" not in out or "nuit" not in out:
        sys.exit("contraste_tapis : teintes de l'heure introuvables dans decor_data.gd")
    return out


def band_lums(tints):
    """{moment: luminance médiane de la bande sous les objets}."""
    from PIL import Image
    im = Image.open(os.path.join(ROOT, "art", "decor", "fond_bas.png")).convert("RGB")
    y0, y1 = int((BAND_Y[0] - FOND_BAS_Y) * 2), int((BAND_Y[1] - FOND_BAS_Y) * 2)
    px = im.load()
    band = [px[x, y] for y in range(y0, y1, 3) for x in range(0, im.size[0], 3)]
    out = {}
    for m, t in tints.items():
        ls = sorted(lum((c[0] * t[0], c[1] * t[1], c[2] * t[2])) for c in band)
        out[m] = ls[len(ls) // 2]     # médiane : les joints et les reflets ne comptent pas
    return out


def object_image(i, f):
    """L'objet posé tel qu'exporté (grain compris), sans liseré ni ombre, à la taille du jeu (128 px)."""
    from PIL import Image
    box = E.solid_bbox(f)
    obj, _ = E.placed(f, box)
    return E.grain(obj, 4040 + i).resize((128, 128), Image.LANCZOS)


def measure(im, bands):
    """(part plus sombre que la bande de jour, luminance médiane) des pixels pleins de `im`."""
    px = im.load()
    ls = sorted(lum(px[x, y]) for y in range(im.size[1]) for x in range(im.size[0]) if px[x, y][3] >= SOLID)
    return sum(1 for l in ls if l < bands["jour"]) / float(len(ls)), ls[len(ls) // 2]


def main(planche=False):
    tints = moments()
    bands = band_lums(tints)
    order = list(tints)
    print("bande du tapis (médiane) : " + ", ".join("%s L=%.3f" % (m, bands[m]) for m in order)
          + "  (#7b788e : L=%.3f)" % lum((0x7b, 0x78, 0x8e)))
    cat, names = E.catalogue()
    by_id = {v: k for k, v in names.items()}
    rows = []
    for i in sorted(cat):
        im = object_image(i, cat[i])
        dark, med = measure(im, bands)
        rows.append((-dark, i, by_id[i], dark, med, {m: ratio(med, bands[m]) for m in order}, im))
    rows.sort()
    print("contraste : luminance médiane de l'objet contre la bande, à chaque heure")
    print("%-4s %-34s %7s %6s | %s" % ("id", "objet", "sombre", "méd.", "  ".join("%5s" % m[:5] for m in order)))
    dark_ids = set()
    for _, i, nm, dark, med, rat, _ in rows:
        if dark > 0.5:
            dark_ids.add(i)
        print("%03d  %-34s %6.0f%% %6.3f | %s%s" % (
            i, nm[:34], 100 * dark, med, "  ".join("%5.2f" % rat[m] for m in order), "   liseré" if i in E.LISERE else ""))
    print("objets sombres (plus de la moitié de la surface sous la bande de jour) : %d → %s"
          % (len(dark_ids), ", ".join("%d %s" % (i, by_id[i]) for i in sorted(dark_ids))))
    missing, extra = dark_ids - set(E.LISERE), set(E.LISERE) - dark_ids
    if missing:
        print("À AJOUTER à LISERE (export_objets.py) : " + ", ".join("%d %s" % (i, by_id[i]) for i in sorted(missing)))
    if extra:
        print("Dans LISERE sans être sombre : " + ", ".join("%d %s" % (i, by_id[i]) for i in sorted(extra)))
    if not missing and not extra:
        print("LISERE (export_objets.py) est à jour.")
    if planche:
        sheet(rows, tints)


def sheet(rows, tints):
    """Planche : les objets du plus sombre au plus clair, sur la bande de jour puis de nuit (sans liseré)."""
    from PIL import Image
    band = Image.open(os.path.join(ROOT, "art", "decor", "fond_bas.png")).convert("RGB")
    y0 = int((BAND_Y[0] - 32 - FOND_BAS_Y) * 2)
    strip = band.crop((0, y0, 1760, y0 + 256)).resize((880, 128), Image.LANCZOS)
    cols = 15
    nrow = (len(rows) + cols - 1) // cols
    out = Image.new("RGB", (cols * 128, 2 * nrow * 128), (40, 36, 48))
    for k, m in enumerate(("jour", "nuit")):
        t = tints[m]
        tinted = Image.merge("RGB", [ch.point(lambda v, f=f: int(v * f)) for ch, f in zip(strip.split(), t)])
        for n, row in enumerate(rows):
            x0 = (n % cols) * 50 % 700
            cell = tinted.crop((x0, 0, x0 + 128, 128)).convert("RGBA")
            cell = Image.alpha_composite(cell, row[6])
            out.paste(cell.convert("RGB"), ((n % cols) * 128, (n // cols + k * nrow) * 128))
    path = os.path.join(TMP, "contraste_tapis.png")
    out.save(path)
    print("planche : %s" % path)


if __name__ == "__main__":
    main("--planche" in sys.argv[1:])
