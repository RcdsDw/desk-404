# -*- coding: utf-8 -*-
"""Desk 404 · l'expression « fache » des âmes (planche du 9 déc. 2026, agent dessins).

Une âme qui sait bouder accepte yeux="fache" (sourcils froncés, moue boudeuse : `kit.fache`). Pour chacune, on rend la
base, l'état alt et l'état fâché, et on rogne les trois au MÊME cadre que l'export du jeu (`export_fantomes`, union de la
base et de l'alt) : `<id>_fache.png` se substitue donc pixel pour pixel à `<id>.png`, comme le fera le jeu
(art/fantomes/<id>_fache.png). Ici, rien n'est écrit dans art/ : la sortie va où on la demande.

    python3 export_planches_0912.py fache      → dev/styles/planches_2026-12-09/fache/
"""
import math, os
from PIL import ImageChops
import export_fantomes as ef

# la planche : un animal, un humain, une âme à chapeau, une âme de dossier, une petite, une grande
FACHE_IDS = ["chat", "facteur", "jardinier", "d104", "souris", "ours"]


def frame(base, alt, fache):
    bb = ef._union(ef._bbox(base, 4), ef._bbox(alt, 4) if alt else None)
    W, H = base.size
    x0 = (max(0, bb[0] - ef.PAD) // ef.SCALE) * ef.SCALE
    y0 = (max(0, bb[1] - ef.PAD) // ef.SCALE) * ef.SCALE
    x1 = int(math.ceil(min(W, bb[2] + ef.PAD) / float(ef.SCALE))) * ef.SCALE
    y1 = int(math.ceil(min(H, bb[3] + ef.PAD) / float(ef.SCALE))) * ef.SCALE
    fb = ef._bbox(fache, 4)
    if fb[0] < x0 or fb[1] < y0 or fb[2] > x1 or fb[3] > y1:
        raise RuntimeError("l'âme fâchée sort du cadre de l'âme calme %s / %s" % (fb, (x0, y0, x1, y1)))
    return (x0, y0, x1, y1)


def export_fache(out, ids=None):
    os.makedirs(out, exist_ok=True)
    byid = {e["id"]: e for e in ef.collect()}
    done = []
    for i in ids or FACHE_IDS:
        e = byid[i]
        _, base = ef.draw(e, "base")
        _, alt = ef.draw(e, "alt") if e.get("alt") else (None, None)
        _, fache = ef.draw(e, "fache")
        diff = ImageChops.difference(base, fache)    # getbbox d'une image RGBA ne regarde que l'alpha : couleurs à part
        if diff.convert("RGB").getbbox() is None and diff.getchannel("A").getbbox() is None:
            raise RuntimeError("%s : pas d'expression « fache » dans sa source" % i)
        box = frame(base, alt, fache)
        base.crop(box).save(os.path.join(out, i + ".png"), optimize=True)
        fache.crop(box).save(os.path.join(out, i + "_fache.png"), optimize=True)
        done.append(i)
    print("fache : %d âmes dans %s (%s)" % (len(done), out, ", ".join(done)))
    return done
