# -*- coding: utf-8 -*-
"""Desk 404 · la porte de sortie des âmes : ses images pour le jeu (12 déc. 2026). Dessin : `porte_sortie.py`.

Le coin que découvre le registre replié (`coin_fond`, exporté par `export_decor.py`) garde nu le mur du fond derrière
la porte (x 985..1135, y 135..440) : la porte n'est pas peinte dans le fond, le jeu (`scripts/ui/exit_door.gd`) la pose
par-dessus, de l'arrière vers l'avant :
  art/decor/sortie/halo.png        la lumière qui déborde de la porte ouverte (sur le carrelage, autour du chambranle)
  art/decor/sortie/lumiere.png     ce qu'on voit par la porte ouverte : le seuil, le tableau droit, la clarté (opaque)
  art/decor/sortie/battant.png     le battant fermé, plaque « SORTIE » comprise : le jeu le fait pivoter
  art/decor/sortie/cadre.png       le chambranle et son ombre sur le mur, l'ouverture vide ; le fil de lumière sous la porte
  scripts/art/exit_door_data.gd    table GDScript GÉNÉRÉE : place des images, caméra, battant, passage de l'âme
Ce script n'écrit rien d'autre (il ne relance pas `export_decor.py`).

Usage :
    python3 export_sortie.py                  les images et la table
    python3 export_sortie.py --apercu DIR     aperçus composés comme le jeu (fermée, entrouverte, ouverte, de nuit),
                                              sur le coin rendu à neuf, mur nu derrière la porte (DIR/coin_nu.png)
    python3 export_sortie.py --essai DIR      les mêmes aperçus, images rendues à neuf dans DIR (rien dans le dépôt)
"""
import math, os, sys
from kit import *
import decor_jeu as dj
import export_decor as ed
import porte
import porte_sortie as ps

REPO = ed.REPO
OUT = os.path.join(REPO, "art", "decor", "sortie")
DATA_GD = os.path.join(REPO, "scripts", "art", "exit_door_data.gd")
K = ed.K
W, H = 1280, 720                              # la porte est à droite de x = 880 : toile de l'écran entier
SEED = 4200                                   # grain : cadre SEED, battant + 1, lumière + 2, halo + 3
HEM_Z = dj.ZB - 2.0                           # l'âme passe le seuil : juste devant le mur…
HEM_Y = 22.0                                  # … le bas de son ourlet à 22 cm du sol (au guichet : 55 cm)
PIECES = {}


# ------------------------------------------------------------------ géométrie
def grid_box(r):
    """Rectangle du jeu (x, y, w, h) -> boîte d'image calée sur les pixels du jeu, à l'intérieur du rectangle."""
    x0, y0 = math.ceil(r[0] - 1e-6), math.ceil(r[1] - 1e-6)
    x1, y1 = math.floor(r[0] + r[2] + 1e-6), math.floor(r[1] + r[3] + 1e-6)
    return (x0 * K, y0 * K, x1 * K, y1 * K)


def game_rect(box):
    return (box[0] / K, box[1] / K, (box[2] - box[0]) / K, (box[3] - box[1]) / K)


def leaf_box():
    """Le battant : toute l'ouverture (calée à l'intérieur ; le cerne du chambranle couvre le reste)."""
    return grid_box(ps.opening_rect())


def light_box():
    """La lumière : l'ouverture et presque 1 px autour, sous le cerne du chambranle (rendue jusqu'à 1 px autour)."""
    x, y, w, h = ps.opening_rect()
    return grid_box((x - 0.9, y - 0.9, w + 1.8, h + 1.8))


def keep_rect():
    """Ce que garde l'âme qui a passé le seuil : l'ouverture sans son cerne (le chambranle passe devant le reste)."""
    x, y, w, h = ps.opening_rect()
    return (x + 1.0, y + 1.0, w - 2.0, h - 2.0)


def hem_point():
    """Le bas de l'ourlet de l'âme qui passe le seuil (écran), au milieu de l'ouverture."""
    s = ps.SPOT
    return dj.CAM.p(s["x0"] + s["w"] / 2.0, HEM_Y, HEM_Z)


# ------------------------------------------------------------------ images
def draw(fn):
    return ed.draw(fn, W, H)


def save(name, im, box, out, seed, opaque=False):
    os.makedirs(out, exist_ok=True)
    crop = ed.grain(im.crop(box), seed, opaque)
    crop.save(os.path.join(out, name + ".png"), optimize=True)
    PIECES[name] = {"rect": game_rect(box)}
    return crop


def frame_image():
    """Le chambranle, l'ouverture vidée (à l'intérieur du cerne), puis le fil de lumière sous la porte."""
    from PIL import Image, ImageDraw
    im = draw(ps.frame)
    x, y, w, h = keep_rect()
    hole = (math.ceil(x * K), math.ceil(y * K), math.floor((x + w) * K), math.floor((y + h) * K))
    a = im.getchannel("A")
    ImageDraw.Draw(a).rectangle((hole[0], hole[1], hole[2] - 1, hole[3] - 1), fill=0)
    im.putalpha(a)
    lx, ly, lw, lh = ps.light_line()
    fil = draw(lambda S: rect(lx, ly, lw, lh, r=0.7, fill=ps.LIGHT_WARM, opacity=".9")
               + rect(lx + lw * 0.1, ly + 0.2, lw * 0.8, lh * 0.6, r=0.4, fill=ps.LIGHT_CORE, opacity=".8"))
    im.alpha_composite(fil)
    return im


def export_all(out=OUT, data=True):
    PIECES.clear()
    os.makedirs(out, exist_ok=True)
    fr = frame_image()
    save("cadre", fr, ed.snap(ed.bbox(fr)), out, SEED)
    save("battant", draw(ps.leaf), leaf_box(), out, SEED + 1)
    save("lumiere", draw(ps.beyond), light_box(), out, SEED + 2, opaque=True)
    halo = draw(ps.spill)
    save("halo", halo, ed.snap(ed.bbox(halo, thr=3)), out, SEED + 3)
    for f in os.listdir(out):
        base = f[:-11] if f.endswith(".png.import") else (f[:-4] if f.endswith(".png") else None)
        if base is not None and base not in PIECES:
            os.remove(os.path.join(out, f))
    if data:
        write_data()
    print("porte de sortie : %d images dans %s" % (len(PIECES), out))


# ------------------------------------------------------------------ table du jeu
def write_data():
    gd, vec, r2 = ed.gd, ed.vec, ed.r2
    s = ps.SPOT
    cam = dj.CAM
    fr = tuple(round(v, 2) for v in ps.frame_rect())
    op = tuple(round(v, 2) for v in ps.opening_rect())
    kp = tuple(round(v, 2) for v in keep_rect())
    hx, hy = hem_point()
    L = []
    L.append("class_name ExitDoorData")
    L.append("extends RefCounted")
    L.append("## GÉNÉRÉ par `dev/styles/v3_src/export_sortie.py` : ne pas modifier à la main, relancer l'export.")
    L.append("## La porte de sortie des âmes (12 déc. 2026), dans le mur du fond du coin que découvre le registre replié. ExitDoor")
    L.append("## pose les images de `res://art/decor/sortie/` (au double de la taille du jeu ; leur place en pixels du jeu,")
    L.append("## écran de 1280 × 720) : le halo, la lumière, le battant (qu'il fait pivoter), le chambranle par-dessus.")
    L.append("")
    L.append('const DIR := "res://art/decor/sortie/"')
    L.append("const FRAME := %s    # la porte et son chambranle, à l'écran" % r2(fr))
    L.append("const OPENING := %s  # son ouverture" % r2(op))
    L.append("const CLIP := %s          # le battant est rogné à l'ouverture (calée sur les pixels)" % r2(game_rect(leaf_box())))
    L.append("## Ce que garde l'âme qui a passé le seuil : l'ouverture sans son cerne (le chambranle passe devant le reste).")
    L.append("const KEEP := %s" % r2(kp))
    L.append("## La caméra du décor : le point (X, Y, Z) du monde (cm) est à l'écran en (VX + F × (X − CAM_X) / Z, VY − F × (Y − EYE) / Z).")
    L.append("const VX := %s" % gd(cam.vx))
    L.append("const VY := %s" % gd(cam.vy))
    L.append("const F := %s" % gd(cam.f))
    L.append("const EYE := %s" % gd(cam.cy))
    L.append("const CAM_X := %s" % gd(cam.cx))
    L.append("## Le battant : X de ses gonds (à gauche), plan du mur (Z), largeur et hauteur (cm) ; LEAF_SIDE 1 : fermé, il va")
    L.append("## vers la droite. Il pivote vers l'au-delà jusqu'à OPEN_DEG degrés : passé 58°, le tableau gauche le cache.")
    L.append("const HINGE_X := %s" % gd(porte.hinge_x(ps.NAME)))
    L.append("const WALL_Z := %s" % gd(dj.ZB))
    L.append("const LEAF_W := %s" % gd(s["w"]))
    L.append("const LEAF_H := %s" % gd(s["h"]))
    L.append("const LEAF_SIDE := %s" % gd(-1.0 if s["hinge"] == "droite" else 1.0))
    L.append("const OPEN_DEG := %s" % gd(porte.OPEN_DEG))
    L.append("## Images : place dans l'écran.")
    L.append("const PIECES := {")
    for name in sorted(PIECES):
        L.append('\t"%s": {"rect": %s},' % (name, r2(PIECES[name]["rect"])))
    L.append("}")
    L.append("## L'âme qui passe le seuil : le bas de son ourlet (écran, au milieu de l'ouverture, %d cm au-dessus du sol), et" % int(HEM_Y))
    L.append("## sa taille là, vue de la caméra (part de sa taille au guichet).")
    L.append("const HEM := %s" % vec((round(hx, 2), round(hy, 2))))
    L.append("const HEM_SCALE := %s" % gd(round(porte.Z_REST / HEM_Z, 4)))
    L.append("")
    with open(DATA_GD, "w") as fh:
        fh.write("\n".join(L))


def read_pieces():
    """Relit la table GDScript (pour --apercu) : la place des images exportées."""
    import re
    src = open(DATA_GD).read()
    for m in re.finditer(r'\t"(\w+)": \{"rect": Rect2\(([^)]*)\)\},', src):
        PIECES[m.group(1)] = {"rect": tuple(float(v) for v in m.group(2).split(","))}


# ------------------------------------------------------------------ aperçus, composés comme le jeu
def corner_bare(S):
    """Le coin tel que le décor le laisse derrière la porte : la pièce prolongée (tuyau compris), la fontaine, le tapis
    et le portemanteau ; ni sièges ni tableau de liège (le contrat du coin : le mur derrière la porte reste nu)."""
    import coin_attente as ca
    old = dj.pipe
    dj.pipe = ca.pipe
    try:
        g = dj.room(S, "cadre")
    finally:
        dj.pipe = old
    g += dj.desk(S) + dj.deco_under(S) + dj.desk_things(S) + dj.deco_over(S) + dj.belt(S, False) + dj.button_mount(S)
    return g + ca.fountain(S) + ca.rug(S) + ca.coat_rack(S)


def render_bare():
    old = dj.W, dj.BELT_X1
    dj.W, dj.BELT_X1 = W, float(W)
    try:
        im = ed.draw(corner_bare, W, H)
    finally:
        dj.W, dj.BELT_X1 = old
    return ed.grain(im, 4050, opaque=True).convert("RGBA")


def door_layer(ajar, out):
    """La porte ouverte de `ajar` (0..1), composée comme ExitDoor : halo (opacité ajar), lumière, battant tourné (rogné
    à l'ouverture), chambranle. Deux images pleine scène, au double : la lumière (halo, lumière) et le bois."""
    from PIL import Image, ImageDraw
    import export_porte as ep

    def img(name):
        return Image.open(os.path.join(out, name + ".png")).convert("RGBA")

    def put(layer, im, name, alpha=1.0):
        r = PIECES[name]["rect"]
        if alpha < 1.0:
            a = im.getchannel("A").point(lambda v: int(v * alpha + 0.5))
            im.putalpha(a)
        layer.alpha_composite(im, (int(round(r[0] * K)), int(round(r[1] * K))))

    lit = Image.new("RGBA", (W * K, H * K))
    wood = Image.new("RGBA", (W * K, H * K))
    if ajar > 0.0:
        put(lit, img("halo"), "halo", ajar)
        put(lit, img("lumiere"), "lumiere")
    th = porte.OPEN_DEG * ajar
    leaf = img("battant")
    lr = PIECES["battant"]["rect"]
    ox, oy, ow, oh = ps.opening_rect()

    def tex(px, py):
        return ((px - lr[0]) * K, (py - lr[1]) * K)
    src = [tex(ox, oy), tex(ox + ow, oy), tex(ox + ow, oy + oh), tex(ox, oy + oh)]
    dst = [(px * K, py * K) for px, py in porte.leaf_corners(th, ps.NAME)]
    warped = leaf.transform((W * K, H * K), Image.PERSPECTIVE, ep.solve_perspective(dst, src), Image.BICUBIC)
    dark = 1.0 - 0.22 * math.sin(math.radians(th))
    rr, gg, bb, aa = warped.split()
    rr, gg, bb = (c.point(lambda v: int(v * dark)) for c in (rr, gg, bb))
    cl = PIECES["battant"]["rect"]
    mask = Image.new("L", (W * K, H * K), 0)
    ImageDraw.Draw(mask).rectangle((cl[0] * K, cl[1] * K, (cl[0] + cl[2]) * K - 1, (cl[1] + cl[3]) * K - 1), fill=255)
    aa = Image.composite(aa, Image.new("L", aa.size, 0), mask)
    wood.alpha_composite(Image.merge("RGBA", (rr, gg, bb, aa)))
    put(wood, img("cadre"), "cadre")
    return lit, wood


def apercu(dest, out=OUT, base=None):
    """Aperçus : la porte fermée, entrouverte, ouverte, de jour et de nuit (le bois teinté comme la pièce, la lumière
    à peine : ExitDoor) ; gros plan au triple et le coin entier."""
    from PIL import Image
    os.makedirs(dest, exist_ok=True)
    if base is None:
        base = render_bare()
        base.save(os.path.join(dest, "coin_nu.png"))
    night = ed.MOMENTS["nuit"]["room"]
    fx, fy, fw, fh = ps.frame_rect()
    zoom = (int((fx - 50) * K), int((fy - 24) * K), int((fx + fw + 50) * K), int(450 * K))
    for label, ajar, moment in (("fermee", 0.0, None), ("entrouverte", 0.25, None), ("mi", 0.55, None),
                                ("ouverte", 1.0, None), ("nuit_fermee", 0.0, night), ("nuit_ouverte", 1.0, night)):
        lit, wood = door_layer(ajar, out)
        im = base.copy()
        if moment:
            im = ed.tinted(im, moment)
            lit = ed.tinted(lit, tuple(c + (1.0 - c) * 0.6 for c in moment))
            wood = ed.tinted(wood, moment)
        im.alpha_composite(lit)
        im.alpha_composite(wood)
        z = im.crop(zoom)
        z = z.resize((z.width * 3 // K, z.height * 3 // K), Image.LANCZOS)
        z.save(os.path.join(dest, "sortie_%s.png" % label))
        if label in ("fermee", "ouverte", "nuit_ouverte"):
            im.crop((0, 0, W * K, H * K)).resize((W, H), Image.LANCZOS).save(os.path.join(dest, "scene_%s.png" % label))
    print("aperçus :", dest)


def essai(dest):
    pieces = os.path.join(dest, "images")
    export_all(pieces, data=False)
    apercu(dest, pieces)
    print("ouverture", [round(v, 2) for v in ps.opening_rect()], "porte", [round(v, 2) for v in ps.frame_rect()],
          "ourlet", hem_point(), "pièces", PIECES)


def main(argv):
    if "--apercu" in argv:
        read_pieces()
        apercu(argv[argv.index("--apercu") + 1])
    elif "--essai" in argv:
        essai(argv[argv.index("--essai") + 1])
    else:
        export_all()


if __name__ == "__main__":
    main(sys.argv[1:])
