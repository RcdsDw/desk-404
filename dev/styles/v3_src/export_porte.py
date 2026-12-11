# -*- coding: utf-8 -*-
"""Desk 404 · la porte de la salle d'attente, ouverte : ses images pour le jeu (11 déc. 2026).

Fermée, la porte est peinte dans le fond du décor (`decor_jeu.room`, exporté par `export_decor.py`). Ouverte, le jeu
(`scripts/ui/soul_door.gd`) pose dans l'ouverture, de l'arrière vers l'avant :
  art/decor/porte/couloir.png      la salle d'attente vue par la porte : sol, mur du fond éclairé, ébrasement (opaque)
  art/decor/porte/ombre_1..6.png   les ombres de la file d'attente, une par silhouette (le jeu les place et les fait respirer)
  art/decor/porte/battant.png      le battant tel qu'il est peint dans le fond, affiche comprise : le jeu le fait pivoter
  art/decor/porte/devant.png       ce qui, sur le guichet, passe devant la porte (le haut du pot à crayons)
  scripts/art/door_data.gd         table GDScript GÉNÉRÉE : place des images, caméra, battant, file, entrée de l'âme
Le battant et ce qui passe devant la porte sont pris sur le fond lui-même (même rendu, même grain) : `export_decor.py`
appelle `export_all(fond)` dès qu'il a rendu le fond. Pour tout refaire : `python3 export_decor.py` (ou ce script sans
option, qui le lance).

Usage :
    python3 export_porte.py                 tout le décor, porte comprise (lance export_decor.py)
    python3 export_porte.py --apercu DIR    aperçus de la porte entrouverte, ouverte, de nuit (images déjà exportées)
    python3 export_porte.py --essai DIR     les mêmes aperçus, rendus à neuf, sans rien écrire dans le dépôt (réglages)
"""
import math, os, sys
from kit import *
import decor_jeu as dj
import export_decor as ed
import porte

REPO = ed.REPO
OUT = os.path.join(REPO, "art", "decor", "porte")
DATA_GD = os.path.join(REPO, "scripts", "art", "door_data.gd")
K = ed.K
SEED = 4100                                   # grain du couloir ; les ombres : SEED + 11 …
SHADOW_CANVAS = (220, 240)                    # toile de rendu d'une ombre (pixels du jeu), bas de l'ourlet en SHADOW_ORIGIN
SHADOW_ORIGIN = (110.0, 225.0)
ENTRY_Z = dj.ZB - 8.0                         # l'âme qui entre paraît sur le seuil, juste devant le mur…
ENTRY_FX = 0.42                               # … vers le milieu de l'ouverture (part de sa largeur à l'écran)
PIECES = {}


# ------------------------------------------------------------------ géométrie
def grid_box(r):
    """Rectangle du jeu (x, y, w, h) -> boîte d'image calée sur les pixels du jeu, à l'intérieur du rectangle."""
    x0, y0 = math.ceil(r[0] - 1e-6), math.ceil(r[1] - 1e-6)
    x1, y1 = math.floor(r[0] + r[2] + 1e-6), math.floor(r[1] + r[3] + 1e-6)
    return (x0 * K, y0 * K, x1 * K, y1 * K)


def game_rect(box):
    return (box[0] / K, box[1] / K, (box[2] - box[0]) / K, (box[3] - box[1]) / K)


def clip_box():
    """Ce que la porte ouverte recouvre : l'ouverture sans son cerne d'encre (1 px de chaque côté), jusqu'au guichet."""
    x, y, w, h = porte.opening_rect()
    return grid_box((x + 1.0, y + 1.0, w - 2.0, dj.CUT - y - 1.0))


def leaf_box():
    """L'image du battant : toute l'ouverture (ouvert, son bas remonte au-dessus du plateau du guichet)."""
    return grid_box(porte.opening_rect())


def entry_start():
    """L'âme qui entre : ses pieds sur le seuil (écran), sa taille là (part de sa taille au guichet). Ses pieds sont à la
    hauteur où ils seront au guichet (la caméra du décor le dit : une âme au guichet est à Z = porte.Z_REST)."""
    cam = dj.CAM
    fy = ed.SOUL_REST[1] + ed.SOUL_FEET[1]
    Y = cam.cy - (fy - cam.vy) * porte.Z_REST / cam.f
    x, y, w, h = porte.opening_rect()
    X = cam.cx + (x + w * ENTRY_FX - cam.vx) * ENTRY_Z / cam.f
    return cam.p(X, Y, ENTRY_Z), porte.Z_REST / ENTRY_Z


# ------------------------------------------------------------------ images
def save(name, im, box, out, seed=None, opaque=False, extra=None):
    os.makedirs(out, exist_ok=True)
    crop = im.crop(box)
    if seed is not None:
        crop = ed.grain(crop, seed, opaque)
    crop.save(os.path.join(out, name + ".png"), optimize=True)
    e = {"rect": game_rect(box)}
    if extra:
        e.update(extra)
    PIECES[name] = e
    return crop


def room_only():
    """La pièce seule (porte fermée comprise), sans le guichet ni ce qui est posé dessus : même toile et même grain que
    le fond d'`export_decor` (là où rien ne passe devant, les pixels sont les mêmes)."""
    return ed.grain(ed.draw(lambda S: dj.room(S, "cadre")), 4040, opaque=True)


def export_all(full, out=OUT, data=True):
    """`full` : le fond entier tel qu'`export_decor` vient de le rendre (opaque, grain compris)."""
    from PIL import Image, ImageChops
    PIECES.clear()
    os.makedirs(out, exist_ok=True)
    room = room_only()
    # le battant : tel qu'il est peint, sans le guichet devant son bas
    save("battant", room, leaf_box(), out)
    # ce qui passe devant la porte : là où le fond diffère de la pièce seule, dans l'ouverture
    cb = clip_box()
    a, b = full.convert("RGB").crop(cb), room.crop(cb)
    r, g, bl = ImageChops.difference(a, b).split()
    mask = ImageChops.lighter(ImageChops.lighter(r, g), bl).point(lambda v: 255 if v > 0 else 0)
    bb = mask.getbbox()
    if bb is not None:
        bb = ed.snap(bb)
        front = a.convert("RGBA")
        front.putalpha(mask)
        box = (cb[0] + bb[0], cb[1] + bb[1], cb[0] + bb[2], cb[1] + bb[3])
        canvas = Image.new("RGBA", full.size)
        canvas.paste(front, (cb[0], cb[1]))
        save("devant", canvas, box, out)
    # la salle d'attente, opaque, rognée à ce que la porte recouvre
    save("couloir", ed.draw(lambda S: porte.corridor(S)), cb, out, seed=SEED, opaque=True)
    # les ombres de la file, une par silhouette, à l'échelle de la place la plus proche (le jeu les réduit au loin)
    cw, ch = SHADOW_CANVAS
    ox, oy = SHADOW_ORIGIN
    for j in range(len(porte.SHAPES)):
        im = ed.draw(lambda S, j=j: at(porte.silhouette(S, j)[0], ox, oy, porte.SHADOW_BASE), cw, ch)
        bb = ed.bbox(im)
        if bb is None or bb[0] <= 0 or bb[1] <= 0 or bb[2] >= cw * K or bb[3] >= ch * K:
            sys.exit("export_porte : l'ombre %d sort de sa toile de rendu." % (j + 1))
        box = ed.snap(bb)
        save("ombre_%d" % (j + 1), im, box, out, seed=SEED + 11 + j,
             extra={"origin": (ox - box[0] / K, oy - box[1] / K)})
    # images d'un export précédent qui n'existent plus
    for f in os.listdir(out):
        base = f[:-11] if f.endswith(".png.import") else (f[:-4] if f.endswith(".png") else None)
        if base is not None and base not in PIECES:
            os.remove(os.path.join(out, f))
    if data:
        write_data()
    print("porte : %d images dans %s" % (len(PIECES), out))


# ------------------------------------------------------------------ table du jeu
def write_data():
    gd, vec, r2 = ed.gd, ed.vec, ed.r2
    s = porte.spot()
    cam = dj.CAM
    fr = tuple(round(v, 1) for v in porte.frame_rect())
    op = tuple(round(v, 1) for v in porte.opening_rect())
    (ex, ey), es = entry_start()
    L = []
    L.append("class_name DoorData")
    L.append("extends RefCounted")
    L.append("## GÉNÉRÉ par `dev/styles/v3_src/export_porte.py` (lancé par export_decor.py) : ne pas modifier à la main.")
    L.append("## La porte de la salle d'attente, dans le mur du fond, à droite de l'âme (11 déc. 2026). Fermée, elle est peinte")
    L.append("## dans fond_haut ; ouverte, SoulDoor pose dans son ouverture les images de `res://art/decor/porte/` (au double")
    L.append("## de la taille du jeu ; leur place dans la scène en pixels du jeu, scène de 880 × 720).")
    L.append("")
    L.append('const DIR := "res://art/decor/porte/"')
    L.append("const FRAME := %s      # la porte et son chambranle, à l'écran (sous y = 388, le guichet passe devant)" % r2(fr))
    L.append("const OPENING := %s    # son ouverture" % r2(op))
    L.append("const CLIP := %s          # ce que la porte ouverte recouvre : l'ouverture sans son cerne, jusqu'au guichet" % r2(game_rect(clip_box())))
    L.append("## La caméra du décor : le point (X, Y, Z) du monde (cm) est à l'écran en (VX + F × (X − CAM_X) / Z, VY − F × (Y − EYE) / Z).")
    L.append("const VX := %s" % gd(cam.vx))
    L.append("const VY := %s" % gd(cam.vy))
    L.append("const F := %s" % gd(cam.f))
    L.append("const EYE := %s" % gd(cam.cy))
    L.append("const CAM_X := %s" % gd(cam.cx))
    L.append("## Le battant : X de ses gonds, plan du mur (Z), largeur et hauteur (cm) ; LEAF_SIDE : -1, il s'ouvre vers la gauche")
    L.append("## (gonds à droite), 1 vers la droite. Il pivote vers la salle d'attente, jusqu'à OPEN_DEG degrés.")
    L.append("const HINGE_X := %s" % gd(porte.hinge_x()))
    L.append("const WALL_Z := %s" % gd(dj.ZB))
    L.append("const LEAF_W := %s" % gd(s["w"]))
    L.append("const LEAF_H := %s" % gd(s["h"]))
    L.append("const LEAF_SIDE := %s" % gd(-1.0 if s["hinge"] == "droite" else 1.0))
    L.append("const OPEN_DEG := %s" % gd(porte.OPEN_DEG))
    L.append("## Images : rect = place dans la scène ; origin = milieu du bas de l'ourlet dans l'image (ombres de la file).")
    L.append("const PIECES := {")
    for name in sorted(PIECES):
        e = PIECES[name]
        parts = ['"rect": %s' % r2(e["rect"])]
        if "origin" in e:
            parts.append('"origin": %s' % vec(e["origin"]))
        L.append('\t"%s": {%s},' % (name, ", ".join(parts)))
    L.append("}")
    L.append("const SHADOWS := %d                     # ombres de la file : ombre_1 … ombre_%d" % (len(porte.SHAPES), len(porte.SHAPES)))
    L.append("## Les places de la file, de la plus proche à la plus lointaine : [bas de l'ourlet (écran), échelle de l'image, opacité].")
    slots = []
    for i in range(len(porte.SLOTS)):
        sx, sy, sc = porte.slot_place(i)
        slots.append("[%s, %s, %s]" % (vec((round(sx, 2), round(sy, 2))), gd(round(sc / porte.SHADOW_BASE, 4)), gd(porte.queue_alpha(i))))
    L.append("const SLOTS := [%s]" % ", ".join(slots))
    L.append("## L'âme qui entre : ses pieds sur le seuil (écran), sa taille là (part de sa taille au guichet).")
    L.append("const ENTRY_FEET := %s" % vec((round(ex, 2), round(ey, 2))))
    L.append("const ENTRY_SCALE := %s" % gd(round(es, 4)))
    L.append("")
    with open(DATA_GD, "w") as fh:
        fh.write("\n".join(L))


# ------------------------------------------------------------------ aperçus, composés comme le jeu
def solve_perspective(dst, src):
    """Coefficients PIL (PERSPECTIVE) qui envoient chaque point de `dst` (sortie) sur le point de `src` (entrée)."""
    A, B = [], []
    for (x, y), (u, v) in zip(dst, src):
        A.append([x, y, 1, 0, 0, 0, -u * x, -u * y]); B.append(u)
        A.append([0, 0, 0, x, y, 1, -v * x, -v * y]); B.append(v)
    n = 8
    M = [row[:] + [b] for row, b in zip(A, B)]
    for c in range(n):
        p = max(range(c, n), key=lambda r: abs(M[r][c]))
        M[c], M[p] = M[p], M[c]
        for r in range(n):
            if r != c:
                f = M[r][c] / M[c][c]
                M[r] = [a - f * b for a, b in zip(M[r], M[c])]
    return [M[i][n] / M[i][i] for i in range(n)]


def door_layer(ajar, out=OUT, head=0):
    """La porte ouverte de `ajar` (0..1) : couloir, ombres (la silhouette head + i à la place i), battant, devant ; rogné
    à ce qu'elle recouvre. Image pleine scène, au double."""
    from PIL import Image, ImageDraw

    def img(name):
        return Image.open(os.path.join(out, name + ".png")).convert("RGBA")

    W, H = ed.W * K, ed.H * K
    layer = Image.new("RGBA", (W, H))

    def put(im, x, y):
        layer.alpha_composite(im, (int(round(x * K)), int(round(y * K))))

    r = PIECES["couloir"]["rect"]
    put(img("couloir"), r[0], r[1])
    for i in reversed(range(len(porte.SLOTS))):
        sx, sy, sc = porte.slot_place(i)
        j = (head + i) % len(porte.SHAPES)
        name = "ombre_%d" % (j + 1)
        im = img(name)
        k = sc / porte.SHADOW_BASE
        im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
        a = im.getchannel("A").point(lambda v, al=porte.queue_alpha(i): int(v * al))
        im.putalpha(a)
        o = PIECES[name]["origin"]
        put(im, sx - o[0] * k, sy - o[1] * k)
    th = porte.OPEN_DEG * ajar
    leaf = img("battant")
    tw, tht = leaf.size
    lr = PIECES["battant"]["rect"]
    ox, oy, ow, oh = porte.opening_rect()
    # coins du battant fermé dans l'image (le rectangle de l'image est un peu à l'intérieur de l'ouverture)
    def tex(px, py):
        return ((px - lr[0]) * K, (py - lr[1]) * K)
    if porte.spot()["hinge"] == "droite":
        src = [tex(ox + ow, oy), tex(ox, oy), tex(ox, oy + oh), tex(ox + ow, oy + oh)]
    else:
        src = [tex(ox, oy), tex(ox + ow, oy), tex(ox + ow, oy + oh), tex(ox, oy + oh)]
    dst = [(px * K, py * K) for px, py in porte.leaf_corners(th)]
    warped = leaf.transform((W, H), Image.PERSPECTIVE, solve_perspective(dst, src), Image.BICUBIC)
    dark = 1.0 - 0.22 * math.sin(math.radians(th))
    rr, gg, bb, aa = warped.split()
    rr, gg, bb = (c.point(lambda v: int(v * dark)) for c in (rr, gg, bb))
    layer.alpha_composite(Image.merge("RGBA", (rr, gg, bb, aa)))
    if "devant" in PIECES:
        r = PIECES["devant"]["rect"]
        put(img("devant"), r[0], r[1])
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rectangle(clip_box(), fill=255)
    out_im = Image.new("RGBA", (W, H))
    out_im.paste(layer, (0, 0), Image.composite(layer.getchannel("A"), Image.new("L", (W, H), 0), mask))
    return out_im


def apercu(dest, base=None, out=OUT):
    """Aperçus : la porte entrouverte, ouverte, de nuit (teinte de la pièce) ; gros plan au triple et scène entière."""
    from PIL import Image
    os.makedirs(dest, exist_ok=True)
    if base is None:
        base = Image.open(os.path.join(ed.OUT, "fond_haut.png"))
    base = base.convert("RGBA").crop((0, 0, ed.W * K, ed.CUT * K))
    canvas = Image.new("RGBA", (ed.W * K, ed.H * K))
    canvas.paste(base, (0, 0))
    fx, fy, fw, fh = porte.frame_rect()
    zoom = (int((fx - 40) * K), int((fy - 30) * K), int((fx + fw + 40) * K), int(ed.CUT * K))
    night = ed.MOMENTS["nuit"]["room"]
    for label, ajar, head, tint in (("fermee", 0.0, 0, None), ("entrouverte", 0.3, 0, None), ("ouverte", 1.0, 0, None),
                                    ("ouverte_suivante", 1.0, 1, None), ("nuit", 1.0, 0, night)):
        im = canvas.copy()
        if ajar > 0.0:
            im.alpha_composite(door_layer(ajar, out, head))
        if tint:
            im = ed.tinted(im, tint)
        z = im.crop(zoom)
        z = z.resize((z.width * 3 // K, z.height * 3 // K), Image.LANCZOS)
        z.save(os.path.join(dest, "porte_%s.png" % label))
        if label == "ouverte":
            im.crop((0, 0, ed.W * K, ed.CUT * K)).resize((ed.W, ed.CUT), Image.LANCZOS).save(os.path.join(dest, "scene_ouverte.png"))
    print("aperçus :", dest)


def essai(dest):
    """Rendu à neuf de la porte et de ses images (dans `dest`, rien dans le dépôt), puis les aperçus. Le fond est composé
    comme celui d'export_decor (dj.room + le guichet et ce qu'il porte)."""
    def fond(S):
        return (dj.room(S, "cadre") + dj.desk(S) + dj.deco_under(S) + dj.desk_things(S) + dj.deco_over(S) + dj.belt(S, False)
                + dj.button_mount(S))
    full = ed.grain(ed.draw(fond), 4040, opaque=True)
    pieces = os.path.join(dest, "images")
    export_all(full, pieces, data=False)
    apercu(dest, full, pieces)
    print("ouverture", [round(v, 1) for v in porte.opening_rect()], "porte", [round(v, 1) for v in porte.frame_rect()],
          "couverte", game_rect(clip_box()), "entrée", entry_start())


def main(argv):
    if "--apercu" in argv:
        read_pieces()
        apercu(argv[argv.index("--apercu") + 1])
    elif "--essai" in argv:
        essai(argv[argv.index("--essai") + 1])
    else:
        ed.main([])


def read_pieces():
    """Relit la table GDScript (pour --apercu) : la place des images exportées."""
    import re
    src = open(DATA_GD).read()
    for m in re.finditer(r'\t"(\w+)": \{"rect": Rect2\(([^)]*)\)(?:, "origin": Vector2\(([^)]*)\))?\},', src):
        e = {"rect": tuple(float(v) for v in m.group(2).split(","))}
        if m.group(3):
            e["origin"] = tuple(float(v) for v in m.group(3).split(","))
        PIECES[m.group(1)] = e


if __name__ == "__main__":
    main(sys.argv[1:])
