# -*- coding: utf-8 -*-
"""Desk 404 · export des âmes V3 vers le jeu.

Pour chaque âme : un PNG transparent par état des yeux (`<id>.png`, `<id>_alt.png`), au double de la taille logique et
rogné au même cadre, plus un manifeste (`index.json`) et la table GDScript que lit le jeu (`scripts/art/spirit_roster.gd`).

Usage :
    python3 export_fantomes.py              tout ce qui existe (retire aussi les images des ids disparus)
    python3 export_fantomes.py chat ours    seulement ces ids ; le manifeste garde les autres tels quels
    python3 export_fantomes.py --check      n'écrit rien : liste ce qui serait exporté

Sources : `catalogue_ames.CATALOGUE` s'il existe, complété par les listes `fantomes.ANIMAUX`, `fantomes.HUMAINS`,
`fantomes_b.NOUVEAUX` et `speciaux.SPECIAUX`. Une fonction `g_*` qui accepte le mot-clé `yeux` donne aussi l'état « alt ».
Aucune fenêtre, aucun serveur d'affichage : rendu en mémoire par librsvg (comme `kit.render`). Pas de grain de papier
cuit dans les images (il rendrait les PNG incompressibles) : le fond transparent garde le halo et l'ourlet qui se dissout.
"""
import inspect, json, math, os, sys, traceback
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "fantomes")
ROSTER_GD = os.path.join(REPO, "scripts", "art", "spirit_roster.gd")
SCALE = 2                 # pixels par unité logique (1 unité = 1 px du jeu en 1280 × 720)
CW, CH = 760, 760         # toile de rendu, en unités logiques : large, rognée ensuite
OX, OY = 380, 340         # sommet du crâne dans la toile
PAD = 2                   # marge autour du rognage, en pixels
EMO_IDX = {"joie": 0, "regret": 1, "fierté": 2, "fierte": 2, "espoir": 3}
EMO_NAMES = ["joie", "regret", "fierté", "espoir"]


def warn(msg):
    sys.stderr.write("! " + msg + "\n")


# ------------------------------------------------------------------ collecte
def _has_yeux(func):
    try:
        ps = inspect.signature(func).parameters
    except (TypeError, ValueError):
        return False
    return "yeux" in ps or any(p.kind == p.VAR_KEYWORD for p in ps.values())


def collect():
    """Liste ordonnée des âmes à exporter : dicts id, func, emotion, genre, sexe, libelle, alt, dossier."""
    out, seen = [], set()

    def add(e):
        if e["id"] in seen or not callable(e.get("func")):
            return
        seen.add(e["id"])
        out.append(e)

    try:
        import catalogue_ames
        for c in catalogue_ames.CATALOGUE:
            add(dict(id=str(c["id"]), func=c["func"], emotion=c.get("emotion"), genre=c.get("genre") or "",
                     sexe=c.get("sexe") or "", libelle=c.get("libelle") or "", alt=c.get("alt"), dossier=c.get("dossier")))
    except ImportError:
        warn("catalogue_ames absent : ids et émotions déduits des fonctions")
    except Exception:
        warn("catalogue_ames illisible (en cours d'édition ?) : ids et émotions déduits des fonctions\n" + traceback.format_exc(limit=1))
    for mod, lst, genre in (("fantomes", "ANIMAUX", "animal"), ("fantomes", "HUMAINS", "humain"),
                            ("fantomes_b", "NOUVEAUX", ""), ("speciaux", "SPECIAUX", "dossier")):
        try:
            m = __import__(mod)
            funcs = getattr(m, lst)
        except ImportError:
            continue
        except Exception:
            warn("%s illisible (en cours d'édition ?) : ignoré\n%s" % (mod, traceback.format_exc(limit=1)))
            continue
        for f in funcs:
            i = f.__name__[2:] if f.__name__.startswith("g_") else f.__name__
            dossier = int(i[1:]) if genre == "dossier" and i[:1] == "d" and i[1:].isdigit() else None
            add(dict(id=i, func=f, emotion=None, genre=genre, sexe="", libelle="", alt="clos" if _has_yeux(f) else None, dossier=dossier))
    return out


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


def draw(e, yeux):
    S = Svg(CW, CH, bg="none")
    p = e["func"](S, yeux=yeux) if _has_yeux(e["func"]) else e["func"](S)
    S.add(at(p["svg"], OX, OY))
    return p, rasterize(S.tostring(SCALE))


def _bbox(im, thr, box=None):
    a = im.getchannel("A")
    if box:
        a = a.crop(box)
    bb = a.point(lambda v: 255 if v >= thr else 0).getbbox()
    if bb and box:
        bb = (bb[0] + box[0], bb[1] + box[1], bb[2] + box[0], bb[3] + box[1])
    return bb


def _union(a, b):
    if not a:
        return b
    if not b:
        return a
    return (min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3]))


def export_one(e, write=True):
    """Rend l'âme (base, puis alt si elle existe), rogne les deux au même cadre, renvoie son entrée de manifeste."""
    from PIL import ImageChops
    p, base = draw(e, "base")
    alt = None
    if e.get("alt") and _has_yeux(e["func"]):
        _, alt = draw(e, "alt")
        diff = ImageChops.difference(base, alt)   # (getbbox d'une image RGBA ne regarde que l'alpha : couleurs à part)
        if diff.convert("RGB").getbbox() is None and diff.getchannel("A").getbbox() is None:
            warn("%s : l'état alt est identique à la base, il n'est pas exporté" % e["id"])
            alt = None
    bb = _union(_bbox(base, 4), _bbox(alt, 4) if alt else None)
    if not bb:
        raise RuntimeError("image vide")
    W, H = base.size
    if bb[0] <= 0 or bb[1] <= 0 or bb[2] >= W or bb[3] >= H:
        raise RuntimeError("l'âme sort de la toile de rendu %s (agrandir CW, CH)" % (bb,))
    x0 = (max(0, bb[0] - PAD) // SCALE) * SCALE
    y0 = (max(0, bb[1] - PAD) // SCALE) * SCALE
    x1 = int(math.ceil(min(W, bb[2] + PAD) / float(SCALE))) * SCALE
    y1 = int(math.ceil(min(H, bb[3] + PAD) / float(SCALE))) * SCALE
    lx0, ly0 = x0 / float(SCALE), y0 / float(SCALE)

    b = p["body"]
    yl, yr = b.H - b.tilt / 2.0, b.H + b.tilt / 2.0
    hem_x = (b.xl(yl) + b.xr(yr)) / 2.0
    anchor = (OX + hem_x - lx0, OY + b.bottom - ly0)
    # haut de la tête ou de la coiffe : première ligne pleine dans la bande de la tête
    band = (int((OX - b.wh) * SCALE), 0, int((OX + b.wh) * SCALE), H)
    top = _bbox(base, 160, band)
    head_y = (top[1] / float(SCALE) if top else OY) - ly0
    # silhouette cliquable : parties pleines, réunies au corps géométrique (l'ourlet s'estompe, donc peu opaque)
    solid = _union(_bbox(base, 160), (int((OX - b.maxw) * SCALE), int(OY * SCALE), int((OX + b.maxw) * SCALE), int((OY + b.bottom) * SCALE)))
    corps = (solid[0] / float(SCALE) - lx0, solid[1] / float(SCALE) - ly0, (solid[2] - solid[0]) / float(SCALE), (solid[3] - solid[1]) / float(SCALE))

    emo = e["emotion"]
    if emo is None:
        emo = EMO_IDX.get(str(p.get("emo", "")).lower(), 0)
    entry = {
        "fichier": e["id"] + ".png",
        "alt_fichier": (e["id"] + "_alt.png") if alt else None,
        "alt": e.get("alt") if alt else None,
        "emotion": int(emo),
        "genre": e["genre"] or ("dossier" if e.get("dossier") is not None else ""),
        "sexe": e["sexe"],
        "libelle": e["libelle"] or p["name"],
        "dossier": e.get("dossier"),
        "taille": [(x1 - x0) / SCALE, (y1 - y0) / SCALE],
        "ancre": [round(anchor[0], 1), round(anchor[1], 1)],
        "tete": [round(OX - lx0, 1), round(head_y, 1)],
        "corps": [round(v, 1) for v in corps],
        "flotte": float(p.get("float", 24)),
    }
    if write:
        os.makedirs(OUT, exist_ok=True)
        base.crop((x0, y0, x1, y1)).save(os.path.join(OUT, entry["fichier"]), optimize=True)
        alt_path = os.path.join(OUT, e["id"] + "_alt.png")
        if alt:
            alt.crop((x0, y0, x1, y1)).save(alt_path, optimize=True)
        else:
            _remove(alt_path)
    return entry


def _remove(path):
    for p in (path, path + ".import"):
        if os.path.exists(p):
            os.remove(p)


# ------------------------------------------------------------------ manifeste et table GDScript
def _gd(v):
    if v is None:
        return '""'
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    return ("%g" % v)


def write_roster(index):
    ames = index["ames"]
    L = ["class_name SpiritRoster",
         "extends RefCounted",
         "## GÉNÉRÉ par `dev/styles/v3_src/export_fantomes.py` : ne pas modifier à la main, relancer l'export.",
         "## Les âmes dessinées du style V3 : une image par état des yeux dans `res://art/fantomes/`, au double de la taille logique.",
         "## Par âme : emotion (0 joie, 1 regret, 2 fierté, 3 espoir), kind (\"animal\" | \"humain\" | \"dossier\"), sex (\"m\" | \"f\"),",
         "## label, alt (\"clos\" : elle cligne ; \"ouvert\" : elle entrouvre les yeux ; \"\" : pas de second état), dossier (id ou -1),",
         "## size (taille logique de l'image), anchor (milieu du bas de l'ourlet), head (haut de la tête ou de la coiffe),",
         "## body (silhouette cliquable), lift (hauteur de flottement sur les planches).",
         "",
         "const DIR := \"res://art/fantomes/\"",
         "const TEX_SCALE := %d.0" % index["echelle"],
         "",
         "const SOULS := {"]
    for i, a in ames.items():
        L.append("\t%s: {\"emotion\": %d, \"kind\": %s, \"sex\": %s, \"label\": %s, \"alt\": %s, \"dossier\": %d," % (
            _gd(i), a["emotion"], _gd(a["genre"]), _gd(a["sexe"]), _gd(a["libelle"]), _gd(a["alt"] or ""),
            a["dossier"] if a["dossier"] is not None else -1))
        L.append("\t\t\"size\": Vector2(%g, %g), \"anchor\": Vector2(%g, %g), \"head\": Vector2(%g, %g), \"body\": Rect2(%g, %g, %g, %g), \"lift\": %g}," % (
            a["taille"][0], a["taille"][1], a["ancre"][0], a["ancre"][1], a["tete"][0], a["tete"][1],
            a["corps"][0], a["corps"][1], a["corps"][2], a["corps"][3], a["flotte"]))
    L.append("}")
    L.append("")
    L.append("## Âmes ordinaires par émotion (celles des dossiers n'y sont pas).")
    L.append("const BY_EMOTION := [")
    for k in range(4):
        ids = [i for i, a in ames.items() if a["dossier"] is None and a["emotion"] == k]
        L.append("\t[%s],   # %s : %d" % (", ".join(_gd(i) for i in ids), EMO_NAMES[k], len(ids)))
    L.append("]")
    L.append("")
    L.append("## Âme dessinée de chaque dossier prioritaire (id du dossier -> id de l'âme).")
    L.append("const DOSSIERS := {%s}" % ", ".join("%d: %s" % (a["dossier"], _gd(i)) for i, a in ames.items() if a["dossier"] is not None))
    L.append("")
    os.makedirs(os.path.dirname(ROSTER_GD), exist_ok=True)
    with open(ROSTER_GD, "w", encoding="utf-8") as fh:
        fh.write("\n".join(L))


def main(argv):
    check = "--check" in argv
    only = [a for a in argv if not a.startswith("--")]
    entries = collect()
    known = {e["id"] for e in entries}
    for i in only:
        if i not in known:
            warn("id inconnu : %s" % i)
    idx_path = os.path.join(OUT, "index.json")
    old = {}
    if os.path.exists(idx_path):
        try:
            with open(idx_path, encoding="utf-8") as fh:
                old = json.load(fh).get("ames", {})
        except Exception:
            old = {}
    ames, failed = {}, []
    for e in entries:
        i = e["id"]
        if only and i not in only:
            if i in old:
                ames[i] = old[i]
            continue
        try:
            ames[i] = export_one(e, write=not check)
            a = ames[i]
            print("%-16s %-7s %-8s %3d x %3d  alt=%s" % (i, EMO_NAMES[a["emotion"]], a["genre"] or "?", a["taille"][0], a["taille"][1], a["alt"] or "-"))
        except Exception as ex:
            failed.append(i)
            warn("%s : échec du rendu (%s)" % (i, ex))
            if i in old:
                ames[i] = old[i]   # on garde la dernière version exportée
    n = [sum(1 for a in ames.values() if a["dossier"] is None and a["emotion"] == k) for k in range(4)]
    nd = sum(1 for a in ames.values() if a["dossier"] is not None)
    na = sum(1 for a in ames.values() if a["alt"])
    print("âmes : %d (joie %d, regret %d, fierté %d, espoir %d, dossiers %d) | avec état alt : %d | échecs : %d"
          % (len(ames), n[0], n[1], n[2], n[3], nd, na, len(failed)))
    if check:
        return 1 if failed else 0
    if not only:   # export complet : on retire les images qui ne correspondent plus à aucune âme
        keep = set()
        for a in ames.values():
            keep.add(a["fichier"])
            if a["alt_fichier"]:
                keep.add(a["alt_fichier"])
        for f in os.listdir(OUT):
            if f.endswith(".png") and f not in keep:
                _remove(os.path.join(OUT, f))
                print("retiré : " + f)
    index = {"echelle": SCALE, "ames": ames}
    with open(idx_path, "w", encoding="utf-8") as fh:
        json.dump(index, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    write_roster(index)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
