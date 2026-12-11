# -*- coding: utf-8 -*-
"""Desk 404 · le panier à capsules (étage Tubes, 11 déc. 2026) -> art/capsule/panier_<style>_fond.png et _devant.png.

Les capsules de remerciement tombent de la bouche du tube pneumatique, au plafond, dans un panier posé au bout du
guichet, sous le tube (à droite de la tasse) ; elles s'y entassent, jusqu'à trois. Le jeu glisse les capsules entre
deux images du panier, au même cadre :
  - « fond » : l'ombre du panier sur le plateau, l'intérieur, la moitié arrière du bord ;
  - « devant » : la paroi de devant et la moitié avant du bord, qui cachent le bas des capsules.
Deux styles, au choix du jeu (`CapsuleTray.style`) :
  - « osier » : un panier d'osier rond et bas, brins tressés et bord en torsade ;
  - « fil » : une corbeille en fil de laiton, à claire-voie : on voit les capsules à travers.
Rien d'écrit dessus. Lumière en haut à gauche, comme tout le décor ; le jeu teinte le panier à l'heure de la pièce.

Repère du dessin : (0, 0) au milieu du fond du panier, sur le plateau ; y vers le bas ; pixels du jeu. Le cadre
(W × H) met ce point en (BX, BY) ; le jeu pose le cadre pour que ce point tombe sur `CapsuleTray.BASE`.

Usage :
    python3 panier.py              écrit les images des deux styles dans art/capsule/
    python3 panier.py --planche    écrit aussi une planche de contrôle dans DESK404_TMP (jamais dans le dépôt)

Rendu en mémoire par librsvg (aucune fenêtre). Grain de papier à graine fixe : deux exports donnent les mêmes fichiers.
"""
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *   # noqa: E402,F401
import capsule as capsule_src   # noqa: E402  (même rendu, même grain ; la capsule pour la planche)

REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "capsule")
K = capsule_src.K               # pixels d'image par pixel du jeu (DecorData.TEX_SCALE)
W, H = 72, 68                   # cadre commun des images, en pixels du jeu
BX, BY = 34.0, 50.0             # milieu du fond du panier dans le cadre

# La forme : un tronc de cône à peine ventru, vu d'un peu au-dessus (le plateau du guichet).
R_BASE = 16.0                   # rayon du fond
R_RIM = 23.0                    # rayon du bord
H_RIM = 31.0                    # hauteur du bord au-dessus du plateau
BELLY = 1.0                     # le ventre de la paroi, à mi-hauteur
FLAT = 0.28                     # ellipses vues d'au-dessus : petit axe / grand axe
BAND = 2.6                      # demi-épaisseur du bord (torsade ou anneau)

OSIER = mix(mix(OCRE, WOOD_D, 0.42), CREAM, 0.08)   # brin d'osier : miel, un peu plus soutenu que le bois du plateau
OSIER_D = shade(OSIER, 0.42)                       # le creux entre les brins
INSIDE = shade(OSIER, 0.55)                        # l'intérieur, dans l'ombre de la paroi
BRASS = OCRE                                       # le fil de laiton (comme les embouts des capsules)


def radius(h):
    """Rayon de la paroi à la hauteur h (0 au fond, H_RIM au bord)."""
    u = max(0.0, min(1.0, h / H_RIM))
    return R_BASE + (R_RIM - R_BASE) * u + BELLY * math.sin(math.pi * u)


def wall_pt(h, phi):
    """Point de la paroi à la hauteur h et à l'angle phi (degrés ; 0 à droite, 90 devant, 180 à gauche, 270 derrière)."""
    r = radius(h)
    a = math.radians(phi)
    return (r * math.cos(a), -h + r * FLAT * math.sin(a))


def ring_pts(h, a0, a1, n=24, dr=0.0):
    """Points de l'ellipse de la paroi à la hauteur h, de a0 à a1 degrés (dr : rayon en plus)."""
    r = radius(h) + dr
    return arc_pts(0.0, -h, r, r * FLAT, a0, a1, n)


def wall_front_d():
    """La paroi de devant : le flanc droit, l'arc avant du fond, le flanc gauche, l'arc avant du bord."""
    hs = [H_RIM * (1.0 - i / 10.0) for i in range(11)]
    right = [(radius(h), -h) for h in hs]                       # du bord au fond
    bottom = ring_pts(0.0, 0.0, 180.0, 20)[1:-1]                # devant, de droite à gauche
    left = [(-radius(h), -h) for h in reversed(hs)]             # du fond au bord
    top = ring_pts(H_RIM, 180.0, 0.0, 20)[1:-1]                 # l'arc avant du bord, de gauche à droite
    return poly(right + bottom + left + top)


def rim_ring_d(half):
    """Le bord (anneau autour de l'ouverture) : « back » la moitié arrière, « front » la moitié avant."""
    a0, a1 = (180.0, 360.0) if half == "back" else (0.0, 180.0)
    outer = ring_pts(H_RIM, a0, a1, 22, BAND)
    inner = ring_pts(H_RIM, a1, a0, 22, -BAND)
    return poly(outer + inner)


def opening_d():
    """L'ouverture du panier (dedans du bord)."""
    r = radius(H_RIM) - BAND
    return ell_d(0.0, -H_RIM, r, r * FLAT, 0.0, 28)


def ground(S):
    """L'ombre du panier sur le plateau, poussée vers la droite (lumière en haut à gauche)."""
    return ellipse(3.5, 1.4, R_BASE + 4.0, R_BASE * FLAT + 1.6, fill=SHADOW, opacity=".30", filter="url(#soft3)")


# ------------------------------------------------------------------ osier
def rim_pt(a, dr):
    """Point du bord à l'angle a (degrés), à dr du milieu de la torsade (dr > 0 dehors)."""
    r = radius(H_RIM) + dr
    return (r * math.cos(math.radians(a)), -H_RIM + r * FLAT * math.sin(math.radians(a)))


def braid(half):
    """La torsade du bord : des brins ronds couchés en biais, l'un contre l'autre comme une corde ; chacun clair au
    milieu, sombre dans les creux, avec un reflet en haut à gauche."""
    g = ""
    a0, a1 = (180.0, 360.0) if half == "back" else (0.0, 180.0)
    n = 13
    step = (a1 - a0) / n
    for i in range(-1, n + 1):
        a = a0 + step * i
        s = step * 0.55   # le biais : le haut du brin part en avant de son bas
        pts = [rim_pt(a + s, BAND + 0.3), rim_pt(a + step + s, BAND + 0.3),
               rim_pt(a + step - s * 0.2, 0.0), rim_pt(a + step - s, -BAND - 0.3), rim_pt(a - s, -BAND - 0.3),
               rim_pt(a - s * 0.2, 0.0)]
        g += path(blob(pts), fill=tint(OSIER, 0.16), stroke=OSIER_D, sw=0.8)
        hl = [rim_pt(a + s * 0.9 + step * 0.25, BAND - 0.6), rim_pt(a + step * 0.35, 0.2), rim_pt(a - s * 0.5 + step * 0.3, -BAND + 0.8)]
        g += path(spline(hl), stroke=WHITE, sw=0.75, opacity=".5")
    return g


def rim(S, half, col):
    d = rim_ring_d(half)
    cid = S.clip(d)
    g = path(d, fill=shade(col, 0.25)) + group(braid(half), clip_path="url(#%s)" % cid)
    return g + path(d, stroke=INK, sw=1.4)


def weave(rows=6, stakes=11):
    """Les brins de la paroi de devant : des rangs de petits « pavés » arrondis, décalés d'un rang à l'autre, entre
    des montants plus sombres. Chaque pavé a un reflet en haut (brin rond)."""
    g = ""
    for i in range(rows):
        h0 = H_RIM * i / rows + 0.4
        h1 = H_RIM * (i + 1) / rows - 0.4
        off = 0.5 if i % 2 else 0.0
        for j in range(-1, stakes + 1):
            a0 = 180.0 * (j + off) / stakes + 3.0
            a1 = 180.0 * (j + 1 + off) / stakes - 3.0
            a0, a1 = max(a0, 1.0), min(a1, 179.0)
            if a1 - a0 < 4.0:
                continue
            top = [wall_pt(h1, a0 + (a1 - a0) * k / 6.0) for k in range(7)]
            bot = [wall_pt(h0, a1 - (a1 - a0) * k / 6.0) for k in range(7)]
            g += path(blob(top + bot), fill=tint(OSIER, 0.10), stroke=OSIER_D, sw=0.75, opacity=".95")
            hl = [wall_pt(h1 - 1.0, a0 + (a1 - a0) * (0.18 + 0.64 * k / 4.0)) for k in range(5)]
            g += path(spline(hl), stroke=WHITE, sw=0.8, opacity=".42")
        # les montants : dans les creux entre deux pavés
    for j in range(stakes + 1):
        a = 180.0 * j / stakes
        if a <= 0.5 or a >= 179.5:
            continue
        pts = [wall_pt(H_RIM * k / 8.0, a) for k in range(9)]
        g += path(spline(pts), stroke=OSIER_D, sw=0.6, opacity=".55")
    return g


def osier_fond(S):
    """L'ombre, l'intérieur (la paroi arrière vue du dedans, plus sombre vers l'avant) et la moitié arrière du bord."""
    g = ground(S)
    op = opening_d()
    cid = S.clip(op)
    r = radius(H_RIM)
    grad = S.lin(0, -H_RIM - r * FLAT, 0, -H_RIM + r * FLAT, [(0, shade(OSIER, 0.30), 1), (0.55, INSIDE, 1), (1, shade(INSIDE, 0.3), 1)])
    inner = path(op, fill="url(#%s)" % grad)
    for k in range(1, 4):   # les rangs de la paroi arrière, vus du dedans
        rr = r - BAND - 0.3
        pts = arc_pts(0.0, -H_RIM + 1.6 * k, rr, rr * FLAT, 200.0, 340.0, 14)
        inner += path(spline(pts), stroke=shade(INSIDE, 0.25), sw=0.7, opacity=".6")
    g += group(inner, clip_path="url(#%s)" % cid)
    g += rim(S, "back", OSIER)
    return g


def osier_devant(S):
    """La paroi de devant, tressée, ombrée à droite et en bas, puis la moitié avant du bord."""
    d = wall_front_d()
    cid = S.clip(d)
    shade_g = S.lin(-R_RIM, 0, R_RIM, 0, [(0, SHADOW, 0.0), (0.45, SHADOW, 0.05), (1, SHADOW, 0.34)])
    foot = S.lin(0, -H_RIM, 0, R_BASE * FLAT, [(0, SHADOW, 0.0), (0.7, SHADOW, 0.0), (1, SHADOW, 0.22)])
    body = path(d, fill=OSIER) + weave()
    body += path(d, fill="url(#%s)" % shade_g) + path(d, fill="url(#%s)" % foot)
    g = group(body, clip_path="url(#%s)" % cid) + path(d, stroke=INK, sw=2.0)
    g += rim(S, "front", OSIER)
    return g


# ------------------------------------------------------------------ fil de laiton
def wire(pts, back=False):
    """Un fil de laiton : cerne fin, âme ocre, reflet ; plus effacé à l'arrière."""
    d = spline(pts)
    if back:
        return path(d, stroke=shade(INK, 0.0), sw=1.3, opacity=".55") + path(d, stroke=shade(BRASS, 0.28), sw=0.7, opacity=".9")
    return path(d, stroke=INK, sw=1.6) + path(d, stroke=BRASS, sw=0.85) + path(d, stroke=WHITE, sw=0.35, opacity=".45")


FIL_RINGS = [0.0, 10.5, 21.0]   # anneaux horizontaux (le bord, plus épais, à part)
FIL_STAKES = 12                  # montants sur un tour


def fil_ring(h, half, back):
    a0, a1 = (180.0, 360.0) if half == "back" else (0.0, 180.0)
    return wire(ring_pts(h, a0, a1, 18), back)


def fil_stake(phi, back):
    return wire([wall_pt(H_RIM * k / 6.0, phi) for k in range(7)], back)


def fil_rim(half):
    a0, a1 = (180.0, 360.0) if half == "back" else (0.0, 180.0)
    d = spline(ring_pts(H_RIM, a0, a1, 22))
    return (path(d, stroke=INK, sw=3.0) + path(d, stroke=BRASS, sw=1.8)
            + path(spline(ring_pts(H_RIM, a0, a1, 22, -0.5)), stroke=WHITE, sw=0.6, opacity=".55"))


def fil_fond(S):
    """L'ombre ; un voile d'ombre dans le panier (pour lire son volume) ; le fond tressé ; l'arrière des anneaux et
    des montants ; la moitié arrière du bord."""
    g = ground(S)
    body = wall_front_d()
    g += path(body, fill=SHADOW, opacity=".16") + path(opening_d(), fill=SHADOW, opacity=".12")
    # le fond : un croisillon dans l'ellipse du fond
    cid = S.clip(ell_d(0.0, 0.0, R_BASE, R_BASE * FLAT, 0.0, 24))
    grid = ""
    for k in range(-3, 4):
        grid += line(k * 4.6, -6.0, k * 4.6, 6.0, stroke=shade(BRASS, 0.35), sw=0.6, opacity=".7")
    grid += line(-R_BASE, 0.0, R_BASE, 0.0, stroke=shade(BRASS, 0.35), sw=0.6, opacity=".7")
    g += group(grid, clip_path="url(#%s)" % cid)
    for h in FIL_RINGS:
        g += fil_ring(h, "back", True)
    for j in range(FIL_STAKES):
        phi = 360.0 * (j + 0.5) / FIL_STAKES
        if math.sin(math.radians(phi)) < 0.0:
            g += fil_stake(phi, True)
    g += fil_rim("back")
    return g


def fil_devant(S):
    """Les montants et les anneaux de devant, puis la moitié avant du bord, plus épaisse."""
    g = ""
    for j in range(FIL_STAKES):
        phi = 360.0 * (j + 0.5) / FIL_STAKES
        if math.sin(math.radians(phi)) >= 0.0:
            g += fil_stake(phi, False)
    for h in FIL_RINGS:
        g += fil_ring(h, "front", False)
    # les flancs : le fil du montant de bord, de chaque côté (contour du panier)
    for side in (0.0, 180.0):
        g += wire([wall_pt(H_RIM * k / 6.0, side) for k in range(7)], False)
    g += fil_rim("front")
    return g


STYLES = {"osier": (osier_fond, osier_devant), "fil": (fil_fond, fil_devant)}


# ------------------------------------------------------------------ rendu
def draw(fn):
    S = Svg(W, H, bg="none")
    S.add(at(fn(S), BX, BY))
    return capsule_src.rasterize(S.tostring(K))


def export():
    from PIL import Image
    os.makedirs(OUT, exist_ok=True)
    out = {}
    for name, (fond, devant) in STYLES.items():
        back = capsule_src.grain(draw(fond), 7411)
        front = capsule_src.grain(draw(devant), 7412)
        for im, part in ((back, "fond"), (front, "devant")):
            box = im.getchannel("A").getbbox()
            if box is None or box[0] <= 0 or box[1] <= 0 or box[2] >= W * K or box[3] >= H * K:
                sys.exit("panier : le dessin « %s %s » sort de son cadre." % (name, part))
            im.save(os.path.join(OUT, "panier_%s_%s.png" % (name, part)), optimize=True)
        both = Image.alpha_composite(back, front)
        box = both.getchannel("A").getbbox()
        print("panier %s : %d × %d px (jeu %d × %d), dessin %d × %d px du jeu" % (
            name, W * K, H * K, W, H, (box[2] - box[0]) // K, (box[3] - box[1]) // K))
        out[name] = (back, front)
    return out


def planche(images):
    """Planche de contrôle : chaque style sur le bois du guichet, vide puis avec trois capsules, en grand et à la
    taille du jeu."""
    from PIL import Image
    tmp = os.environ.get("DESK404_TMP")
    if not tmp:
        sys.exit("panier : --planche demande DESK404_TMP (un dossier hors du dépôt).")
    cap = capsule_src.grain(capsule_src.draw(capsule_src.capsule), 7301)
    poses = [(4.0, -30.0, -87.0), (-3.5, -29.0, -122.0), (0.0, -37.0, -104.0)]   # CapsuleTray.POSES (depuis le fond)
    desk = tint(WOOD, 0.42)
    tiles = []
    for name, (back, front) in images.items():
        for n in (0, 3):
            one = Image.new("RGBA", back.size, hex2rgb(desk) + (255,))
            one = Image.alpha_composite(one, back)
            for x, y, a in poses[:n]:
                c = cap.rotate(-a, resample=Image.BICUBIC, expand=True)
                px = int(round((BX + x) * K - c.width / 2.0))
                py = int(round((BY + y) * K - c.height / 2.0))
                layer = Image.new("RGBA", back.size, (0, 0, 0, 0))
                layer.alpha_composite(c, (max(px, 0), max(py, 0)), (max(-px, 0), max(-py, 0)))
                one = Image.alpha_composite(one, layer)
            one = Image.alpha_composite(one, front)
            tiles.append(one)
    big = [t.resize((t.width * 3, t.height * 3), Image.LANCZOS) for t in tiles]
    small = [t.resize((t.width // K, t.height // K), Image.LANCZOS) for t in tiles]
    sheet = Image.new("RGBA", (sum(b.width + 20 for b in big) + 20, big[0].height + small[0].height + 60), hex2rgb(PAPER) + (255,))
    x = 20
    for b, s in zip(big, small):
        sheet.paste(b, (x, 20))
        sheet.paste(s, (x + b.width // 2 - s.width // 2, 40 + b.height))
        x += b.width + 20
    out = os.path.join(tmp, "panier_planche.png")
    sheet.convert("RGB").save(out)
    print("planche :", out)


if __name__ == "__main__":
    imgs = export()
    if "--planche" in sys.argv:
        planche(imgs)
