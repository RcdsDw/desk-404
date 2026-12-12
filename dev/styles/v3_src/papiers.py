# -*- coding: utf-8 -*-
"""Desk 404 · les papiers du coin du guichet et le tampon du bureau -> art/directeur/.

Le bon de commande du Directeur et la carte de pointage, punaisés au coin gauche de la façade du guichet ; le gros tampon,
son encreur et les reçus à tamponner, sur le plateau. Peints en gouache V3 (volume, cerne, ombre violette, grain de
papier) ; tout ce qui s'écrit dessus (titre, consigne, compte, prime, « EXAUCÉE », « Validé ») est écrit par le jeu, avec
ses polices (`DirectorOrder`, `ReceiptTray`, `DeskStamp`) : ici, seulement le papier, l'impression muette (filets, cadre de
la barre, cases), les punaises et les objets.

Chaque image a son cadre en pixels du jeu (`FRAMES`), au double (DecorData.TEX_SCALE) : le jeu la pose telle quelle.

Usage :
    python3 papiers.py                      écrit les images dans art/directeur/
    python3 papiers.py --apercu <capture.png> <sortie.png>
                                            puis les pose à leur place sur une capture du jeu (hors du dépôt)

La disposition du coin (le bon en haut, la carte dessous : « en pile ») a été gardée le 12 déc. parmi trois pistes
essayées en maquettes sur des captures du jeu (côte à côte, en pile, la carte dessus) ; les deux autres sont retirées.

Rendu en mémoire par librsvg : aucune fenêtre. Grain à graine fixe : deux exports donnent les mêmes fichiers.
"""
import math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *   # noqa: E402,F401

REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "directeur")
K = 2                                   # pixels d'image par pixel du jeu (DecorData.TEX_SCALE)

# ------------------------------------------------------------------ palette du coin
SAGE = "#e2e9d4"                        # le bon de commande : un double carbone vert d'eau, à peine pastel
SAGE_PRINT = "#3e5646"                  # son impression : filet, cadre de la barre
CARD_P = "#dfe5ec"                      # la carte de pointage : bristol bleu pâle (les tampons rouges s'y lisent)
CARD_PRINT = "#5b6e8e"                  # son impression : cases, bandeau
BRASS = OCRE
STAMP_INK = "#8e3329"                   # Sketch.STAMP_INK


# ------------------------------------------------------------------ petites pièces
def soft_shadow(d, dx=1.6, dy=2.4, op=0.30):
    return path(d, fill=SHADOW, opacity=N(op), filter="url(#soft1)", transform="translate(%s %s)" % (N(dx), N(dy)))


def tack(S, x, y, r=3.3):
    """Une punaise de laiton, vue de face : tête bombée, reflet en haut à gauche, ombre en bas à droite."""
    g = ellipse(x + 1.2, y + 1.8, r * 1.05, r * 0.92, fill=SHADOW, opacity=".40", filter="url(#soft1)")
    g += vol(S, ell_d(x, y, r, r), BRASS, sw=1.1, dx=0.9, dy=0.9, t=0.34)
    g += circle(x - r * 0.34, y - r * 0.36, r * 0.30, fill=WHITE, opacity=".9")
    return g


def slip_d(x, y, w, h, step=3.0, bump=0.8, r=1.4):
    """Contour du bon : le haut perforé (arraché d'un carnet : de petites bosses), les autres coins à peine arrondis."""
    n = max(4, int(round(w / step)))
    st = w / n
    d = "M%s %s" % (N(x), N(y + 0.6))
    for i in range(n):
        x0 = x + st * i
        d += " Q%s %s %s %s" % (N(x0 + st * 0.5), N(y - bump), N(x0 + st), N(y + 0.6))
    d += " L%s %s Q%s %s %s %s" % (N(x + w), N(y + h - r), N(x + w), N(y + h), N(x + w - r), N(y + h))
    d += " L%s %s Q%s %s %s %s Z" % (N(x + r), N(y + h), N(x), N(y + h), N(x), N(y + h - r))
    return d


def order_slip(S, x, y, w, h, tack_at, rule_y=None):
    """Le bon de commande : papier vert d'eau perforé en haut, un filet imprimé sous le titre. La barre (cadre compris)
    est dessinée par le jeu : elle s'efface sous le tampon EXAUCÉE, qui se lit seul sur le papier."""
    d = slip_d(x, y, w, h)
    extra = ""
    if rule_y is not None:
        extra += line(x + 5, rule_y, x + w - 5, rule_y, stroke=SAGE_PRINT, sw=0.9, opacity=".55")
    # le carbone : un voile à peine plus clair en haut à gauche, d'où vient la lumière
    extra += rect(x, y, w * 0.55, h * 0.5, fill=WHITE, opacity=".10", filter="url(#soft3)")
    g = soft_shadow(d)
    g += vol(S, d, SAGE, sw=1.3, dx=1.0, dy=1.1, t=0.14, extra=extra)
    g += tack(S, tack_at[0], tack_at[1])
    return g


def stamp_icon(x, y, s, col):
    """Petit tampon imprimé (pictogramme muet) : la poignée, le manche, le socle."""
    g = circle(x, y - 3.2 * s, 1.5 * s, fill=col)
    g += rect(x - 0.8 * s, y - 2.2 * s, 1.6 * s, 2.6 * s, fill=col)
    g += rect(x - 3.0 * s, y + 0.3 * s, 6.0 * s, 1.9 * s, r=0.6 * s, fill=col)
    return g


def ee_icon(cx, cy, s, fill, stroke, sw=0.8, op=1.0):
    """L'éclat d'Éther (CurrencyIcons.EE_BODY), imprimé dans la dernière case : la prime de la carte pleine."""
    pts = [(0.06, -0.50), (0.33, -0.13), (0.20, 0.17), (-0.06, 0.50), (-0.33, 0.01)]
    return path(poly([(cx + px * s, cy + py * s) for px, py in pts]), fill=fill, stroke=stroke, sw=sw, opacity=N(op))


def punch_card(S, x, y, w, h, boxes, tack_at, band=None, reward=9):
    """La carte de pointage : bristol bleu pâle, un bandeau imprimé (le pictogramme du tampon), dix cases imprimées,
    la dernière doublée, l'éclat de la prime dedans."""
    d = rr_d(x, y, w, h, 2.2)
    extra = ""
    if band is not None:
        bx, by, bw, bh = band
        extra += rect(bx, by, bw, bh, fill=CARD_PRINT, opacity=".88")
        extra += stamp_icon(bx + bw * 0.5 + (bw * 0.18 if bw > bh else 0.0), by + bh * 0.5 + 1.0, 1.45, tint(CARD_P, 0.3))
    for i, (bx, by, bw, bh) in enumerate(boxes):
        extra += rect(bx, by, bw, bh, r=1.8, fill=tint(CARD_P, 0.45), stroke=CARD_PRINT, sw=0.85, opacity=".85")
        if i == reward:
            extra += rect(bx + 1.6, by + 1.6, bw - 3.2, bh - 3.2, r=1.2, fill="none", stroke=CARD_PRINT, sw=0.6, opacity=".7")
            extra += ee_icon(bx + bw * 0.5, by + bh * 0.5, min(bw, bh) * 0.66, mix(CARD_P, CARD_PRINT, 0.35), CARD_PRINT, 0.8, 0.9)
    extra += rect(x, y, w * 0.6, h * 0.45, fill=WHITE, opacity=".12", filter="url(#soft3)")
    g = soft_shadow(d)
    g += vol(S, d, CARD_P, sw=1.3, dx=1.0, dy=1.1, t=0.15, extra=extra)
    g += tack(S, tack_at[0], tack_at[1])
    return g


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


def grain(im, seed):
    """Grain de papier du décor (comme chemise_dossier.py) : un grain par pixel du jeu, posé sur la couleur seulement."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    rnd = random.Random(seed)

    def noise(nw, nh, sigma):
        a = sigma * math.sqrt(3.0)
        lut = [max(0, min(255, int(128.0 + (v - 127.5) / 127.5 * a + 0.5))) for v in range(256)]
        return Image.frombytes("L", (nw, nh), rnd.randbytes(nw * nh)).point(lut)

    fw, fh = (w + K - 1) // K, (h + K - 1) // K
    layers = ((noise(fw, fh, 7), 0.4 * K), (noise(fw // 5 + 2, fh // 5 + 2, 5), 2.0 * K), (noise(fw // 48 + 2, fh // 48 + 2, 4), 20.0 * K))
    rgb, a = im.convert("RGB"), im.getchannel("A")
    for nz, blur in layers:
        nz = nz.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(blur))
        rgb = ImageChops.overlay(rgb, Image.merge("RGB", (nz, nz, nz)))
    rgb = Image.composite(rgb, Image.new("RGB", (w, h), (0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
    rgb.putalpha(a)
    return rgb


# ------------------------------------------------------------------ la disposition gardée (« en pile ») et les objets
# Le bon (DirectorOrder.RECT), la carte (DirectorOrder.CARD), en pixels du jeu ; les cadres des images (avec l'ombre et
# la punaise), les cases et le cadre de la barre : les constantes du jeu les reprennent telles quelles.
ORDER = (30.0, 452.0, 138.0, 62.0)
ORDER_TACK = (99.0, 455.5)
ORDER_RULE = 26.0                        # le filet sous le titre (en coordonnées du bon)
ORDER_FRAME = (26.0, 448.0, 148.0, 74.0)
CARD = (44.0, 518.0, 116.0, 46.0)
CARD_TACK = (108.0, 521.5)
CARD_BAND = 12.0                         # le bandeau imprimé, à gauche
CARD_BOX = (16.5, 15.0)                  # une case
CARD_COLS = [24.25, 43.75, 63.25, 82.75, 102.25]   # centres des colonnes (en coordonnées de la carte)
CARD_ROWS = [16.5, 34.5]                           # centres des rangées
CARD_FRAME = (40.0, 514.0, 126.0, 53.0)  # le bas s'arrête au bord de la façade (y 567 : le tapis)
# Le tampon, l'encreur, le reçu, l'empreinte : dessinés dans leur propre repère (origine au point d'ancrage du jeu).
STAMP_FRAME = (-15.0, -48.0, 30.0, 51.0)       # repère : milieu du dessous du socle (au repos : (732, 414.5))
STAMP_SHADOW_FRAME = (-26.0, -7.0, 52.0, 14.0)  # repère : centre de l'ombre sur le plateau
PAD_FRAME = (664.0, 394.0, 60.0, 30.0)         # l'encreur, à sa place
RECEIPT = (46.0, 16.0)                          # un reçu couché sur le plateau (centre au point d'ancrage)
RECEIPT_FRAME = (-26.0, -11.0, 54.0, 25.0)
MARK = 13.0                                     # l'empreinte du tampon (centre au point d'ancrage)
MARK_FRAME = (-8.0, -8.0, 16.0, 16.0)


def card_boxes():
    x, y, w, h = CARD
    bw, bh = CARD_BOX
    return [(x + cx - bw * 0.5, y + cy - bh * 0.5, bw, bh) for cy in CARD_ROWS for cx in CARD_COLS]


def paint_order(S):
    x, y, w, h = ORDER
    return order_slip(S, x, y, w, h, ORDER_TACK, y + ORDER_RULE)


def paint_card(S):
    x, y, w, h = CARD
    return punch_card(S, x, y, w, h, card_boxes(), CARD_TACK, (x, y, CARD_BAND, h))


def paint_card_under(S):
    """Une carte déjà validée, sous la carte en cours (on n'en voit que le bord gauche, son bandeau) : ni punaise, ni cases."""
    x, y, w, h = CARD
    d = rr_d(x, y, w, h, 2.2)
    extra = rect(x, y, CARD_BAND, h, fill=CARD_PRINT, opacity=".88")
    return soft_shadow(d, 1.0, 1.6, 0.22) + vol(S, d, CARD_P, sw=1.3, dx=1.0, dy=1.1, t=0.15, extra=extra)


def paint_stamp(S):
    """Le gros tampon du bureau, debout sur son socle : boule et manche de bois laqué brique, socle de bois, bague de
    laiton, la semelle de caoutchouc encrée de rouge. Origine : le milieu du dessous de la semelle."""
    g = ""
    # la semelle (caoutchouc encré) et le socle
    g += rect(-10.5, -3.2, 21, 3.2, r=1.0, fill=mix(STAMP_INK, INK, 0.25), stroke=INK, sw=1.2)
    g += vol(S, rr_d(-10.5, -16.5, 21, 14.0, 2.6), WOOD_D, sw=1.8, dx=1.6, dy=1.4, t=0.30,
             extra=line(-8.5, -14.6, 3.5, -14.6, stroke=WHITE, sw=1.0, opacity=".45"))
    # la bague de laiton entre le socle et le manche
    g += vol(S, rr_d(-6.5, -19.6, 13, 4.0, 1.6), BRASS, sw=1.4, dx=0.9, dy=0.8, t=0.32)
    # le manche, un peu tourné (plus fin au milieu)
    neck = "M-4.2 -19.4 C-3.0 -25 -2.6 -29 -3.4 -33.5 L3.4 -33.5 C2.6 -29 3.0 -25 4.2 -19.4 Z"
    g += vol(S, neck, BRICK, sw=1.6, dx=1.2, dy=0.6, t=0.30)
    # la boule
    g += vol(S, ell_d(0, -39.5, 7.2, 7.0), BRICK, sw=1.8, dx=2.0, dy=1.8, t=0.32)
    g += ellipse(-2.6, -42.2, 2.2, 1.6, rot=-30, fill=WHITE, opacity=".85")
    return g


def paint_stamp_shadow(S):
    return ellipse(0, 0, 20, 3.6, fill=SHADOW, opacity=".30", filter="url(#soft1)")


def paint_pad(S):
    """L'encreur : une boîte de fer-blanc ardoise, ouverte, son feutre rouge sombre bien encré."""
    g = ellipse(694, 415.0, 24, 3.2, fill=SHADOW, opacity=".26", filter="url(#soft1)")
    tin = "#5f5a74"
    # le fond de la boîte (face avant) puis le dessus (le bord et le feutre)
    g += vol(S, rr_d(670, 404.5, 44, 11.5, 2.6), tin, sw=1.8, dx=1.6, dy=1.2, t=0.30,
             extra=line(673, 407.5, 702, 407.5, stroke=WHITE, sw=0.9, opacity=".30"))
    g += vol(S, rr_d(671.5, 399.5, 41, 7.0, 2.4), tint(tin, 0.18), sw=1.5, dx=1.0, dy=0.8, t=0.25)
    g += vol(S, rr_d(674.5, 400.8, 35, 4.4, 1.8), mix(STAMP_INK, BRICK, 0.35), sw=1.0, dx=1.0, dy=0.6, t=0.25,
             extra=line(677, 401.9, 694, 401.9, stroke=WHITE, sw=0.7, opacity=".35"))
    return g


def paint_receipt(S):
    """Un reçu de caisse couché sur le plateau, vu d'en face (raccourci) : papier thermique crème, le bord droit déchiré
    en dents, trois lignes imprimées et le total. Origine : son centre."""
    w, h = RECEIPT
    x0, y0 = -w * 0.5, -h * 0.5
    teeth = 6
    d = "M%s %s L%s %s" % (N(x0 + 1.2), N(y0), N(x0 + w - 2.4), N(y0))
    for i in range(teeth):
        ya = y0 + h * i / teeth
        d += " L%s %s L%s %s" % (N(x0 + w), N(ya + h / teeth * 0.5), N(x0 + w - 2.4), N(ya + h / teeth))
    d += " L%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (N(x0 + 1.2), N(y0 + h), N(x0), N(y0 + h), N(x0), N(y0 + h - 1.2),
                                                       N(x0), N(y0 + 1.2), N(x0), N(y0), N(x0 + 1.2), N(y0))
    ink = mix(SLATE, CREAM, 0.35)
    extra = ""
    for k, (a, b) in enumerate([(4, 17), (4, 22), (4, 14)]):
        yy = y0 + 3.6 + k * 2.9
        extra += line(x0 + a, yy, x0 + b, yy, stroke=ink, sw=1.0, opacity=".75")
    # le total, en bas à gauche : la droite du reçu reste nue, c'est là que le jeu trace la case du tampon
    # (ReceiptTray.TARGET, TARGET_BOX)
    extra += line(x0 + 4, y0 + h - 3.2, x0 + 13, y0 + h - 3.2, stroke=ink, sw=1.3, opacity=".85")
    extra += line(x0 + 16, y0 + h - 3.2, x0 + 23, y0 + h - 3.2, stroke=ink, sw=1.3, opacity=".85")
    g = soft_shadow(d, 1.0, 1.4, 0.28)
    g += vol(S, d, "#fbf5e6", sw=1.2, dx=0.8, dy=0.8, t=0.12, extra=extra)
    return g


def paint_mark(S):
    """L'empreinte du tampon : un anneau d'encre rouge, une coche dedans, l'encre inégale (un coup, pas un dessin)."""
    r = MARK * 0.5 - 0.9
    g = circle(0, 0, r, fill="none", stroke=STAMP_INK, sw=1.7, opacity=".95")
    g += circle(0, 0, r - 2.0, fill="none", stroke=STAMP_INK, sw=0.6, opacity=".6")
    g += path("M-2.6 0.2 L-0.7 2.2 L2.9 -2.0", stroke=STAMP_INK, sw=1.7, opacity=".95")
    # l'encre manque un peu à droite (le tampon a penché)
    g += path("M%s %s A%s %s 0 0 1 %s %s" % (N(r * 0.7), N(-r * 0.7), N(r), N(r), N(r * 0.7), N(r * 0.7)),
              stroke="#fbf5e6", sw=0.8, opacity=".55")
    return g


def _export_one(name, painter, frame, seed, local=False):
    """Peint `painter` dans le cadre `frame` (pixels du jeu ; `local` : le repère du dessin est celui du cadre), grain,
    vérifie que rien ne déborde, écrit art/directeur/<name>.png."""
    fx, fy, fw, fh = frame
    S = Svg(fw, fh, bg="none")
    S.add(at(painter(S), -fx, -fy))
    im = grain(rasterize(S.tostring(K)), seed)
    box = im.getchannel("A").getbbox()
    if box is None:
        sys.exit("%s : image vide" % name)
    clip_bottom = name.startswith("carte")   # la carte s'arrête au bord de la façade (l'ombre n'y passe pas)
    if box[0] <= 0 or box[1] <= 0 or box[2] >= fw * K or (box[3] >= fh * K and not clip_bottom):
        sys.exit("%s : le dessin sort de son cadre (%s, cadre %d × %d)" % (name, box, fw * K, fh * K))
    im.save(os.path.join(OUT, name + ".png"), optimize=True)
    print("%s : %d × %d px (jeu %g × %g), dessin x %.1f..%.1f, y %.1f..%.1f" % (
        name, fw * K, fh * K, fw, fh, fx + box[0] / K, fx + box[2] / K, fy + box[1] / K, fy + box[3] / K))
    return im


def export():
    os.makedirs(OUT, exist_ok=True)
    out = {}
    out["commande"] = _export_one("commande", paint_order, ORDER_FRAME, 4404)
    out["carte"] = _export_one("carte", paint_card, CARD_FRAME, 4405)
    out["carte_dessous"] = _export_one("carte_dessous", paint_card_under, CARD_FRAME, 4411)
    out["tampon"] = _export_one("tampon", paint_stamp, STAMP_FRAME, 4406)
    out["tampon_ombre"] = _export_one("tampon_ombre", paint_stamp_shadow, STAMP_SHADOW_FRAME, 4407)
    out["encreur"] = _export_one("encreur", paint_pad, PAD_FRAME, 4408)
    out["recu"] = _export_one("recu", paint_receipt, RECEIPT_FRAME, 4409)
    out["coup"] = _export_one("coup", paint_mark, MARK_FRAME, 4410)
    return out


def apercu(imgs, cap_path, out_path):
    """Les images posées à leur place sur une capture (coin nettoyé), pour les regarder avant le jeu (hors du dépôt)."""
    from PIL import Image
    cap = Image.open(cap_path).convert("RGBA")
    fond = Image.open(os.path.join(REPO, "art", "decor", "fond_bas.png")).convert("RGBA")
    zone = fond.crop((0, (449 - 388) * 2, 176 * 2, (567 - 388) * 2)).resize((176, 118), Image.LANCZOS)
    cap.paste(zone, (0, 449))

    def put(im, fx, fy):
        small = im.resize((im.size[0] // K, im.size[1] // K), Image.LANCZOS)
        cap.alpha_composite(small, (int(round(fx)), int(round(fy))))

    put(imgs["carte"], CARD_FRAME[0], CARD_FRAME[1])
    for (bx, by, bw, bh) in card_boxes()[:5]:
        put(imgs["coup"], bx + bw * 0.5 + MARK_FRAME[0], by + bh * 0.5 + MARK_FRAME[1])
    put(imgs["commande"], ORDER_FRAME[0], ORDER_FRAME[1])
    put(imgs["encreur"], PAD_FRAME[0], PAD_FRAME[1])
    for k in range(3):
        cx, cy = 600 + k * 8, 414 - k * 1.5
        put(imgs["recu"], cx + RECEIPT_FRAME[0], cy + RECEIPT_FRAME[1])
    put(imgs["tampon_ombre"], 732 + STAMP_SHADOW_FRAME[0], 415 + STAMP_SHADOW_FRAME[1])
    put(imgs["tampon"], 732 + STAMP_FRAME[0], 414.5 + STAMP_FRAME[1])
    cap.convert("RGB").save(out_path)
    big = Image.new("RGB", (880 * 2, 240 * 2))
    big.paste(cap.crop((0, 360, 880, 600)).resize((880 * 2, 240 * 2), Image.LANCZOS).convert("RGB"), (0, 0))
    big.save(out_path.replace(".png", "_zoom.png"))
    print("aperçu :", out_path)


if __name__ == "__main__":
    images = export()
    if "--apercu" in sys.argv:
        i = sys.argv.index("--apercu")
        apercu(images, sys.argv[i + 1], sys.argv[i + 2])
