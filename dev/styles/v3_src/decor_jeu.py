# -*- coding: utf-8 -*-
"""Desk 404 · décor V3 du jeu : le sous-sol (décor A de `decor.py`) recomposé pour l'écran de jeu.

Même pièce, même caméra à un point de fuite, mêmes couleurs, mêmes meubles et même disposition que la planche A validée :
fenêtre sur le mur de gauche (le cycle jour/nuit se voit par elle), horloge et chat noir à gauche dans son carré de
soleil, affiche « Perdu ? » au milieu du mur, classeurs et plante à droite. En jeu, la fenêtre et l'horloge descendent de
12 cm pour que le total d'Éclats (en haut à gauche) ne passe pas devant la vitre ni devant le chat ; le guichet, plus
long, porte le tapis roulant.

Repère : les pixels du jeu, scène de 880 × 720 (le panneau d'interface commence à x = 880). Chaque fonction rend un
morceau du décor en SVG, à sa place dans la scène ; `export_decor.py` les découpe en images et `build.py` en fait des
planches. Tout ce qui est positionné ici est repris tel quel par le jeu (`scripts/art/decor_data.gd`, fichier généré).
"""
import os, random
from kit import *
import decor
from decor import (Cam, face, box, floor_shadow, drawers, plant_pot, pot, poster_perdu, clock_dial, chat_dort, sign_plate,
                   stamp_set, paper_stack, bell, POT_SOIL_Y)

W, H = 880, 720
CUT = 388                         # le fond opaque est coupé en deux images à cette hauteur : l'âme passe entre les deux
CAM = Cam(640, 140, 600, 220)     # la caméra de la planche A
ZB, XL, XR = 510.0, -400.0, 430.0
WALL, WAINS, RAIL = "#c7d7cf", tint(WOOD, 0.28), WOOD_D
FAR = mix(INK, WALL, 0.18)        # cerne un peu plus doux pour le fond
TILE1, TILE2 = "#f0e8d6", "#bccbd8"
CAB = "#9fb6d2"
PIPE = "#b9c2cc"
FRAME = mix(TEAL, INK, 0.12)      # métal peint du tapis roulant
RUBBER = "#7b788e"
METAL = "#5d5870"
LILAS = "#a99bc4"
ACCENT_UI = "#7f7698"                # Sketch.ACCENT du jeu : la vitesse dans la jauge du bouton

# ---- géométrie reprise par le jeu (pixels de la scène) : la disposition de la planche A validée
# fenêtre du mur de gauche (profondeur Z, hauteur Y en cm) ; planche : Y 126..296. Son haut est abaissé pour passer sous
# le total d'Éclats du bandeau (y ≤ 72), son appui reste au-dessus de la cimaise.
WIN_Z0, WIN_Z1, WIN_Y0, WIN_Y1 = 398.0, 492.0, 118.0, 268.0
GLASS_PTS = [CAM.p(XL, WIN_Y1, WIN_Z0), CAM.p(XL, WIN_Y1, WIN_Z1), CAM.p(XL, WIN_Y0, WIN_Z1), CAM.p(XL, WIN_Y0, WIN_Z0)]
GLASS = (float(int(min(p[0] for p in GLASS_PTS))), float(int(min(p[1] for p in GLASS_PTS))),
         float(int(max(p[0] for p in GLASS_PTS)) + 1 - int(min(p[0] for p in GLASS_PTS))),
         float(int(max(p[1] for p in GLASS_PTS)) + 1 - int(min(p[1] for p in GLASS_PTS))))   # boîte de la vitre : le ciel s'y dessine
CLOCK_XW, CLOCK_DROP = -325.0, 12.0           # horloge de la planche (X du monde), abaissée de 12 cm avec la fenêtre
_dial = CAM.p(CLOCK_XW, 203.0 - CLOCK_DROP, ZB)
_case = CAM.fr(CLOCK_XW - 33, CLOCK_XW + 33, 168.0 - CLOCK_DROP, 240.0 - CLOCK_DROP, ZB)
# Le chat noir dort sur le guichet depuis le 12 déc. 2026 (l'horloge arrive en cours de partie, seule) : couché sur le
# plateau, sous la lampe, à la place de l'ancienne pile de formulaires (montée sur le petit classeur), tête à droite.
# Entre l'Atelier et l'objet brisé (x ≤ 423) et le plateau de l'agent papiers (x ≥ 555) ; le haut de son dos ne monte
# pas au-dessus de y = 388 sous la jauge de patience de l'âme (x 387..491) ; sa queue fait le tour par devant, à plat
# (pendue, elle passerait sur la pancarte « formulaires » de la façade, x 444..498).
CAT_X, CAT_Y, CAT_S = 497.0, 425.0, 0.44     # origine du chat (milieu du corps, sur le plateau) et échelle
CAT_FLIP = True                              # tête à droite : ses « z » montent à droite de la jauge, pas devant
# Les trois « z » (repère du chat, x vers la droite de l'écran, à l'échelle CAT_S ; taille relative au plus grand) : ils
# montent de sa tête vers le haut et la droite.
CAT_ZS = ((84.0, -86.0, 26.0), (102.0, -106.0, 34.0), (126.0, -130.0, 44.0))
LAMP_X, LAMP_Y, LAMP_S = 446.0, 64.0, 0.9     # suspension : centre du bas de l'abat-jour, échelle (le « ? » des âmes de
                                              # dossier passe dessous, le total des monnaies s'arrête avant x = 394)
DESK_Z0, DESK_Z1 = 246.6, 289.2               # plateau du guichet : bord avant (y = 432), bord arrière (y = 389)
DESK_X0, DESK_X1 = -245.9, 77.9               # caisson : face avant de x = 56 à x = 825
SIGN = (340.0, 484.0, 200.0, 42.0)            # plaque « GUICHET 404 »
STAMP = (700.0, 414.0)                        # tampon et encreur (repère de `decor.stamp_set`)
BELL = (585.0, 412.0)
# Le tapis roulant de la planche A validée (`decor.belt`), tel quel : même repère monde que sur la planche (x de -330 à
# 330 cm, profondeur de 196 à 240 cm, dessus de la bande à 42 cm). Il court d'un bord à l'autre de la scène.
BELT_WORLD = (-330.0, 330.0, 196.0, 240.0, 42.0)            # x0, x1, z0, z1, h (cm)
_BX0, _BX1, _BZ0, _BZ1, _BH = BELT_WORLD
BELT_Y0 = CAM.p(0, _BH + 7, _BZ1)[1]          # 567,5 : haut de la rive arrière
BELT_YF = CAM.p(0, _BH, _BZ1)[1]              # 585 : bord arrière de la bande
BELT_YB = CAM.p(0, _BH, _BZ0)[1]              # 684,9 : bord avant de la bande (sous la rive avant)
BELT_YN = CAM.p(0, _BH + 3, _BZ0 - 1)[1]      # 678,5 : haut de la rive avant
BELT_Y1 = CAM.p(0, _BH - 9, _BZ0 - 1)[1]      # 715,4 : bas de la rive avant (dessous : le flanc, jusqu'au bas de l'écran)
BELT_CLIP_Y = 555.0                           # haut de la case des objets (Counter.belt_clip, 122 px de haut, objets à
                                              # y = -4) : sol à y = 643 (étiqueteuse) ou 655, noms au-dessus de la rive
                                              # avant (y ≤ 676), pince du bras au même niveau qu'avant sur les objets
BELT_LINE = 650.0                             # ligne où les joints avancent au pas des objets (entre leurs deux sols)
BELT_STEP = 22.0 * (BELT_LINE - CAM.vy) / (CAM.cy - _BH)   # pas des joints de la planche (22 cm) sur cette ligne : 63 px

# Le bouton rond (on le tient pour faire défiler le tapis) : la planche n'en a pas. Choix de l'utilisateur (8 déc. 2026) :
# la poire de commande pendue, « poire », valeur par défaut. Les autres places restent dessinées (variable DESK404_BOUTON
# à l'export : rive, socle, plateau, pupitre, facade, poire, levier) ; aucune ne cache d'objet, de nom d'objet ni le bras.
#   rive    : encastré dans la rive avant, à gauche, entre deux rivets ; la jauge de vitesse en anneau autour de lui.
#   socle   : sur un petit socle sarcelle au bout gauche du tapis, la bande s'y engouffre (les objets y disparaissent).
#   plateau : couché sur le plateau du guichet, à droite de la fiche d'âme (pleine, elle couvre le plateau jusqu'à x = 344).
# cx, cy : centre du bouton (pour « plateau » : milieu de son pied) ; r : rayon du bouton ; ring : rayon de la gorge de la
# jauge (et de la zone qu'on tient) ; clip_x : là où commence la bande visible (les objets, les joints).
SOCLE_X1, SOCLE_TOP = 84.0, 551.0             # socle : bord droit, haut
# Autres idées (8 déc.), toutes au-dessus de la case des objets (y < 555) : la zone qu'on tient (hold : x, y, côté, côté)
# fait au moins 80 × 80 comme en v0.2.0. Elles évitent la fiche pleine (x ≤ 344, y ≤ 444), les tampons de la façade
# (Rythme x 132..268 et Affinité x 122..278 à gauche, Restauré x 593..787 et la Bourse x 556..752 à droite), la plante
# murale (x ≤ 839) et le chat. gauge : jauge à part (cx, cy, rayon, largeur, aplatissement, angle de départ, de fin).
#   pupitre : petit pupitre sarcelle sur la rive arrière, au bout gauche : bouton, cadran de vitesse, deux voyants.
#   facade  : boîtier encastré dans la façade du guichet, à gauche : bouton dans sa gorge (la jauge), deux voyants.
#   poire   : poire de commande d'atelier pendue à un câble, à droite : bouton dans sa gorge, un voyant.
#   levier  : levier qu'on tient baissé (vers la gauche, le sens du tapis), à droite : la vitesse dans son secteur.
BUTTON_SPOTS = {
    "rive": dict(kind="face", cx=89.0, cy=699.0, r=16.0, ring=22.0, clip_x=0.0),
    "socle": dict(kind="face", cx=40.0, cy=630.0, r=26.0, ring=33.0, clip_x=SOCLE_X1 + 6.0),
    "plateau": dict(kind="couche", cx=381.0, cy=416.0, r=21.0, ring=31.0, ky=0.45, h=10.0, clip_x=0.0),
    "pupitre": dict(kind="pupitre", cx=42.0, cy=483.0, r=15.0, ring=19.0, clip_x=0.0, hold=(10.0, 446.0, 84.0, 84.0),
                    gauge=(92.0, 478.0, 8.5, 3.0, 1.0, 180.0, 360.0)),
    "facade": dict(kind="facade", cx=89.0, cy=490.0, r=16.0, ring=22.0, clip_x=0.0, hold=(49.0, 455.0, 80.0, 80.0)),
    "poire": dict(kind="poire", cx=852.0, cy=490.0, r=12.0, ring=17.5, clip_x=0.0, hold=(800.0, 458.0, 80.0, 80.0)),
    "levier": dict(kind="levier", cx=806.0, cy=540.0, r=8.0, ring=28.0, clip_x=0.0, hold=(752.0, 474.0, 80.0, 80.0),
                   gauge=(806.0, 540.0, 43.0, 3.4, 1.0, 195.0, 270.0)),
}
BUTTON_SPOT = os.environ.get("DESK404_BOUTON", "poire")
_SPOT = BUTTON_SPOTS[BUTTON_SPOT]
BUTTON = (_SPOT["cx"], _SPOT["cy"], _SPOT["r"])
BELT_X0, BELT_X1 = _SPOT["clip_x"], float(W)  # la bande visible (objets et joints)
GAUGE_ARC = (135.0, 405.0)                    # gorge de la jauge : de bas-gauche à bas-droite par le haut (degrés, sens horaire)
# ce que le décor montre selon les achats (le jeu les pose à ces repères)
MUG = (771.0, 421.0)                          # tasse : milieu de sa base
SUCCULENT = (84.0, 427.0)                     # plante de bureau : milieu du fond du pot
# Le bras de saisie : axe, bas du boîtier, haut de la pince relevée (juste au-dessus des objets du tapis, posés à
# BELT_CLIP_Y), course. Choix de l'utilisateur (8 déc. 2026) : le bras actuel, « actuel », valeur par défaut. Refontes
# restées dans les sources (variable DESK404_BRAS à l'export) : foire (grappin de fête foraine au bout d'un câble, sur un
# chariot), ventouse (piston pneumatique), main (main gantée au bout de ciseaux extensibles). Ces trois refontes demandent
# un changement de counter.gd (le bras abaissé peint devant les objets), archivé dans
# dev/styles/explorations_2026-12-08/explore_counter_bras_devant.patch.
ARM_STYLES = {
    "actuel": (549.0, 550.0, 26.0),
    "foire": (543.0, 550.0, 26.0),
    "ventouse": (546.0, 550.0, 26.0),
    "main": (540.0, 549.0, 26.0),
}
ARM_STYLE = os.environ.get("DESK404_BRAS", "actuel")
ARM_X = 440.0
ARM_Y0, ARM_CLAW0, ARM_DROP = ARM_STYLES[ARM_STYLE]
Z_COL = mix(INK, WALL, 0.35)                  # les « z » du chat de l'horloge


def kz(Z):
    return CAM.f / float(Z)


def wx(x, Z=ZB):
    """Abscisse de l'écran -> X du monde, à la profondeur Z."""
    return CAM.cx + (x - CAM.vx) / kz(Z)


def wy(y, Z=ZB):
    """Ordonnée de l'écran -> Y du monde (hauteur en cm), à la profondeur Z."""
    return CAM.cy - (y - CAM.vy) / kz(Z)


# ------------------------------------------------------------------ la pièce (tout ce qui est derrière l'âme)
def sky_day(S):
    x, y, w, h = GLASS
    sky = S.lin(0, y, 0, y + h, [(0, tint(BLUE, 0.45), 1), (1, tint(BLUE, 0.8), 1)])
    cid = S.uid("c")
    S.defs.append('<clipPath id="%s"><rect x="%s" y="%s" width="%s" height="%s"/></clipPath>' % (cid, N(x), N(y), N(w), N(h)))
    clouds = at(cloud(0), x + 30, y + 22) + at(cloud(1), x + 92, y + 38)
    return rect(x, y, w, h, fill="url(#%s)" % sky) + group(clouds, clip_path="url(#%s)" % cid)


def cloud(kind=0, col=WHITE):
    """Petit nuage, centré sur (0, 0). Blanc : le jeu le teinte selon l'heure."""
    if kind == 0:
        return ellipse(0, 3, 26, 8, fill=col) + ellipse(-9, -2, 13, 9, fill=col) + ellipse(8, -4, 15, 10, fill=col)
    return ellipse(0, 2, 19, 6, fill=col) + ellipse(-5, -2, 10, 7, fill=col) + ellipse(7, -1, 9, 6, fill=col)


def glazing(S):
    """Ce qui est devant le ciel : meneaux en croix et cerne de la vitre (la vitre fuit vers le point de fuite)."""
    z0, z1, y0, y1 = WIN_Z0, WIN_Z1, WIN_Y0, WIN_Y1
    zm, ym = (z0 + z1) / 2.0, (y0 + y1) / 2.0
    g = ""
    for q in ([(XL, y1, zm - 2.5), (XL, y1, zm + 2.5), (XL, y0, zm + 2.5), (XL, y0, zm - 2.5)],
              [(XL, ym + 3, z0), (XL, ym + 3, z1), (XL, ym - 3, z1), (XL, ym - 3, z0)]):
        g += path(CAM.quad(q), fill=CREAM, stroke=INK, sw=1.8)
    return g + path(poly(GLASS_PTS), stroke=INK, sw=2.2)


def window(S, sky=True):
    """La fenêtre du mur de gauche (planche A) : cadre crème, vitre, meneaux, appui.
    `sky` : True, le ciel du matin de la planche ; "cadre", une vitre unie (le jeu y pose le ciel de l'heure, puis le
    vitrage)."""
    z0, z1, y0, y1 = WIN_Z0, WIN_Z1, WIN_Y0, WIN_Y1
    cam = CAM
    frame_d = cam.quad([(XL, y1 + 7, z0 - 7), (XL, y1 + 7, z1 + 7), (XL, y0 - 7, z1 + 7), (XL, y0 - 7, z0 - 7)])
    g = path(frame_d, fill=CREAM, stroke=INK, sw=2.6)
    if sky == "cadre":
        g += path(poly(GLASS_PTS), fill=tint(BLUE, 0.6))
    else:
        x, y, w, h = GLASS
        gr = S.lin(0, y, 0, y + h, [(0, tint(BLUE, 0.45), 1), (1, tint(BLUE, 0.8), 1)])
        gid = S.clip(poly(GLASS_PTS))
        clouds = at(cloud(0), x + 38, y + 50) + at(cloud(1), x + 84, y + 120)
        g += path(poly(GLASS_PTS), fill="url(#%s)" % gr) + group(clouds, clip_path="url(#%s)" % gid)
    g += glazing(S)
    # appui (planche A)
    g += path(cam.quad([(XL, y0 - 7, z0 - 12), (XL, y0 - 7, z1 + 12), (XL + 14, y0 - 7, z1 + 12), (XL + 14, y0 - 7, z0 - 12)]), fill=tint(CREAM, 0.4), stroke=INK, sw=2.2)
    g += path(cam.quad([(XL + 14, y0 - 7, z0 - 12), (XL + 14, y0 - 7, z1 + 12), (XL + 14, y0 - 13, z1 + 12), (XL + 14, y0 - 13, z0 - 12)]), fill=shade(CREAM, 0.22), stroke=INK, sw=2.2)
    return g


def floor(S):
    cam = CAM
    da, db = "", ""
    i = 0
    X = XL
    while X < XR:
        j = 0
        Z = 190.0
        while Z < ZB:
            q = cam.quad([(X, 0, Z), (min(X + 62, XR), 0, Z), (min(X + 62, XR), 0, min(Z + 62, ZB)), (X, 0, min(Z + 62, ZB))])
            if (i + j) % 2:
                da += q + " "
            else:
                db += q + " "
            Z += 62
            j += 1
        X += 62
        i += 1
    fl = S.lin(0, 399, 0, 720, [(0, SHADOW, 0.20), (0.25, SHADOW, 0.04), (1, WHITE, 0.06)])
    return path(db, fill=TILE1) + path(da, fill=TILE2) + rect(0, 399, 1280, 321, fill="url(#%s)" % fl)


def pipe(S):
    """Le tuyau du haut du mur. Il descend du plafond à droite de la suspension : rien ne passe derrière les chiffres."""
    P = CAM.p
    y0, y1 = P(0, 332, ZB)[1], P(0, 318, ZB)[1]
    xe = 512.0
    g = vol(S, rr_d(xe, -14, 16.5, y1 + 8, 6), PIPE, sw=2.2, dx=4, dy=0, out=FAR)
    g += vol(S, rr_d(xe, y0, 920 - xe, y1 - y0, 7), PIPE, sw=2.2, dx=0, dy=5, out=FAR)
    g += rect(xe - 3, y0 - 2.5, 22.5, y1 - y0 + 5, r=4, fill="#a3adb9", stroke=FAR, sw=2)
    for bx in (654.0, 806.0):
        g += rect(bx - 6, (y0 + y1) / 2 - 10.5, 12, 21, r=3, fill="#a3adb9", stroke=FAR, sw=2)
    return g


def cabinets(S):
    """Les deux classeurs de la planche A contre le mur du fond, à droite : cartons d'archives sur le grand, plante sur
    le petit, qu'on voit dans l'interstice à l'ombre du grand."""
    cam = CAM
    g = floor_shadow(cam, 176, 452, ZB, 46, 6, 0.22)
    g += box(S, cam, 96, 176, 0, 100, 452, ZB, CAB, 2.6) + drawers(S, cam, 96, 176, 100, 2, 452, CAB)
    g += path(cam.quad([(96, 0, 452), (96, 100, 452), (96, 100, ZB), (96, 0, ZB)]), fill=SHADOW, opacity=".42")
    g += box(S, cam, 12, 92, 0, 135, 452, ZB, CAB, 2.6) + drawers(S, cam, 12, 92, 135, 3, 452, CAB)
    g += box(S, cam, 18, 58, 135, 163, 462, 500, "#dcc7a2", 2.2)
    x, y, w, h = cam.fr(18, 58, 135, 163, 462)
    g += rect(x + w / 2 - 13, y + h / 2 - 6, 26, 12, r=2, fill=CREAM, stroke=INK, sw=1.4)
    g += box(S, cam, 23, 54, 163, 185, 464, 498, tint("#dcc7a2", 0.2), 2.2)
    g += box(S, cam, 63, 88, 135, 152, 464, 498, "#c9b089", 2.2)
    return g + cabinet_plant(S)


def cabinet_plant(S):
    """La plante posée sur le petit classeur (planche A), au fond à droite depuis le 12 déc. 2026 : devant elle, à
    gauche, la pile de formulaires et la chemise du prochain dossier (pieces_decor.PILE)."""
    pxs, pys = CAM.p(164, 100, 498)
    # (son ombre reste en deçà de x = 880 : le coin du registre replié commence là)
    return ellipse(pxs + 8, pys + 2, 22, 5, fill=SHADOW, opacity=".25", filter="url(#soft3)") + at(plant_pot(S, "langues"), pxs, pys + 2, 0.82)


POSTER = CAM.p(-52, 200, ZB)                  # affiche « Perdu ? » de la planche A : son milieu


def room(S, sky=True):
    """Murs, sol, tuyau, fenêtre, porte fermée : l'architecture, tout ce qui est derrière l'âme dès le début d'une partie.
    (12 déc. 2026 : l'horloge, les classeurs, l'affiche, la plante… arrivent en cours de partie : pieces_decor.py.)"""
    g = decor.room(S, CAM, ZB, XL, XR, WALL, mix(WALL, SHADOW, 0.14), tint(WALL, 0.3), WAINS, RAIL, FAR, pipe=False)
    g += floor(S) + pipe(S)
    g += window(S, sky)
    import porte                               # la porte de la salle d'attente (11 déc. 2026), fermée, sans affiche
    g += porte.door_wall(S)
    return g


def sun_patch(S):
    """Carré de soleil de la fenêtre sur le mur du fond (planche A : quatre carreaux, la lumière vient du mur de gauche).
    Blanc chaud : le jeu le teinte et le fait glisser selon l'heure."""
    z0, z1, y0, y1 = WIN_Z0, WIN_Z1, WIN_Y0, WIN_Y1

    def sun(Y0, Z0):
        t = (ZB - Z0) / 0.9
        return (XL + t, Y0 - 0.12 * t, ZB)
    zm, ym = (z0 + z1) / 2.0, (y0 + y1) / 2.0
    g = ""
    for za, zb in ((z0 + 4, zm - 3), (zm + 3, z1 - 4)):
        for ya, yb in ((y0 + 4, ym - 3), (ym + 3, y1 - 4)):
            g += path(CAM.quad([sun(yb, za), sun(yb, zb), sun(ya, zb), sun(ya, za)]), fill="#fff3cc", opacity=".8")
    return g


def clock(S, shadow=True):
    """Horloge murale de la planche A, à dessus plat, arrêtée à 4 h 04 (le chat dort sur sa corniche)."""
    cam, cxw, d = CAM, CLOCK_XW, CLOCK_DROP
    x, y, w, h = cam.fr(cxw - 33, cxw + 33, 168 - d, 240 - d, ZB)
    g = ""
    if shadow:
        g += rect(x + 7, y + 6, w, h + 34, r=4, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    px, py, pw, ph = cam.fr(cxw - 17, cxw + 17, 138 - d, 170 - d, ZB)
    g += vol(S, rr_d(px, py, pw, ph + 4, 4), WOOD_D, sw=2.4, dx=3, dy=3)
    g += rect(px + 6, py + 7, pw - 12, ph - 9, r=3, fill=shade(WOOD_D, 0.35), stroke=INK, sw=1.6)
    g += line(px + pw / 2, py + 7, px + pw / 2 + 3, py + ph - 12, stroke=OCRE, sw=2) + circle(px + pw / 2 + 3.5, py + ph - 10, 5, fill=OCRE, stroke=INK, sw=1.6)
    g += vol(S, rr_d(x, y, w, h, 5), WOOD, sw=2.6, dx=4, dy=4)
    g += vol(S, rr_d(x - 5, y - 7, w + 10, 9, 3), WOOD_D, sw=2.4, dx=3, dy=2)
    dcx, dcy = _dial
    g += clock_dial(dcx, dcy, 29, 2.0) + path("M%s %s a22 22 0 0 1 14 -13" % (N(dcx - 20), N(dcy - 8)), stroke=WHITE, sw=2.2, opacity=".8")
    return g


CAT_POSES = ("dort", "yeux", "patte", "langue")   # images du chat de l'horloge (chat, chat_yeux, chat_patte, chat_langue)


def cat(S, halo=True, pose="dort", with_tail=True):
    """Le chat noir, endormi sur le guichet (ou à sa toilette : voir `chat_dort`). Sans ses « z » : en jeu ils montent.
    Les poses du jeu (chat_yeux…) se posent sur le chat endormi : sans halo ni ombre (ils y sont déjà), mais avec la
    queue, posée devant lui (elle doit rester par-dessus)."""
    g = chat_dort(S, sw=3.0 / CAT_S, halo=halo, zzz=False, pose=pose, with_tail=with_tail, tail_style="devant",
                  flip=CAT_FLIP, halo_a=0.42)
    return '<g transform="translate(%.2f %.2f) scale(%.4f %.4f)">%s</g>' % (CAT_X, CAT_Y, -CAT_S if CAT_FLIP else CAT_S,
                                                                             CAT_S, g)


# ------------------------------------------------------------------ le guichet (devant l'âme)
def desk(S, wood=WOOD):
    """Le guichet : long comptoir de bois, plateau débordant, plaque. Sa face avant reste nue de part et d'autre de la
    plaque : le jeu y pose ses tampons d'état (Rythme, Affinité, Restauré, Bourse)."""
    cam, P = CAM, CAM.p
    x0, x1, z0, z1 = DESK_X0, DESK_X1, DESK_Z0 + 6, DESK_Z1 - 3
    g = floor_shadow(cam, x1, z0, z1, 60, 8, 0.24)
    g += box(S, cam, x0, x1, 0, 94, z0, z1, wood, 3, dark=0.2)
    x, y, w, h = cam.fr(x0, x1, 0, 94, z0)
    # lames de la face avant, à peine marquées
    cid = S.uid("c")
    S.defs.append('<clipPath id="%s"><rect x="%s" y="%s" width="%s" height="%s"/></clipPath>' % (cid, N(x), N(y), N(w), N(h)))
    seams = ""
    for i in range(1, 8):
        sx = x + w * i / 8.0
        seams += line(sx, y + 10, sx, y + h, stroke=shade(wood, 0.34), sw=1.6, opacity=".28")
    g += group(seams, clip_path="url(#%s)" % cid)
    g += rect(x, y, w, 16, fill=SHADOW, opacity=".22", filter="url(#soft3)")
    g += box(S, cam, x0 - 5, x1 + 5, 94, 100, DESK_Z0, DESK_Z1, tint(wood, 0.2), 3, top=tint(wood, 0.42), dark=0.0)
    sx, sy, sw_, sh = SIGN
    g += sign_plate(S, sx, sy, sw_, sh, "GUICHET 404", 23)
    return g


def desk_things(S):
    """Ce qui est posé sur le guichet, cuit dans le fond : plus rien depuis le 12 déc. 2026. Le gros tampon et l'encreur
    sont des images à part (agent papiers, même place : STAMP) ; la sonnette est partie ; la pile de formulaires est
    montée sur le petit classeur avec la chemise du prochain dossier (pieces_decor.py) : le chat dort à sa place."""
    return ""


def desk_pool(S):
    """Flaque de lumière de la suspension sur le plateau (le jeu la montre quand la lampe s'allume)."""
    pl = S.rad(0.5, 0.5, 0.5, [(0, "#fff0c0", 0.62), (1, "#fff0c0", 0)], units="objectBoundingBox")
    return '<ellipse cx="%s" cy="411" rx="168" ry="23" fill="url(#%s)"/>' % (N(LAMP_X), pl)


# ------------------------------------------------------------------ la suspension (devant l'âme)
LAMP_CORD = 110.0                             # longueur du fil, du plafond au bas de l'abat-jour (avant l'échelle)


def lamp(S, on=True):
    """La suspension du guichet, à sa place. Elle ne s'éteint jamais (`on=False` : la planche d'une lampe éteinte)."""
    return at(lamp_local(S, on), LAMP_X, LAMP_Y, LAMP_S)


def lamp_local(S, on=True):
    """La suspension, (0, 0) au milieu du bas de l'abat-jour ; le fil monte jusqu'à y = -LAMP_CORD (le point d'attache :
    le jeu la fait se balancer autour de lui)."""
    lx, ly = 0.0, 0.0
    g = line(lx, -ly - LAMP_CORD, lx, ly - 52, stroke=INK, sw=3.2)
    g += vol(S, rr_d(lx - 9, ly - 60, 18, 14, 4), METAL, sw=2.4, dx=2, dy=2)
    shade_d = "M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (N(lx - 15), N(ly - 48), N(lx - 50), N(ly - 40), N(lx - 58), N(ly), N(lx + 58), N(ly),
                                                         N(lx + 50), N(ly - 40), N(lx + 15), N(ly - 48))
    g += vol(S, shade_d, BRICK, sw=3, dx=7, dy=4)
    if on:
        g += ellipse(lx, ly, 58, 9.5, fill="#fdf1c4", stroke=INK, sw=2.6) + ellipse(lx, ly + 1, 19, 6, fill=WHITE, stroke=mix(OCRE, INK, 0.3), sw=1.6)
    else:
        g += ellipse(lx, ly, 58, 9.5, fill=shade("#f1e7cd", 0.16), stroke=INK, sw=2.6) + ellipse(lx, ly + 1, 17, 5.5, fill="#f3ecd9", stroke=mix(INK, CREAM, 0.35), sw=1.6)
    g += path("M%s %s Q%s %s %s %s" % (N(lx - 43), N(ly - 12), N(lx - 38), N(ly - 32), N(lx - 20), N(ly - 40)), stroke=WHITE, sw=3, opacity=".55")
    return g


def lamp_glow(S):
    """Halo de la suspension allumée (centré sur l'ampoule)."""
    glow = S.rad(LAMP_X, LAMP_Y + 6, 165, [(0, "#ffe7a8", 0.72), (0.4, "#ffe7a8", 0.26), (1, "#ffe7a8", 0)])
    return circle(LAMP_X, LAMP_Y + 6, 165, fill="url(#%s)" % glow)


# ------------------------------------------------------------------ le tapis roulant (premier plan) : celui de la planche A
SEAM_Y0 = BELT_YF + 1.5                       # les joints, entre le cerne de la bande et celui de la rive avant
SEAM_Y1 = BELT_YN - 1.3
SEAM_COLOR = tint(RUBBER, 0.35)               # joints de la planche : cette couleur, opacité 0,55, 2 px
SEAM_ALPHA = 0.55
SHEEN = ((0.0, SHADOW, 0.22), (0.35, SHADOW, 0.0), (1.0, WHITE, 0.10))   # reflet de la bande (planche), du fond vers l'avant
SEAM_BANDS = 8                                # le jeu teinte ses joints par tranches : comme sous le reflet de la planche


def seam_segments(phase=0.0):
    """Joints de la bande à un décalage donné : [(xa, ya, xb, yb)], du fond de la bande à la rive avant, rognés à la bande
    visible (BELT_X0..BELT_X1). Ils fuient vers le point de fuite ; leur pas vaut BELT_STEP sur la ligne BELT_LINE, où ils
    avancent au pas des objets. Même calcul que `Counter._paint_belt_seams` : le jeu les dessine et les fait défiler."""
    vx, vy = CAM.vx, CAM.vy
    y0, y1, yl = SEAM_Y0, SEAM_Y1, BELT_LINE
    out = []
    for i in range(-3, 17):
        xl = BELT_X0 + i * BELT_STEP + phase
        xa = vx + (xl - vx) * (y0 - vy) / (yl - vy)
        xb = vx + (xl - vx) * (y1 - vy) / (yl - vy)
        lo, hi = 0.0, 1.0
        dx = xb - xa
        if abs(dx) < 1e-6:
            if xa < BELT_X0 or xa > BELT_X1:
                continue
        else:
            t0, t1 = (BELT_X0 - xa) / dx, (BELT_X1 - xa) / dx
            lo, hi = max(lo, min(t0, t1)), min(hi, max(t0, t1))
        if lo < hi:
            out.append((xa + dx * lo, y0 + (y1 - y0) * lo, xa + dx * hi, y0 + (y1 - y0) * hi))
    return out


def sheen_at(y):
    """Le reflet de la bande à la hauteur y : (couleur, opacité), dégradé de la planche entre le fond et l'avant de la bande."""
    t = max(0.0, min(1.0, (y - BELT_YF) / (BELT_YB - BELT_YF)))
    for (ta, ca, aa), (tb, cb, ab) in zip(SHEEN, SHEEN[1:]):
        if ta <= t <= tb:
            u = (t - ta) / (tb - ta)
            if aa > 0.0 and ab > 0.0:
                return ca, aa + (ab - aa) * u
            return (ca, aa * (1.0 - u)) if aa > 0.0 else (cb, ab * u)
    return WHITE, 0.0


def seam_bands():
    """Tranches des joints pour le jeu : [(y haut, y bas, couleur)]. Sur la planche, les joints sont sous le reflet de la
    bande ; le jeu les peint par-dessus : leur couleur, mêlée au reflet de la tranche (même opacité), donne le même pixel."""
    out = []
    for k in range(SEAM_BANDS):
        ya = SEAM_Y0 + (SEAM_Y1 - SEAM_Y0) * k / SEAM_BANDS
        yb = SEAM_Y0 + (SEAM_Y1 - SEAM_Y0) * (k + 1) / SEAM_BANDS
        c, a = sheen_at((ya + yb) / 2.0)
        out.append((ya, yb, mix(SEAM_COLOR, c, a)))
    return out


def belt_seams(phase=0.0):
    """Les joints en SVG (planches), à poser sous le reflet de la bande comme sur la planche A."""
    return "".join(line(xa, ya, xb, yb, stroke=SEAM_COLOR, sw=2, opacity=".55") for xa, ya, xb, yb in seam_segments(phase))


def belt(S, seams=False, phase=0.0):
    """Le tapis roulant de la planche A (`decor.belt`, mêmes paramètres), à la géométrie du jeu et sans objets : flanc
    sarcelle, bande violet sombre (reflet, cerne), rive avant claire et ses rivets, rive arrière. Il court d'un bord à
    l'autre de la scène. `seams` : ses joints à `phase` (planches ; en jeu, `Counter` les dessine et les fait défiler)."""
    cam, P = CAM, CAM.p
    x0, x1, z0, z1, h = BELT_WORLD
    frame, rubber = FRAME, RUBBER
    g = face(S, cam.quad([(x0, 0, z0), (x1, 0, z0), (x1, h - 8, z0), (x0, h - 8, z0)]), frame, 3, dark=0.16)
    # bande
    top = cam.quad([(x0, h, z0), (x1, h, z0), (x1, h, z1), (x0, h, z1)])
    cid = S.clip(top)
    yb, yf = P(0, h, z1)[1], P(0, h, z0)[1]
    sheen = S.lin(0, yb, 0, yf, list(SHEEN))
    inner = belt_seams(phase) if seams else ""
    g += path(top, fill=rubber) + group(inner + rect(-50, yb, 1400, yf - yb, fill="url(#%s)" % sheen), clip_path="url(#%s)" % cid)
    g += path(top, stroke=INK, sw=3)
    # rive avant et rive arrière (cornières claires), rivets tous les 26 cm
    g += face(S, cam.quad([(x0, h - 9, z0 - 1), (x1, h - 9, z0 - 1), (x1, h + 3, z0 - 1), (x0, h + 3, z0 - 1)]), tint(frame, 0.45), 2.6)
    X = x0 + 8
    while X < x1:
        bx_, by_ = P(X, h - 3, z0 - 1)
        if -10 < bx_ < W + 10:
            g += circle(bx_, by_, 3.6, fill=tint(frame, 0.7), stroke=INK, sw=1.6)
        X += 26
    g += face(S, cam.quad([(x0, h, z1), (x1, h, z1), (x1, h + 7, z1), (x0, h + 7, z1)]), tint(frame, 0.3), 2.4)
    return g


# ------------------------------------------------------------------ le bouton rond, sa jauge et ce qui le porte
def gauge_arc_d(cx, cy, rg, a0, a1, ky=1.0):
    """Chemin SVG d'un arc (degrés, 0 = à droite, sens horaire à l'écran) de a0 à a1, aplati de ky en hauteur."""
    p0 = (cx + rg * math.cos(math.radians(a0)), cy + ky * rg * math.sin(math.radians(a0)))
    p1 = (cx + rg * math.cos(math.radians(a1)), cy + ky * rg * math.sin(math.radians(a1)))
    large = 1 if (a1 - a0) % 360.0 > 180.0 else 0
    return "M%s %s A%s %s 0 %d 1 %s %s" % (N(p0[0]), N(p0[1]), N(rg), N(rg * ky), large, N(p1[0]), N(p1[1]))


def gauge_geom(sp=None):
    """La gorge de la jauge de vitesse, autour du bouton (ou la jauge à part de la place) : (cx, cy, rayon, largeur de la
    piste, aplatissement)."""
    sp = sp or _SPOT
    if "gauge" in sp:
        return tuple(sp["gauge"][:5])
    ky = sp.get("ky", 1.0)
    rg = (sp["r"] + 2.0 + sp["ring"]) / 2.0
    wt = max(2.4, min(4.0, (sp["ring"] - sp["r"] - 2.0) * 0.45))
    return sp["cx"], sp["cy"], rg, wt, ky


def gauge_arc(sp=None):
    """Angles de départ et de fin de la jauge (degrés, sens horaire à l'écran, 0 à droite)."""
    sp = sp or _SPOT
    return tuple(sp["gauge"][5:7]) if "gauge" in sp else GAUGE_ARC


def hold_rect(sp=None):
    """La zone qu'on tient (Counter.hold_zone) : le carré de la gorge, centré sur le bouton, ou celui de la place."""
    sp = sp or _SPOT
    if "hold" in sp:
        return sp["hold"]
    cy = sp["cy"] - (sp["h"] * 0.5 if sp["kind"] == "couche" else 0.0)
    return (sp["cx"] - sp["ring"], cy - sp["ring"], 2.0 * sp["ring"], 2.0 * sp["ring"])


def _gauge_track(sp, body):
    cx, cy, rg, wt, ky = gauge_geom(sp)
    a0, a1 = gauge_arc(sp)
    d = gauge_arc_d(cx, cy, rg, a0, a1, ky)
    return path(d, stroke=INK, sw=wt + 2.6, stroke_linecap="round") + path(d, stroke=mix(CREAM, body, 0.25), sw=wt, stroke_linecap="round")


def _screw(x, y, r, body):
    return circle(x, y, r, fill=tint(body, 0.55), stroke=INK, sw=1.3) + line(x - r * 0.5, y + r * 0.35, x + r * 0.5, y - r * 0.35, stroke=INK, sw=1.0, opacity=".7")


def button_mount(S, sp=None):
    """Ce qui porte le bouton, cuit dans le fond (fond_bas) avec le tapis : selon sa place, l'alvéole percée dans la rive
    avant, le petit socle au bout du tapis, ou la platine couchée sur le plateau. Toujours : la gorge de la jauge de vitesse
    autour du bouton (piste claire, le jeu y peint la vitesse) et le puits où il s'enfonce."""
    sp = sp or _SPOT
    if sp["kind"] in ("pupitre", "facade", "poire", "levier"):
        return {"pupitre": pupitre_mount, "facade": facade_mount, "poire": poire_mount, "levier": levier_mount}[sp["kind"]](S, sp)
    cx, cy, r, ring = sp["cx"], sp["cy"], sp["r"], sp["ring"]
    if sp is BUTTON_SPOTS["rive"]:
        body = tint(FRAME, 0.45)
        g = circle(cx + 1.5, cy + 1.5, ring + 0.5, fill=SHADOW, opacity=".25", filter="url(#soft1)")
        g += circle(cx, cy, ring, fill=shade(body, 0.18), stroke=INK, sw=2.2)
        g += _gauge_track(sp, body)
        g += circle(cx, cy + 1.2, r + 1.0, fill=shade(METAL, 0.2), stroke=INK, sw=1.4)
        return g
    if sp is BUTTON_SPOTS["socle"]:
        body = FRAME
        x1, top = SOCLE_X1, SOCLE_TOP
        g = rect(x1 - 60, top + 10, 70, H - top, r=12, fill=SHADOW, opacity=".3", filter="url(#soft3)")
        # la bouche, sur le flanc droit du socle : la bande s'y engouffre
        g += rect(x1 - 10, BELT_YF - 4, 16, BELT_YN - BELT_YF + 8, r=5, fill=shade(METAL, 0.3), stroke=INK, sw=2.4)
        for k_ in range(3):
            g += rect(x1 - 1, BELT_YF + 1 + k_ * 31.5, 5, 28, r=2, fill=mix(RUBBER, INK, 0.25), stroke=INK, sw=1.1)
        g += vol(S, rr_d(-16, top, x1 + 16, H - top + 24, 12), body, sw=3, dx=5, dy=4, t=0.2)
        g += face(S, rr_d(-16, top, x1 + 16, 16, 8), tint(body, 0.45), 2.4)      # chapeau clair, comme la rive avant
        g += _screw(16, top + 8, 3.2, body) + _screw(x1 - 14, top + 8, 3.2, body)
        g += rect(6, top + 24, x1 - 14, H - top - 30, r=8, stroke=shade(body, 0.3), sw=1.6, opacity=".55")
        g += _screw(x1 - 14, H - 14, 3.2, body)
        g += circle(cx, cy, ring, fill=shade(body, 0.3), stroke=INK, sw=2.4)
        g += _gauge_track(sp, body)
        g += circle(cx, cy + 2.0, r + 1.5, fill=shade(METAL, 0.2), stroke=INK, sw=1.6)
        return g
    # couché sur le plateau : une platine ronde de métal peint, vue de biais
    ky = sp["ky"]
    body = tint(FRAME, 0.45)
    rp = ring + 1.0
    g = ellipse(cx + 7, cy + 4, rp + 2, (rp + 2) * ky, fill=SHADOW, opacity=".3", filter="url(#soft3)")
    g += path(ell_d(cx, cy + 2.5, rp, rp * ky, n=40), fill=shade(body, 0.35), stroke=INK, sw=2.2)        # tranche
    g += vol(S, ell_d(cx, cy, rp, rp * ky, n=40), body, sw=2.2, dx=3, dy=1.5, t=0.18)
    g += _gauge_track(sp, body)
    for a in (64.0, 116.0):
        g += _screw(cx + (rp - 3.5) * math.cos(math.radians(a)), cy + ky * (rp - 3.5) * math.sin(math.radians(a)), 2.4, body)
    g += path(ell_d(cx, cy, r + 1.5, (r + 1.5) * ky, n=32), fill=shade(METAL, 0.2), stroke=INK, sw=1.4)
    return g


def gauge_fill(frac, sp=None):
    """La vitesse dans la gorge (planches) : l'arc lilas que le jeu peint, sur `frac` (0..1) de la course."""
    if frac <= 0.0:
        return ""
    cx, cy, rg, wt, ky = gauge_geom(sp)
    a0, a1 = gauge_arc(sp)
    return path(gauge_arc_d(cx, cy, rg, a0, a0 + (a1 - a0) * min(frac, 1.0), ky), stroke=ACCENT_UI, sw=wt, stroke_linecap="round")


# ------------------------------------------------------------------ le ciel du soupirail (cycle jour/nuit)
# Le jeu fond les quatre ciels l'un dans l'autre et pose par-dessus, toujours dans la vitre : soleil couchant, lune,
# étoiles, nuages, herbe (blancs ou clairs : il les teinte selon l'heure), puis le vitrage (`glazing`).
SKY_STOPS = {
    "jour": ((0.0, tint(BLUE, 0.45)), (1.0, tint(BLUE, 0.8))),
    "soir": ((0.0, "#8e8cbd"), (0.55, "#d99a96"), (1.0, "#f0bd7c")),
    "nuit": ((0.0, "#3d4673"), (0.6, "#535e8b"), (1.0, "#6f7aa4")),
    "aube": ((0.0, "#9ca7cf"), (0.55, "#d9b3c8"), (1.0, "#f4d6b4")),
}
def sky(S, moment="jour"):
    """Le ciel seul, sur toute la boîte de la vitre (le vitrage du jeu cache ce qui dépasse de la vitre en perspective)."""
    x, y, w, h = GLASS
    g = S.lin(0, y, 0, y + h, [(o, c, 1) for o, c in SKY_STOPS[moment]])
    return rect(x, y, w, h, fill="url(#%s)" % g)


def sun_disk(S):
    """Soleil couchant, centré sur (0, 0) : disque chaud et son halo. Le jeu le fait descendre derrière l'herbe."""
    glow = S.rad(0, 0, 30, [(0, "#ffe1a0", 0.8), (0.4, "#ffd38a", 0.35), (1, "#ffd38a", 0)])
    g = circle(0, 0, 30, fill="url(#%s)" % glow)
    disk = S.rad(-3, -3, 13, [(0, "#fff0c2", 1), (0.6, "#fbc86f", 1), (1, "#f2a85e", 1)])
    return g + circle(0, 0, 10.5, fill="url(#%s)" % disk, stroke=mix("#f2a85e", INK, 0.25), sw=1.2)


def moon(S):
    """La lune, centrée sur (0, 0) : disque clair, trois cratères, halo."""
    glow = S.rad(0, 0, 26, [(0, "#fff6d8", 0.55), (1, "#fff6d8", 0)])
    g = circle(0, 0, 26, fill="url(#%s)" % glow)
    g += circle(0, 0, 8.6, fill="#fbf1cf", stroke=mix(OCRE, INK, 0.25), sw=1.2)
    g += circle(2.6, -2.4, 1.9, fill="#ecdcae") + circle(-3.0, 2.4, 1.4, fill="#ecdcae") + circle(2.0, 3.6, 1.0, fill="#ecdcae")
    return g


STARS_A = ((0.10, 0.12, 2.6), (0.34, 0.30, 1.6), (0.58, 0.10, 2.2), (0.79, 0.36, 1.5), (0.93, 0.14, 2.4), (0.22, 0.52, 1.3),
           (0.67, 0.55, 1.2), (0.45, 0.62, 1.0))
STARS_B = ((0.05, 0.40, 1.3), (0.26, 0.08, 1.8), (0.42, 0.24, 2.6), (0.71, 0.20, 1.4), (0.86, 0.50, 2.0), (0.55, 0.44, 1.2),
           (0.15, 0.68, 1.0), (0.96, 0.62, 1.1))


def stars(S, which="a"):
    """Un champ d'étoiles dans la vitre (deux champs qui scintillent en alternance)."""
    x, y, w, h = GLASS
    hh = h * 0.8
    g = ""
    for sx_, sy_, r_ in (STARS_A if which == "a" else STARS_B):
        px, py = x + w * sx_, y + hh * sy_
        g += sparkle(px, py, r_ * 1.9, "#fbe9b0") if r_ >= 2.0 else circle(px, py, r_, fill="#fbe9b0")
    return g


def cloud_shaded(kind=0):
    """Nuage du soupirail : blanc, une lèvre lilas dessous. Centré sur (0, 0) ; le jeu le teinte et le fait dériver."""
    return at(cloud(kind, "#d9d2e8"), 0, 1.6) + cloud(kind)


# ------------------------------------------------------------------ le chat de l'horloge : ses « z »
def zed(size=22.0):
    """Un « z » de sommeil (Caveat), à la couleur de ceux de la planche ; ancré en bas à gauche."""
    return text(0, 0, "z", size, "Caveat", fill=Z_COL)


# ------------------------------------------------------------------ ce que les achats posent sur le guichet
def mug(S):
    """La tasse de café, (0, 0) au milieu de sa base ; on la voit d'un peu au-dessus (le café dedans)."""
    col = CREAM
    body = "M-11.5 -21 L-10.5 -2.2 Q-10.3 0 -8 0 L8 0 Q10.3 0 10.5 -2.2 L11.5 -21 Z"
    g = ellipse(4, 1.2, 17, 3.4, fill=SHADOW, opacity=".26", filter="url(#soft3)")
    handle = "M10.4 -16.5 C20.5 -17.5 20.5 -4.5 9.8 -5.5"
    g += path(handle, stroke=INK, sw=5.4) + path(handle, stroke=shade(col, 0.12), sw=2.6)
    band = rect(-14, -14.5, 28, 6.5, fill=TEAL, opacity=".85") + rect(-14, -14.5, 28, 1.2, fill=WHITE, opacity=".35")
    g += vol(S, body, col, sw=2.2, dx=3, dy=2, t=0.2, extra=band)
    g += ellipse(0, -21, 11.5, 3.5, fill=tint(col, 0.3), stroke=INK, sw=2.0)
    g += ellipse(0, -20.6, 9.2, 2.5, fill="#7b5641") + ellipse(-2.5, -21.2, 3.2, 0.9, fill="#a9805f", opacity=".8")
    return g


def steam(S):
    """Un filet de vapeur, (0, 0) à son pied. Le jeu en fait monter trois, décalés, qui s'effacent en haut."""
    d = "M0 0 C-5 -7 5 -13 0.5 -20 C-3.5 -26 3.5 -31 1 -38"
    gr = S.lin(0, 0, 0, -38, [(0, WHITE, 0.0), (0.22, WHITE, 0.85), (0.7, WHITE, 0.45), (1, WHITE, 0.0)])
    return path(d, stroke="url(#%s)" % gr, sw=3.2)


def succulent(S):
    """La plante de bureau : une plante grasse en rosette dans un petit pot de terre ; (0, 0) au fond du pot."""
    k = 0.52
    ys = POT_SOIL_Y * k
    g = ellipse(4, 1.2, 17, 3.4, fill=SHADOW, opacity=".26", filter="url(#soft3)") + at(pot(S), 0, 0, k)
    cols = ("#9fc2ad", "#a9cbb5", "#93b9a2")

    def fat_leaf(l, w, rot_, col):
        d = "M0 1 Q%s %s 0 %s Q%s %s 0 1 Z" % (N(w), N(-l * 0.45), N(-l), N(-w), N(-l * 0.45))
        lf = vol(S, d, col, sw=1.3, dx=1.5, dy=1.5, t=0.2, extra=ellipse(0, -l + 1.8, 2.0, 2.6, fill=BLUSH, opacity=".7"))
        lf += line(0, -1.5, 0, -l * 0.7, stroke=tint(col, 0.5), sw=1.0, opacity=".8")
        return at(lf, 0, ys - 1.2, 1.0, rot=rot_)
    for i, a in enumerate((-56, -28, 0, 28, 56)):            # rang du fond, dressé
        g += fat_leaf(13.5, 5.6, a, cols[i % 3])
    for i, a in enumerate((-94, 94, -72, 72)):                # rang du milieu, couché sur les côtés
        g += fat_leaf(15.0, 6.0, a, cols[(i + 1) % 3])
    for a in (-126, 126, -154, 154, 180):                     # rang de devant, qui retombe vers nous
        g += fat_leaf(9.5, 5.0, a, cols[2])
    g += at(fat_leaf(7.0, 3.6, 0, "#b4d4be"), 0, -2.0)        # cœur
    return g


ARROW = [(-18, 0), (2, -14), (2, -5), (18, -5), (18, 5), (2, 5), (2, 14)]   # flèche vers la gauche (le tapis file à gauche)


def button(S, pressed=False, r=40.0):
    """Le bouton rond, vu de face (rive, socle), centre en (0, 0), rayon r. Aucun mot, ni dessus ni dessous : un
    pictogramme seulement, une flèche vers la gauche (le sens du tapis). Enfoncé : il descend un peu et s'éclaircit."""
    k = r / 40.0
    col = tint(LILAS, 0.28) if pressed else LILAS
    dy = 4.0 * k if pressed else 0.0
    g = ""
    if not pressed:
        g += circle(0, 5 * k, r, fill=shade(col, 0.35), stroke=INK, sw=2.6 if k > 0.6 else 2.0)      # son flanc, relevé
    g += vol(S, ell_d(0, dy, r, r - 0.5, n=32), col, sw=2.8 if k > 0.6 else 2.2, dx=6 * k, dy=6 * k, t=0.26)
    g += path("M%s %s A%s %s 0 0 1 %s %s" % (N(-r * 0.72), N(dy - r * 0.22), N(r * 0.75), N(r * 0.75), N(-r * 0.2), N(dy - r * 0.72)),
              stroke=WHITE, sw=max(2.0, 3.4 * k), opacity=".55")
    g += path(poly([(ax * k, ay * k + dy) for ax, ay in ARROW]), fill=INK, opacity=".85")
    return g


def button_lying(S, pressed=False, r=20.0, ky=0.45, h=9.0):
    """Le bouton rond couché sur le plateau, vu de biais : (0, 0) au milieu de son pied, un cylindre violet de hauteur h
    et son dessus (ellipse aplatie de ky) qui porte la flèche. Enfoncé : il s'abaisse et s'éclaircit."""
    col = tint(LILAS, 0.28) if pressed else LILAS
    hh = h * (0.4 if pressed else 1.0)
    ry = r * ky
    side = "M%s %s L%s 0 A%s %s 0 0 0 %s 0 L%s %s A%s %s 0 0 1 %s %s Z" % (
        N(-r), N(-hh), N(-r), N(r), N(ry), N(r), N(r), N(-hh), N(r), N(ry), N(-r), N(-hh))
    g = path(side, fill=shade(col, 0.35), stroke=INK, sw=2.2)
    g += vol(S, ell_d(0, -hh, r, ry, n=32), col, sw=2.4, dx=3, dy=1.5, t=0.24)
    g += path("M%s %s A%s %s 0 0 1 %s %s" % (N(-r * 0.7), N(-hh - ry * 0.2), N(r * 0.74), N(ry * 0.74), N(-r * 0.15), N(-hh - ry * 0.72)),
              stroke=WHITE, sw=2.2, opacity=".55")
    k = r / 40.0 * 1.35
    g += path(poly([(ax * k, ay * k * ky * 1.3 - hh) for ax, ay in ARROW]), fill=INK, opacity=".85")
    return g


def button_art(S, pressed=False, sp=None):
    """Le bouton de la place choisie, à son origine (le jeu le pose en DecorData.BUTTON)."""
    sp = sp or _SPOT
    if sp["kind"] == "couche":
        return button_lying(S, pressed, sp["r"], sp["ky"], sp["h"])
    if sp["kind"] == "levier":
        return lever(S, pressed, sp)
    g = button(S, pressed, sp["r"])
    # le voyant de marche s'allume quand on tient le bouton (il fait partie de l'image du bouton enfoncé)
    if sp["kind"] in LAMPS and pressed:
        lx, ly, lr = LAMPS[sp["kind"]]["marche"]
        g += _lens(lx - sp["cx"], ly - sp["cy"], lr, GREEN_LAMP, lit=True)
    return g


def arm_housing(S):
    """Boîtier du bras de saisie (selon ARM_STYLE), sous la plaque du guichet, le bas à ARM_Y0."""
    return {"actuel": _housing_actuel, "foire": _housing_foire, "ventouse": _housing_ventouse, "main": _housing_main}[ARM_STYLE](S)


def arm_rod(S, h=40.0):
    """Ce qui relie le boîtier à la pince, de (0, 0) à (0, h) : le jeu l'étire en hauteur."""
    return {"actuel": _rod_actuel, "foire": _rod_foire, "ventouse": _rod_ventouse, "main": _rod_main}[ARM_STYLE](S, h)


def arm_claw(S, closed=False):
    """Ce qui saisit, (0, 0) au milieu de son attache (en haut) : ouvert, ou serré quand il tient l'objet."""
    return {"actuel": _claw_actuel, "foire": _claw_foire, "ventouse": _claw_ventouse, "main": _claw_main}[ARM_STYLE](S, closed)


def _housing_actuel(S):
    """Boîtier du bras de saisie, vissé sous la plaque du guichet (le bas à ARM_Y0)."""
    body = tint(TEAL, 0.12)
    x0, y0, w, h = ARM_X - 19.0, ARM_Y0 - 17.0, 38.0, 17.0
    g = rect(x0 + 4, y0 + 4, w, h, r=5, fill=SHADOW, opacity=".25", filter="url(#soft3)")
    g += vol(S, rr_d(x0, y0, w, h, 5), body, sw=2.4, dx=3, dy=3, t=0.2)
    for bx_ in (x0 + 6.5, x0 + w - 6.5):
        g += circle(bx_, y0 + 8.0, 2.4, fill=tint(body, 0.55), stroke=INK, sw=1.2)
    g += circle(ARM_X, y0 + 8.0, 3.6, fill=OCRE, stroke=INK, sw=1.4) + circle(ARM_X - 1.0, y0 + 7.0, 1.1, fill=WHITE, opacity=".8")
    g += rect(ARM_X - 6.5, ARM_Y0 - 1.5, 13, 4.5, r=1.5, fill=shade(METAL, 0.1), stroke=INK, sw=1.4)   # bague d'où sort la tige
    return g


def _rod_actuel(S, h=40.0):
    """Tige du bras, de (0, 0) à (0, h) : le jeu l'étire en hauteur."""
    gr = S.lin(-3, 0, 3, 0, [(0, tint(METAL, 0.55), 1), (0.45, tint(METAL, 0.3), 1), (1, METAL, 1)])
    return rect(-3, 0, 6, h, fill="url(#%s)" % gr, stroke=INK, sw=1.4)


def _claw_actuel(S, closed=False):
    """Pince du bras, (0, 0) au milieu de son attache (en haut). Ouverte, ou serrée quand elle saisit l'objet."""
    g = rect(-9, -1, 18, 8, r=3, fill=METAL, stroke=INK, sw=1.8) + rect(-7, 0.5, 6, 2, r=1, fill=WHITE, opacity=".3")
    for sg in (-1, 1):
        if closed:
            d = "M%s 6 Q%s 13 %s 19 Q%s 21 %s 18" % (N(sg * 5), N(sg * 10), N(sg * 5.5), N(sg * 3), N(sg * 1.5))
        else:
            d = "M%s 6 Q%s 13 %s 20 Q%s 22 %s 19" % (N(sg * 5), N(sg * 15), N(sg * 12), N(sg * 9.5), N(sg * 8))
        g += path(d, stroke=INK, sw=5.0) + path(d, stroke=tint(METAL, 0.35), sw=2.4)
    return g


# --- refontes du bras (8 déc.) : même mécanique (boîtier fixe, lien étiré, préhenseur ouvert ou serré), plus lisibles
def _housing_foire(S):
    """Grappin de fête foraine : un rail court sous la plaque et son chariot, d'où descend le câble (bas à ARM_Y0)."""
    body = PANEL
    g = rect(462.0, 531.0, 84.0, 14.0, r=4, fill=SHADOW, opacity=".22", filter="url(#soft3)")
    g += vol(S, rr_d(456.0, 527.5, 88.0, 5.0, 2.0), tint(METAL, 0.45), sw=1.6, dx=0, dy=1.5, t=0.2)
    for bx_ in (463.0, 537.0):
        g += _screw(bx_, 530.0, 1.7, METAL)
    g += vol(S, rr_d(484.0, 531.0, 32.0, ARM_Y0 - 531.0, 4.0), body, sw=2.2, dx=3, dy=2, t=0.2)
    for wx_ in (490.0, 510.0):                                          # galets sur le rail
        g += circle(wx_, 531.0, 3.4, fill=shade(METAL, 0.1), stroke=INK, sw=1.2) + circle(wx_, 531.0, 1.1, fill=tint(METAL, 0.6))
    g += rect(494.0, 533.5, 12.0, 6.0, r=1.5, fill=shade(METAL, 0.3), stroke=INK, sw=1.1)   # le tambour du câble
    for k_ in range(4):
        g += line(495.8 + k_ * 2.8, 534.5, 495.8 + k_ * 2.8, 538.5, stroke=tint(METAL, 0.55), sw=1.0)
    g += rect(ARM_X - 3.5, ARM_Y0 - 1.5, 7.0, 3.0, r=1.0, fill=shade(METAL, 0.1), stroke=INK, sw=1.1)
    return g


def _rod_foire(S, h=40.0):
    """Le câble du grappin."""
    return rect(-1.4, 0, 2.8, h, fill=shade(METAL, 0.15), stroke=INK, sw=0.9)


def _claw_foire(S, closed=False):
    """Le grappin : un dôme sarcelle et trois griffes de métal, écartées, ou refermées en panier sur l'objet."""
    prong = tint(METAL, 0.55)
    if closed:
        side = (((-6.5, 9.5), (-11.0, 15.0), (-2.5, 20.5)), ((6.5, 9.5), (11.0, 15.0), (2.5, 20.5)))
        mid = ((0.0, 10.5), (0.6, 15.5), (0.0, 19.5))
    else:
        side = (((-6.5, 9.5), (-17.5, 14.5), (-14.5, 24.0)), ((6.5, 9.5), (17.5, 14.5), (14.5, 24.0)))
        mid = ((0.0, 10.5), (1.5, 17.0), (4.5, 22.5))

    def d_(p0, p1, p2):
        return "M%s %s Q%s %s %s %s" % (N(p0[0]), N(p0[1]), N(p1[0]), N(p1[1]), N(p2[0]), N(p2[1]))
    g = tube(d_(*mid), 2.8, shade(prong, 0.3), ow=1.3, stroke_linecap="round")      # la griffe du fond
    for p in side:
        g += tube(d_(*p), 3.2, prong, ow=1.4, stroke_linecap="round")
    g += rect(-3.0, -1.0, 6.0, 4.5, r=1.2, fill=shade(METAL, 0.1), stroke=INK, sw=1.1)
    g += vol(S, "M-9.5 11 Q-9.5 2.5 0 2.5 Q9.5 2.5 9.5 11 Z", tint(FRAME, 0.2), sw=1.8, dx=2, dy=1.5, t=0.22)
    g += rect(-10.5, 9.5, 21.0, 3.6, r=1.6, fill=tint(METAL, 0.35), stroke=INK, sw=1.2)
    g += path("M-6 8 Q-6 4.5 -2 4", stroke=WHITE, sw=1.4, opacity=".6")
    return g


def _housing_ventouse(S):
    """Ventouse : un vérin pneumatique sarcelle sous la plaque, son tuyau qui rentre dans la façade (bas à ARM_Y0)."""
    body = PANEL
    x0, y0, w = 487.0, 527.0, 26.0
    h = ARM_Y0 - y0
    g = rect(x0 + 4, y0 + 4, w, h, r=5, fill=SHADOW, opacity=".25", filter="url(#soft3)")
    g += tube("M511 537 C523 538 528 533 530 527.5", 2.6, tint(BLUE, 0.35), ow=1.3, stroke_linecap="round")
    g += vol(S, rr_d(x0, y0, w, h, 5), body, sw=2.2, dx=3, dy=2.5, t=0.2)
    g += rect(x0 + 2.0, y0 + 4.0, w - 4.0, 2.6, r=1.2, fill=tint(body, 0.55))
    g += line(x0 + 2.5, y0 + 12.5, x0 + w - 2.5, y0 + 12.5, stroke=shade(body, 0.35), sw=1.2)
    g += rect(ARM_X - 5.0, ARM_Y0 - 2.0, 10.0, 4.0, r=1.5, fill=shade(METAL, 0.1), stroke=INK, sw=1.3)
    return g


def _rod_ventouse(S, h=40.0):
    """La tige chromée du piston."""
    gr = S.lin(-2.6, 0, 2.6, 0, [(0, tint(METAL, 0.78), 1), (0.45, tint(METAL, 0.52), 1), (1, tint(METAL, 0.22), 1)])
    return rect(-2.6, 0, 5.2, h, fill="url(#%s)" % gr, stroke=INK, sw=1.2)


def _claw_ventouse(S, closed=False):
    """La ventouse de caoutchouc rose : en cloche, ou écrasée sur l'objet qu'elle tient."""
    rubber = tint(BRICK, 0.32)
    g = rect(-5.0, -1.0, 10.0, 5.0, r=1.5, fill=shade(METAL, 0.05), stroke=INK, sw=1.2)
    if closed:
        bell, rim = "M-4 3.5 Q-6 8 -17.5 10.5 Q0 14 17.5 10.5 Q6 8 4 3.5 Z", (10.9, 17.6, 2.6)
    else:
        bell, rim = "M-4 3.5 Q-5.5 10 -13.5 15 Q0 18.5 13.5 15 Q5.5 10 4 3.5 Z", (15.2, 13.9, 3.0)
    g += vol(S, bell, rubber, sw=1.8, dx=2, dy=1.5, t=0.24)
    g += ellipse(0, rim[0], rim[1], rim[2], fill=shade(rubber, 0.35), stroke=INK, sw=1.4)
    g += path("M-5 6.5 Q-6.5 9.5 -9.5 11.5", stroke=WHITE, sw=1.5, opacity=".65")
    return g


def _housing_main(S):
    """Main mécanique : une boîte à ressort sarcelle sous la plaque, sa manivelle à droite (bas à ARM_Y0)."""
    body = PANEL
    x0, y0, w = 486.0, 527.0, 28.0
    h = ARM_Y0 - y0
    g = rect(x0 + 4, y0 + 4, w, h, r=4, fill=SHADOW, opacity=".25", filter="url(#soft3)")
    g += vol(S, rr_d(x0, y0, w, h, 4), body, sw=2.2, dx=3, dy=2.5, t=0.2)
    g += line(x0 + 4.0, y0 + 4.5, x0 + w - 4.0, y0 + 4.5, stroke=tint(body, 0.55), sw=1.6)
    g += line(x0 + w + 1.0, y0 + 6.5, x0 + w + 6.0, y0 + 2.5, stroke=INK, sw=2.6) + line(x0 + w + 1.0, y0 + 6.5, x0 + w + 6.0, y0 + 2.5, stroke=tint(METAL, 0.5), sw=1.2)
    g += circle(x0 + w + 1.0, y0 + 6.5, 2.6, fill=shade(METAL, 0.05), stroke=INK, sw=1.2)
    g += circle(x0 + w + 6.5, y0 + 2.0, 2.0, fill=BRICK, stroke=INK, sw=1.0)
    g += rect(ARM_X - 8.0, ARM_Y0 - 2.0, 16.0, 3.5, r=1.5, fill=shade(METAL, 0.2), stroke=INK, sw=1.2)
    return g


def _rod_main(S, h=40.0):
    """Les ciseaux extensibles : quatre croisillons articulés (le jeu les étire avec la course)."""
    n, w = 4, 6.5
    seg = h / n
    g = ""
    for k_ in range(n):
        for xa, xb in ((-w, w), (w, -w)):
            g += tube("M%s %s L%s %s" % (N(xa), N(k_ * seg), N(xb), N((k_ + 1) * seg)), 1.9, tint(METAL, 0.5), ow=1.0, stroke_linecap="round")
    for k_ in range(n + 1):
        for x_ in (-w, w):
            g += circle(x_, k_ * seg, 1.4, fill=shade(METAL, 0.1), stroke=INK, sw=0.8)
    for k_ in range(n):
        g += circle(0, (k_ + 0.5) * seg, 1.3, fill=tint(METAL, 0.6), stroke=INK, sw=0.8)
    return g


def _claw_main(S, closed=False):
    """La main gantée de blanc (trois coutures sur le dos) : ouverte, doigts écartés, ou refermée sur l'objet."""
    glove = tint(CREAM, 0.45)
    g = ""
    if closed:
        for k_ in range(4):
            g += path(ell_d(-6.6 + k_ * 4.4, 17.0, 2.7, 2.5, n=12), fill=glove, stroke=INK, sw=1.2)
        g += vol(S, rr_d(-9.5, 4.0, 19.0, 13.5, 6.5), glove, sw=1.8, dx=2, dy=2, t=0.2)
        g += tube("M-9 10.5 Q-4 14 2.5 12.5", 3.4, glove, ow=1.2, stroke_linecap="round")   # le pouce replié devant
    else:
        for x_, a_, l_ in ((-6.3, 14.0, 10.5), (-2.1, 5.0, 12.0), (2.1, -5.0, 12.0), (6.3, -14.0, 10.5)):
            ex, ey = x_ - l_ * math.sin(math.radians(a_)), 12.0 + l_ * math.cos(math.radians(a_))
            g += tube("M%s 11 L%s %s" % (N(x_), N(ex), N(ey)), 3.8, glove, ow=1.2, stroke_linecap="round")
        g += tube("M-8 9 Q-13.5 11 -15 15.5", 3.8, glove, ow=1.2, stroke_linecap="round")
        g += vol(S, rr_d(-9.0, 4.0, 18.0, 10.5, 5.0), glove, sw=1.8, dx=2, dy=2, t=0.2)
        for x_ in (-3.0, 0.0, 3.0):
            g += line(x_, 6.0, x_, 10.5, stroke=shade(glove, 0.4), sw=1.0)
    g += vol(S, rr_d(-8.5, -1.0, 17.0, 6.0, 2.5), tint(LILAS, 0.1), sw=1.5, dx=1.5, dy=1.5, t=0.22)
    return g


# --- les autres places du bouton (8 déc.) : pupitre, boîtier dans la façade, poire pendue, levier
PANEL = tint(FRAME, 0.12)          # métal peint des commandes : le sarcelle du tapis, à peine plus pastel
GREEN_LAMP = "#8fd08a"             # voyant de marche : il s'allume quand on tient
AMBER_LAMP = tint(OCRE, 0.1)       # voyant de mise sous tension : toujours allumé
POIRE = tint(OCRE, 0.18)           # la poire de commande, jaune d'atelier adouci
LAMPS = {                          # voyants (x, y, rayon), sans aucun mot
    "pupitre": {"tension": (84.0, 497.0, 3.4), "marche": (98.0, 497.0, 3.4)},
    "facade": {"tension": (78.0, 533.0, 3.8), "marche": (100.0, 533.0, 3.8)},
    "poire": {"marche": (852.0, 524.0, 3.8)},
}


def _lens(x, y, r, col, lit=False):
    """Un voyant rond serti : verre sombre, ou allumé (il brille)."""
    g = circle(x, y, r + 1.7, fill=shade(METAL, 0.05), stroke=INK, sw=1.2)
    if lit:
        g += circle(x, y, r + 4.0, fill=col, opacity=".5", filter="url(#soft1)")
        g += circle(x, y, r, fill=tint(col, 0.25), stroke=INK, sw=1.0) + circle(x - r * 0.3, y - r * 0.32, r * 0.4, fill=WHITE, opacity=".9")
    else:
        g += circle(x, y, r, fill=mix(shade(col, 0.5), METAL, 0.3), stroke=INK, sw=1.0) + circle(x - r * 0.3, y - r * 0.32, r * 0.3, fill=WHITE, opacity=".4")
    return g


def _lamps(kind):
    g = ""
    for name, (x, y, r) in LAMPS.get(kind, {}).items():
        g += _lens(x, y, r, AMBER_LAMP if name == "tension" else GREEN_LAMP, lit=name == "tension")
    return g


def _button_seat(sp, body, collar=True):
    """Le siège du bouton : sa gorge (piste de la jauge si elle l'entoure) et le puits où il s'enfonce."""
    cx, cy, r, ring = sp["cx"], sp["cy"], sp["r"], sp["ring"]
    g = circle(cx, cy, ring, fill=shade(body, 0.3), stroke=INK, sw=2.0) if collar else ""
    if "gauge" not in sp:
        g += _gauge_track(sp, body)
    return g + circle(cx, cy + 1.2, r + 1.2, fill=shade(METAL, 0.2), stroke=INK, sw=1.4)


def pupitre_mount(S, sp):
    """Petit pupitre sarcelle posé derrière la rive arrière, au bout gauche du tapis : un dessus incliné vers nous qui porte
    le bouton, un cadran de vitesse et deux voyants ; le tapis cache son pied."""
    body = PANEL
    x0, x1, bx, by, yt, yf = 4.0, 104.0, 12.0, -48.0, 458.0, 506.0
    cid = S.clip(rr_d(-20.0, 300.0, 200.0, BELT_Y0 - 300.0 - 0.6, 0.0))
    top = poly([(x0, yf), (x1, yf), (x1 + bx, yf + by), (x0 + bx, yf + by)])
    side = poly([(x1, yf), (x1 + bx, yf + by), (x1 + bx, BELT_Y0 - 8.0), (x1, BELT_Y0 + 2.0)])
    g = path(poly([(x0 + 10, yf + by + 8), (x1 + bx + 9, yf + by + 8), (x1 + bx + 9, BELT_Y0), (x0 + 10, BELT_Y0)]), fill=SHADOW, opacity=".24", filter="url(#soft3)")
    g += vol(S, rr_d(x0, yf - 3.0, x1 - x0, BELT_Y0 - yf + 12.0, 4.0), body, sw=2.6, dx=4, dy=3, t=0.2)
    g += path(side, fill=shade(body, 0.3), stroke=INK, sw=2.4)
    for k_ in range(3):                                                 # ouïes de la face avant
        g += rect(22.0, yf + 17.0 + k_ * 9.0, 44.0, 3.4, r=1.7, fill=shade(body, 0.4), stroke=INK, sw=1.0)
    g += _screw(x0 + 8.5, yf + 10.0, 2.4, body) + _screw(x1 - 8.5, yf + 10.0, 2.4, body)
    g += vol(S, top, tint(body, 0.4), sw=2.6, dx=3, dy=2, t=0.14)
    g += path(poly([(x0 + 4.5, yf - 3.0), (x1 - 3.0, yf - 3.0), (x1 + bx - 5.0, yf + by + 3.0), (x0 + bx + 3.0, yf + by + 3.0)]), stroke=shade(body, 0.12), sw=1.2, opacity=".6")
    g += _button_seat(sp, tint(body, 0.4))
    gx, gy, grg, gwt, gky = gauge_geom(sp)                              # le cadran de vitesse
    g += circle(gx, gy, grg + 3.6, fill=tint(CREAM, 0.3), stroke=INK, sw=1.8)
    for a_ in (180.0, 225.0, 270.0, 315.0, 360.0):
        ca, sa = math.cos(math.radians(a_)), math.sin(math.radians(a_))
        g += line(gx + ca * (grg - 3.4), gy + sa * (grg - 3.4), gx + ca * (grg - 1.6), gy + sa * (grg - 1.6), stroke=INK, sw=1.0, opacity=".7")
    g += _gauge_track(sp, tint(CREAM, 0.3)) + circle(gx, gy + 2.0, 1.6, fill=INK, opacity=".7")
    g += _lamps("pupitre")
    return group(g, clip_path="url(#%s)" % cid)


def facade_mount(S, sp):
    """Boîtier encastré dans la façade du guichet, à gauche (entre son bord et les tampons) : cadre clair, fond sarcelle,
    le bouton dans sa gorge (la jauge), deux voyants dessous."""
    body = PANEL
    x, y, w, h = 59.0, 455.0, 60.0, 98.0
    g = rect(x - 2.0, y - 2.0, w + 4.0, h + 4.0, r=8, fill=SHADOW, opacity=".3", filter="url(#soft1)")   # l'encastrement
    g += vol(S, rr_d(x, y, w, h, 7.0), tint(body, 0.42), sw=2.4, dx=2.5, dy=2.5, t=0.16)
    g += path(rr_d(x + 5.0, y + 5.0, w - 10.0, h - 10.0, 4.5), fill=body, stroke=INK, sw=1.6)
    g += rect(x + 5.0, y + 5.0, w - 10.0, 5.0, r=2.5, fill=SHADOW, opacity=".22", filter="url(#soft1)")
    for sx, sy in ((x + 9.5, y + 9.5), (x + w - 9.5, y + 9.5), (x + 9.5, y + h - 9.5), (x + w - 9.5, y + h - 9.5)):
        g += _screw(sx, sy, 2.0, body)
    g += _button_seat(sp, body)
    g += _lamps("facade")
    return g


def poire_mount(S, sp):
    """Poire de commande d'atelier, jaune, pendue à son câble qui descend du plafond (à droite de la plante du classeur) :
    le bouton dans sa gorge (la jauge), un voyant de marche dessous."""
    cx = sp["cx"]
    y0, y1, w = 458.0, 546.0, 44.0
    g = rect(cx - w / 2 + 6.0, y0 + 8.0, w, y1 - y0, r=16, fill=SHADOW, opacity=".24", filter="url(#soft3)")
    g += tube("M%s -6 L%s %s" % (N(cx), N(cx), N(y0 - 14.0)), 2.6, shade(METAL, 0.15), ow=1.1)
    g += vol(S, rr_d(cx - 5.0, y0 - 16.0, 10.0, 18.0, 3.0), shade(METAL, 0.25), sw=1.4, dx=1.5, dy=1, t=0.2)  # presse-étoupe
    for k_ in range(3):
        g += line(cx - 4.5, y0 - 11.5 + k_ * 4.5, cx + 4.5, y0 - 11.5 + k_ * 4.5, stroke=INK, sw=1.0, opacity=".6")
    g += vol(S, rr_d(cx - w / 2, y0, w, y1 - y0, 16.0), POIRE, sw=2.6, dx=4, dy=3, t=0.2)
    g += path(rr_d(cx - w / 2 + 5.0, y0 + 5.0, w - 10.0, y1 - y0 - 10.0, 12.0), stroke=shade(POIRE, 0.2), sw=1.4, opacity=".8")
    g += _button_seat(sp, POIRE)
    g += _lamps("poire")
    return g


def levier_mount(S, sp):
    """Platine du levier, à droite de la façade (sous le tampon « Restauré », à droite de la Bourse) : la fente où il
    pivote et le secteur gradué où le jeu peint la vitesse."""
    body = PANEL
    px, py = sp["cx"], sp["cy"]
    x, y, w, h = 758.0, 489.0, 64.0, 66.0
    g = rect(x + 4.0, y + 4.0, w, h, r=8, fill=SHADOW, opacity=".25", filter="url(#soft3)")
    g += vol(S, rr_d(x, y, w, h, 8.0), body, sw=2.4, dx=3, dy=3, t=0.2)
    for sx, sy in ((x + 6.0, y + 6.0), (x + w - 6.0, y + 6.0), (x + 6.0, y + h - 6.0), (x + w - 6.0, y + h - 6.0)):
        g += _screw(sx, sy, 2.0, body)
    g += _gauge_track(sp, body)
    slot = gauge_arc_d(px, py, 17.0, 195.0, 270.0)
    g += path(slot, stroke=INK, sw=8.6, stroke_linecap="round") + path(slot, stroke=shade(METAL, 0.35), sw=6.0, stroke_linecap="round")
    return g


def lever(S, pressed=False, sp=None):
    """Le levier, (0, 0) sur son pivot : levé au repos, baissé vers la gauche (le sens du tapis) quand on le tient ; sa
    boule violette s'éclaircit comme le bouton enfoncé."""
    a_ = math.radians(203.0 if pressed else 270.0)
    ln = 26.0
    tx, ty = ln * math.cos(a_), ln * math.sin(a_)
    col = tint(LILAS, 0.28) if pressed else LILAS
    g = path("M2 3 L%s %s" % (N(tx + 3.0), N(ty + 3.0)), stroke=SHADOW, sw=6.0, opacity=".25", filter="url(#soft1)", stroke_linecap="round")
    g += tube("M0 0 L%s %s" % (N(tx), N(ty)), 4.4, tint(METAL, 0.5), ow=1.5, stroke_linecap="round")
    g += vol(S, ell_d(tx, ty, 8.5, 8.5, n=24), col, sw=2.2, dx=2.5, dy=2.5, t=0.26)
    g += path("M%s %s A6 6 0 0 1 %s %s" % (N(tx - 5.5), N(ty - 1.0), N(tx - 1.0), N(ty - 5.5)), stroke=WHITE, sw=1.8, opacity=".6")
    g += circle(0, 0, 7.0, fill=shade(METAL, 0.05), stroke=INK, sw=1.8) + circle(0, 0, 2.2, fill=tint(METAL, 0.6), stroke=INK, sw=1.0)
    return g


# ------------------------------------------------------------------ déco du bureau : variantes proposées (8 déc. 2026)
# Variable DESK404_DECO à l'export : "" le bureau actuel ; "A" sobre ; "B" administratif ; "C" un peu hanté.
# Choix de l'utilisateur (8 déc. 2026) : « A », sobre, valeur par défaut (loupe, pot à crayons, carte postale). « C »
# demande un changement de counter.gd (le feu follet qui respire), archivé dans
# dev/styles/explorations_2026-12-08/jeu_counter_deco.diff.
# Places libres (rien n'est déplacé) : (a) le plateau entre la pile de formulaires et la sonnette, sous la lampe, devant
# l'âme : objets plats seulement (le haut du fond passe derrière l'âme) ; (b) le plateau entre la sonnette et l'encreur,
# à droite de l'âme (x ≥ 585) : un objet peut y monter dans le haut du fond ; la façade hors du quart gauche (panneau du
# bouton), hors des tampons d'état (Rythme, Affinité, Restauré, Bourse) et de la plaque. Le bouton couché possible en
# (381, 416), la fiche (x ≤ 344), la plante (84, 427) et la tasse (771, 421) restent libres. Aucun mot, aucun chat, aucun
# objet du tapis (ni bougie, ni sablier, ni plume, ni cadre photo, ni clé…), aucun achat (ni encrier, ni fiches, ni café).
DECO = os.environ.get("DESK404_DECO", "A")
DECO_NAMES = {"": "Actuel", "A": "Sobre", "B": "Administratif", "C": "Un peu hanté"}
SPOT_A = (531.0, 415.0)                       # (a) : milieu de l'objet couché sur le plateau
SPOT_B = (638.0, 414.0)                       # (b) : milieu du pied de l'objet
POSTCARD = (308.0, 476.0)                     # carte postale (A) : milieu, entre les tampons de gauche et la plaque
FORMS = (800.0, 530.0)                        # porte-formulaires (B) : milieu de la poche, à droite de la Bourse
WEB_CORNER = (825.0, 447.0)                   # toile (C) : coin haut droit de la façade, sous le plateau
WISP = (SPOT_B[0], SPOT_B[1] - 27.0)          # feu follet (C) sous la cloche : le jeu le fait luire (seul élément animé)
PAD_WORLD = (-88.0, -12.0, 252.0, 286.0)      # sous-main (B) : X, Z du monde, posé sur le plateau (Y = 100) : x 430..611
DESK_TOP = tint(WOOD, 0.42)                   # couleur du dessus du plateau


def _soft_shadow(cx, cy, rx, ry, op=0.26):
    return ellipse(cx, cy, rx, ry, fill=SHADOW, opacity=N(op), filter="url(#soft3)")


def pencil(x0, y0, x1, y1, w, col, eraser=None):
    """Crayon de (x0, y0) (le bas, dans le pot) à (x1, y1) (la mine taillée), largeur w."""
    L = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / L, (y1 - y0) / L
    nx, ny = -uy * w / 2.0, ux * w / 2.0
    tl = w * 1.5
    bx, by = x1 - ux * tl, y1 - uy * tl
    g = path(poly([(x0 + nx, y0 + ny), (bx + nx, by + ny), (bx - nx, by - ny), (x0 - nx, y0 - ny)]), fill=col, stroke=INK, sw=1.4)
    g += line(x0 + nx * 0.35, y0 + ny * 0.35, bx + nx * 0.35, by + ny * 0.35, stroke=WHITE, sw=1.0, opacity=".45")
    g += path(poly([(bx + nx, by + ny), (x1, y1), (bx - nx, by - ny)]), fill="#f2d7ae", stroke=INK, sw=1.2)
    mx, my = x1 - ux * tl * 0.38, y1 - uy * tl * 0.38
    g += path(poly([(mx + nx * 0.38, my + ny * 0.38), (x1, y1), (mx - nx * 0.38, my - ny * 0.38)]), fill=SLATE)
    if eraser:
        ex, ey = x0 - ux * 3.0, y0 - uy * 3.0
        g += path(poly([(x0 + nx, y0 + ny), (ex + nx, ey + ny), (ex - nx, ey - ny), (x0 - nx, y0 - ny)]), fill=eraser, stroke=INK, sw=1.2)
    return g


def pencil_cup(S):
    """Pot à crayons de faïence bleu poussière : trois crayons et une règle. (0, 0) au milieu de sa base."""
    col = tint(BLUE, 0.42)
    rx, ry, h = 11.5, 4.2, 25.0
    g = _soft_shadow(9, 0.8, 19, 4.2)
    body = "M%s %s L-10.6 -2.2 Q-10.3 0 -8 0 L8 0 Q10.3 0 10.6 -2.2 L%s %s Z" % (N(-rx), N(-h), N(rx), N(-h))
    band = rect(-14, -15.5, 28, 4.5, fill=tint(col, 0.55), opacity=".9") + rect(-14, -10, 28, 1.6, fill=shade(col, 0.25), opacity=".8")
    g += vol(S, body, col, sw=2.2, dx=3, dy=2, t=0.26, extra=band)
    g += ellipse(0, -h, rx, ry, fill=shade(col, 0.55), stroke=INK, sw=2.0)
    # règle de bois (graduations, aucun chiffre), puis les crayons, mine en l'air
    rl = [(4.0, -h + 1.0), (12.5, -h - 30.0)]
    L = math.hypot(rl[1][0] - rl[0][0], rl[1][1] - rl[0][1])
    ux, uy = (rl[1][0] - rl[0][0]) / L, (rl[1][1] - rl[0][1]) / L
    nx, ny = -uy * 3.4, ux * 3.4
    g += path(poly([(rl[0][0] + nx, rl[0][1] + ny), (rl[1][0] + nx, rl[1][1] + ny), (rl[1][0] - nx, rl[1][1] - ny), (rl[0][0] - nx, rl[0][1] - ny)]),
              fill="#e9c995", stroke=INK, sw=1.4)
    for k in range(1, 8):
        t = 4.0 * k
        px, py = rl[0][0] + ux * t, rl[0][1] + uy * t
        g += line(px - nx, py - ny, px - nx * (0.2 if k % 2 else -0.2), py - ny * (0.2 if k % 2 else -0.2), stroke=INK, sw=0.9, opacity=".6")
    g += pencil(-5.0, -h + 1.0, -10.5, -h - 27.0, 4.4, OCRE, eraser=BLUSH)
    g += pencil(-0.5, -h + 1.5, 1.5, -h - 33.0, 4.4, BRICK, eraser=BLUSH)
    g += pencil(-2.5, -h + 2.0, -3.0, -h - 20.0, 4.0, TEAL)
    # le bord avant du col repasse devant les crayons
    g += path("M%s %s A%s %s 0 0 0 %s %s" % (N(-rx), N(-h), N(rx), N(ry), N(rx), N(-h)), stroke=INK, sw=2.0)
    g += path("M%s %s A%s %s 0 0 0 %s %s" % (N(-rx + 1.4), N(-h + 1.2), N(rx - 1.4), N(ry - 1.0), N(-2), N(-h + ry - 0.2)), stroke=WHITE, sw=1.4, opacity=".55")
    return g


def loupe(S):
    """Loupe de laiton couchée sur le plateau, sous la lampe ; (0, 0) au milieu de la lentille."""
    rx, ry = 16.5, 7.4
    g = _soft_shadow(10, 4.0, 30, 6.5, 0.28)
    # manche de bois vers l'avant droit, virole de laiton
    hd = "M%s %s L%s %s" % (N(rx - 1.5), N(3.0), N(rx + 20.0), N(11.5))
    g += path(hd, stroke=INK, sw=8.0) + path(hd, stroke=WOOD_D, sw=5.4) + path("M%s %s L%s %s" % (N(rx + 2), N(4.3), N(rx + 18.5), N(10.2)), stroke=tint(WOOD_D, 0.4), sw=1.5, opacity=".8")
    g += path("M%s %s L%s %s" % (N(rx - 2.0), N(2.8), N(rx + 3.6), N(4.7)), stroke=INK, sw=8.4) + path("M%s %s L%s %s" % (N(rx - 1.6), N(2.9), N(rx + 3.2), N(4.6)), stroke=OCRE, sw=5.8)
    # cerclage (on voit son épaisseur), lentille : le plateau grossi, un reflet de la lampe
    g += ellipse(0, 1.3, rx, ry, fill=shade(OCRE, 0.3), stroke=INK, sw=2.0)
    g += ellipse(0, 0, rx, ry, fill=OCRE, stroke=INK, sw=2.0)
    glass = ell_d(0, 0, rx - 2.6, ry - 1.6)
    cid = S.clip(glass)
    g += path(glass, fill=tint(DESK_TOP, 0.35))
    g += group(ellipse(-2, -1, rx * 0.8, ry * 0.7, fill=WHITE, opacity=".35", filter="url(#soft1)")
               + line(-6, 3.4, 7, -3.6, stroke=shade(DESK_TOP, 0.12), sw=1.0, opacity=".5"), clip_path="url(#%s)" % cid)
    g += path(glass, stroke=INK, sw=1.3, opacity=".7")
    g += path("M%s %s Q%s %s %s %s" % (N(-8.5), N(-0.6), N(-6), N(-3.6), N(-0.5), N(-3.8)), stroke=WHITE, sw=1.8, opacity=".9")
    return g


def postcard(S, pin=True):
    """Carte postale punaisée sur la façade : la mer, le soleil, la plage. Aucun mot. (0, 0) en son milieu.
    `pin` faux : sans sa punaise (encadrée au mur : pieces_decor.cadre_carte)."""
    w, h = 45.0, 31.0
    g = rect(-w / 2 + 3, -h / 2 + 3, w, h, r=1.5, fill=SHADOW, opacity=".22", filter="url(#soft1)")
    g += rect(-w / 2, -h / 2, w, h, r=1.5, fill=CREAM, stroke=INK, sw=1.6)
    x0, y0, iw, ih = -w / 2 + 3, -h / 2 + 3, w - 6, h - 6
    sky = S.lin(0, y0, 0, y0 + ih, [(0, tint(BLUE, 0.5), 1), (1, tint(BLUE, 0.78), 1)])
    pic = rect(x0, y0, iw, ih, fill="url(#%s)" % sky)
    pic += circle(x0 + iw * 0.7, y0 + ih * 0.36, 3.6, fill="#f7dc9a", stroke=mix(OCRE, INK, 0.25), sw=0.9)
    pic += path("M%s %s L%s %s L%s %s L%s %s Z" % (N(x0), N(y0 + ih * 0.56), N(x0 + iw), N(y0 + ih * 0.56), N(x0 + iw), N(y0 + ih), N(x0), N(y0 + ih)), fill=tint(BLUE, 0.12))
    pic += path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (N(x0), N(y0 + ih * 0.8), N(x0 + iw * 0.45), N(y0 + ih * 0.66), N(x0 + iw), N(y0 + ih * 0.78),
                                                    N(x0 + iw), N(y0 + ih), N(x0), N(y0 + ih)), fill=tint(OCRE, 0.45))
    pic += path("M%s %s q3 -1.6 6 0 t6 0" % (N(x0 + 4), N(y0 + ih * 0.66)), stroke=WHITE, sw=0.9, opacity=".8")
    g += pic + rect(x0, y0, iw, ih, stroke=INK, sw=0.9, opacity=".55")
    if pin:
        g += circle(0.5, -h / 2 + 2.5, 3.3, fill=BRICK, stroke=INK, sw=1.4) + circle(-0.5, -h / 2 + 1.5, 1.0, fill=WHITE, opacity=".85")
    return g


def desk_pad(S):
    """Sous-main de cuir vert sauge, ses deux pattes de cuir brun, posé à plat sous la pile de formulaires et la sonnette."""
    X0, X1, Z0, Z1 = PAD_WORLD
    Y = 100.15
    q = lambda xa, xb: CAM.quad([(xa, Y, Z0), (xb, Y, Z0), (xb, Y, Z1), (xa, Y, Z1)])
    col, flap = "#a7bea6", mix(WOOD_D, SHADOW, 0.18)
    a, b = CAM.p(X1, Y, Z0), CAM.p(X1, Y, Z1)
    g = path(poly([a, (a[0] + 7, a[1] + 1), (b[0] + 6, b[1] + 1), b]), fill=SHADOW, opacity=".18", filter="url(#soft1)")
    g += face(S, q(X0, X1), col, 1.8, dark=0.0, light=0.12)
    fa, fb = CAM.p(X0, Y - 0.6, Z0), CAM.p(X1, Y - 0.6, Z0)            # tranche avant, très fine
    g += line(fa[0], fa[1] + 0.6, fb[0], fb[1] + 0.6, stroke=shade(col, 0.4), sw=1.4)
    for xa, xb in ((X0, X0 + 10.0), (X1 - 10.0, X1)):
        g += face(S, q(xa, xb), flap, 1.6)
        sa, sb = (xa + 1.6, xb - 1.6)
        g += path(CAM.quad([(sa, Y, Z0 + 1.8), (sb, Y, Z0 + 1.8), (sb, Y, Z1 - 1.8), (sa, Y, Z1 - 1.8)]), stroke=tint(flap, 0.45), sw=0.9,
                  stroke_dasharray="2.4 2", opacity=".8")
    sa, sb = CAM.p(X0 + 12.0, Y, Z0 + 2.5), CAM.p(X1 - 12.0, Y, Z0 + 2.5)
    g += line(sa[0], sa[1], sb[0], sb[1], stroke=WHITE, sw=1.2, opacity=".35")
    return g


def telephone(S):
    """Téléphone à cadran (bakélite corail, cadran crème : des trous, aucun chiffre) ; (0, 0) au milieu de sa base."""
    col = mix(BRICK, CREAM, 0.24)
    g = _soft_shadow(10, 0.5, 30, 5.2, 0.28)
    base = "M-24 0 L-19.5 -14.5 Q-17.5 -18 -13.5 -18 L13.5 -18 Q17.5 -18 19.5 -14.5 L24 0 Z"
    g += vol(S, base, col, sw=2.3, dx=3, dy=2.5, t=0.26)
    g += path("M-23.5 -1.5 L23.5 -1.5", stroke=shade(col, 0.4), sw=1.2, opacity=".6")
    # cadran sur la face avant inclinée
    g += ellipse(0, -8.8, 9.6, 6.8, fill=CREAM, stroke=INK, sw=1.6)
    for k in range(10):
        a = math.radians(-60.0 + k * 28.0)
        g += circle(0 + 6.4 * math.cos(a), -8.8 + 4.5 * math.sin(a), 1.45, fill=shade(col, 0.15), stroke=INK, sw=0.8)
    g += ellipse(0, -8.8, 3.0, 2.2, fill=tint(col, 0.35), stroke=INK, sw=1.0)
    g += path("M6.8 -4.2 L9.2 -2.6", stroke=INK, sw=1.4)                       # butée du cadran
    # fourche et combiné posé dessus
    for sx in (-12.0, 12.0):
        g += rect(sx - 3.0, -22.5, 6.0, 5.5, r=2, fill=shade(col, 0.1), stroke=INK, sw=1.4)
    hd = "M-18 -27.5 Q0 -34 18 -27.5"
    g += path(hd, stroke=INK, sw=8.4) + path(hd, stroke=col, sw=5.6) + path("M-15 -29.4 Q0 -34.6 13 -30.4", stroke=WHITE, sw=1.3, opacity=".55")
    for sx in (-20.0, 20.0):
        cup = ell_d(sx, -25.0, 7.6, 5.2)
        g += vol(S, cup, col, sw=2.1, dx=2, dy=2, t=0.26)
        g += ellipse(sx - 1.5, -26.6, 3.2, 1.5, fill=WHITE, opacity=".5")
    # cordon spiralé du combiné à la base, à gauche
    pts = []
    n = 70
    for i in range(n + 1):
        t = i / float(n)
        bx_ = (1 - t) ** 3 * -21 + 3 * (1 - t) ** 2 * t * -36 + 3 * (1 - t) * t * t * -33 + t ** 3 * -24.5
        by_ = (1 - t) ** 3 * -3 + 3 * (1 - t) ** 2 * t * -4 + 3 * (1 - t) * t * t * -24 + t ** 3 * -21
        a = t * math.pi * 2 * 6.5
        pts.append((bx_ + 2.1 * math.cos(a), by_ + 1.5 * math.sin(a)))
    cd = "M" + " L".join("%s %s" % (N(x), N(y)) for x, y in pts)
    g += path(cd, stroke=INK, sw=2.6) + path(cd, stroke=col, sw=1.2)
    return g


def form_holder(S):
    """Porte-formulaires vissé sur la façade : poche de métal peint, formulaires vierges (des bandeaux de couleur, aucun
    mot). (0, 0) au milieu de la poche."""
    body = tint(TEAL, 0.22)
    g = rect(-21, -30, 46, 62, r=4, fill=SHADOW, opacity=".2", filter="url(#soft3)")
    for dx, top, rot_, c in ((-9.0, -33.0, -7.0, tint(BLUE, 0.55)), (-2.0, -36.0, -2.0, CREAM), (5.0, -34.0, 4.0, "#efd3cc"), (11.0, -31.0, 8.0, tint(GREEN, 0.5))):
        sheet = rect(-13, 0, 26, 30, r=1, fill=c, stroke=INK, sw=1.3)
        sheet += rect(-13, 0, 26, 4.5, r=1, fill=shade(c, 0.22), opacity=".9")
        sheet += line(-9, 9, 6, 9, stroke=shade(c, 0.3), sw=1.0, opacity=".55") + line(-9, 13, 8, 13, stroke=shade(c, 0.3), sw=1.0, opacity=".55")
        g += at(sheet, dx * 0.6, top, 1.0, rot=rot_)
    pocket = "M-20 -6 L20 -6 L18 22 Q17.6 25 14.6 25 L-14.6 25 Q-17.6 25 -18 22 Z"
    g += vol(S, pocket, body, sw=2.2, dx=3, dy=3, t=0.2)
    g += path("M-19.6 -6 L19.6 -6", stroke=tint(body, 0.6), sw=2.2) + path("M-20 -6 L20 -6", stroke=INK, sw=2.0)
    for sx in (-12.5, 12.5):
        g += circle(sx, 0.5, 2.2, fill=tint(body, 0.55), stroke=INK, sw=1.1)
    return g


def bell_jar(S):
    """Cloche de verre sur son socle de bois ; dessous, le feu follet (le jeu le fait luire). (0, 0) au milieu du socle."""
    g = _soft_shadow(10, 0.8, 24, 4.8, 0.28)
    g += path("M-17 -6.5 L-17 -1.5 A17 5 0 0 0 17 -1.5 L17 -6.5 Z", fill=WOOD_D, stroke=INK, sw=2.0)
    g += ellipse(0, -6.5, 17, 5.0, fill=tint(WOOD, 0.1), stroke=INK, sw=2.0)
    # lueur douce, toujours là (le jeu pose dessus son cœur qui respire)
    glow = S.rad(0, -27, 15, [(0, "#e7fbf6", 0.75), (0.5, "#c9b9ea", 0.35), (1, "#c9b9ea", 0)])
    g += circle(0, -27, 15, fill="url(#%s)" % glow)
    dome = "M-13 -7.5 L-13 -34 C-13 -50.5 13 -50.5 13 -34 L13 -7.5"
    g += path(dome + " Z", fill=WHITE, opacity=".16")
    g += path("M-13 -7.5 A13 3.8 0 0 0 13 -7.5", stroke=INK, sw=1.4, opacity=".55")
    g += path(dome, stroke=INK, sw=1.8, opacity=".85")
    g += path("M-8.8 -11 L-8.8 -33 Q-8.6 -41 -3 -44", stroke=WHITE, sw=2.2, opacity=".75")
    g += path("M8.5 -14 L8.5 -24", stroke=WHITE, sw=1.4, opacity=".45")
    g += circle(0, -48.6, 3.0, fill=tint(BLUE, 0.75), stroke=INK, sw=1.3)
    return g


def wisp(S):
    """Le feu follet sous la cloche : un halo lilas et une petite flamme pâle. (0, 0) en son milieu. Le jeu le fait
    respirer (seul élément animé de la variante)."""
    glow = S.rad(0, 0, 14, [(0, "#f1fffb", 0.95), (0.45, "#cfe9f0", 0.55), (1, "#c3b3e6", 0)])
    g = circle(0, 0, 14, fill="url(#%s)" % glow)
    # une flamme qui ondule (pointe recourbée, une langue sur le côté) et qui flotte : rien ne la porte
    flame = ("M1.6 -11 Q0.2 -7.6 2.8 -5 Q6.4 -1.8 5.2 2.4 Q4 6.2 0 6.3 Q-4 6.2 -5.2 2.4 Q-6 -0.6 -3.8 -3.4 "
             "Q-3.4 -1.2 -1.6 -1.2 Q-3.2 -5.4 1.6 -11 Z")
    g += path(flame, fill="#effcfb", stroke="#93bfd0", sw=1.2)
    g += path("M0.4 -3.2 Q2.6 -0.6 2.2 2.4 Q1.6 4.4 0 4.4 Q-1.8 4.4 -2.2 2.4 Q-2.4 0.2 0.4 -3.2 Z", fill="#c6ecef")
    g += circle(-1.6, 7.8, 0.9, fill="#e3fbf7", opacity=".8") + circle(1.8, 9.6, 0.6, fill="#e3fbf7", opacity=".6")
    return g


def cobweb(S):
    """Toile d'araignée dans le coin haut droit de la façade, sous le plateau, et sa petite araignée suspendue (ardoise
    prune, deux yeux, huit pattes)."""
    cx, cy = WEB_CORNER
    col = mix(CREAM, WOOD, 0.1)                   # dans l'ombre du plateau : à peine moins clair que la crème
    rays = (180.0, 158.0, 136.0, 113.0, 92.0)
    lens = (48.0, 46.0, 44.0, 44.0, 46.0)
    ends = [(cx + l * math.cos(math.radians(a)), cy + l * math.sin(math.radians(a))) for a, l in zip(rays, lens)]
    g = ""
    web = ""
    for (ex, ey) in ends:
        web += line(cx, cy, ex, ey, stroke=col, sw=1.1)
    for f in (0.24, 0.45, 0.66, 0.86):
        pts = [(cx + (ex - cx) * f, cy + (ey - cy) * f) for ex, ey in ends]
        d = "M%s %s" % (N(pts[0][0]), N(pts[0][1]))
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            mx, my = (ax + bx) / 2.0, (ay + by) / 2.0
            d += " Q%s %s %s %s" % (N(mx + (cx - mx) * 0.16), N(my + (cy - my) * 0.16), N(bx), N(by))
        web += path(d, stroke=col, sw=1.0)
    g += group(web, opacity=".2", transform="translate(1.5 1.5)", filter="url(#soft1)", stroke=SHADOW)
    g += group(web, opacity=".85")
    # l'araignée, au bout de son fil
    sx, sy, k_ = cx - 28.0, cy + 36.0, 1.3
    g += line(sx, cy + 1.0, sx, sy - 5.0 * k_, stroke=col, sw=0.9, opacity=".9")
    body = "#7a6478"
    sp = ""
    for sg in (-1, 1):
        for k, (a, b) in enumerate(((-8, -6), (-3, -4.5), (2, 1.5), (6, 5.5))):
            kx = sg * (6.5 + abs(k - 1.5) * 0.8)
            sp += path("M%s %s Q%s %s %s %s" % (N(sg * 2.5), N(a * 0.35), N(kx), N(a - 3.0), N(sg * (9.5 + k * 0.6)), N(b + 2.0)), stroke=INK, sw=1.1)
    sp += ellipse(0, 1.5, 5.6, 5.2, fill=body, stroke=INK, sw=1.3)
    sp += circle(0, -4.0, 3.4, fill=tint(body, 0.12), stroke=INK, sw=1.2)
    sp += ellipse(-1.8, -0.6, 1.8, 1.0, fill=WHITE, opacity=".45")
    for ex in (-1.4, 1.4):
        sp += circle(ex, -4.2, 1.15, fill=CREAM) + circle(ex, -4.0, 0.55, fill=INK)
    sp += ellipse(-2.6, -2.2, 0.9, 0.55, fill=BLUSH, opacity=".7") + ellipse(2.6, -2.2, 0.9, 0.55, fill=BLUSH, opacity=".7")
    return g + at(sp, sx, sy, k_)


def deco_under(S, v=None):
    """Ce que la variante pose à plat sous les objets du guichet (avant la pile, la sonnette, le tampon)."""
    v = DECO if v is None else v
    return desk_pad(S) if v == "B" else ""


def deco_over(S, v=None):
    """Ce que la variante ajoute par-dessus le guichet et ses objets (avant le tapis) : cuit dans le fond."""
    v = DECO if v is None else v
    if v == "A":
        # (12 déc. 2026 : le bureau allégé : la loupe et le pot à crayons sont partis, le chat dort sous la lampe ; la
        # carte postale a laissé sa place à l'aimant du Tri)
        return ""
    if v == "B":
        return at(telephone(S), *SPOT_B) + at(form_holder(S), *FORMS)
    if v == "C":
        return at(bell_jar(S), *SPOT_B) + cobweb(S)
    return ""


# ------------------------------------------------------------------ assemblages
def back(S, sky=True):
    """Tout le fond fixe : la pièce, le guichet et ce qui est posé dessus, le tapis et ce qui porte le bouton. Le jeu le
    reçoit coupé en deux."""
    return room(S, sky) + desk(S) + deco_under(S) + desk_things(S) + deco_over(S) + belt(S) + button_mount(S)


def purchases(S, arm_drop=0.0, steam_on=True):
    """Tout ce que les achats ajoutent, en place (pour les planches) : plante de bureau, tasse et vapeur, bras de saisie ;
    le bouton rond est toujours là. (Le chat, lui, est le chat noir de l'horloge : acheté, on peut le caresser.)"""
    g = at(succulent(S), *SUCCULENT) + at(mug(S), *MUG)
    if steam_on:
        g += at(steam(S), MUG[0] - 3, MUG[1] - 25) + at(steam(S), MUG[0] + 4, MUG[1] - 27)
    claw = ARM_CLAW0 + ARM_DROP * arm_drop
    g += arm_housing(S) + at(arm_rod(S, claw - ARM_Y0 + 1), ARM_X, ARM_Y0 - 1) + at(arm_claw(S, arm_drop > 0.8), ARM_X, claw)
    return g


def scene(S, ghost=None, seams=True, light=0.0):
    """La scène entière pour une planche : fond, carré de soleil, horloge et chat, âme, guichet, suspension, tapis.
    `light` : force de la lumière de la suspension (elle est toujours allumée ; 0 : de jour, sans halo)."""
    g = room(S) + sun_patch(S) + clock(S) + cat(S)
    if ghost:
        g += ghost
    g += desk(S) + deco_under(S) + (group(desk_pool(S), opacity=N(light)) if light > 0 else "") + desk_things(S) + deco_over(S)
    if DECO == "C":
        g += at(wisp(S), *WISP)
    g += (group(lamp_glow(S), opacity=N(light)) if light > 0 else "") + lamp(S)
    return g + belt(S, seams) + button_mount(S) + at(button_art(S), BUTTON[0], BUTTON[1])
