"""Points de prise de la pince, objet par objet (agent pince, 10 déc. 2026).

À lancer depuis la racine du dépôt, après tout nouvel export des objets :
    python3 -I dev/styles/v3_src/points_de_prise.py
Il lit `art/objets/NNN.png` (l'objet posé sur son ombre, 256 px pour une case de 128) et écrit sur la sortie standard le
bloc `const GRIP := {...}` à coller dans `scripts/ui/item_flight.gd`.

Pour chaque objet, dans le repère de l'ItemView (case de 128 centrée en (60, 58)) :
    x     : le milieu de l'objet (centre de sa silhouette pleine, l'ombre exclue) : c'est par là qu'il pend droit
    y     : le point de serrage (là où les mâchoires se rejoignent), sous le haut de l'objet à cet x : un tiers de la
            matière, entre 10 et 30 px ; pour une partie fine (anse, bord d'anneau), juste dessous
    haut  : le haut de l'objet à cet x
"""
import glob
import os
import sys

from PIL import Image

SEUIL = 200          # alpha au-dessus duquel un pixel est « l'objet » (l'ombre au sol est plus légère)
DEMI_BANDE = 6       # demi-largeur (px image) de la bande où l'on cherche le haut : l'ouverture intérieure des mâchoires


def analyse(path):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    a = im.split()[3].load()
    k = 128.0 / w
    cols = {}
    sx = 0.0
    n = 0
    for x in range(w):
        ys = [y for y in range(h) if a[x, y] > SEUIL]
        if ys:
            cols[x] = (ys[0], ys[-1])
            sx += x * len(ys)
            n += len(ys)
    # le milieu de l'objet : le centre de sa silhouette pleine (c'est par là qu'il pend droit)
    cx = round(sx / n)
    # si cette colonne est vide (objet en deux morceaux), la colonne pleine la plus proche
    if cx not in cols:
        cx = min(cols, key=lambda x: abs(x - cx))
    band = sorted(cols[x][0] for x in range(cx - DEMI_BANDE, cx + DEMI_BANDE + 1) if x in cols)
    top = cols[cx][0]
    med = band[len(band) // 2]
    if abs(med - top) <= 12:
        top = med
    # épaisseur de matière sous ce haut (une anse, un bord d'anneau : quelques pixels ; un objet plein : toute sa hauteur)
    y = max(top, cols[cx][0])
    run = 0
    while y < h and a[cx, y] > SEUIL:
        run += 1
        y += 1
    run *= k
    if run > 12.0:
        bite = min(max(run / 3.0, 10.0), 30.0)   # objet plein : les mâchoires mordent dans son tiers haut
    else:
        bite = run / 2.0 + 6.0                   # partie fine : elle tient au creux des mâchoires refermées
    # repère de l'ItemView : la case de 128 est centrée en (60, 58)
    return round(cx * k - 4.0), round(top * k - 6.0 + bite), round(top * k - 6.0)


def main():
    out = []
    for path in sorted(glob.glob("art/objets/[0-9][0-9][0-9].png")):
        ident = int(os.path.basename(path)[:3])
        out.append((ident, analyse(path)))
    print("const GRIP := {")
    line = "\t"
    for ident, (x, y, top) in out:
        cell = "%d: Vector3i(%d, %d, %d), " % (ident, x, y, top)
        if len(line) + len(cell) > 118:
            print(line.rstrip())
            line = "\t"
        line += cell
    print(line.rstrip())
    print("}")
    print("# %d objets" % len(out), file=sys.stderr)


if __name__ == "__main__":
    main()
