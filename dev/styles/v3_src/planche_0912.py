# -*- coding: utf-8 -*-
"""Desk 404 · assemble les planches à valider du 9 déc. 2026 (agent dessins) à partir des exports à part
(dev/styles/planches_2026-12-09/) et des captures en jeu (scène dev/captures/dessins_doigt.tscn).

    python3 planche_0912.py <dossier des livrables>
      → dessins_doigt_planche.png, dessins_fache_planche.png
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
SRC = os.path.join(REPO, "dev", "styles", "planches_2026-12-09")
PAPER = (240, 232, 214, 255)
INK = (68, 59, 55, 255)
SOFT = (130, 118, 108, 255)


def font(size, name="PatrickHand-Regular.ttf"):
    return ImageFont.truetype(os.path.join(REPO, "fonts", name), size)


def up(im, k):
    return im.resize((im.size[0] * k, im.size[1] * k), Image.LANCZOS)


def framed(c, im, x, y, sw=3):
    d = ImageDraw.Draw(c)
    d.rounded_rectangle((x - sw, y - sw, x + im.size[0] + sw - 1, y + im.size[1] + sw - 1), 6, outline=INK, width=sw)
    c.alpha_composite(im.convert("RGBA"), (x, y))


def planche_doigt(out):
    cap = os.path.join(SRC, "captures")
    cols = [("actuelle", "Aujourd'hui"), ("A", "A. Le doigt refait, en phalanges"),
            ("B", "B. L'index qui appuie"), ("C", "C. Le pouce qui appuie")]
    ZK = 3
    zw, zh = Image.open(os.path.join(cap, "zoom_A_appuie.png")).size
    gw, gh = Image.open(os.path.join(cap, "guichet_A_appuie.png")).size
    colw = max(2 * zw * ZK + 24, gw) + 60
    W = 60 + colw * len(cols)
    H = 150 + gh + 90 + zh * ZK + 120
    c = Image.new("RGBA", (W, H), PAPER)
    d = ImageDraw.Draw(c)
    d.text((60, 34), "Le doigt du squelette : trois versions, au guichet", font=font(54), fill=INK)
    d.text((60, 96), "Captures en jeu. En haut, à la taille du jeu (la main appuie) ; en bas, le même endroit grossi trois fois, quand elle appuie puis au repos.",
           font=font(28), fill=SOFT)
    for i, (v, label) in enumerate(cols):
        x0 = 60 + i * colw
        d.text((x0, 150), label, font=font(36), fill=INK if v != "actuelle" else SOFT)
        g = Image.open(os.path.join(cap, "guichet_%s_appuie.png" % v))
        framed(c, g, x0 + (colw - 60 - gw) // 2, 205)
        y = 205 + gh + 50
        for j, pose in enumerate(("appuie", "repos")):
            z = up(Image.open(os.path.join(cap, "zoom_%s_%s.png" % (v, pose))), ZK)
            xx = x0 + (colw - 60 - (2 * zw * ZK + 24)) // 2 + j * (zw * ZK + 24)
            framed(c, z, xx, y)
            d.text((xx, y + zh * ZK + 12), "appuie" if pose == "appuie" else "repos", font=font(30), fill=SOFT)
    c.convert("RGB").save(os.path.join(out, "dessins_doigt_planche.png"), optimize=True)


def planche_fache(out, ids, cap=None, src=None, name="dessins_fache_planche.png", labels=None,
                  title="Les âmes fâchées : calme, puis fâchée",
                  sub="Sourcils froncés et moue boudeuse, quand on les fait attendre. Six âmes pour essayer avant de peindre les 75."):
    """Trois colonnes, deux rangs : chaque âme calme puis fâchée, au double du jeu (la taille d'export) ; dessous, les
    six paires à la taille du jeu ; puis, s'il y en a une, la capture au guichet."""
    src = src or os.path.join(SRC, "fache")
    labels = labels or {"chat": "Chat roux (animal)", "facteur": "Facteur (humain)", "jardinier": "Jardinier (chapeau)",
              "d104": "Léo (âme de dossier)", "souris": "Souris (petite)", "ours": "Ours (grande)"}
    pairs = [(Image.open(os.path.join(src, i + ".png")), Image.open(os.path.join(src, i + "_fache.png"))) for i in ids]
    ncol, gap = 3, 16
    cellw = max(a.size[0] * 2 + gap for a, _ in pairs) + 70
    nrow = (len(pairs) + ncol - 1) // ncol
    rowh = [max(a.size[1] for a, _ in pairs[r * ncol:(r + 1) * ncol]) + 70 for r in range(nrow)]
    small = [(a.resize((a.size[0] // 2, a.size[1] // 2), Image.LANCZOS), b.resize((b.size[0] // 2, b.size[1] // 2), Image.LANCZOS)) for a, b in pairs]
    sw_ = sum(a.size[0] * 2 + 8 for a, _ in small) + 40 * (len(small) - 1)
    sh = max(a.size[1] for a, _ in small)
    W = max(60 + cellw * ncol, 60 + sw_ + 60, (cap.size[0] + 120) if cap else 0)
    H = 170 + sum(rowh) + 90 + sh + 60 + ((cap.size[1] + 110) if cap else 0) + 40
    c = Image.new("RGBA", (W, H), PAPER)
    d = ImageDraw.Draw(c)
    d.text((60, 34), title, font=font(54), fill=INK)
    d.text((60, 96), sub, font=font(28), fill=SOFT)
    y = 170
    for r in range(nrow):
        x = 60
        base_y = y + rowh[r] - 70
        for (a, b), i in zip(pairs[r * ncol:(r + 1) * ncol], ids[r * ncol:(r + 1) * ncol]):
            c.alpha_composite(a, (x, base_y - a.size[1]))
            c.alpha_composite(b, (x + a.size[0] + gap, base_y - b.size[1]))
            d.text((x, base_y + 14), labels.get(i, i), font=font(32), fill=INK)
            x += cellw
        y += rowh[r]
    y += 40
    d.text((60, y), "À la taille du jeu", font=font(36), fill=INK)
    y += 50
    x = 60
    for a, b in small:
        c.alpha_composite(a, (x, y + sh - a.size[1]))
        c.alpha_composite(b, (x + a.size[0] + 8, y + sh - b.size[1]))
        x += a.size[0] * 2 + 8 + 40
    y += sh + 60
    if cap:
        d.text((60, y), "Au guichet, dans le jeu", font=font(36), fill=INK)
        framed(c, cap, 60, y + 50)
    c.convert("RGB").save(os.path.join(out, name), optimize=True)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else SRC
    os.makedirs(out, exist_ok=True)
    planche_doigt(out)
    import export_fache
    capp = os.path.join(SRC, "captures", "fache_guichet.png")
    planche_fache(out, export_fache.FACHE_IDS, Image.open(capp) if os.path.exists(capp) else None)
    print("planches dans", out)
