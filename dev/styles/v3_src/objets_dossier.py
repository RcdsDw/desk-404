# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — les 15 objets de dossier (ids 100 à 114 du jeu).

Même convention que objets.py et objets_b.py : o_xxx(S) renvoie O(nom, émotion, svg, demi-largeur), et le nom est
EXACTEMENT le `item_name` du dossier (scripts/data/dossiers_data.gd). Ces objets sont un peu plus travaillés que
les objets ordinaires : chacun porte le détail de son histoire.

OBJETS_DOSSIER a la même forme que objets.OBJETS : [(émotion, [fonctions]), ...].
TOUS_DOSSIER est la même chose à plat, dans l'ordre des ids : [fonction, ...].
DOSSIERS associe chaque nom d'objet à (id du dossier, propriétaire, métier)."""
from kit import *
from objets import O, hl, BACK, STEEL, LEAF, LEAF_D, TERRA
from objets_b import BRASS, RUST, IRON, FELT, PINK, SNOW, PEARL, HOPE, flat, cord, beads, heart_d, capsule, trou, wedge

DOSSIERS = {
    "Montre à gousset arrêtée à 14h12": (100, "Arthur Pendelton", "horloger"),
    "Partition déchirée en quatre": (101, "Elena Rostova", "pianiste"),
    "Balle de tennis mâchouillée": (102, "Barnabé", "chien de quartier"),
    "Boussole fêlée": (103, "Octave Marlin", "marin"),
    "Cerf-volant": (104, "Léo", "vieux monsieur"),
    "Carnet de poèmes": (105, "Ines Valcourt", "poétesse"),
    "Lunette d'astronome": (106, "Hugo Sérieys", "astronome amateur"),
    "Arrosoir cabossé": (107, "Mireille Aubrac", "jardinière"),
    "Gant de boxe usé": (108, "Rosa « Marteau » Lenoir", "boxeuse"),
    "Dé à coudre": (109, "Adèle Fontanel", "couturière"),
    "Nez de clown": (110, "Gaspard Pimprenelle", "clown d'hôpital"),
    "Appareil photo à soufflet": (111, "Simone Achard", "photographe"),
    "Harmonica": (112, "Tobias « Biscotte » Marek", "musicien de rue"),
    "Bague de mariage": (113, "Mathis Quéré", "jeune marié"),
    "Lampe de poche": (114, "Anonyme", "veilleur de nuit"),
}

OLD_BRASS = mix(OCRE, WOOD_D, 0.22)       # laiton patiné
COPPER = "#cf9165"                        # cuivre
BLUED = mix(BLUE, SLATE, 0.6)             # acier bleui des aiguilles
TAPE = "#f1e2a6"                          # ruban adhésif jauni


# ============================================================ 100 · Arthur Pendelton, horloger
def o_montre_1412(S):
    """Savonnette ouverte (le couvercle la distingue de la montre ordinaire), aiguilles figées sur 14 h 12."""
    c = OLD_BRASS
    cx, cy = 12.0, -42.0
    chain = "M50 -92 C66 -88 65 -62 60 -42 C57 -26 63 -12 57 -4"
    g = beads(chain, c, 3.6, 8.2)
    lid_in = ellipse(-22, -84, 27.5, 22, rot=-32, fill=tint(c, 0.38), stroke=shade(c, 0.45), sw=1.6)
    lid_in += rot(text(-22, -80, "A.P.", 12, "Special Elite", fill=shade(c, 0.6), anchor="middle"), -32, -22, -84)
    g += vol(S, ell_d(-22, -84, 34, 28, -32), c, sw=3, dx=6, dy=5) + lid_in                             # le couvercle, gravé
    g += vol(S, capsule(-21, -66, -13, -58, 4.6), c, sw=2.2, dx=1.5, dy=1.5)                             # la charnière
    g += circle(47.5, -88, 8, stroke=INK, sw=6.6) + circle(47.5, -88, 8, stroke=c, sw=2.8)              # l'anneau
    g += vol(S, capsule(36.5, -73.5, 42, -80.5, 5.4), c, sw=2.4, dx=2, dy=2)                             # le remontoir
    g += vol(S, ell_d(cx, cy, 41, 41), c, sw=3, dx=7, dy=6)
    g += circle(cx, cy, 33, fill=CREAM, stroke=INK, sw=2.4)
    for i in range(12):
        a = math.radians(i * 30)
        r0 = 27 if i % 3 else 24
        g += line(cx + math.sin(a) * r0, cy - math.cos(a) * r0, cx + math.sin(a) * 30.2, cy - math.cos(a) * 30.2, stroke=INK, sw=1.6 if i % 3 else 2.8)
    g += circle(cx, cy + 17, 6.6, fill=tint(CREAM, 0.5), stroke=INK, sw=1.2) + line(cx, cy + 17, cx - 3.5, cy + 13, stroke=INK, sw=1.2)   # la trotteuse
    ha, ma = math.radians(66), math.radians(72)                                                          # 14 h 12
    g += line(cx, cy, cx + math.sin(ma) * 27, cy - math.cos(ma) * 27, stroke=BLUED, sw=2.2)
    g += line(cx, cy, cx + math.sin(ha) * 16.5, cy - math.cos(ha) * 16.5, stroke=BLUED, sw=4.4)
    g += circle(cx, cy, 3.2, fill=c, stroke=INK, sw=1.6)
    g += hl("M-14 -57 Q-8 -68 3 -71", 2.6, 0.8) + hl("M-44 -98 Q-36 -108 -24 -110", 2.4, 0.6)
    return O("Montre à gousset arrêtée à 14h12", "regret", at(g, -6, 0), 46)


# ============================================================ 101 · Elena Rostova, pianiste
def o_partition(S):
    """Quatre morceaux recollés au ruban adhésif, et il ne manque rien : la dernière note est là, tenue (point d'orgue),
    avant la double barre de fin. Dans la marge du bas, au crayon : « Penser à arroser le public. » (le ficus)."""
    paper = CREAM
    pencil = mix(INK, FELT, 0.5)                   # mine de plomb : gris violacé, jamais neutre
    rows = ((-104, ((-28, 2), (-18, 4), (-9, 1), (6, 3), (16, 5), (27, 2), (37, 0))),
            (-80, ((-29, 4), (-20, 2), (-8, 5), (4, 3), (14, 1), (24, 4), (36, 2))),
            (-50, ((-28, 1), (-17, 3), (-7, 5), (5, 2), (15, 4), (26, 3), (36, 1))),
            (-26, ((-29, 3), (-19, 5), (-7, 2), (3, 4), (19, 1), (26, 3))))
    staff = ""
    for r, (y0, notes) in enumerate(rows):
        last = r == len(rows) - 1
        for k in range(5):
            staff += line(-42, y0 + k * 3.2, 42, y0 + k * 3.2, stroke=INK, sw=0.9, opacity=".75")
        staff += path("M-39 %s c-4 -6 4 -10 3 -16 c-1 -5 -5 1 -3 7 c2 8 3 12 1 16 c-2 3 -5 1 -4 -2" % N(y0 + 8), stroke=INK, sw=1.3)   # la clé
        for x in ((-14, 9) if last else (-14, 9, 31)):
            staff += line(x + 5, y0, x + 5, y0 + 12.8, stroke=INK, sw=0.9, opacity=".75")
        for x, k in notes:
            y = y0 + k * 1.6 + 3.2
            staff += ellipse(x, y, 2.6, 1.9, rot=-20, fill=INK) + line(x + 2.3, y - 0.6, x + 2.3, y - 10.5, stroke=INK, sw=1.1)
        for (xa, ka), (xb, kb) in ((notes[1], notes[2]), (notes[4], notes[5])):
            staff += line(xa + 2.3, y0 + ka * 1.6 - 7.3, xb + 2.3, y0 + kb * 1.6 - 7.3, stroke=INK, sw=2.2, stroke_linecap="butt")
        if last:                                   # la dernière note, tenue, puis la double barre de fin
            y = y0 + 2 * 1.6 + 3.2
            staff += ellipse(34, y, 3.3, 2.3, rot=-20, fill=paper, stroke=INK, sw=1.3)
            staff += path("M29.6 %s Q34 %s 38.4 %s" % (N(y0 - 1.6), N(y0 - 7.4), N(y0 - 1.6)), stroke=INK, sw=1.2) + circle(34, y0 - 3.2, 0.9, fill=INK)
            staff += line(39.4, y0, 39.4, y0 + 12.8, stroke=INK, sw=0.9) + line(41.4, y0, 41.4, y0 + 12.8, stroke=INK, sw=2.2, stroke_linecap="butt")
    staff += line(-22, -112, 22, -112, stroke=INK, sw=1.6, opacity=".7")
    staff += rot(text(-41, -5.6, "Penser à arroser le public.", 7.2, "Caveat", fill=pencil), -2.2, -41, -5.6)
    vt = [(2, -118), (-2, -104), (3, -92), (-1, -78), (2, -66), (1, -60), (-2, -46), (3, -32), (-1, -18), (2, -2)]      # déchirure verticale
    hl_ = [(-48, -62), (-34, -58), (-20, -63), (-8, -59), (1, -60), (12, -63), (26, -58), (38, -62), (48, -59)]            # déchirure horizontale
    pieces = (
        (poly([(-48, -118)] + vt[:6] + hl_[:4][::-1]), "translate(-2.2 -1.4) rotate(-1.6 -24 -90)"),
        (poly(vt[:6][::-1] + [(48, -118)] + hl_[5:][::-1]), "translate(2.4 -1.8) rotate(1.4 24 -90)"),
        (poly(hl_[:5] + vt[6:] + [(-48, -2)]), "translate(-1.6 1.2) rotate(1.2 -24 -30)"),
        (poly(hl_[4:] + [(48, -2)] + vt[6:][::-1]), "translate(2.6 1.6) rotate(-1.8 24 -30)"),
    )
    g = ""
    for d, tr in pieces:
        g += vol(S, d, paper, sw=2.4, dx=4, dy=4, t=0.17, extra=staff, tr=tr)
    for x, y, w, a in ((1, -92, 26, 84), (-27, -60, 24, -8), (25, -61, 24, 10), (1, -28, 26, 96)):       # le ruban adhésif
        g += rot(rect(x - w / 2.0, y - 5, w, 10, r=1, fill=TAPE, fill_opacity=".8", stroke=INK, sw=1.2, stroke_opacity=".55"), a, x, y)
        g += rot(line(x - w / 2.0 + 3, y - 2.2, x + w / 2.0 - 3, y - 2.2, stroke=WHITE, sw=1.4, opacity=".7"), a, x, y)
    return O("Partition déchirée en quatre", "regret", at(rot(g, -5, 0, -60), 0, -4.6, s=0.95), 46)


# ============================================================ 102 · Barnabé, chien errant
def o_balle_machee(S):
    """La balle de Barnabé, à côté de la balle neuve (o_balle) : même rond, mêmes coutures blanches (on la reconnaît
    d'abord), mais jaune délavé et salie, tassée, pelée d'un côté, fendue le long d'une couture (le caoutchouc sombre
    dans la fente, du feutre effiloché sur les lèvres) et, sous la fente, un bout de feutre qui pend ; des trous de
    crocs épars (jamais deux points côte à côte : ça ferait des yeux), mouillée. Pas de poils tout autour (ça faisait
    microbe), rien qui dépasse en haut (ça faisait couronne ou queue de prune)."""
    c = "#d8d37f"                                  # jaune délavé (la balle neuve : #dfe391)
    seam_col = mix(WHITE, c, 0.22)
    cx, cy, rx, ry = 0.0, -43.0, 46.5, 42.0
    pts = []
    for a in range(-90, 270, 15):                  # tassée là où les crocs serrent (en haut à droite), posée (dessous aplati)
        u = math.cos(math.radians(a + 30))
        k = 1.0 - (0.06 * (u - 0.7) / 0.3 if u > 0.7 else 0.0)
        pts.append((cx + math.cos(math.radians(a)) * rx * k, min(cy + math.sin(math.radians(a)) * ry * k, -2.0)))
    body = blob(pts)
    ex = ellipse(-22, -22, 20, 12, fill=WOOD_D, opacity=".22", filter="url(#soft6)") + ellipse(14, -16, 14, 8, fill=WOOD_D, opacity=".16", filter="url(#soft6)")
    ex += ellipse(-8, -74, 12, 7, fill=WOOD_D, opacity=".1", filter="url(#soft6)")
    ex += path("M-43 -80 Q-5 -45 -42 -9", stroke=seam_col, sw=5.5)
    right = ((44, -82), (6, -45), (42, -7))
    ex += path("M44 -82 Q6 -45 42 -7", stroke=seam_col, sw=5.5)

    def q(t):                                      # point et normale de la couture droite
        (x0, y0), (x1, y1), (x2, y2) = right
        x = (1 - t) ** 2 * x0 + 2 * (1 - t) * t * x1 + t * t * x2
        y = (1 - t) ** 2 * y0 + 2 * (1 - t) * t * y1 + t * t * y2
        dx = 2 * (1 - t) * (x1 - x0) + 2 * t * (x2 - x1)
        dy = 2 * (1 - t) * (y1 - y0) + 2 * t * (y2 - y1)
        l = math.hypot(dx, dy) or 1.0
        return x, y, -dy / l, dx / l
    lips_a, lips_b = [], []
    jag = (0.0, 1.6, -0.8, 1.2, -1.0, 0.0)
    for i in range(6):                             # la fente : deux lèvres un peu déchiquetées de part et d'autre de la couture
        t = 0.22 + 0.52 * i / 5.0
        x, y, nx, ny = q(t)
        w = 7.5 * math.sin(math.pi * i / 5.0) ** 0.8
        lips_a.append((x + nx * (w + jag[i]), y + ny * (w + jag[i])))
        lips_b.append((x - nx * (w * 0.75 - jag[i] * 0.6), y - ny * (w * 0.75 - jag[i] * 0.6)))
    split = blob(lips_a + lips_b[-2:0:-1])
    ex += path(split, fill=mix(SLATE, INK, 0.2), stroke=INK, sw=1.6)
    ex += path(spline(lips_b[1:-1]), stroke=mix(FELT, SLATE, 0.15), sw=2.4, transform="translate(-1.8 -0.4)", opacity=".9")   # l'épaisseur du caoutchouc
    for i in (1, 2, 3, 4):                         # du feutre effiloché sur les lèvres
        x, y, nx, ny = q(0.22 + 0.52 * i / 5.0)
        ex += line(x + nx * 7.5, y + ny * 7.5, x + nx * 2.5 + 1.2, y + ny * 2.5 + 1.6, stroke=tint(c, 0.25), sw=1.4)
    for x, y, r in ((-30, -60, 2.6), (-12, -34, 2.2), (6, -72, 2.0)):                                    # bouloches de feutre
        ex += ellipse(x, y, r * 1.2, r, fill=tint(c, 0.22), stroke=shade(c, 0.22), sw=0.9)
    bald = blob([(-54, -64), (-42, -66), (-36, -57), (-38, -47), (-33, -38), (-36, -28), (-46, -22), (-58, -36)])   # pelée d'un côté
    ex += path(bald, fill=mix(c, SLATE, 0.24), stroke=shade(c, 0.3), sw=1.1)
    ex += path("M-41 -64 q3 1 4 4 M-37 -52 q3 0 4 3 M-35 -40 q3 1 3 4 M-38 -30 q3 -1 5 1", stroke=tint(c, 0.3), sw=1.2)   # feutre effiloché au bord
    for x, y, a in ((-24, -72, 35), (-36, -26, -15), (2, -22, 60), (24, -82, 80), (-6, -52, 10)):         # trous de crocs, épars
        ex += ellipse(x, y, 1.4, 2.7, rot=a, fill=shade(c, 0.6)) + path("M%s %s q1.8 1.5 3.2 0" % (N(x - 1), N(y + 2.4)), stroke=WHITE, sw=1, opacity=".55")
    g = vol(S, body, c, sw=3, dx=8, dy=7, extra=ex)
    flap = blob([(27, -31), (35, -32), (39, -22), (44, -12), (45, -4.5), (40, -2.8), (36, -5), (32, -3), (28, -6.5), (30, -14), (28, -22)])
    g += vol(S, flap, tint(c, 0.12), sw=2, dx=2, dy=2, t=0.2,                                                 # le bout de feutre qui pend
             extra=path("M29.5 -15 Q36 -12.5 43.5 -15", stroke=seam_col, sw=2.6) + path("M28 -27 Q34 -25 38 -21", stroke=shade(c, 0.3), sw=1.1, opacity=".6"))
    g += path("M30 -5 l-1.6 2 M34 -3.6 l-0.6 2.4 M38 -3.4 l0.8 2.2 M43 -4 l1.6 1.8", stroke=shade(c, 0.35), sw=1.1)   # effiloché au bout
    drool = tint(BLUE, 0.55)
    g += ellipse(-36, -3, 13, 2.8, fill=drool, stroke=INK, sw=1.3, opacity=".92") + ellipse(-40, -3.6, 5, 0.9, fill=WHITE, opacity=".8")
    g += path("M-27 -16 Q-32 -9 -30 -3 Q-28 0 -25 -2.6 Q-23 -8 -27 -16 Z", fill=drool, stroke=INK, sw=1.4, opacity=".95") + circle(-27.6, -6, 1.1, fill=WHITE)
    g += gloss(-20, -68, 8, 4.6, -35, 0.55) + gloss(-13, -27, 2, 1.3, -20, 0.6)                              # mouillée
    return O("Balle de tennis mâchouillée", "espoir", at(g, -3, 0), 46)


# ============================================================ 103 · Octave Marlin, marin
def o_boussole(S):
    """Boîtier de cuivre, rose des vents, aiguille intacte, vitre fêlée."""
    c = COPPER
    cx, cy = 0.0, -51.0
    g = circle(0, -109, 8.5, stroke=INK, sw=7) + circle(0, -109, 8.5, stroke=c, sw=3)
    g += vol(S, rr_d(-6.5, -105, 13, 12, 3), c, sw=2.6, dx=2, dy=2)
    ticks = ""
    for i in range(40):                                                                                  # quarante traversées
        a = math.radians(i * 9)
        ticks += line(cx + math.cos(a) * 42, cy + math.sin(a) * 42, cx + math.cos(a) * 46.5, cy + math.sin(a) * 46.5, stroke=shade(c, 0.5), sw=1.3, opacity=".75")
    g += vol(S, ell_d(cx, cy, 50, 50), c, sw=3, dx=8, dy=7, extra=ticks)
    g += circle(cx, cy, 39, fill=CREAM, stroke=INK, sw=2.4)
    star = []
    for i in range(16):
        a = math.radians(-90 + i * 22.5)
        rr = (23, 6, 13, 6)[i % 4]
        star.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    g += path(poly(star), fill=tint(BLUE, 0.5), stroke=INK, sw=1.2)
    g += circle(cx, cy, 26, stroke=INK, sw=1, opacity=".45")
    for ch, dx_, dy_, col in (("N", 0, -28, BRICK), ("E", 31, 3.4, INK), ("S", 0, 35, INK), ("O", -31, 3.4, INK)):
        g += text(cx + dx_, cy + dy_, ch, 9.5, "Special Elite", fill=col, anchor="middle")
    needle = path("M0 -24 L5 0 L-5 0 Z", fill=BRICK, stroke=INK, sw=1.5) + path("M0 24 L5 0 L-5 0 Z", fill=STEEL, stroke=INK, sw=1.5)
    g += at(needle, cx, cy, rot=34) + circle(cx, cy, 3, fill=BRASS, stroke=INK, sw=1.4)                  # l'aiguille têtue
    crack = "M-31 -76 L-16 -63 L-20 -51 L-4 -41 L-8 -29 L7 -19 L4 -13"
    g += path(crack, stroke=WHITE, sw=3.2, opacity=".7") + path(crack, stroke=INK, sw=1.5, opacity=".85")          # la fêlure
    g += path("M-16 -63 L-3 -68 M-4 -41 L11 -45 M-8 -29 L-20 -23", stroke=INK, sw=1.2, opacity=".7")
    g += hl("M-33 -68 Q-27 -82 -13 -87", 2.6, 0.7) + path("M-45 -66 A47 47 0 0 1 -22 -92", stroke=tint(c, 0.5), sw=2.6, opacity=".8")
    return O("Boussole fêlée", "fierté", g, 46)


# ============================================================ outils
def rod(x0, y0, x1, y1, r0, r1=None):
    """Baguette, pied, aiguille : barre aux bouts ronds dont la demi-épaisseur passe de r0 (en x0, y0) à r1, en chemin."""
    r1 = r0 if r1 is None else r1
    dx, dy = x1 - x0, y1 - y0
    l = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / l, dx / l
    return "M%s %s L%s %s A%s %s 0 0 0 %s %s L%s %s A%s %s 0 0 0 %s %s Z" % (
        N(x0 + nx * r0), N(y0 + ny * r0), N(x1 + nx * r1), N(y1 + ny * r1), N(r1), N(r1), N(x1 - nx * r1), N(y1 - ny * r1),
        N(x0 - nx * r0), N(y0 - ny * r0), N(r0), N(r0), N(x0 + nx * r0), N(y0 + ny * r0))


def scribble(x, y, w, col, sw=1.1, h=1.6, step=3.2):
    """Une ligne d'écriture à la main (vagues serrées), de longueur w."""
    d = "M%s %s" % (N(x), N(y))
    n = max(1, int(w / step))
    for i in range(n):
        d += " q%s %s %s 0" % (N(step / 2.0), N(-h * (1.6 if i % 3 == 1 else 1.0) * (1 if i % 2 else -0.6)), N(step))
    return path(d, stroke=col, sw=sw)


# ============================================================ 104 · Léo, vieux monsieur (neuf ans)
def o_cerf_volant(S):
    """Un sac de courses tendu sur deux baguettes de cuisine dépareillées (une laquée, une en bois), croisées derrière la
    toile et scotchées aux pointes : le plastique laisse deviner la croix, et on lit encore « sac réutilisable » en grosses
    lettres. Une longue queue de ficelle nouée, et le fil qui file vers sa bobine."""
    bag = CREAM
    print_c = LEAF_D
    T, Lf, R, B = (0, -118), (-41, -88), (41, -88), (0, -28)
    cxy = (0, -84)                                                                 # vers où les bords tendus se creusent

    def ctrl(a, b, k=0.13):
        mx, my = (a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0
        return mx + (cxy[0] - mx) * k, my + (cxy[1] - my) * k
    sail = "M%s %s" % (N(T[0]), N(T[1]))
    for a, b in ((T, R), (R, B), (B, Lf), (Lf, T)):
        sail += " Q%s %s %s %s" % (N(ctrl(a, b)[0]), N(ctrl(a, b)[1]), N(b[0]), N(b[1]))
    sail += " Z"
    wood_d = rod(0, -123, 0, -23, 1.8, 2.8)                                                                   # baguette en bois
    lac_d = rod(-46, -88, 46, -88, 2.9, 1.8)                                                                  # baguette laquée
    kite = vol(S, wood_d, WOOD, sw=1.8, dx=1, dy=1)                                                           # derrière la toile
    kite += vol(S, lac_d, BRICK, sw=1.8, dx=1, dy=1, extra=rect(-46, -92, 5, 8, fill=OCRE) + rect(-39, -92, 2, 8, fill=OCRE))
    ex = path(wood_d, fill=shade(WOOD, 0.25), opacity=".3") + path(lac_d, fill=BRICK, opacity=".24")         # vues au travers
    ex += path("M-30 -90 Q-14 -96 -3 -116 M7 -112 Q14 -100 31 -92", stroke=shade(bag, 0.3), sw=1.3, opacity=".5")   # froissé
    ex += path("M-26 -80 Q-12 -66 -4 -38 M22 -80 Q12 -60 6 -36", stroke=shade(bag, 0.25), sw=1.2, opacity=".45")
    ex += text(0, -93, "SAC", 17, "Patrick Hand", fill=print_c, anchor="middle")                             # les grosses lettres
    ex += text(0, -74.5, "réutilisable", 10, "Patrick Hand", fill=print_c, anchor="middle")
    ex += path("M0 -50 c-6 0 -8 -5 -6 -9 c4 0 7 3 6 9 Z M0 -50 c6 0 8 -5 6 -9 c-4 0 -7 3 -6 9 Z", fill=print_c, opacity=".85")
    ex += hl("M-28 -92 Q-18 -98 -8 -110", 2.4, 0.6) + hl("M-24 -78 Q-16 -66 -11 -52", 2, 0.45)
    kite += vol(S, sail, bag, sw=2.8, dx=5, dy=4, t=0.18, extra=ex)
    for x, y, a in ((0, -117, 0), (40, -88, 90), (0, -30, 0), (-40, -88, 90)):                                # le scotch aux pointes
        kite += rot(rect(x - 5, y - 3.2, 10, 6.4, r=1, fill=TAPE, fill_opacity=".9", stroke=INK, sw=1.1, stroke_opacity=".6"), a, x, y)
    kite += circle(0, -88, 2.4, fill=shade(WOOD, 0.2), stroke=INK, sw=1.2)                                   # le nœud du fil
    ang = 9.0
    kx, ky = rot_pt((0, -88), ang, (0, -28))
    g = path("M%s %s Q%s %s -38 -12" % (N(kx), N(ky), N(kx - 36), N(ky + 26)), stroke=INK, sw=1.3)           # le fil, vers la bobine
    tail = [(0, -28), (5, -17), (16, -11), (28, -16), (40, -10), (52, -14), (60, -9)]                         # la longue queue
    g += path(spline(tail), stroke=INK, sw=1.6)
    g += rot(kite, ang, 0, -28)
    for (x, y), col, a in ((tail[1], OCRE, 30), (tail[3], BLUE, -10), (tail[5], BRICK, 14)):                    # ses nœuds de couleur
        g += at(bow(0, 0, 0.36, col, 1.8), x, y, rot=a)
    spool = vol(S, rr_d(-52, -15, 18, 12, 3), tint(OCRE, 0.6), sw=2, dx=1.5, dy=1.5,
                extra="".join(line(x, -15, x - 2, -3, stroke=shade(OCRE, 0.3), sw=1, opacity=".6") for x in (-48, -44, -40, -36)))
    spool += vol(S, ell_d(-53, -9, 3, 8.5), WOOD, sw=2, dx=1, dy=1) + vol(S, ell_d(-33, -9, 3, 8.5), WOOD, sw=2, dx=1, dy=1)
    g += spool
    return O("Cerf-volant", "joie", at(g, 1, 0), 44)


# ============================================================ 105 · Ines Valcourt, poétesse
def o_carnet(S):
    """Carnet ouvert, couverture souple : des vers à la main, en strophes, une rature, des tickets de métro glissés entre
    les pages qui dépassent de partout, un coin corné, le signet qui pend. Sur la page de droite, le dernier vers, trop
    long, déborde dans la marge, et au-dessus, au crayon, les treize pieds comptés."""
    cover, page = "#d9a75e", CREAM
    ink = mix(BLUE, INK, 0.5)
    pencil = mix(INK, FELT, 0.5)
    g = ""
    for x, y, a in ((-31, -96, -10), (-14, -99, 5), (26, -99, 12), (53, -50, 78)):                       # tickets glissés entre les pages
        tk = vol(S, rr_d(-5.5, -11, 11, 22, 1.5), tint(OCRE, 0.6), sw=1.8, dx=1.5, dy=1.5, t=0.15,
                 extra=rect(1.6, -12, 2.6, 24, fill=WOOD_D, opacity=".85") + line(-3.5, -7, -0.5, -7, stroke=INK, sw=0.9, opacity=".6"))
        g += at(tk, x, y, rot=a)
    shell = ("M0 -78 C-16 -88 -40 -88 -60 -80 L-60 -18 C-40 -26 -16 -24 0 -12 "
             "C16 -24 40 -26 60 -18 L60 -80 C40 -88 16 -88 0 -78 Z")
    g += vol(S, shell, cover, sw=2.8, dx=4, dy=3)                                                          # la couverture souple
    for sg in (-1, 1):                                                                                      # l'épaisseur des pages
        g += path("M0 -76 C%s -86 %s -86 %s -80 L%s -24 C%s -30 %s -28 0 -17 Z" % (N(sg * 16), N(sg * 38), N(sg * 56), N(sg * 56), N(sg * 38), N(sg * 16)),
                  fill=shade(page, 0.1), stroke=INK, sw=1.6)
    lp = "M-1 -80 C-14 -90 -36 -92 -54 -84 L-54 -28 C-36 -36 -14 -34 -1 -22 Z"
    rp = "M1 -80 C14 -90 36 -92 54 -84 L54 -28 C36 -36 14 -34 1 -22 Z"
    left = "".join(scribble(-48, y, w, ink) for y, w in ((-76, 30), (-69, 24), (-62, 32), (-55, 20), (-44, 28), (-37, 34), (-30, 22)))
    left += path("M-48 -54.6 l3 -3.4 l3 3.4 l3 -3.4 l3 3.4 l3 -3.4 l3 3.4", stroke=ink, sw=1.2)              # une rature
    right = "".join(scribble(6, y, w, ink) for y, w in ((-74, 26), (-67, 32), (-60, 22), (-53, 28)))
    right += scribble(6, -38, 46, ink) + "".join(line(7 + i * 3.1, -45, 7 + i * 3.1, -42.4, stroke=pencil, sw=0.9) for i in range(13))
    g += vol(S, lp, page, sw=2.2, dx=3, dy=2, t=0.12, extra=left)
    g += vol(S, rp, page, sw=2.2, dx=3, dy=2, t=0.12, extra=right)
    g += path("M44 -87.4 L55.4 -84.6 L55.4 -76 L54 -76 Z", fill=shade(page, 0.1))                          # le coin corné
    g += path("M44 -87.4 L54 -76 L46.1 -77 Z", fill=tint(page, 0.2), stroke=INK, sw=1.6, stroke_linejoin="round")
    g += path("M0 -79 L0 -21", stroke=shade(page, 0.35), sw=1.6, opacity=".8")                            # le creux de la reliure
    g += vol(S, "M-3 -20 L-6 -2 L-2.5 -5 L1 0 L3 -20 Z", BRICK, sw=1.8, dx=1.5, dy=1.5)                     # le signet
    g += hl("M-50 -78 Q-40 -84 -28 -85", 2, 0.5)
    return O("Carnet de poèmes", "regret", at(g, -2, -1), 60)


# ============================================================ 106 · Hugo Sérieys, astronome amateur
def o_lunette(S):
    """Lunette de laiton sur un petit trépied de bois, pointée vers le haut à droite, pare-buée, chercheur, oculaire ;
    une étoile en vue."""
    br = OCRE
    g = ""
    g += vol(S, rod(2, -60, 8, -12, 3.2, 2.4), shade(WOOD, 0.25), sw=2.2, dx=1, dy=1)                      # le pied du fond
    for x1 in (-36, 36):
        g += vol(S, rod(x1 * 0.08, -60, x1, -3, 3.6, 2.8), WOOD, sw=2.4, dx=1.5, dy=1.5)
        g += vol(S, ell_d(x1, -3.5, 4.5, 3), br, sw=1.8, dx=1, dy=1)                                         # sabots de laiton
    g += vol(S, ell_d(0, -61, 10, 5), br, sw=2.4, dx=2, dy=1.5)                                             # la tête du trépied
    g += vol(S, rr_d(-3.5, -78, 7, 18, 2), br, sw=2.2, dx=1.5, dy=1)                                        # le pivot
    tube = vol(S, rr_d(-56, -5.5, 14, 11, 2.5), br, sw=2.2, dx=1.5, dy=1.5)                                 # porte-oculaire
    tube += vol(S, rr_d(-64, -6.5, 9, 13, 2.5), shade(br, 0.3), sw=2.2, dx=1.5, dy=1.5)                     # oculaire
    tube += circle(-48, 8.5, 3.6, fill=br, stroke=INK, sw=1.6)                                               # molette de mise au point
    bands = "".join(rect(x, -12, 3.5, 24, fill=shade(br, 0.3)) for x in (-30, 8))
    tube += vol(S, rr_d(-44, -9, 78, 18, 4), br, sw=2.8, dx=4, dy=3, extra=bands + hl("M-38 -4.5 L26 -4.5", 2.4, 0.7))
    tube += vol(S, rr_d(32, -12.5, 20, 25, 3.5), shade(br, 0.12), sw=2.8, dx=3, dy=3)                      # pare-buée
    tube += ellipse(52, 0, 4, 11, fill=tint(BLUE, 0.45), stroke=INK, sw=2.2) + ellipse(51.5, -3.5, 1.4, 4, fill=WHITE, opacity=".85")
    tube += vol(S, rr_d(-26, -21, 32, 7, 2.5), shade(br, 0.1), sw=2, dx=1.5, dy=1)                          # le chercheur
    tube += line(-18, -14, -18, -9, stroke=INK, sw=2.2) + line(-2, -14, -2, -9, stroke=INK, sw=2.2)
    tube += vol(S, rr_d(-14, -10.5, 9, 21, 2), shade(br, 0.25), sw=2.2, dx=1, dy=1)                         # le collier
    g += at(tube, 0, -80, rot=-27)
    g += sparkle(46, -118, 6.5, tint(OCRE, 0.2)) + sparkle(58, -100, 3.5, tint(OCRE, 0.3))
    return O("Lunette d'astronome", "espoir", g, 42)


# ============================================================ 107 · Mireille Aubrac, jardinière
def o_arrosoir(S):
    """Arrosoir en tôle, de profil : un corps trapu, l'anse en arceau qui part du dessus et redescend sur le dos, un très
    long bec et sa pomme percée (en cuivre). Cabossé : une grosse bosse en forme de talon sur le flanc (celle de la
    cerise) et deux petites. Il goutte un peu."""
    zinc = mix(STEEL, TEAL, 0.28)
    handle = "M-10 -54 C-14 -86 -54 -88 -57 -60 C-58 -48 -55 -40 -51 -35"                                     # l'anse, sur le dos
    g = path(handle, stroke=INK, sw=9.6) + path(handle, stroke=zinc, sw=4.6)
    g += hl("M-48 -70 C-42 -80 -30 -82 -20 -78", 1.6, 0.6)
    g += vol(S, rod(8, -14, 42, -66, 7.2, 4.6), zinc, sw=2.6, dx=2, dy=2,
             extra=hl("M12 -24 L36 -62", 1.8, 0.55))                                                          # le long bec
    rose = vol(S, ell_d(0, 0, 8.5, 13.5), COPPER, sw=2.4, dx=2, dy=2)
    rose += "".join(circle(x, y, 1.05, fill=shade(COPPER, 0.55)) for x, y in ((0, -8), (-3.4, -3.6), (3.4, -3.6), (0, 0), (-3.4, 4), (3.4, 4), (0, 8.2)))
    g += vol(S, rod(40.5, -63.5, 45.5, -71, 5.4, 4.4), COPPER, sw=2.2, dx=1, dy=1)
    g += at(rose, 48.5, -75, rot=-56)
    body = blob([(-50, -50), (-30, -55), (-4, -55), (12, -51), (16, -30), (17, -8), (11, -1), (-45, -1), (-52, -8), (-53, -30)])
    heel = blob([(-36, -42), (-24, -44), (-18, -38), (-19, -26), (-25, -18), (-33, -18), (-38, -25), (-39, -35)])   # le talon
    ex = path(heel, fill=shade(zinc, 0.4), opacity=".55", filter="url(#soft1)")
    ex += path("M-19 -35 Q-18 -24 -25 -19 Q-31 -16 -36 -21", stroke=WHITE, sw=1.9, opacity=".65")                # le bord éclairé du creux
    ex += path("M-38 -34 Q-36 -43 -26 -44", stroke=shade(zinc, 0.5), sw=1.5, opacity=".7")
    ex += ellipse(4, -38, 4.5, 6, rot=20, fill=shade(zinc, 0.32), opacity=".55", filter="url(#soft1)") + path("M7 -42 Q9 -37 5 -32", stroke=WHITE, sw=1.3, opacity=".55")
    ex += ellipse(-44, -14, 4, 4.6, fill=shade(zinc, 0.32), opacity=".5", filter="url(#soft1)") + path("M-41 -17 Q-40 -12 -43 -10", stroke=WHITE, sw=1.2, opacity=".5")
    ex += line(-53, -46, 15, -45, stroke=shade(zinc, 0.35), sw=1.6, opacity=".6") + line(-53, -10, 17, -10, stroke=shade(zinc, 0.35), sw=1.6, opacity=".6")
    ex += hl("M-46 -42 L-46 -16", 3, 0.55)
    g += vol(S, body, zinc, sw=3, dx=6, dy=4, extra=ex)
    g += vol(S, ell_d(-4, -56, 14, 4), tint(zinc, 0.2), sw=2.4, dx=1.5, dy=1) + ellipse(-4, -55.6, 10, 2.2, fill=mix(SLATE, zinc, 0.35))   # le goulot
    drop = tint(BLUE, 0.4)
    for x, y, s in ((57, -60, 1.0), (61, -46, 0.85), (54, -36, 0.7)):                                          # il goutte
        g += path("M%s %s q%s %s 0 %s q%s %s 0 %s Z" % (N(x), N(y - 5 * s), N(3.6 * s), N(5 * s), N(8 * s), N(-3.6 * s), N(-3 * s), N(-8 * s)),
                  fill=drop, stroke=INK, sw=1.2)
    return O("Arrosoir cabossé", "joie", at(g, 1, 0), 48)


# ============================================================ 108 · Rosa « Marteau » Lenoir, boxeuse
def o_gant_boxe(S):
    """Le gant gauche : cuir rouge passé, rembourré, aplati à la jointure, le pouce collé, lacé au poignet, une lanière
    sombre ; des éraflures plus claires, une couture qui lâche un peu. Une étiquette « G »."""
    red = mix(BRICK, "#b5544c", 0.35)
    fist = blob([(-26, -50), (-33, -76), (-26, -106), (-2, -121), (26, -116), (42, -96), (44, -68), (34, -50), (6, -44)])
    ex = path("M-4 -118 Q22 -118 36 -100", stroke=tint(red, 0.4), sw=7, opacity=".6", filter="url(#soft1)")      # la jointure aplatie, usée
    ex += path("M-22 -96 Q-14 -112 4 -116", stroke=WHITE, sw=3.2, opacity=".55")
    ex += "".join(path(d, stroke=tint(red, 0.45), sw=1.5, opacity=".8") for d in ("M14 -104 l6 -2", "M24 -92 l5 3", "M8 -90 l4 1", "M30 -78 l3 4"))
    ex += path("M-24 -80 Q4 -66 40 -76", stroke=shade(red, 0.4), sw=1.4, stroke_dasharray="3 3", opacity=".8")   # la couture
    ex += path("M0 -113 l4 4 l-2 5 M13 -111 l-3 6 l4 3 M-10 -107 l3 4", stroke=shade(red, 0.38), sw=1.1, opacity=".75")   # le cuir craquelé
    g = vol(S, fist, red, sw=3, dx=7, dy=6, extra=ex)
    g += ellipse(41.5, -74, 3, 6.4, rot=12, fill=tint(OCRE, 0.65), stroke=INK, sw=1.5)                         # la couture qui bâille
    g += path("M40 -80 q2 2 1 4 M40 -73 q3 1 2 4 M41 -67 q2 -1 1 -3", stroke=shade(OCRE, 0.15), sw=1, opacity=".8")
    g += path("M37 -79 l7 -1 M36.5 -69 l7 1", stroke=INK, sw=1.3)
    thumb = blob([(-30, -50), (-42, -60), (-46, -78), (-40, -94), (-30, -96), (-26, -80), (-22, -62)])
    g += vol(S, thumb, red, sw=2.8, dx=4, dy=4, extra=path("M-40 -88 Q-38 -72 -32 -60", stroke=WHITE, sw=2, opacity=".4"))
    g += path("M-31 -95 Q-25 -100 -20 -96", stroke=INK, sw=2.2)                                                 # attache du pouce
    lace = "".join(line(-8, y, 8, y + 6, stroke=CREAM, sw=1.8) + line(8, y, -8, y + 6, stroke=CREAM, sw=1.8) for y in (-34, -24, -14))
    cuff = vol(S, rr_d(-26, -50, 52, 49, 6), red, sw=3, dx=5, dy=4,
               extra=rect(-10, -50, 20, 50, fill=shade(red, 0.35)) + lace + "".join(circle(sg * 9, y, 1.3, fill=OCRE) for sg in (-1, 1) for y in (-34, -24, -14, -8)))
    g += cuff
    g += vol(S, rr_d(-28, -48, 56, 9, 3), mix(SLATE, INK, 0.1), sw=2.4, dx=2, dy=1.5)                          # la lanière
    g += vol(S, rr_d(12, -30, 11, 11, 2), CREAM, sw=1.6, dx=1, dy=1) + text(17.5, -21.5, "G", 8.5, "Special Elite", fill=INK, anchor="middle")
    g += hl("M-22 -44 L-22 -6", 2.2, 0.4)
    return O("Gant de boxe usé", "fierté", at(g, 1, 0), 40)


# ============================================================ 109 · Adèle Fontanel, couturière
def o_de_coudre(S):
    """Dé à coudre en argent terni, piqué de petits trous en quinconce, bord roulé gravé ; une aiguille enfilée de fil
    rouge appuyée contre lui, le fil qui serpente au pied. « Sur le tapis, c'est le plus petit de tous » : dessiné aux
    trois quarts de la taille des autres (K), avec des traits de même épaisseur qu'eux (largeurs divisées par K)."""
    K = 0.74
    sil = mix(STEEL, OCRE, 0.16)
    body = "M-28 -16 L-22.5 -84 Q-21 -104 0 -106 Q21 -104 22.5 -84 L28 -16 Z"
    pits = ""
    for r in range(10):
        y = -92 + r * 7.6
        half = 21 + (y + 92) / 76.0 * 6.0
        off = 3.5 if r % 2 else 0.0
        x = -half + 3 + off
        while x <= half - 2.5:
            k = 1.0 - (abs(x) / half) ** 2
            pits += ellipse(x, y, 2.1 * max(0.35, k) ** 0.5, 2.0, fill=shade(sil, 0.5), opacity=N(0.55 + 0.35 * k))
            pits += path("M%s %s q1.4 1.2 2.6 0" % (N(x - 1.1), N(y + 1.8)), stroke=WHITE, sw=0.8 / K, opacity=N(0.5 * k))
            x += 7.0
    for x, y in ((-8, -100), (0, -102), (8, -100), (-4, -96), (4, -96)):
        pits += circle(x, y, 1.5, fill=shade(sil, 0.5), opacity=".7")
    pits += hl("M-15 -88 L-19 -26", 3 / K, 0.5)
    g = vol(S, rod(48, -3, 40, -108, 1.6, 2.4), STEEL, sw=1.6 / K, dx=0.6, dy=0.6)                          # l'aiguille
    g += ellipse(40.6, -101, 0.9, 3.4, rot=-4, fill=WHITE, stroke=INK, sw=0.8 / K)
    g += vol(S, body, sil, sw=3 / K, dx=6, dy=4, extra=pits)
    rim = "".join(path("M%s -12 q2.5 -3.5 5 0" % N(x), stroke=shade(sil, 0.45), sw=1.2 / K) for x in range(-28, 26, 5))
    g += vol(S, rr_d(-31, -20, 62, 18, 7), tint(sil, 0.1), sw=2.8 / K, dx=3, dy=3, extra=rim)
    thread = "M40.6 -101 C30 -112 22 -116 18 -110 M40.6 -101 C60 -84 62 -54 54 -40 C46 -26 60 -14 40 -5 C24 2 -24 -1 -46 -5"
    g += path(thread, stroke=INK, sw=3.6 / K) + path(thread, stroke=BRICK, sw=1.6 / K)
    return O("Dé à coudre", "fierté", at(g, -4, -1.2, s=K), 30)


# ============================================================ 110 · Gaspard Pimprenelle, clown d'hôpital
def o_nez(S):
    """Nez de clown en mousse rouge, un peu fêlé, parfaitement sérieux ; son élastique fin traîne à côté de lui en
    boucle lâche (un anneau tout autour faisait planète)."""
    red = mix(BRICK, "#cf4f48", 0.35)
    cord = mix(SLATE, INK, 0.15)
    loop = "M12 -18 C30 -30 50 -30 58 -20 C64 -11 56 -3 42 -3.6 C30 -4 14 -6 0 -7"
    g = path(loop, stroke=INK, sw=3.8) + path(loop, stroke=cord, sw=1.5)                                      # l'élastique, qui traîne
    g += circle(57.4, -21, 2, fill=cord, stroke=INK, sw=1.1)                                                  # son nœud
    cx, cy = -10.0, -39.0
    pores = "".join(circle(cx + x, cy + y, 0.9, fill=shade(red, 0.35), opacity=".6") for x, y in (
        (-18, -18), (-8, -24), (6, -20), (18, -12), (-24, -2), (-12, -4), (2, -8), (14, 2), (24, 12), (-20, 16), (-4, 12), (8, 20), (-28, -16)))
    pores += ellipse(cx - 14, cy - 18, 14, 9, rot=-35, fill=WHITE, opacity=".35", filter="url(#soft3)")
    crack = path("M%s %s l4 8 l-3 6 l5 6" % (N(cx + 20), N(cy - 26)), stroke=shade(red, 0.55), sw=1.6) + path("M%s %s l4 7" % (N(cx + 21), N(cy - 25)), stroke=WHITE, sw=1, opacity=".5")
    g += vol(S, ell_d(cx, cy, 37, 37), red, sw=3, dx=8, dy=7, extra=pores + crack)
    g += gloss(cx - 14, cy - 20, 7, 4, -35, 0.7) + gloss(cx - 6, cy - 25, 2, 1.4, -35, 0.6)
    return O("Nez de clown", "joie", at(g, -2, 0), 44)


# ============================================================ 111 · Simone Achard, photographe
def o_appareil(S):
    """Appareil à soufflet : boîtier de bois à coins de laiton et poignée de cuir, soufflet de cuir en accordéon, objectif
    de laiton ; petit viseur à cadre sur le dessus ; dans la fenêtre du compteur, le chiffre 1 (il reste une vue)."""
    wood, leather = WOOD, mix(INK, WOOD_D, 0.32)                                                              # cuir sombre
    g = vol(S, rr_d(-60, -16, 116, 10, 3), WOOD_D, sw=2.4, dx=2, dy=2)                                       # le rail
    g += vol(S, rr_d(-62, -10, 8, 9, 2), shade(WOOD_D, 0.2), sw=2, dx=1, dy=1) + vol(S, rr_d(50, -10, 8, 9, 2), shade(WOOD_D, 0.2), sw=2, dx=1, dy=1)
    folds = ""
    xs = [-18 + i * 5.2 for i in range(8)]
    for i, x in enumerate(xs):
        t = (x + 18) / 40.0
        h = 34 - 12 * t
        folds += line(x, -56 - h, x, -56 + h, stroke=shade(leather, 0.45) if i % 2 else tint(leather, 0.3), sw=2.2 if i % 2 else 1.6, opacity=".9")
    bel = "M-20 -92 L22 -78 L22 -34 L-20 -20 Z"
    g += vol(S, bel, leather, sw=2.6, dx=3, dy=2, extra=folds)
    g += path("M-20 -92 L22 -78 M-20 -20 L22 -34", stroke=INK, sw=2.4)
    box = vol(S, rr_d(-58, -100, 40, 86, 5), wood, sw=3, dx=5, dy=4,
              extra=line(-48, -100, -48, -14, stroke=shade(wood, 0.3), sw=1.4, opacity=".6") + line(-30, -100, -30, -14, stroke=shade(wood, 0.3), sw=1.4, opacity=".5"))
    for x, y in ((-58, -100), (-18, -100), (-58, -14), (-18, -14)):                                             # coins de laiton
        box += path("M%s %s l%s 0 l0 %s" % (N(x + (7 if x < -30 else -7)), N(y), N(-7 if x < -30 else 7), N(7 if y < -50 else -7)), stroke=OCRE, sw=3.4, stroke_linecap="butt")
    box += vol(S, rr_d(-49, -110, 22, 8, 3.5), mix(WOOD_D, INK, 0.25), sw=2, dx=1, dy=1)                     # la poignée
    box += circle(-38, -40, 5.6, fill=mix(BRICK, INK, 0.35), stroke=INK, sw=1.8) + text(-38, -36.6, "1", 9, "Special Elite", fill=tint(OCRE, 0.4), anchor="middle")
    box += circle(-26, -88, 3, fill=OCRE, stroke=INK, sw=1.4)                                                 # le déclencheur
    g += box
    g += vol(S, rr_d(20, -86, 10, 60, 3), wood, sw=2.6, dx=2, dy=2)                                          # la planchette avant
    g += vol(S, rr_d(30, -70, 12, 28, 3), OCRE, sw=2.6, dx=2, dy=2)                                          # l'objectif
    g += vol(S, ell_d(44, -56, 7, 15), shade(OCRE, 0.15), sw=2.6, dx=2, dy=2)
    g += ellipse(45, -56, 4.6, 11, fill=tint(BLUE, 0.4), stroke=INK, sw=1.8) + ellipse(44, -60, 1.6, 4.2, fill=WHITE, opacity=".85")
    g += path("M22 -86 L22 -98 L34 -98 L34 -86", stroke=INK, sw=4.4) + path("M22 -86 L22 -98 L34 -98 L34 -86", stroke=OCRE, sw=1.8)   # le viseur
    g += hl("M-52 -90 L-52 -26", 2.6, 0.5)
    return O("Appareil photo à soufflet", "regret", at(g, 2, 0), 58)


# ============================================================ 112 · Tobias « Biscotte » Marek, musicien de rue
def o_harmonica(S):
    """Harmonica de profil trois-quarts : deux plaques chromées, le peigne de bois et sa rangée de dix trous carrés,
    numérotés ; deux notes qui s'échappent (fausses, mais avec conviction)."""
    chrome, comb = STEEL, WOOD
    h = ""
    top = "M-52 -46 L46 -46 L58 -58 L-40 -58 Z"
    h += vol(S, top, tint(chrome, 0.15), sw=2.6, dx=3, dy=2,
             extra=path("M-36 -53 L40 -53", stroke=WHITE, sw=2, opacity=".7") + text(4, -49.4, "BISCOTTE", 5.6, "Special Elite", fill=shade(chrome, 0.5), anchor="middle"))
    holes = "".join(rect(-45 + i * 9.2, -38.5, 6, 6, r=1, fill=mix(SLATE, INK, 0.3)) for i in range(10))
    h += vol(S, rr_d(-52, -41, 98, 12, 2), comb, sw=2.4, dx=2, dy=1.5, extra=holes)
    nums = "".join(text(-42 + i * 9.2, -42.2, str(i + 1), 4.2, "Patrick Hand", fill=shade(chrome, 0.55), anchor="middle") for i in range(10))
    h += vol(S, rr_d(-54, -47, 102, 6.5, 2), chrome, sw=2.4, dx=2, dy=1.5, extra=hl("M-48 -45 L40 -45", 1.6, 0.8))
    h += vol(S, rr_d(-54, -29.5, 102, 6.5, 2), chrome, sw=2.4, dx=2, dy=1.5, extra=hl("M-48 -27.6 L40 -27.6", 1.6, 0.7))
    h += nums
    h += vol(S, "M48 -47 L58 -58 L58 -40 L48 -29 Z", shade(chrome, 0.2), sw=2.4, dx=1.5, dy=1.5)              # le bout
    g = rot(h, -8, 0, -40)
    g += note(-26, -84, 1.0, shade(TEAL, 0.25)) + note(10, -100, 0.85, shade(TEAL, 0.25))
    return O("Harmonica", "joie", at(g, 0, 13.5), 56)


# ============================================================ 113 · Mathis Quéré, jeune marié
def o_bague(S):
    """Alliance d'or toute simple, debout sur la tranche, vue un peu de biais : on voit le dedans de l'anneau, et la
    gravure (une date, « Sois bref. »). Un confetti tombé du mariage, une étincelle."""
    gold = OCRE
    cx, cy = 0.0, -50.0
    g = ""
    inner_back = ring_d(cx, cy, 36, 43, 28, 35)
    g += path(blob(arc_pts(cx + 3, cy, 28.5, 35.5, 200, 340, 10) + arc_pts(cx + 3, cy, 22, 29, 340, 200, 10)[1:-1]), fill=shade(gold, 0.35))
    g += rot(text(cx + 3, cy - 24, "Sois bref.", 5.4, "Caveat", fill=shade(gold, 0.6), anchor="middle"), 0, cx, cy)
    band = vol(S, inner_back, gold, sw=3, dx=5, dy=5, extra=path("M-30 -66 A36 43 0 0 1 -6 -92", stroke=WHITE, sw=3.4, opacity=".75")
               + path("M28 -30 A36 43 0 0 1 8 -9", stroke=shade(gold, 0.4), sw=2.4, opacity=".6"))
    g += band
    g += path("M-24 -40 A28 35 0 0 0 -12 -19", stroke=tint(gold, 0.5), sw=2, opacity=".8")
    g += sparkle(30, -88, 7, tint(OCRE, 0.35)) + sparkle(40, -76, 3.4, tint(OCRE, 0.45))
    for x, y, col, a in ((-44, -4, PINK, 20), (36, -4, BLUE, -15), (50, -10, OCRE, 40)):                       # confettis
        g += at(rect(-3.2, -2.2, 6.4, 4.4, r=1, fill=col, stroke=INK, sw=1.1), x, y, rot=a)
    return O("Bague de mariage", "espoir", g, 40)


# ============================================================ 114 · Anonyme, veilleur de nuit
def o_lampe(S):
    """Lampe de poche de veilleur, un modèle simple : tube de métal peint, un peu éraflé, plus large du côté du verre ;
    le bouton à glissière brille plus que le reste, et autour, la peinture est usée par le pouce. Posée sur le flanc,
    allumée : un faisceau jaune doux et sa tache de lumière au sol."""
    paint, chrome = mix(BLUE, SLATE, 0.42), STEEL
    lamp = vol(S, rr_d(-58, -9.5, 8, 19, 3), shade(chrome, 0.1), sw=2.4, dx=1.5, dy=1.5)                      # le culot
    worn = path(blob([(-15, -12), (3, -13), (10, -9), (8, -3), (-5, -2), (-15, -5)]), fill=tint(chrome, 0.15), opacity=".95")   # usée par le pouce
    grip = "".join(line(x, -12, x, 12, stroke=shade(paint, 0.4), sw=1.8, opacity=".8") for x in (-46, -42, -38))
    scratches = path("M-31 5 l7 -2 M-22 8.5 l5 -1.2 M-33 -3 l4 -1.4 M18 6 l5 -2", stroke=tint(chrome, 0.35), sw=1.1, opacity=".85")
    lamp += vol(S, rr_d(-51, -11.5, 64, 23, 4), paint, sw=2.8, dx=3, dy=3, extra=grip + worn + scratches + hl("M-48 -7 L10 -7", 2.2, 0.45))
    lamp += vol(S, rr_d(-8, -16.5, 12, 7, 2.5), tint(OCRE, 0.3), sw=2, dx=1, dy=1,
                extra=line(-5, -14.6, 1, -14.6, stroke=shade(OCRE, 0.4), sw=1, opacity=".7") + line(-6, -12.8, 2, -12.8, stroke=WHITE, sw=1.2, opacity=".8"))   # le bouton, qui brille
    head = "M12 -11.5 L30 -19 L30 19 L12 11.5 Z"
    lamp += vol(S, head, chrome, sw=2.8, dx=3, dy=3, extra=hl("M15 -9 L28 -15", 2, 0.7) + path("M20 8 l5 -1", stroke=WHITE, sw=1, opacity=".6"))
    lamp += vol(S, rr_d(29, -21, 6, 42, 2.5), shade(chrome, 0.1), sw=2.4, dx=1.5, dy=1.5)                   # la bague
    lamp += ellipse(36, 0, 3.6, 18, fill="#fbeab0", stroke=INK, sw=2.2) + ellipse(36.5, 0, 1.8, 9, fill=WHITE, opacity=".9")
    beam_id = S.lin(36, 0, 62, 0, [(0, "#f6d77c", 0.62), (1, "#f6d77c", 0)])
    g = path("M34.5 -39 L60 -49 Q65 -26 60 -1.5 L38.5 -5.5 Z", fill="url(#%s)" % beam_id)                    # le faisceau
    g += ellipse(48, -2.6, 9, 2.2, fill="#f6d77c", opacity=".5", filter="url(#soft1)")                        # la tache au sol
    g += at(lamp, 0, -18, rot=-7)
    g += sparkle(-2, -38, 4.2, tint(OCRE, 0.25))
    return O("Lampe de poche", "espoir", at(g, 0, 0), 48)


OBJETS_DOSSIER = [
    ("joie", [o_cerf_volant, o_arrosoir, o_nez, o_harmonica]),
    ("regret", [o_montre_1412, o_partition, o_carnet, o_appareil]),
    ("fierté", [o_boussole, o_gant_boxe, o_de_coudre]),
    ("espoir", [o_balle_machee, o_lunette, o_bague, o_lampe]),
]
TOUS_DOSSIER = sorted((f for _, fs in OBJETS_DOSSIER for f in fs), key=lambda f: DOSSIERS[f(Svg(8, 8))["name"]][0])
