# -*- coding: utf-8 -*-
"""Desk 404 · les pièces du décor qui arrivent en cours de partie (12 déc. 2026).

Demande de l'utilisateur : « on a beaucoup moins d'éléments de décoration au début d'une partie et on en rajoute beaucoup
au fur et à mesure ». Le fond de la pièce (`decor_jeu.room`) n'a plus que l'architecture : murs, sol, tuyau, fenêtre,
porte des âmes fermée ; le guichet, sa plaque, le tapis. Tout le reste est ici, une pièce par dessin, à sa place dans la
scène, exportée à part par `export_decor.py` (art/decor/<image>.png, sa place dans DecorData.PIECES, comme les autres
images du décor). Le jeu les pose quand elles arrivent : scripts/ui/decor_pieces.gd ; quand, et qui les apporte :
scripts/data/decor_pieces_data.gd (table à régler à la main).

Deux plans : « fond », la pièce du guichet (scène de 880 px, derrière l'âme), et « coin », le coin que découvre le
registre replié (scène de 1280 px, de x = 880 au bord). Chaque dessin est rendu seul, sur fond transparent, à sa place :
ce qui se pose sur un meuble se dessine par-dessus lui (le jeu le pose après lui).

Usage :
    python3 pieces_decor.py --apercu FICHIER   la pièce pleine (toutes les pièces posées), au double, pour la revue
"""
import os, sys
from kit import *
import decor_jeu as dj
from decor import box, drawers, poster_perdu, paper_stack

CAM, ZB, CAB = dj.CAM, dj.ZB, dj.CAB
CARTON = "#dcc7a2"


# ------------------------------------------------------------------ la pièce du guichet (plan « fond »)
def classeur_grand(S):
    """Le grand classeur de la planche A, contre le mur du fond, à droite de la porte : trois tiroirs."""
    return box(S, CAM, 12, 92, 0, 135, 452, ZB, CAB, 2.6) + drawers(S, CAM, 12, 92, 135, 3, 452, CAB)


PILE = (101.0, 147.0, 455.0, 498.0)   # la pile de formulaires sur le petit classeur : x, profondeur (repère de CAM)


def classeur_petit(S):
    """Le petit classeur, à droite du grand : deux tiroirs ; son flanc gauche dans l'ombre (l'interstice). Dessus, à
    gauche, la pile de formulaires où se pose la chemise du prochain dossier (DossierFolder, depuis le 12 déc. 2026 :
    le chat dort à son ancienne place, sur le guichet) ; la plante va derrière, à droite."""
    g = box(S, CAM, 96, 176, 0, 100, 452, ZB, CAB, 2.6) + drawers(S, CAM, 96, 176, 100, 2, 452, CAB)
    g += path(CAM.quad([(96, 0, 452), (96, 100, 452), (96, 100, ZB), (96, 0, ZB)]), fill=SHADOW, opacity=".42")
    return g + paper_stack(S, CAM, *PILE)


def cartons(S):
    """Deux cartons d'archives empilés sur le grand classeur (le bas porte son étiquette)."""
    g = box(S, CAM, 18, 58, 135, 163, 462, 500, CARTON, 2.2)
    x, y, w, h = CAM.fr(18, 58, 135, 163, 462)
    g += rect(x + w / 2 - 13, y + h / 2 - 6, 26, 12, r=2, fill=CREAM, stroke=INK, sw=1.4)
    return g + box(S, CAM, 23, 54, 163, 185, 464, 498, tint(CARTON, 0.2), 2.2)


def carton(S):
    """Le petit carton, à droite des deux autres, sur le grand classeur."""
    return box(S, CAM, 63, 88, 135, 152, 464, 498, "#c9b089", 2.2)


def plante_classeur(S):
    """La plante aux longues feuilles, sur le petit classeur (planche A)."""
    return dj.cabinet_plant(S)


AFFICHE = (709.0, 293.0, 0.62, -3)    # l'affiche « Perdu ? » sur le grand classeur : milieu, échelle, angle


def affiche(S):
    """L'affiche « Perdu ? » (la fiche perdue), aimantée sur le devant du grand classeur : elle a quitté la porte des
    âmes, qui est nue depuis le 12 déc. 2026."""
    x, y, s, a = AFFICHE
    return at(poster_perdu(S), x, y, s, rot=a)


BOITE_CLES = (191.0, 168.0)           # la boîte à clés, entre la fenêtre et l'horloge : milieu


def boite_cles(S):
    """Une petite planche à clés vissée au mur, entre la fenêtre et l'horloge : quatre crochets, trois clés, un crochet
    vide (la clé de l'affiche « Perdu ? »)."""
    cx, cy = BOITE_CLES
    w, h = 26.0, 40.0
    x0, y0 = cx - w / 2, cy - h / 2
    g = rect(x0 + 3, y0 + 4, w, h, r=2.5, fill=SHADOW, opacity=".22", filter="url(#soft1)")
    g += vol(S, rr_d(x0, y0, w, h, 2.5), WOOD, sw=1.8, dx=2, dy=2, t=0.2)
    g += rect(x0 + 3, y0 + 3, w - 6, 6, r=1.2, fill=CREAM, stroke=INK, sw=1.0)
    g += line(x0 + 6, y0 + 6, x0 + w - 6, y0 + 6, stroke=mix(INK, CREAM, 0.5), sw=0.9)
    keys = ((x0 + 7.0, y0 + 15.0, OCRE, 8), (x0 + 19.0, y0 + 15.0, None, 0), (x0 + 7.0, y0 + 28.0, tint(BLUE, 0.3), -6),
            (x0 + 19.0, y0 + 28.0, mix(OCRE, WOOD_D, 0.45), 4))
    for kx, ky, kc, rot_ in keys:
        g += circle(kx, ky, 1.5, fill=shade(CREAM, 0.35), stroke=INK, sw=0.9)
        if kc is None:
            continue
        k = circle(0, 3.2, 2.4, stroke=INK, sw=1.0, fill=kc) + rect(-0.9, 5.2, 1.8, 6.4, fill=kc, stroke=INK, sw=0.8)
        k += rect(0.6, 9.0, 2.0, 1.2, fill=kc, stroke=INK, sw=0.6)
        g += at(k, kx, ky, 1.0, rot=rot_)
    return g


CADRE_CARTE = (821.0, 128.0, 0.78)    # la carte postale encadrée, en haut à droite : milieu, échelle de la carte
# (entre l'étagère des Archives, x ≤ 797, et le fil de la poire, x 852 ; sous la bouche du second tube, y ≤ 105)


def cadre_carte(S):
    """La carte postale de la façade (la mer, le soleil, la plage), encadrée au mur, en haut à droite : elle a laissé sa
    place à l'aimant du Tri et monte au mur plus tard dans la partie."""
    cx, cy, s = CADRE_CARTE
    w, h = 45.0 * s + 9.0, 31.0 * s + 9.0
    x0, y0 = cx - w / 2, cy - h / 2
    g = rect(x0 + 3, y0 + 4, w, h, r=2, fill=SHADOW, opacity=".22", filter="url(#soft3)")
    g += vol(S, rr_d(x0, y0, w, h, 2), WOOD_D, sw=1.8, dx=2, dy=2, t=0.2)
    g += rect(x0 + 3, y0 + 3, w - 6, h - 6, r=1, fill=CREAM, stroke=INK, sw=1.0)
    return g + at(dj.postcard(S, pin=False), cx, cy + 0.5, s)


# ------------------------------------------------------------------ le coin du registre replié (plan « coin »)
# Les meubles du coin d'attente (coin_attente.py), autour de la porte de sortie : rognés à x = 880 (le décor du jeu est
# à gauche). Les décos d'étage qui s'y posent les attendent (DecorPiecesData.SUPPORTS).
def _coin(fn):
    import coin_attente as ca
    return lambda S: ca.clip_corner(S, fn(S))


def fontaine(S):
    import coin_attente as ca
    return _coin(ca.fountain)(S)


def liege(S):
    import coin_attente as ca
    return _coin(ca.board)(S)


def portemanteau(S):
    import coin_attente as ca
    return _coin(ca.coat_rack)(S)


def paillasson(S):
    import coin_attente as ca
    return _coin(ca.rug)(S)


# ------------------------------------------------------------------ la table des dessins
# id : nom de l'image (art/decor/<id>.png) ; draw : le dessin à sa place ; seed : graine du grain ; plane : « fond » ou
# « coin ». (L'ordre ne compte pas ici : le jeu les empile dans l'ordre de decor_pieces_data.gd.)
PIECES = [
    dict(id="horloge", draw=dj.clock, seed=531, plane="fond"),
    dict(id="classeur_grand", draw=classeur_grand, seed=560, plane="fond"),
    dict(id="classeur_petit", draw=classeur_petit, seed=561, plane="fond"),
    dict(id="cartons", draw=cartons, seed=562, plane="fond"),
    dict(id="carton", draw=carton, seed=563, plane="fond"),
    dict(id="plante_classeur", draw=plante_classeur, seed=564, plane="fond"),
    dict(id="affiche", draw=affiche, seed=565, plane="fond"),
    dict(id="boite_cles", draw=boite_cles, seed=566, plane="fond"),
    dict(id="cadre_carte", draw=cadre_carte, seed=567, plane="fond"),
    dict(id="fontaine", draw=fontaine, seed=568, plane="coin"),
    dict(id="liege", draw=liege, seed=569, plane="coin"),
    dict(id="portemanteau", draw=portemanteau, seed=570, plane="coin"),
    dict(id="paillasson", draw=paillasson, seed=571, plane="coin"),
]


def canvas_w(p):
    """Largeur de la toile de rendu d'une pièce : la scène de la pièce (880) ou le coin (1280, de x = 0 au bord)."""
    return 1280 if p["plane"] == "coin" else dj.W


def front(S):
    """Ce qui passe devant les meubles du mur du fond, sous DecorData.CUT : le guichet et ce qui est posé dessus, le tapis,
    ce qui porte le bouton (tout le fond sauf la pièce nue, `decor_jeu.room`)."""
    return dj.desk(S) + dj.deco_under(S) + dj.deco_over(S) + dj.belt(S, False) + dj.button_mount(S)


def export_bas(ed, pid, crop, box, front_a):
    """Le bas d'une pièce du plan « fond » qui descend sous DecorData.CUT : fond_bas (le devant, posé par-dessus l'âme)
    le cache, alors qu'on le voit à côté du guichet. Le jeu le repose juste après fond_bas (DecorPieces, plan « bas ») :
    l'image de la pièce elle-même (même grain), sous CUT, effacée là où le guichet passe devant. Rien si le guichet la
    cache toute."""
    from PIL import ImageChops
    cut = int(dj.CUT * ed.K)
    y0 = max(box[1], cut)
    if y0 >= box[3]:
        return
    part = crop.crop((0, y0 - box[1], crop.width, box[3] - box[1]))
    fa = front_a.crop((box[0], y0, box[2], box[3]))
    part.putalpha(ImageChops.multiply(part.getchannel("A"), ImageChops.invert(fa)))
    bb = part.getchannel("A").point(lambda v: 255 if v >= 8 else 0).getbbox()
    if bb is None or (bb[2] - bb[0]) < 2 * ed.K or (bb[3] - bb[1]) < 2 * ed.K:
        return
    bb = ed.snap(bb)
    part.crop(bb).save(os.path.join(ed.OUT, pid + "_bas.png"), optimize=True)
    ed.PIECES[pid + "_bas"] = {"rect": ((box[0] + bb[0]) / ed.K, (y0 + bb[1]) / ed.K, (bb[2] - bb[0]) / ed.K,
                                        (bb[3] - bb[1]) / ed.K)}


def export(ed):
    """Exporte chaque pièce (rognée, grain cuit) dans art/decor/ et inscrit sa place dans `ed.PIECES` (export_decor) ;
    et le bas de celles qu'on voit sous CUT, à côté du guichet (`export_bas`)."""
    front_a = None
    for p in PIECES:
        im = ed.draw(p["draw"], canvas_w(p), dj.H)
        bb = ed.bbox(im)
        if bb is None:
            sys.exit("pieces_decor : %s ne dessine rien." % p["id"])
        box = ed.snap(bb)
        crop = ed.save(p["id"], im, box, p["seed"])
        if p["plane"] == "fond" and box[3] > dj.CUT * ed.K:
            if front_a is None:
                front_a = ed.draw(front).getchannel("A")
            export_bas(ed, p["id"], crop, box, front_a)


def apercu(out):
    """La pièce pleine, au double (1280 × 720 × 2) : le fond nu, toutes les pièces posées, le devant (les images déjà
    exportées : relancer export_decor.py avant)."""
    import export_decor as ed
    from PIL import Image
    ed.read_pieces()
    full = Image.new("RGBA", (1280 * ed.K, 720 * ed.K), (0, 0, 0, 255))
    for name in ("coin_fond", "fond_haut"):
        if name in ed.PIECES:
            r = ed.data_rect(name)
            full.alpha_composite(ed.load(name), (int(r[0] * ed.K), int(r[1] * ed.K)))
    for p in PIECES:
        if p["id"] in ed.PIECES:
            r = ed.data_rect(p["id"])
            full.alpha_composite(ed.load(p["id"]), (int(r[0] * ed.K), int(r[1] * ed.K)))
    for name in ["fond_bas"] + [p["id"] + "_bas" for p in PIECES]:
        if name in ed.PIECES:
            r = ed.data_rect(name)
            full.alpha_composite(ed.load(name), (int(r[0] * ed.K), int(r[1] * ed.K)))
    full.convert("RGB").save(out)
    print("aperçu :", out)


if __name__ == "__main__":
    if "--apercu" in sys.argv:
        apercu(sys.argv[sys.argv.index("--apercu") + 1])
