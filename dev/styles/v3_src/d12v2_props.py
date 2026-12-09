# -*- coding: utf-8 -*-
"""Desk 404 · propositions d12, deuxième tour (copie privée de l'agent, jamais reportée telle quelle dans le dépôt) :
  - le tableau de cotation « en toutes lettres » de la façade (proposition 2 de la Bourse) ;
  - la main d'os qui tient la poire, en deux variantes : l'index qui appuie, le pouce qui appuie (repos et appui).

Mêmes outils que `export_decor.py` (rendu librsvg au double de la taille du jeu, grain de papier à graine fixe). Toutes
les pièces vont dans UNE image (art/propositions/d12v2_atlas.png) : une seule texture pour le tableau et la main.
Table GÉNÉRÉE : scripts/art/d12v2_art.gd.

    python3 d12v2_props.py
"""
import math, os, sys
from PIL import Image
from kit import *
import decor_jeu as dj
import export_decor as ed
import squelettes as sq

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "propositions")
ATLAS_PNG = os.path.join(OUT, "d12v2_atlas.png")
DATA_GD = os.path.join(REPO, "scripts", "art", "d12v2_art.gd")
K = ed.K

SLATE_BOARD = mix(mix(SLATE, TEAL, 0.30), INK, 0.20)   # ardoise gris-vert sombre, jamais noire
FRAME_WOOD = mix(WOOD_D, INK, 0.12)

# ------------------------------------------------------------------ le tableau de cotation (proposition 2)
LET = dict(x=548.0, y=489.0, w=248.0, h=65.0)       # sous le tampon « Restauré », avant la poire (x 800), au-dessus du tapis
LET_PAD = 3.5                                      # épaisseur du cadre de bois
LET_COL_X0 = LET["x"] + LET_PAD                    # bord gauche de la première colonne
LET_COL_W = (LET["w"] - 2 * LET_PAD) / 4.0


def lettres_tableau(S):
    x, y, w, h = LET["x"], LET["y"], LET["w"], LET["h"]
    g = path(rr_d(x + 1.5, y + 2.5, w, h, 5.0), fill=SHADOW, opacity=".22")            # ombre portée sur la façade
    g += vol(S, rr_d(x, y, w, h, 5.0), FRAME_WOOD, sw=1.6, dx=1.2, dy=1.0, t=0.22)        # cadre de bois
    ix, iy, iw, ih = x + LET_PAD, y + LET_PAD, w - 2 * LET_PAD, h - 2 * LET_PAD
    g += vol(S, rr_d(ix, iy, iw, ih, 2.5), SLATE_BOARD, sw=1.2, dx=-1.4, dy=-1.2, t=-0.06)  # l'ardoise, en creux
    # traces de craie à peine visibles (une ardoise qui a servi)
    for k_, (sx, sy, sw_, op) in enumerate(((ix + 30, iy + 40, 26, ".05"), (ix + 128, iy + 18, 34, ".045"),
                                             (ix + 190, iy + 47, 22, ".05"))):
        g += path("M%s %s q%s %s %s %s" % (N(sx), N(sy), N(sw_ * 0.5), N(-2.5), N(sw_), N(0.5)),
                  stroke="#f3eee2", sw=5.0, opacity=op)
    # séparations des colonnes : un filet clair, plus marqué entre les deux familles (sans rien à apprendre)
    for k_ in (1, 2, 3):
        cx = LET_COL_X0 + k_ * LET_COL_W
        g += line(cx, iy + 5.0, cx, iy + ih - 5.0, stroke="#e9e1d0", sw=1.0, opacity=".30" if k_ != 2 else ".42")
    return g


# ------------------------------------------------------------------ la main d'os (stagiaire de la poire)
EDGE_X = 825.5           # bord droit de la façade : l'avant-bras sort de derrière
BTN = (852.0, 490.0)     # centre du bouton (disque violet de rayon 11, anneau de la jauge jusqu'à 18)
LAMP = (852.0, 524.0)    # voyant de marche (rayon 6) : rien ne passe dessus


def add(a, b, k=1.0):
    return (a[0] + b[0] * k, a[1] + b[1] * k)


def unit(a):
    ln = math.hypot(a[0], a[1]) or 1.0
    return (a[0] / ln, a[1] / ln)


def rot(a, deg):
    r = math.radians(deg)
    return (a[0] * math.cos(r) - a[1] * math.sin(r), a[0] * math.sin(r) + a[1] * math.cos(r))


def forearm(S, wrist):
    """Radius et cubitus, sortis de derrière la façade (rognés à x ≥ EDGE_X)."""
    cid = S.clip("M%s 430 L900 430 L900 600 L%s 600 Z" % (N(EDGE_X), N(EDGE_X)))
    o = sq.Os(ow=1.6)
    o.shaft((806.0, 538.0), add(wrist, (-1.2, -1.6)), 3.4, bend=-0.6)
    o.shaft((806.0, 545.0), add(wrist, (0.8, 1.6)), 2.9, bend=0.5)
    return group(o.svg(), clip_path="url(#%s)" % cid)


def palm(S, pts, knuckles):
    """Le dos de la main : un bloc d'os arrondi, ses métacarpes à peine marqués, les jointures en relief."""
    g = vol(S, blob(pts), sq.BONE, sw=1.6, dx=1.1, dy=1.0, t=0.26)
    return g


def curled_bar(o, k, tip, w=3.2):
    """Un doigt replié vu de face : la phalange de la jointure au pli, le pli en bosse."""
    o.shaft(k, tip, w).knob(tip, 1.75)


def index_hand(S, pose):
    """Variante INDEX : le dos de la main droite sur le flanc bas-gauche de la poire, comme une main qui montre du
    doigt. Le pouce se dresse le long du bord gauche de la poire ; l'index, juste à côté, va au bouton (« appuie ») ou
    reste plié en l'air (« repos ») ; majeur, annulaire et auriculaire repliés en dessous, de plus en plus courts.
    L'index entre dans l'anneau par le bas, dans le creux de la jauge (rien de la jauge n'est caché)."""
    W = (830.8, 527.5)
    g = forearm(S, W)
    # jointures : de l'index (en haut à gauche) à l'auriculaire (en bas à droite)
    Ki, Km, Kr, Kp = (833.2, 514.2), (835.9, 516.6), (837.9, 519.6), (838.9, 523.0)
    pts = [add(W, (-3.0, 0.4)), (829.4, 518.0), add(Ki, (-1.6, -1.4)), add(Ki, (1.6, -1.2)), add(Km, (1.6, -0.8)),
           add(Kr, (1.6, -0.2)), add(Kp, (1.4, 0.8)), add(Kp, (-0.4, 2.6)), add(W, (3.0, 1.8))]
    g += palm(S, pts, (Ki, Km, Kr, Kp))
    # les trois doigts repliés, sous l'index
    f = sq.Os(ow=1.4)
    curled_bar(f, Km, (840.6, 515.0), 3.1)
    curled_bar(f, Kr, (842.0, 518.6), 2.9)
    curled_bar(f, Kp, (842.2, 522.4), 2.6)
    g += f.svg()
    # le pouce : court et épais, une seule articulation, écarté vers le haut le long du bord gauche de la poire
    t = sq.Os(ow=1.5)
    c0, c1, c2 = (830.6, 519.6), (828.6, 513.6), (829.2, 509.4)
    t.shaft(c0, c1, 4.3).shaft(c1, c2, 4.0, bend=-0.4).knob(c1, 2.4).knob(c2, 2.6)
    g += t.svg()
    # l'index, tendu vers le bouton : il le touche (« appuie ») ou s'arrête juste avant, au bord de l'anneau (« repos »)
    ix = sq.Os(ow=1.45)
    tip = (846.4, 496.6) if pose == "appuie" else (841.6, 503.0)
    u = unit((tip[0] - Ki[0], tip[1] - Ki[1]))
    ln = math.hypot(tip[0] - Ki[0], tip[1] - Ki[1])
    p1, p2 = add(Ki, u, ln * 0.43), add(Ki, u, ln * 0.76)
    if pose != "appuie":
        p2 = add(p2, (0.3, 0.5))                   # au repos, le bout du doigt retombe à peine
        tip = add(tip, (0.9, 1.3))
    ix.shaft(Ki, p1, 3.2).shaft(p1, p2, 3.0).shaft(p2, tip, 2.8).knob(Ki, 2.2).knob(p1, 1.9).knob(p2, 1.8).knob(tip, 2.3)
    g += ix.svg()
    return g


def thumb_hand(S, pose):
    """Variante POUCE, comme on tient une vraie poire de commande : le poing serré sur le flanc gauche de la poire, les
    quatre doigts repliés bien visibles l'un sous l'autre (index en haut, auriculaire en bas), et le pouce qui part du
    haut du poing vers le bouton (« appuie ») ou reste posé à plat sur la poire, sous l'anneau (« repos »)."""
    W = (830.0, 531.5)
    g = forearm(S, W)
    # le poing : la paume derrière les doigts repliés
    pts = [add(W, (-3.0, 0.0)), (828.0, 520.0), (828.6, 509.4), (832.0, 506.4), (836.4, 507.0), (839.6, 511.0),
           (840.2, 520.0), (838.6, 527.8), add(W, (3.2, 1.0))]
    g += vol(S, blob(pts), sq.BONE, sw=1.6, dx=1.1, dy=1.0, t=0.27)
    # les quatre doigts repliés, de l'index (en haut) à l'auriculaire (en bas)
    f = sq.Os(ow=1.4)
    rows = (((830.0, 510.4), (841.6, 510.0), 3.2), ((829.8, 514.6), (842.4, 514.4), 3.2),
            ((829.8, 518.8), (842.0, 518.8), 3.0), ((830.0, 522.9), (840.6, 523.2), 2.7))
    for k_, tip, w in rows:
        curled_bar(f, k_, tip, w)
    g += f.svg()
    # le pouce : il part du haut du poing, côté index ; deux phalanges, plus épais qu'un doigt
    t = sq.Os(ow=1.5)
    base = (831.4, 508.0)
    if pose == "appuie":
        c1, tip = (838.2, 502.2), (845.2, 496.2)   # la pulpe sur le disque du bouton
        t.shaft(base, c1, 4.0).shaft(c1, tip, 3.6).knob(c1, 2.3).knob(tip, 2.6)
    else:
        c1, tip = (836.8, 503.4), (842.6, 504.4)   # posé à plat sous l'anneau, sans appuyer
        t.shaft(base, c1, 4.0).shaft(c1, tip, 3.6).knob(c1, 2.3).knob(tip, 2.4)
    g += t.svg()
    return g


# ------------------------------------------------------------------ planche du doigt (9 déc. 2026) : B et C en phalanges
def _fold(k, tip, drop=2.7):
    """Un doigt replié vu de face, en deux phalanges : de la jointure au pli, puis le pli qui retombe."""
    return [k, tip, (tip[0] - 0.5, tip[1] + drop)]


def index_hand_v2(S, pose):
    """Version B de la planche du doigt : la variante INDEX (index_hand), chaque doigt en vraies phalanges (même dessin
    que la version A, `d12_props.doigt`) : l'index en trois phalanges qui touche le bouton du bout, le pouce dressé en
    deux, les trois doigts repliés en deux."""
    from d12_props import doigt
    W = (830.8, 527.5)
    g = forearm(S, W)
    Ki, Km, Kr, Kp = (833.2, 514.2), (835.9, 516.6), (837.9, 519.6), (838.9, 523.0)
    pts = [add(W, (-3.0, 0.4)), (829.4, 518.0), add(Ki, (-1.6, -1.4)), add(Ki, (1.6, -1.2)), add(Km, (1.6, -0.8)),
           add(Kr, (1.6, -0.2)), add(Kp, (1.4, 0.8)), add(Kp, (-0.4, 2.6)), add(W, (3.0, 1.8))]
    g += palm(S, pts, (Ki, Km, Kr, Kp))
    g += doigt(_fold(Km, (840.4, 515.2), 2.6), (3.0, 2.6), ow=1.4)
    g += doigt(_fold(Kr, (841.8, 518.7), 2.5), (2.8, 2.5), ow=1.4)
    g += doigt(_fold(Kp, (842.0, 522.4), 2.4), (2.6, 2.3), ow=1.4)
    g += doigt([(830.6, 519.6), (828.7, 513.8), (829.4, 509.2)], (4.0, 3.6))
    if pose == "appuie":
        ix = [Ki, (836.6, 507.6), (840.6, 502.0), (845.2, 497.4)]
    else:
        ix = [Ki, (836.4, 508.0), (839.9, 504.2), (842.6, 505.8)]
    g += doigt(ix, (3.2, 3.0, 2.7))
    return g


def thumb_hand_v2(S, pose):
    """Version C de la planche du doigt : la variante POUCE (thumb_hand), le poing serré aux quatre doigts repliés en
    deux phalanges, et le pouce en deux phalanges, plus épais, qui appuie de la pulpe ou se pose à plat."""
    from d12_props import doigt
    W = (830.0, 531.5)
    g = forearm(S, W)
    pts = [add(W, (-3.0, 0.0)), (828.0, 520.0), (828.6, 509.4), (832.0, 506.4), (836.4, 507.0), (839.6, 511.0),
           (840.2, 520.0), (838.6, 527.8), add(W, (3.2, 1.0))]
    g += vol(S, blob(pts), sq.BONE, sw=1.6, dx=1.1, dy=1.0, t=0.27)
    rows = (((830.0, 510.4), (840.8, 510.0), 3.1), ((829.8, 514.6), (841.6, 514.4), 3.1),
            ((829.8, 518.8), (841.2, 518.8), 2.9), ((830.0, 522.9), (839.8, 523.2), 2.6))
    for k_, tip, w in rows:
        g += doigt(_fold(k_, tip, 2.6), (w, w - 0.4), ow=1.4)
    base = (831.4, 508.0)
    if pose == "appuie":
        g += doigt([base, (838.0, 502.4), (844.8, 496.6)], (4.0, 3.6))
    else:
        g += doigt([base, (836.8, 503.4), (842.6, 504.4)], (4.0, 3.6))
    return g


# ------------------------------------------------------------------ rendu, atlas, table
PIECES = []          # (nom, image, rect dans la scène)


def placed(name, fn, seed):
    im = ed.draw(fn, dj.W, dj.H)
    bb = ed.bbox(im)
    if bb is None:
        sys.exit("d12v2_props : %s ne dessine rien." % name)
    box = ed.snap(bb)
    crop = ed.grain(im.crop(box), seed)
    PIECES.append((name, crop, (box[0] / K, box[1] / K, (box[2] - box[0]) / K, (box[3] - box[1]) / K)))


def pack(pieces, width=512, pad=2):
    """Rangées simples, de la plus haute à la plus basse ; bords pairs (une pièce tombe sur un pixel entier du jeu)."""
    order = sorted(pieces, key=lambda p: -p[1].size[1])
    x = y = row_h = 0
    spots = {}
    for name, im, _ in order:
        w, h = im.size
        if x + w > width:
            x, y, row_h = 0, y + row_h + pad, 0
        spots[name] = (x, y)
        x += w + pad + (w + pad) % 2
        row_h = max(row_h, h + (h % 2))
    height = y + row_h
    atlas = Image.new("RGBA", (width, height + (height % 2)), (0, 0, 0, 0))
    for name, im, _ in pieces:
        atlas.paste(im, spots[name])
    return atlas, spots


def gd(v):
    s = "%.2f" % v
    s = s.rstrip("0").rstrip(".") if "." in s else s
    return s if "." in s else s + ".0"


def write_data(spots):
    lines = ["class_name D12V2Art", "extends RefCounted",
             "## GÉNÉRÉ par `dev/styles/v3_src/d12v2_props.py` (propositions d12, deuxième tour) : ne pas modifier à la main.",
             "## Toutes les pièces sont dans UNE image (`ATLAS`, au double de la taille du jeu) : rect = place dans la scène,",
             "## src = rectangle de la pièce dans l'image.", "",
             'const ATLAS := "res://art/propositions/d12v2_atlas.png"', "", "const PIECES := {"]
    for name, im, r in sorted(PIECES, key=lambda p: p[0]):
        sx, sy = spots[name]
        lines.append('\t"%s": {"rect": Rect2(%s, %s, %s, %s), "src": Rect2(%d, %d, %d, %d)},' % (
            name, gd(r[0]), gd(r[1]), gd(r[2]), gd(r[3]), sx, sy, im.size[0], im.size[1]))
    lines += ["}", "",
              "## Tableau de cotation : bord gauche de la première colonne, largeur d'une colonne, haut et bas de l'ardoise.",
              "const LET_COL_X0 := %s" % gd(LET_COL_X0),
              "const LET_COL_W := %s" % gd(LET_COL_W),
              "const LET_TOP := %s" % gd(LET["y"] + LET_PAD),
              "const LET_BOTTOM := %s" % gd(LET["y"] + LET["h"] - LET_PAD), "",
              "static var _atlas: Texture2D", "",
              "", "static func atlas() -> Texture2D:",
              "\tif _atlas == null and ResourceLoader.exists(ATLAS):",
              "\t\t_atlas = load(ATLAS)",
              "\treturn _atlas", "", "",
              "## Pose la pièce `name` à sa place dans la scène (repère de `ci` = celui de la scène).",
              "static func put(ci: CanvasItem, name: String, col: Color = Color.WHITE) -> void:",
              "\tvar t := atlas()",
              "\tif t == null or not PIECES.has(name):",
              "\t\treturn",
              "\tvar p: Dictionary = PIECES[name]",
              "\tci.draw_texture_rect_region(t, p[\"rect\"], p[\"src\"], col)", ""]
    with open(DATA_GD, "w") as fh:
        fh.write("\n".join(lines))


def export_all():
    placed("lettres_tableau", lettres_tableau, 8100)
    for pose in ("repos", "appuie"):
        placed("main_index_" + pose, lambda S, p=pose: index_hand(S, p), 8200 + len(pose))
        placed("main_pouce_" + pose, lambda S, p=pose: thumb_hand(S, p), 8300 + len(pose))
    os.makedirs(OUT, exist_ok=True)
    atlas, spots = pack(PIECES)
    atlas.save(ATLAS_PNG, optimize=True)
    write_data(spots)
    return atlas


if __name__ == "__main__":
    a = export_all()
    print("d12v2_props : %d pièces, atlas %s (%d × %d)" % (len(PIECES), ATLAS_PNG, a.size[0], a.size[1]))
