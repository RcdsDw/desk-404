# -*- coding: utf-8 -*-
"""Desk 404 · planches à valider du 9 déc. 2026 (agent dessins). N'écrit RIEN dans art/ : tout va dans
dev/styles/planches_2026-12-09/.

  - doigt/ : la main du stagiaire de la poire, en quatre versions (actuelle, A le doigt refait en phalanges, B l'index
    qui appuie, C le pouce qui appuie), chacune « appuie » et « repos », au double de la taille du jeu, rognées comme
    art/poire/ ; rects.json donne leur place dans la scène (px du jeu), pour la scène de capture
    dev/captures/dessins_doigt.tscn.
  - fache/ : quelques âmes en expression « fache » (<id>_fache.png, la convention que le jeu chargera dans
    art/fantomes/) et leur version calme (<id>.png) pour la planche.

    python3 export_planches_0912.py [doigt] [fache]
"""
import json, os, sys
from PIL import Image
import export_decor as ed
import decor_jeu as dj
import d12_props as p1
import d12v2_props as p2

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "dev", "styles", "planches_2026-12-09")
K = ed.K

HANDS = {
    "actuelle": p1.b2_main,
    "A": p1.b2_main_v2,
    "B": p2.index_hand_v2,
    "C": p2.thumb_hand_v2,
}


def export_doigt():
    d = os.path.join(OUT, "doigt")
    os.makedirs(d, exist_ok=True)
    rects = {}
    for i, (v, fn) in enumerate(HANDS.items()):
        for pose in ("appuie", "repos"):
            im = ed.draw(lambda S, f=fn, p=pose: f(S, p), dj.W, dj.H)
            bb = ed.bbox(im)
            if bb is None:
                sys.exit("planches : la main %s %s ne dessine rien." % (v, pose))
            box = ed.snap(bb)
            name = "main_%s_%s" % (v, pose)
            ed.grain(im.crop(box), 7600 + 10 * i + len(pose)).save(os.path.join(d, name + ".png"), optimize=True)
            rects[name] = [box[0] / K, box[1] / K, (box[2] - box[0]) / K, (box[3] - box[1]) / K]
    with open(os.path.join(d, "rects.json"), "w") as fh:
        json.dump(rects, fh, indent=1, sort_keys=True)
    print("doigt : %d images dans %s" % (len(rects), d))


def export_poire():
    """La version validée par l'utilisateur le 9 déc. 2026 (« l'index qui appuie pour le doigt c'est bon ») : B,
    `d12v2_props.index_hand_v2`, exportée dans art/poire/main_{appuie,repos}.png pour PearIntern, avec les mêmes graines
    que la planche (images identiques). Affiche les Rect2 à recopier dans PearIntern.PIECES."""
    d = os.path.join(REPO, "art", "poire")
    os.makedirs(d, exist_ok=True)
    i = list(HANDS).index("B")
    for pose in ("appuie", "repos"):
        im = ed.draw(lambda S, p=pose: p2.index_hand_v2(S, p), dj.W, dj.H)
        box = ed.snap(ed.bbox(im))
        ed.grain(im.crop(box), 7600 + 10 * i + len(pose)).save(os.path.join(d, "main_%s.png" % pose), optimize=True)
        print('\t"main_%s": Rect2(%.1f, %.1f, %.1f, %.1f),' % (pose, box[0] / K, box[1] / K, (box[2] - box[0]) / K, (box[3] - box[1]) / K))


if __name__ == "__main__":
    if sys.argv[1:] == ["poire"]:
        export_poire()
        sys.exit(0)
    what = sys.argv[1:] or ["doigt", "fache"]
    if "doigt" in what:
        export_doigt()
    if "fache" in what:
        import export_fache
        export_fache.export_fache(os.path.join(OUT, "fache"))
