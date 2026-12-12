# -*- coding: utf-8 -*-
"""Desk 404 · export du décor V3 vers le jeu : le sous-sol (décor A recomposé par `decor_jeu`), son cycle jour/nuit.

Chaque morceau est rendu sur fond transparent au double de la taille du jeu (1 px du jeu = 2 px d'image), rogné, puis :
  art/decor/*.png                         les images (le fond opaque est coupé en deux à y = 388 : l'âme passe entre ;
                                          le coin que découvre le registre replié, de x = 880 à 1280 : coin_attente.py)
  scripts/art/decor_data.gd               table GDScript GÉNÉRÉE : place de chaque image, géométrie et cycle du décor
  dev/styles/planche_v3_decor_cycle.png   les quatre moments de la journée, composés comme le jeu les compose

Usage :
    python3 export_decor.py              tout
    python3 export_decor.py --planche    seulement la planche (à partir des images déjà exportées)

Aucune fenêtre, aucun serveur d'affichage : rendu en mémoire par librsvg. Le grain de papier est cuit dans les images
(graine fixe : deux exports successifs donnent les mêmes fichiers).
"""
import math, os, random, sys
from kit import *
import decor_jeu as dj

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "decor")
DATA_GD = os.path.join(REPO, "scripts", "art", "decor_data.gd")
PLANCHE = os.path.join(REPO, "dev", "styles", "planche_v3_decor_cycle.png")
K = 2                                    # pixels d'image par pixel du jeu
W, H = dj.W, dj.H
CUT = dj.CUT

# ------------------------------------------------------------------ le cycle (repris tel quel par le jeu)
CYCLE_SECONDS = 720.0                    # une journée entière : 12 minutes
CYCLE_START = 0.03                       # une partie commence le matin
# Clés du cycle (phase 0..1, moment) : on reste sur un moment entre deux clés identiques, on glisse vers le suivant sinon.
# Une nuit d'environ 4 minutes (la nuit domine de 0,51 à 0,85), un crépuscule et une aube d'environ 1 min 30 chacun.
KEYS = ((0.00, "jour"), (0.36, "jour"), (0.42, "soir"), (0.48, "soir"), (0.54, "nuit"), (0.82, "nuit"),
        (0.88, "aube"), (0.93, "aube"), (1.00, "jour"))
# Par moment : teinte douce de la pièce (multiplie le décor ; l'âme, les objets du tapis et l'interface ne sont jamais
# teintés), teinte et opacité des nuages, teinte de l'herbe, carré de soleil (opacité, teinte), force de la lumière de
# la suspension (elle ne s'éteint jamais : de jour, une lueur discrète ; la nuit, son halo et sa flaque sur le guichet), étoiles.
MOMENTS = {
    "jour": dict(room=(1.0, 1.0, 1.0), cloud=(1.0, 1.0, 1.0, 0.96), grass=(1.0, 1.0, 1.0), patch=1.0, patch_col=(1.0, 1.0, 1.0), lamp=0.3, stars=0.0),
    "soir": dict(room=(1.0, 0.9, 0.8), cloud=(1.0, 0.8, 0.74, 0.95), grass=(0.8, 0.66, 0.56), patch=0.8, patch_col=(1.0, 0.82, 0.64), lamp=0.75, stars=0.0),
    "nuit": dict(room=(0.76, 0.81, 0.97), cloud=(0.38, 0.43, 0.68, 0.5), grass=(0.26, 0.31, 0.52), patch=0.0, patch_col=(0.8, 0.85, 1.0), lamp=1.0, stars=1.0),
    "aube": dict(room=(0.96, 0.88, 0.92), cloud=(1.0, 0.86, 0.9, 0.92), grass=(0.7, 0.64, 0.76), patch=0.45, patch_col=(1.0, 0.8, 0.84), lamp=0.55, stars=0.25),
}
# La nuit, la suspension est la vraie lumière de la pièce : une flaque chaude autour d'elle (ajoutée par le jeu,
# Background._pool) ; et la lune pose sur le mur un reflet pâle de la fenêtre (le carré de soleil, teinté de lune).
LIGHT_POOL = dict(center=(446.0, 200.0), size=(640.0, 480.0), col=(1.0, 0.86, 0.62), strength=0.5)
MOON_PATCH = dict(col=(0.84, 0.9, 1.0), alpha=0.3, offset=(100.0, 24.0))   # décalé du carré de soleil : hors de l'horloge
ORDER = ("jour", "soir", "nuit", "aube")
_GX, _GY, _GW, _GH = dj.GLASS
SUN_PATH = (0.32, 0.52, (_GX + 44.0, _GY + 40.0), (_GX + 84.0, _GY + _GH + 24.0))   # soleil couchant : phases, centre au début, à la fin
MOON_PATH = (0.49, 0.90, (_GX + 12.0, _GX + _GW - 10.0), _GY + 130.0, 70.0)          # lune : phases, x début/fin, y bas, hauteur de l'arc
CLOUDS = ((0, 52.0, 2.2, 40.0), (1, 118.0, 1.6, 86.0))          # nuage : forme, y dans la vitre, vitesse (px/s), x figé
PATCH_SLIDE = (0.86, 0.66, (-4.0, -2.0), (5.0, 3.0))           # carré de soleil : de l'aube (phase 0,86) au soir, il glisse
PLANCHE_PHASES = (("jour", "Le jour", 0.20), ("soir", "Le soir", 0.52), ("nuit", "La nuit", 0.74), ("aube", "L'aube", 0.92))

# ------------------------------------------------------------------ les âmes au guichet (taille d'affichage plafonnée)
# Mise en place du comptoir, reprise des scripts du jeu (a11y_test vérifie qu'elle concorde avec eux) :
SOUL_REST = (309.0, 95.0)        # Counter.SPIRIT_REST : coin de la case de l'âme
SOUL_FEET = (130.0, 275.0)       # SpiritView.FEET : pieds dans la case ; l'âme réduite l'est autour d'eux
SOUL_BOX = (260.0, 340.0)        # SpiritView.BOX : l'âme ne dépasse pas de sa case à droite (le coq et sa queue)
SOUL_BASE_LIFT = 22.0            # SpiritView.BASE_LIFT
CARD = (18.0, 238.0, 320.0, 206.0)      # Counter.CARD_POS, SoulCard.CARD_W, SoulCard.MAX_H : la fiche à sa plus haute
CARD_TILT = -0.025               # la fiche est penchée autour du milieu de son haut (SoulCard._draw) : son bord droit
CARD_LINE = 1.5                  # descend vers la droite (5 px en bas d'une fiche pleine) ; demi-épaisseur de son cerne
BUBBLE = (532.0, 112.0, 224.0, 104.0)   # Counter.BUBBLE_X, BUBBLE_Y, BUBBLE_W ; une bulle de trois lignes (26 + 3 × 22 + 12)
CABINET_REACH = 22.0             # devant le classeur et ses cartons, une âme n'avance pas plus loin que la queue du renard
SOUL_GAP = 2.0                   # écart minimal entre le dessin de l'âme et la fiche ou la bulle
SOUL_THR = 128                   # alpha (sur 255) à partir duquel un pixel est du dessin : le halo, lui, peut déborder


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def cycle_state(p):
    """État du décor à la phase p (0..1) : (moment de base, moment suivant, part du suivant)."""
    p = p % 1.0
    for i in range(len(KEYS) - 1):
        a, b = KEYS[i], KEYS[i + 1]
        if a[0] <= p < b[0]:
            t = 0.0 if a[1] == b[1] else smooth((p - a[0]) / (b[0] - a[0]))
            return a[1], b[1], t
    return "jour", "jour", 0.0


def lerp(a, b, t):
    if isinstance(a, tuple):
        return tuple(x + (y - x) * t for x, y in zip(a, b))
    return a + (b - a) * t


def values(p):
    m0, m1, t = cycle_state(p)
    return {k: lerp(MOMENTS[m0][k], MOMENTS[m1][k], t) for k in MOMENTS["jour"]}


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


def draw(fn, w=W, h=H):
    S = Svg(w, h, bg="none")
    S.add(fn(S))
    return rasterize(S.tostring(K))


def grain(im, seed, opaque=False):
    """Grain de papier des planches (comme `kit.paper_grain`), posé sur la couleur seulement, à l'échelle du jeu (un
    grain par pixel du jeu, soit 2 × 2 pixels d'image). Graine fixe."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    rnd = random.Random(seed)

    def noise(nw, nh, sigma):
        # bruit uniforme de même écart type qu'un bruit gaussien de `sigma` (rapide, et le flou efface la différence)
        a = sigma * math.sqrt(3.0)
        lut = [max(0, min(255, int(128.0 + (v - 127.5) / 127.5 * a + 0.5))) for v in range(256)]
        return Image.frombytes("L", (nw, nh), rnd.randbytes(nw * nh)).point(lut)

    fw, fh = (w + K - 1) // K, (h + K - 1) // K
    layers = ((noise(fw, fh, 7), 0.4 * K), (noise(fw // 5 + 2, fh // 5 + 2, 5), 2.0 * K), (noise(fw // 48 + 2, fh // 48 + 2, 4), 20.0 * K))
    rgb, a = im.convert("RGB"), im.getchannel("A")
    for nz, blur in layers:
        nz = nz.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(blur))
        rgb = ImageChops.overlay(rgb, Image.merge("RGB", (nz, nz, nz)))
    if opaque:
        return rgb
    rgb = Image.composite(rgb, Image.new("RGB", (w, h), (0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
    rgb.putalpha(a)
    return rgb


def bbox(im, thr=1):
    return im.getchannel("A").point(lambda v: 255 if v >= thr else 0).getbbox()


def snap(bb):
    """Boîte d'image -> boîte calée sur la grille du jeu (bords pairs) : la position logique tombe sur un pixel entier."""
    x0, y0, x1, y1 = bb
    return (x0 // K) * K, (y0 // K) * K, -(-x1 // K) * K, -(-y1 // K) * K


def union(a, b):
    return (min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3]))


# ------------------------------------------------------------------ morceaux
PIECES = {}          # nom -> dict(rect=(x, y, w, h) en pixels du jeu, et pour certains origin=(x, y) dans l'image)


def save(name, im, box, seed, extra=None):
    os.makedirs(OUT, exist_ok=True)
    crop = im.crop(box)
    crop = grain(crop, seed)
    crop.save(os.path.join(OUT, name + ".png"), optimize=True)
    entry = {"rect": (box[0] / K, box[1] / K, (box[2] - box[0]) / K, (box[3] - box[1]) / K)}
    if extra:
        entry.update(extra)
    PIECES[name] = entry
    return crop


def placed(name, fn, seed, thr=1):
    """Un morceau dessiné à sa place dans la scène : rogné, sa position est celle du jeu."""
    im = draw(fn)
    bb = bbox(im, thr)
    if bb is None:
        sys.exit("export_decor : %s ne dessine rien." % name)
    return save(name, im, snap(bb), seed)


def floating(name, fn, seed, origin=(100.0, 100.0), size=(200, 200), variants=None):
    """Un morceau que le jeu déplace : dessiné autour d'une origine, rogné ; on retient où tombe l'origine dans l'image.
    `variants` : autres dessins de la même chose (même cadre pour tous)."""
    ims = [draw(lambda S: at(fn(S), origin[0], origin[1]), size[0], size[1])]
    for v in variants or ():
        ims.append(draw(lambda S, v=v: at(v(S), origin[0], origin[1]), size[0], size[1]))
    bb = None
    for im in ims:
        b = bbox(im)
        if b is None:
            sys.exit("export_decor : %s ne dessine rien." % name)
        if b[0] <= 0 or b[1] <= 0 or b[2] >= size[0] * K or b[3] >= size[1] * K:
            sys.exit("export_decor : %s sort de sa toile de rendu." % name)
        bb = b if bb is None else union(bb, b)
    box = snap(bb)
    org = (origin[0] - box[0] / K, origin[1] - box[1] / K)
    outs = [save(name, ims[0], box, seed, {"origin": org})]
    for i, im in enumerate(ims[1:]):
        outs.append(save(name + ("_b" if i == 0 else "_%d" % (i + 2)), im, box, seed + i + 1, {"origin": org}))
    return outs


def export_cat():
    """Le chat du guichet et ses poses de toilette, sur un même cadre : chat (il dort, avec halo et ombre), puis
    chat_yeux, chat_patte, chat_langue, sans halo ni ombre : le jeu les pose sur le chat endormi et les fond l'une dans
    l'autre (clock_cat.gd). Toutes ont la queue, posée devant lui. Seules ces images : `python3 export_decor.py --chat`."""
    ims = [draw(lambda S, p=p: dj.cat(S, halo=(p == "dort"), pose=p)) for p in dj.CAT_POSES]
    bb = None
    for im in ims:
        b = bbox(im)
        if b is None:
            sys.exit("export_decor : le chat ne dessine rien.")
        bb = b if bb is None else union(bb, b)
    box = snap(bb)
    for i, (p, im) in enumerate(zip(dj.CAT_POSES, ims)):
        save("chat" if p == "dort" else "chat_" + p, im, box, 532 if p == "dort" else 590 + i)
    PIECES["chat"]["pivot"] = (dj.CAT_X, dj.CAT_Y)


def export_all():
    from PIL import Image
    # -- le fond : tout ce qui ne bouge jamais, rendu d'un seul tenant puis coupé à y = CUT (deux images opaques)
    def fond(S):
        return (dj.room(S, "cadre") + dj.desk(S) + dj.deco_under(S) + dj.desk_things(S) + dj.deco_over(S) + dj.belt(S, False)
                + dj.button_mount(S))
    im = draw(fond)
    full = grain(im, 4040, opaque=True)
    os.makedirs(OUT, exist_ok=True)
    full.crop((0, 0, W * K, CUT * K)).save(os.path.join(OUT, "fond_haut.png"), optimize=True)
    full.crop((0, CUT * K, W * K, H * K)).save(os.path.join(OUT, "fond_bas.png"), optimize=True)
    PIECES["fond_haut"] = {"rect": (0.0, 0.0, float(W), float(CUT))}
    PIECES["fond_bas"] = {"rect": (0.0, float(CUT), float(W), float(H - CUT))}
    # la porte de la salle d'attente, ouverte (art/decor/porte/, door_data.gd) : son battant et ce qui passe devant elle
    # sont pris sur ce fond-ci
    import export_porte
    export_porte.export_all(full)

    # -- la vitre de la fenêtre : quatre ciels, deux champs d'étoiles (cadrés sur la boîte de la vitre), vitrage. Le
    # vitrage est le fond lui-même dans cette boîte, la vitre en perspective découpée, meneaux et cerne par-dessus : posé
    # sur le ciel, il cache ce qui dépasse de la vitre.
    gx, gy, gw, gh = dj.GLASS
    gbox = (int(gx * K), int(gy * K), int((gx + gw) * K), int((gy + gh) * K))
    for i, m in enumerate(ORDER):
        save("ciel_" + m, draw(lambda S, m=m: dj.sky(S, m)), gbox, 500 + i)
    save("etoiles_a", draw(lambda S: dj.stars(S, "a")), gbox, 510)
    save("etoiles_b", draw(lambda S: dj.stars(S, "b")), gbox, 511)
    from PIL import ImageDraw
    over = full.crop(gbox).convert("RGBA")
    hole = Image.new("L", over.size, 255)
    ImageDraw.Draw(hole).polygon([(x * K - gbox[0], y * K - gbox[1]) for x, y in dj.GLASS_PTS], fill=0)
    over.putalpha(hole)
    over.alpha_composite(grain(draw(dj.glazing).crop(gbox), 513))
    over.save(os.path.join(OUT, "vitrage.png"), optimize=True)
    PIECES["vitrage"] = {"rect": (gbox[0] / K, gbox[1] / K, (gbox[2] - gbox[0]) / K, (gbox[3] - gbox[1]) / K)}
    floating("soleil", dj.sun_disk, 520)
    floating("lune", dj.moon, 521)
    floating("nuage_1", lambda S: dj.cloud_shaded(0), 522)
    floating("nuage_2", lambda S: dj.cloud_shaded(1), 523)

    # -- le mur : carré de soleil, horloge, chat endormi, ses « z » ; la suspension allumée et son halo
    placed("soleil_mur", dj.sun_patch, 530)
    # (12 déc. 2026) l'horloge, les classeurs, les cartons, la plante, l'affiche… : des pièces à part, qui arrivent en
    # cours de partie (pieces_decor.py ; le jeu les pose : decor_pieces.gd)
    import pieces_decor
    pieces_decor.export(sys.modules[__name__])
    export_cat()
    floating("z", lambda S: dj.zed(22.0), 533)
    # la suspension, toujours allumée, à part : elle se balance quand on la touche (ancrage : le bas de l'abat-jour)
    floating("lampe", lambda S: at(dj.lamp_local(S, True), 0, 0, dj.LAMP_S), 534, origin=(100.0, 120.0), size=(200, 150))
    placed("halo_lampe", dj.lamp_glow, 535)
    placed("flaque", dj.desk_pool, 536)

    # -- ce que les achats posent sur le guichet ; le bouton rond ; le bras de saisie
    floating("tasse", dj.mug, 541)
    floating("vapeur", dj.steam, 542)
    floating("plante_bureau", dj.succulent, 543)
    floating("bouton", dj.button_art, 544, variants=[lambda S: dj.button_art(S, True)])
    placed("bras_boitier", dj.arm_housing, 545)
    floating("bras_tige", lambda S: dj.arm_rod(S, 40.0), 546)
    floating("bras_pince", dj.arm_claw, 547, variants=[lambda S: dj.arm_claw(S, True)])
    # déco du bureau (variante C) : le feu follet sous la cloche, que le jeu fait respirer
    if dj.DECO == "C":
        floating("deco_lueur", dj.wisp, 548, size=(60, 60), origin=(30.0, 30.0))
    # -- le coin de la pièce que découvre le registre replié (coin_attente.py, 11 déc. 2026) : la pièce prolongée et le
    # coin d'attente fixe, rendus sur 1280 px
    import coin_attente
    coin_attente.export_room(sys.modules[__name__])
    # la variante « b » d'une pièce flottante porte son propre nom pour le jeu
    for a, b in (("bouton_b", "bouton_enfonce"), ("bras_pince_b", "bras_pince_serree")):
        os.replace(os.path.join(OUT, a + ".png"), os.path.join(OUT, b + ".png"))
        PIECES[b] = PIECES.pop(a)
    # images d'un export précédent qui n'existent plus
    for f in os.listdir(OUT):
        base = f[:-11] if f.endswith(".png.import") else (f[:-4] if f.endswith(".png") else None)
        if base is not None and base not in PIECES:
            os.remove(os.path.join(OUT, f))


# ------------------------------------------------------------------ zones cliquables (curiosités) et table du jeu
def hotspots():
    from PIL import Image
    def bb_of(fn, thr=120):
        b = bbox(draw(fn), thr)
        return (b[0] / K, b[1] / K, (b[2] - b[0]) / K, (b[3] - b[1]) / K)
    cl = bb_of(lambda S: dj.clock(S, shadow=False))
    ct = bb_of(lambda S: dj.cat(S, halo=False))            # le chat du guichet, queue comprise
    win = bbox(draw(lambda S: dj.window(S, "cadre")), 120)
    ax, ay, aw, ah = dj.CAM.fr(12, 92, 0, 135, 452)           # le grand classeur (cartons compris plus haut)
    bx, by, bw, bh = dj.CAM.fr(96, 176, 0, 100, 452)          # le petit
    cartons = bb_of(lambda S: dj.box(S, dj.CAM, 18, 58, 135, 185, 462, 500, "#dcc7a2", 2.2))

    def at_least(r, m=32.0, right_limit=None):
        """Zone d'au moins m × m (cible cliquable), agrandie autour de son milieu ; poussée à gauche de right_limit."""
        x, y, w, h = r
        if w < m:
            x, w = x - (m - w) / 2.0, m
        if h < m:
            y, h = y - (m - h) / 2.0, m
        if right_limit is not None and x + w > right_limit:
            x = right_limit - w
        return (x, y, w, h)

    return {
        "clock": cl,
        "ghost_cat": ct,
        "window": (win[0] / K, win[1] / K, (win[2] - win[0]) / K, (win[3] - win[1]) / K),
        "lamp": (dj.LAMP_X - 54.0 * dj.LAMP_S - 4.0, dj.LAMP_Y - 60.0 * dj.LAMP_S, 108.0 * dj.LAMP_S + 8.0, 70.0 * dj.LAMP_S),   # l'abat-jour
        "plant_wall": bb_of(dj.cabinet_plant),
        "cabinet_left": (ax, cartons[1], aw, CUT - cartons[1]),
        "cabinet_right": (bx, by, bw, CUT - by),
        "poster": bb_of(decor_poster),
        "stamp": bb_of(lambda S: decor_stamp(S)),
        "sign": dj.SIGN,
        # ce que les achats posent sur le guichet (zones actives seulement quand l'objet est là ; 32 × 32 au moins)
        "desk_plant": at_least(bb_of(lambda S: at(dj.succulent(S), *dj.SUCCULENT))),
        "desk_mug": at_least(bb_of(lambda S: at(dj.mug(S), *dj.MUG))),
    }


def card_right(y):
    """Bord droit de la fiche d'âme (à sa plus haute, penchée, cerne compris) à la hauteur y ; None si elle n'y est pas."""
    x0, y0, w, h = CARD
    c, s = math.cos(CARD_TILT), math.sin(CARD_TILT)
    t = (y - y0 - w / 2.0 * s) / c          # distance le long du bord, depuis le coin haut droit
    if t < 0.0 or t > h:
        return None
    return x0 + w / 2.0 + w / 2.0 * c - t * s + CARD_LINE


def soul_scales():
    """Échelle d'affichage des âmes trop larges pour la place du guichet. Une âme tient :
    - à droite de la fiche d'âme, même la plus haute (penchée, son coin bas droit avance de 5 px) ;
    - à gauche d'une bulle de trois lignes (une bulle plus longue descend le long de l'âme et passe devant elle) ;
    - dans sa case (le coq et sa queue) ;
    - et devant le classeur et ses cartons, pas plus loin que CABINET_REACH du bord du meuble.
    Mesurée sur le dessin lui-même (art/fantomes/<id>.png, alpha ≥ SOUL_THR), l'âme réduite autour de ses pieds. Les
    dessins ne sont pas touchés. Renvoie {id: échelle} pour les seules âmes à réduire."""
    import re
    from PIL import Image
    src = open(os.path.join(REPO, "scripts", "art", "spirit_roster.gd")).read()
    pat = re.compile(r'"(\w+)": \{[^{}]*?"anchor": Vector2\(([\d.]+), ([\d.]+)\),[^{}]*?"lift": ([\d.]+)\}', re.S)
    fx, fy = SOUL_REST[0] + SOUL_FEET[0], SOUL_REST[1] + SOUL_FEET[1]
    box_r = SOUL_REST[0] + SOUL_BOX[0]
    bub_x, bub_y0, _bw, bub_h = BUBBLE
    # bord gauche du classeur et de ses cartons, ligne par ligne (le dessin du décor lui-même ; ombres exclues)
    cab = draw(dj.cabinets).split()[3].point(lambda v: 255 if v >= 120 else 0)
    cab_left = {}
    for yy in range(cab.height):
        b = cab.crop((0, yy, cab.width, yy + 1)).getbbox()
        if b:
            cab_left[yy // K] = min(cab_left.get(yy // K, 1e9), b[0] / K)
    out = {}
    for m in pat.finditer(src):
        k = m.group(1)
        ax, ay, lift = float(m.group(2)), float(m.group(3)), float(m.group(4))
        a = Image.open(os.path.join(REPO, "art", "fantomes", k + ".png")).convert("RGBA").split()[3]
        a = a.point(lambda v: 255 if v >= SOUL_THR else 0)
        x0, y0 = fx - ax, fy - max(0.0, lift - SOUL_BASE_LIFT) - ay    # coin de l'image à l'écran (pixels du jeu)
        rows = []
        for yy in range(a.height):
            b = a.crop((0, yy, a.width, yy + 1)).getbbox()
            if b:
                rows.append((y0 + (yy + 0.5) / K, x0 + b[0] / K, x0 + b[2] / K))

        def fits(s):
            for y, l, r in rows:
                ys = fy + s * (y - fy)
                xl, xr = fx + s * (l - fx), fx + s * (r - fx)
                cr = card_right(ys)
                if cr is not None and xl < cr + SOUL_GAP:
                    return False
                if bub_y0 <= ys <= bub_y0 + bub_h and xr > bub_x - SOUL_GAP:
                    return False
                if xr > box_r:
                    return False
                cl = cab_left.get(int(math.floor(ys)))
                if cl is not None and xr > cl + CABINET_REACH:
                    return False
            return True

        if fits(1.0):
            continue
        lo, hi = 0.5, 1.0
        for _ in range(24):
            mid = (lo + hi) / 2.0
            lo, hi = (mid, hi) if fits(mid) else (lo, mid)
        out[k] = math.floor(lo * 1000.0) / 1000.0
    return out


def decor_poster(S):
    """L'affiche « Perdu ? » : aimantée sur le grand classeur depuis le 12 déc. 2026 (une pièce qui arrive en cours de
    partie, pieces_decor.py) ; la porte des âmes est nue."""
    import pieces_decor
    return pieces_decor.affiche(S)


def decor_stamp(S):
    from decor import stamp_set
    return stamp_set(S, dj.STAMP[0], dj.STAMP[1])


def gd(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '"%s"' % v
    if isinstance(v, (int, float)):
        s = ("%.3f" % v).rstrip("0")
        return s + "0" if s.endswith(".") else s          # toujours un nombre à virgule : jamais de division entière
    raise TypeError(v)


def vec(p):
    return "Vector2(%s, %s)" % (gd(p[0]), gd(p[1]))


def r2(r):
    return "Rect2(%s, %s, %s, %s)" % tuple(gd(float(v)) for v in r)


def col(c):
    return "Color(%s)" % ", ".join(gd(float(v)) for v in c)


def write_data(spots, scales=None):
    L = []
    L.append("class_name DecorData")
    L.append("extends RefCounted")
    L.append("## GÉNÉRÉ par `dev/styles/v3_src/export_decor.py` : ne pas modifier à la main, relancer l'export.")
    L.append("## Le décor V3 du guichet (le sous-sol) : images de `res://art/decor/` au double de la taille du jeu, leur place dans la")
    L.append("## scène (pixels du jeu, scène de 880 × 720), la géométrie que le jeu reprend, et le cycle jour/nuit.")
    L.append("")
    L.append('const DIR := "res://art/decor/"')
    L.append("const TEX_SCALE := %s" % gd(float(K)))
    L.append("const CUT := %s                          # le fond est coupé à cette hauteur : fond_haut derrière l'âme, fond_bas devant" % gd(float(CUT)))
    L.append("")
    L.append("## Images : rect = place dans la scène quand l'image est à sa place ; origin = point d'ancrage dans l'image (pièces")
    L.append("## que le jeu déplace) ; pivot = point fixe de la respiration du chat (il dort sur le guichet).")
    L.append("const PIECES := {")
    for name in sorted(PIECES):
        e = PIECES[name]
        parts = ['"rect": %s' % r2(e["rect"])]
        if "origin" in e:
            parts.append('"origin": %s' % vec(e["origin"]))
        if "pivot" in e:
            parts.append('"pivot": %s' % vec(e["pivot"]))
        L.append('\t"%s": {%s},' % (name, ", ".join(parts)))
    L.append("}")
    L.append("")
    L.append("# géométrie du décor")
    L.append("const GLASS := %s              # boîte de la vitre de la fenêtre (mur de gauche) : le ciel s'y dessine" % r2(dj.GLASS))
    L.append("const CAT_PIVOT := %s       # chat du guichet : milieu du corps, sur le plateau" % vec((dj.CAT_X, dj.CAT_Y)))
    L.append("## Les trois « z » du chat (ligne de base à gauche, taille relative au plus grand) : ils montent de l'un à l'autre.")
    L.append("const Z_SPOTS := [%s]" % ", ".join("Vector3(%s, %s, %s)" % (gd(dj.CAT_X + zx * dj.CAT_S), gd(dj.CAT_Y + zy * dj.CAT_S), gd(zsz / 44.0)) for zx, zy, zsz in dj.CAT_ZS))
    L.append("const LAMP := %s            # milieu du bas de l'abat-jour" % vec((dj.LAMP_X, dj.LAMP_Y)))
    L.append("const MUG := %s           # tasse : milieu de sa base" % vec(dj.MUG))
    L.append("const STEAM := [%s]   # pieds des filets de vapeur" % ", ".join(vec(p) for p in ((dj.MUG[0] - 3, dj.MUG[1] - 25), (dj.MUG[0] + 4, dj.MUG[1] - 27), (dj.MUG[0] + 0.5, dj.MUG[1] - 24))))
    L.append("const SUCCULENT := %s       # plante de bureau : milieu du fond du pot" % vec(dj.SUCCULENT))
    L.append("const LAMP_PIVOT := %s     # point d'attache du fil de la suspension : elle se balance autour" % vec((dj.LAMP_X, dj.LAMP_Y - dj.LAMP_CORD * dj.LAMP_S)))
    hx, hy, hw, hh = dj.hold_rect()
    L.append("## Bouton rond du tapis (on le tient pour le faire défiler), place « %s » : ancrage de son image (« bouton »," % dj.BUTTON_SPOT)
    L.append("## « bouton_enfonce »), centre et demi-côté de la zone qu'on tient.")
    L.append("const BUTTON := %s" % vec(dj.BUTTON[:2]))
    L.append("const BUTTON_CENTER := %s" % vec((hx + hw / 2.0, hy + hh / 2.0)))
    L.append("const BUTTON_RADIUS := %s" % gd(hw / 2.0))
    gx, gy, grg, gwt, gky = dj.gauge_geom()
    L.append("## Jauge de vitesse : la gorge autour du bouton [centre, rayon, largeur, angle de départ, angle de fin (degrés, sens")
    L.append("## horaire, 0 à droite), aplatissement vertical]. Le jeu y peint la vitesse en arc.")
    ga0, ga1 = dj.gauge_arc()
    L.append("const GAUGE := [%s, %s, %s, %s, %s, %s]" % (vec((gx, gy)), gd(grg), gd(gwt), gd(ga0), gd(ga1), gd(gky)))
    L.append("## Déco du bureau (variante « %s ») : l'élément animé, s'il y en a un [image, ancrage, période (s), amplitude du" % dj.DECO_NAMES.get(dj.DECO, dj.DECO))
    L.append("## flottement (px)]. Vide : rien ne bouge.")
    if dj.DECO == "C":
        L.append('const DECO_ANIM := {"piece": "deco_lueur", "at": %s, "period": 3.4, "bob": 1.5}' % vec(dj.WISP))
    else:
        L.append("const DECO_ANIM := {}")
    L.append("const ARM_X := %s" % gd(dj.ARM_X))
    L.append("const ARM_Y0 := %s                   # bas du boîtier du bras (la tige en sort)" % gd(dj.ARM_Y0))
    L.append("const ARM_CLAW0 := %s                # haut de la pince, bras relevé" % gd(dj.ARM_CLAW0))
    L.append("const ARM_DROP := %s                  # course de la pince" % gd(dj.ARM_DROP))
    L.append("## Le tapis de la planche A : case des objets (Counter.belt_clip), bande visible de BELT_X0 à BELT_X1.")
    L.append("const BELT_CLIP := %s" % r2((dj.BELT_X0, dj.BELT_CLIP_Y, dj.BELT_X1 - dj.BELT_X0, 122.0)))
    L.append("## Joints de la bande : ils fuient vers le point de fuite (VANISH) ; leur pas vaut BELT_STEP (22 cm) sur la ligne BELT_LINE.")
    L.append("const VANISH := %s" % vec((dj.CAM.vx, dj.CAM.vy)))
    L.append("const BELT_X0 := %s" % gd(dj.BELT_X0))
    L.append("const BELT_X1 := %s" % gd(dj.BELT_X1))
    L.append("const BELT_SEAM_TOP := %s" % gd(round(dj.SEAM_Y0, 2)))
    L.append("const BELT_SEAM_BOTTOM := %s" % gd(round(dj.SEAM_Y1, 2)))
    L.append("const BELT_LINE := %s" % gd(dj.BELT_LINE))
    L.append("const BELT_STEP := %s" % gd(round(dj.BELT_STEP, 3)))
    L.append("## Couleur des joints par tranches, du fond de la bande à l'avant [y haut, y bas, couleur] : celle de la planche, mêlée")
    L.append("## au reflet de la bande à cette hauteur (sur la planche, les joints sont sous le reflet ; en jeu, par-dessus).")
    bands = []
    for ya, yb, c in dj.seam_bands():
        rgb = hex2rgb(c)
        bands.append("[%s, %s, %s]" % (gd(round(ya, 2)), gd(round(yb, 2)), col((rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0, dj.SEAM_ALPHA))))
    L.append("const BELT_SEAM_BANDS := [%s]" % ", ".join(bands))
    import coin_attente
    L.append("## Le coin du registre replié (coin_attente.py) : à droite de la trappe des réserves (coin_tunnel), le tapis vide, où le")
    L.append("## jeu fait défiler les joints jusqu'au bord de l'écran quand le coin se voit.")
    L.append("const CORNER_BELT_X0 := %s" % gd(coin_attente.tunnel_x1()))
    L.append("")
    L.append("## Zones cliquables du décor (curiosités), au plus près de ce qui est dessiné.")
    L.append("const HOTSPOTS := {")
    for k in ("clock", "ghost_cat", "window", "lamp", "plant_wall", "cabinet_left", "cabinet_right", "poster", "stamp", "sign"):
        L.append('\t"%s": %s,' % (k, r2(tuple(round(v, 1) for v in spots[k]))))
    L.append("}")
    L.append("## Zones des objets achetés, posés sur le guichet : [achat (Game.equipment), rectangle]. Actives seulement quand l'objet est là.")
    L.append("const DESK_HOTSPOTS := {")
    for k, eq in (("desk_plant", "plante"), ("desk_mug", "mug")):
        L.append('\t"%s": ["%s", %s],' % (k, eq, r2(tuple(round(v, 1) for v in spots[k]))))
    L.append("}")
    L.append("")
    L.append("# les âmes au guichet")
    L.append("## Les âmes trop larges pour la place du guichet sont affichées un peu plus petites (autour de leurs pieds) : à droite")
    L.append("## de la fiche, même pleine, à gauche d'une bulle de trois lignes, dans leur case, et sans trop avancer devant le")
    L.append("## classeur. Mesuré sur leur dessin pour cette mise en place (SOUL_FIT_LAYOUT) : si elle change, ou si les âmes sont")
    L.append("## réexportées, relancer l'export (a11y_test signale un écart).")
    L.append('const SOUL_FIT_LAYOUT := {"rest": %s, "feet": %s, "box": %s, "base_lift": %s, "card": %s, "bubble": %s}'
             % (vec(SOUL_REST), vec(SOUL_FEET), vec(SOUL_BOX), gd(SOUL_BASE_LIFT), r2(CARD), r2(BUBBLE)))
    sc = scales or {}
    L.append("const SOUL_SCALE := {%s}" % ", ".join('"%s": %s' % (k, gd(sc[k])) for k in sorted(sc, key=lambda k: (sc[k], k))))
    L.append("")
    L.append("# le cycle jour/nuit")
    L.append("const CYCLE_SECONDS := %s" % gd(CYCLE_SECONDS))
    L.append("const CYCLE_START := %s" % gd(CYCLE_START))
    L.append("## Clés (phase, moment) : on reste sur un moment entre deux clés identiques, on glisse (en douceur) vers le suivant sinon.")
    L.append("const KEYS := [%s]" % ", ".join('[%s, "%s"]' % (gd(p), m) for p, m in KEYS))
    L.append("## Par moment : teinte de la pièce, des nuages (alpha compris), de l'herbe ; carré de soleil (opacité, teinte) ; lampe ; étoiles.")
    L.append("const MOMENTS := {")
    for m in ORDER:
        v = MOMENTS[m]
        L.append('\t"%s": {"room": %s, "cloud": %s, "grass": %s, "patch": %s, "patch_col": %s, "lamp": %s, "stars": %s},'
                 % (m, col(v["room"]), col(v["cloud"]), col(v["grass"]), gd(v["patch"]), col(v["patch_col"]), gd(v["lamp"]), gd(v["stars"])))
    L.append("}")
    L.append("## Soleil couchant : phases de début et de fin, centre au début, centre à la fin (il passe derrière l'herbe).")
    L.append("const SUN_PATH := [%s, %s, %s, %s]" % (gd(SUN_PATH[0]), gd(SUN_PATH[1]), vec(SUN_PATH[2]), vec(SUN_PATH[3])))
    L.append("## Lune : phases de début et de fin, x au début et à la fin, y au plus bas, hauteur de l'arc.")
    L.append("const MOON_PATH := [%s, %s, %s, %s, %s, %s]" % (gd(MOON_PATH[0]), gd(MOON_PATH[1]), gd(MOON_PATH[2][0]), gd(MOON_PATH[2][1]), gd(MOON_PATH[3]), gd(MOON_PATH[4])))
    L.append("## Nuages : [image, y dans la vitre, vitesse (px/s), x quand le mouvement est réduit].")
    L.append("const CLOUDS := [%s]" % ", ".join('["nuage_%d", %s, %s, %s]' % (k + 1, gd(y), gd(s), gd(x)) for k, y, s, x in CLOUDS))
    L.append("## Carré de soleil : il glisse doucement de l'aube au soir [phase de l'aube, durée (en phase), décalage au début, à la fin].")
    L.append("const PATCH_SLIDE := [%s, %s, %s, %s]" % (gd(PATCH_SLIDE[0]), gd(PATCH_SLIDE[1]), vec(PATCH_SLIDE[2]), vec(PATCH_SLIDE[3])))
    L.append("## La nuit, la flaque de lumière chaude de la suspension sur le mur : centre, taille, teinte, force (en pleine nuit).")
    L.append("const LIGHT_POOL := {\"center\": %s, \"size\": %s, \"col\": %s, \"strength\": %s}"
             % (vec(LIGHT_POOL["center"]), vec(LIGHT_POOL["size"]), col(LIGHT_POOL["col"]), gd(LIGHT_POOL["strength"])))
    L.append("## La nuit, le reflet de lune sur le mur (le carré de soleil, pâle) : teinte, opacité en pleine nuit.")
    L.append("const MOON_PATCH := {\"col\": %s, \"alpha\": %s, \"offset\": %s}"
             % (col(MOON_PATCH["col"]), gd(MOON_PATCH["alpha"]), vec(MOON_PATCH["offset"])))
    L.append("")
    with open(DATA_GD, "w") as fh:
        fh.write("\n".join(L))


# ------------------------------------------------------------------ planche : les quatre moments, composés comme en jeu
def load(name):
    from PIL import Image
    return Image.open(os.path.join(OUT, name + ".png")).convert("RGBA")


def data_rect(name):
    return PIECES[name]["rect"]


def tinted(im, c, alpha=1.0):
    """Même calcul que `modulate` dans le jeu : couleur × teinte, alpha × alpha."""
    from PIL import Image
    r, g, b, a = im.split()
    r = r.point(lambda v: int(v * c[0] + 0.5))
    g = g.point(lambda v: int(v * c[1] + 0.5))
    b = b.point(lambda v: int(v * c[2] + 0.5))
    k = alpha * (c[3] if len(c) > 3 else 1.0)
    if k < 0.999:
        a = a.point(lambda v: int(v * k + 0.5))
    return Image.merge("RGBA", (r, g, b, a))


def seam_lines(phase):
    """Joints de la bande à un décalage donné, coupés en tranches de couleur : [(xa, ya, xb, yb, (r, g, b))], comme
    `Counter._paint_belt_seams` les peint (mêmes segments que `decor_jeu.seam_segments`, mêmes tranches)."""
    out = []
    bands = dj.seam_bands()
    for xa, ya, xb, yb in dj.seam_segments(phase):
        for y_top, y_bot, c in bands:
            lo, hi = max(ya, y_top), min(yb, y_bot)
            if hi <= lo:
                continue
            ta, tb = (lo - ya) / (yb - ya), (hi - ya) / (yb - ya)
            out.append((xa + (xb - xa) * ta, lo, xa + (xb - xa) * tb, hi, hex2rgb(c)))
    return out


def compose(p, t=0.0, purchases=True):
    """La scène (880 × 720, au double) à la phase p, comme `background.gd` et `counter.gd` la composent."""
    from PIL import Image
    v = values(p)
    m0, m1, mt = cycle_state(p)
    room = v["room"]
    canvas = Image.new("RGBA", (W * K, H * K))

    def put(name, pos=None, c=(1.0, 1.0, 1.0), alpha=1.0, scale=None, target=canvas):
        im = load(name)
        if scale:
            im = im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.LANCZOS)
        im = tinted(im, c, alpha)
        x, y = pos if pos else data_rect(name)[:2]
        target.alpha_composite(im, (int(round(x * K)), int(round(y * K))))

    put("fond_haut", c=room)
    # vitre : ciel de base, ciel suivant en fondu, étoiles, soleil, lune, nuages, herbe
    gx, gy, gw, gh = dj.GLASS
    glass = Image.new("RGBA", (W * K, H * K))
    put("ciel_" + m0, target=glass)
    if m1 != m0 and mt > 0.0:
        put("ciel_" + m1, alpha=mt, target=glass)
    if v["stars"] > 0.01:
        put("etoiles_a", alpha=v["stars"] * 0.85, target=glass)
        put("etoiles_b", alpha=v["stars"] * 0.85, target=glass)
    sp = SUN_PATH
    if sp[0] <= p <= sp[1]:
        u = (p - sp[0]) / (sp[1] - sp[0])
        c = (lerp(sp[2][0], sp[3][0], u), lerp(sp[2][1], sp[3][1], u))
        o = PIECES["soleil"]["origin"]
        put("soleil", (c[0] - o[0], c[1] - o[1]), target=glass)
    mp = MOON_PATH
    if mp[0] <= p <= mp[1]:
        u = (p - mp[0]) / (mp[1] - mp[0])
        c = (lerp(mp[2][0], mp[2][1], u), mp[3] - mp[4] * math.sin(math.pi * u))
        o = PIECES["lune"]["origin"]
        put("lune", (c[0] - o[0], c[1] - o[1]), target=glass)
    for k, y, s, x in CLOUDS:
        o = PIECES["nuage_%d" % (k + 1)]["origin"]
        put("nuage_%d" % (k + 1), (gx + x - o[0], gy + y - o[1]), c=v["cloud"], target=glass)
    mask = Image.new("L", (W * K, H * K), 0)
    mask.paste(255, (int(gx * K), int(gy * K), int((gx + gw) * K), int((gy + gh) * K)))
    clipped = Image.new("RGBA", (W * K, H * K))
    clipped.paste(glass, (0, 0), mask)
    canvas.alpha_composite(clipped)
    put("vitrage", c=room)
    # mur : carré de soleil, horloge, chat, « z »
    if v["patch"] > 0.01:
        u = max(0.0, min(1.0, ((p - PATCH_SLIDE[0]) % 1.0) / PATCH_SLIDE[1]))
        r = data_rect("soleil_mur")
        off = lerp(PATCH_SLIDE[2], PATCH_SLIDE[3], u)
        put("soleil_mur", (r[0] + off[0], r[1] + off[1]), c=tuple(a * b for a, b in zip(v["patch_col"], room)), alpha=v["patch"])
    # (12 déc. 2026) les pièces qui arrivent en cours de partie, toutes posées : la pièce d'une fin de partie
    import pieces_decor
    for pc in pieces_decor.PIECES:
        if pc["plane"] == "fond" and pc["id"] in PIECES:
            put(pc["id"], c=room)
    put("halo_lampe", alpha=v["lamp"])
    o = PIECES["lampe"]["origin"]
    put("lampe", (dj.LAMP_X - o[0], dj.LAMP_Y - o[1]), c=tuple(r + (1.0 - r) * v["lamp"] for r in room))
    # devant l'âme : le guichet, le chat qui dort dessus et ses « z », la flaque de la lampe, les achats, le bouton
    put("fond_bas", c=room)
    for pc in pieces_decor.PIECES:
        if pc["plane"] == "fond" and pc["id"] + "_bas" in PIECES:
            put(pc["id"] + "_bas", c=room)
    put("chat", c=room)
    o = PIECES["z"]["origin"]
    for zx, zy, zsz in dj.CAT_ZS:
        zs = zsz / 44.0
        put("z", (dj.CAT_X + zx * dj.CAT_S - o[0] * zs, dj.CAT_Y + zy * dj.CAT_S - o[1] * zs), c=room, alpha=0.9, scale=zs)
    put("flaque", alpha=v["lamp"])
    # joints de la bande (le jeu les dessine et les fait défiler)
    from PIL import ImageDraw
    seams = Image.new("RGBA", (W * K, H * K))
    dr = ImageDraw.Draw(seams)
    for xa, ya, xb, yb, c in seam_lines(0.0):
        sc = tuple(int(c_ * r_) for c_, r_ in zip(c, room)) + (int(255 * dj.SEAM_ALPHA),)
        dr.line([(xa * K, ya * K), (xb * K, yb * K)], fill=sc, width=2 * K)
    canvas.alpha_composite(seams)
    if purchases:
        o = PIECES["plante_bureau"]["origin"]
        put("plante_bureau", (dj.SUCCULENT[0] - o[0], dj.SUCCULENT[1] - o[1]), c=room)
        o = PIECES["tasse"]["origin"]
        put("tasse", (dj.MUG[0] - o[0], dj.MUG[1] - o[1]), c=room)
        o = PIECES["vapeur"]["origin"]
        for sx, sy in ((dj.MUG[0] - 3, dj.MUG[1] - 25), (dj.MUG[0] + 4, dj.MUG[1] - 27)):
            put("vapeur", (sx - o[0], sy - o[1]), alpha=0.8)
        put("bras_boitier", c=room)
        o = PIECES["bras_tige"]["origin"]
        tige = load("bras_tige")
        h = int((dj.ARM_CLAW0 - dj.ARM_Y0 + 1) * K)
        tige = tinted(tige.resize((tige.width, max(2, h)), Image.LANCZOS), room)
        canvas.alpha_composite(tige, (int((dj.ARM_X - o[0]) * K), int((dj.ARM_Y0 - 1) * K)))
        o = PIECES["bras_pince"]["origin"]
        put("bras_pince", (dj.ARM_X - o[0], dj.ARM_CLAW0 - o[1]), c=room)
    o = PIECES["bouton"]["origin"]
    put("bouton", (dj.BUTTON[0] - o[0], dj.BUTTON[1] - o[1]), c=room)
    return canvas


def planche():
    from PIL import Image, ImageDraw, ImageFont
    load_fonts()
    S = Svg(1880, 1850)
    titles = text(80, 92, "Décor A, le sous-sol, du matin à l'aube", 56, "Special Elite")
    titles += text(80, 136, "Une journée de jeu dure 12 minutes : le ciel change dans la fenêtre, la pièce se teinte à peine ; la lampe du guichet, jamais éteinte, éclaire plus fort la nuit.", 24, "Patrick Hand")
    boxes = []
    for i, (m, label, p) in enumerate(PLANCHE_PHASES):
        ox, oy = 80 + (i % 2) * 900, 170 + (i // 2) * 800
        boxes.append((ox, oy))
        titles += text(ox, oy + 34, label, 32, "Patrick Hand")
        titles += rect(ox - 2, oy + 48, 884, 724, r=6, stroke=INK, sw=3)
    titles += text(80, 1816, "Achats visibles : plante de bureau, tasse qui fume, bras de saisie. Sans eux, le guichet reste nu.", 24, "Patrick Hand")
    S.add(titles)
    base = render(S.tostring(1.0), PLANCHE, grain=True).convert("RGBA")
    for (m, label, p), (ox, oy) in zip(PLANCHE_PHASES, boxes):
        sc = compose(p).resize((W, H), Image.BOX)
        base.alpha_composite(sc, (ox, oy + 50))
    base.convert("RGB").save(PLANCHE)
    print("planche :", PLANCHE)


def main(argv):
    if "--chat" in argv:
        # seulement les images du chat du guichet, puis la table (sa place, son pivot, ses « z », sa zone)
        read_pieces()
        export_cat()
        write_data(hotspots(), soul_scales())
        print("chat :", ", ".join("%s %s" % (k, PIECES[k]["rect"]) for k in PIECES if k.startswith("chat")))
        return
    if "--pieces" in argv or "--coin" in argv:
        # seulement les pièces qui arrivent en cours de partie (pieces_decor.py), puis la table (le reste n'est pas rendu) ;
        # --coin : d'abord le fond du coin du registre replié (coin_attente.export_room : coin_fond, coin_raccord,
        # coin_tunnel ; remettre ensuite par git ce qui n'a pas à changer)
        read_pieces()
        if "--coin" in argv:
            import coin_attente
            coin_attente.export_room(sys.modules[__name__])
        import pieces_decor
        pieces_decor.export(sys.modules[__name__])
        write_data(hotspots(), soul_scales())
        print("pièces :", ", ".join("%s %s" % (p["id"], PIECES[p["id"]]["rect"]) for p in pieces_decor.PIECES))
        return
    if "--planche" not in argv:
        export_all()
        scales = soul_scales()
        write_data(hotspots(), scales)
        print("images : %d dans %s" % (len(PIECES), OUT))
        print("table :", DATA_GD)
        print("âmes réduites au guichet : %d (%s)" % (len(scales), ", ".join("%s %.3f" % (k, scales[k]) for k in sorted(scales, key=scales.get))))
    else:
        read_pieces()
    planche()


def read_pieces():
    """Relit la table GDScript (pour --planche) : la place des images exportées."""
    import re
    src = open(DATA_GD).read()
    for m in re.finditer(r'\t"(\w+)": \{"rect": Rect2\(([^)]*)\)(?:, "origin": Vector2\(([^)]*)\))?(?:, "pivot": Vector2\(([^)]*)\))?\},', src):
        e = {"rect": tuple(float(v) for v in m.group(2).split(","))}
        if m.group(3):
            e["origin"] = tuple(float(v) for v in m.group(3).split(","))
        if m.group(4):
            e["pivot"] = tuple(float(v) for v in m.group(4).split(","))
        PIECES[m.group(1)] = e


if __name__ == "__main__":
    main(sys.argv[1:])
