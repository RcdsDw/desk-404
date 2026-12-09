# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — assemblage et rendu. Usage : python3 build.py [fantomes|objets|decor|palette|all|test]"""
import math, os, random, sys, tempfile
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(os.path.join(HERE, ".."))
TMP = os.environ.get("DESK404_TMP") or tempfile.gettempdir()      # sorties du mode « test » uniquement
SCALE = 1.25
WALL = "#d6ccb9"
FLOOR = "#c9a57c"

def header(S, title, sub, x=60, y=78):
    S.add(text(x, y, title, 50, "Special Elite"))
    S.add(text(x, y + 38, sub, 24, "Patrick Hand", fill=mix(INK, PAPER, 0.25)))

def lineup(S, chars, x0, y0, cols, cell_w=290, wall_h=344, label_h=74, floor_h=46):
    """Rangées d'âmes devant un mur, façon toise : les tailles se comparent d'un coup d'œil."""
    rows = (len(chars) + cols - 1) // cols
    for r in range(rows):
        ry = y0 + r * (wall_h + label_h)
        w = cols * cell_w
        cid = S.uid("c")
        S.defs.append('<clipPath id="%s"><rect x="%s" y="%s" width="%s" height="%s" rx="18"/></clipPath>' % (cid, N(x0), N(ry), N(w), N(wall_h)))
        band = rect(x0, ry, w, wall_h, fill=WALL)
        fy = ry + wall_h - floor_h
        for k in range(1, 6):                      # toise : un trait tous les 50 px
            yy = fy - k * 50
            band += line(x0, yy, x0 + w, yy, stroke=tint(WALL, 0.45), sw=1.6, opacity=".7")
            band += text(x0 + 12, yy - 5, "%d" % (k * 50), 13, "Special Elite", fill=mix(INK, WALL, 0.55))
        band += rect(x0, fy, w, floor_h, fill=FLOOR)
        band += rect(x0, fy, w, 5, fill=shade(FLOOR, 0.25), opacity=".55")
        for k in range(1, cols * 3):
            xx = x0 + k * cell_w / 3.0
            band += line(xx, fy + 6, xx - 10, fy + floor_h, stroke=shade(FLOOR, 0.2), sw=1.4, opacity=".5")
        S.add(group(band, clip_path="url(#%s)" % cid))
        S.add(rect(x0, ry, w, wall_h, r=18, stroke=INK, sw=3))
        for c in range(cols):
            i = r * cols + c
            if i >= len(chars):
                break
            ch = chars[i]
            cx = x0 + c * cell_w + cell_w / 2.0
            gy = fy + 20
            b = ch["body"]
            S.add(at(ground_shadow(b.maxw * 0.78), cx, gy))
            S.add(at(ch["svg"], cx, gy - ch["float"] - b.bottom))
            S.add(text(cx, ry + wall_h + 32, ch["name"], 25, "Patrick Hand", anchor="middle"))
            S.add(text(cx, ry + wall_h + 55, ch["emo"], 19, "Caveat", fill=mix(INK, PAPER, 0.3), anchor="middle"))
    return y0 + rows * (wall_h + label_h)

def planche_fantomes(funcs, title, sub, name, cols=6):
    import fantomes
    rows = (len(funcs) + cols - 1) // cols
    S = Svg(60 + cols * 290 + 60, 150 + rows * 418 + 16)
    header(S, title, sub)
    lineup(S, [f(S) for f in funcs], 60, 150, cols)
    render(S.tostring(SCALE), os.path.join(OUT, name + ".png"), svg_out=os.path.join(HERE, "svg", name + ".svg"))

def tag(S, cx, y, label, ang=0.0):
    """Étiquette kraft pendue à la planche."""
    w = max(96, 22 + len(label) * 9.2)
    kraft = "#dcc7a2"
    g = path("M%s -4 Q%s 6 %s 16" % (N(-w / 2 + 14), N(-w / 2 + 8), N(-w / 2 + 13)), stroke=mix(INK, kraft, 0.3), sw=1.8)
    g += vol(S, "M%s 10 L%s 10 Q%s 10 %s 16 L%s 36 Q%s 42 %s 42 L%s 42 Q%s 42 %s 36 L%s 22 Z" % (
        N(-w / 2 + 12), N(w / 2 - 6), N(w / 2), N(w / 2), N(w / 2), N(w / 2), N(w / 2 - 6), N(-w / 2 + 6), N(-w / 2), N(-w / 2), N(-w / 2)),
        kraft, sw=2.2, dx=3, dy=2, t=0.18)
    g += circle(-w / 2 + 13, 21, 3.2, fill=PAPER, stroke=INK, sw=1.6)
    g += text(6, 33, label, 19, "Patrick Hand", anchor="middle")
    S.add(at(g, cx, y, rot=ang))

def planche_objets():
    import objets
    cols, cw, x0, y0, zone, rh = 7, 248, 62, 150, 206, 304
    W = x0 * 2 + cols * cw
    S = Svg(W, y0 + len(objets.OBJETS) * rh + 6)
    header(S, "Objets trouvés", "Vingt-huit objets du tapis, rangés par émotion. Partout la même main : un cerne, une ombre à droite, un reflet.")
    for r, (emo, funcs) in enumerate(objets.OBJETS):
        ry = y0 + r * rh
        ys = ry + zone
        back = mix(WALL, EMO[emo], 0.16)
        sh = S.lin(0, ry, 0, ry + 46, [(0, SHADOW, 0.16), (1, SHADOW, 0)])
        S.add(rect(x0, ry, W - 2 * x0, zone, r=14, fill=back) + rect(x0, ry, W - 2 * x0, 46, r=14, fill="url(#%s)" % sh))
        S.add(rect(x0, ry, W - 2 * x0, zone, r=14, stroke=INK, sw=3))
        # planche : dessus (fuyant vers le mur) puis chant
        S.add(path("M%s %s L%s %s L%s %s L%s %s Z" % (N(x0 + 12), N(ys - 16), N(W - x0 - 12), N(ys - 16), N(W - x0 + 8), N(ys), N(x0 - 8), N(ys)),
                   fill=tint(WOOD, 0.22), stroke=INK, sw=3))
        objs = [f(S) for f in funcs]
        for c, o in enumerate(objs):
            cx = x0 + c * cw + cw / 2.0
            S.add(ellipse(cx + 5, ys - 7, o["w"] * 0.95, 5.5, fill=SHADOW, opacity=".28", filter="url(#soft3)"))
            S.add(at(cast(o["svg"]), cx, ys - 9))
        grain = "".join(line(x0 + 20 + i * 157, ys + 5 + (i % 3) * 5, x0 + 90 + i * 157, ys + 5 + (i % 3) * 5, stroke=shade(WOOD, 0.3), sw=1.6, opacity=".5") for i in range(11))
        S.add(vol(S, rr_d(x0 - 8, ys, W - 2 * x0 + 16, 24, 5), WOOD, sw=3, dx=4, dy=4, extra=grain))
        for c, o in enumerate(objs):
            cx = x0 + c * cw + cw / 2.0
            tag(S, cx, ys + 22, o["name"], (-2.5, 1.5, -1, 2.5, -1.5, 1, -2)[c])
        lab = rect(0, 0, 118, 36, r=5, fill=CREAM, stroke=INK, sw=2.2) + circle(19, 18, 8, fill=EMO[emo], stroke=INK, sw=2)
        lab += text(36, 25, emo.capitalize(), 21, "Special Elite") + circle(59, 0, 4.5, fill=BRICK, stroke=INK, sw=1.8)
        S.add(at(lab, x0 + 16, ry + 13, rot=-2))
    render(S.tostring(SCALE), os.path.join(OUT, "planche_v3_objets.png"), svg_out=os.path.join(HERE, "svg", "planche_v3_objets.svg"))

def planche_decor(key, title, sub, caption, cat_note, light="#f6efd6"):
    import decor
    S = Svg(1400, 150 + 720 + 92)
    header(S, title, sub)
    cid = S.uid("c")
    S.defs.append('<clipPath id="%s"><rect x="0" y="0" width="1280" height="720" rx="14"/></clipPath>' % cid)
    scene, cam = decor.DECORS[key](S)
    ui = decor.ui_panel(S) + decor.cat_medallion(S, 1080, 300, 132, light)
    ui += text(1080, 474, "Le chat, en grand", 26, "Patrick Hand", anchor="middle")
    for i, ln in enumerate(cat_note):
        ui += text(1080, 502 + i * 24, ln, 19, "Patrick Hand", fill=mix(INK, PAPER, 0.3), anchor="middle")
    S.add(at(group(scene + ui, clip_path="url(#%s)" % cid) + rect(0, 0, 1280, 720, r=14, stroke=INK, sw=3.5), 60, 150))
    for i, ln in enumerate(caption):
        S.add(text(60, 150 + 720 + 40 + i * 28, ln, 22, "Patrick Hand", fill=mix(INK, PAPER, 0.2)))
    render(S.tostring(1.5), os.path.join(OUT, "planche_v3_decor_%s.png" % key), svg_out=os.path.join(HERE, "svg", "planche_v3_decor_%s.svg" % key))

def do_decors(keys=("a", "b")):
    import decor
    if "a" in keys and "a" in decor.DECORS:
        planche_decor("a", "Décor A, le sous-sol un matin",
                      "Une vraie pièce : point de fuite au centre de l'écran, horizon haut, on voit le dessus du guichet et du tapis.",
                      ["Lumière : la fenêtre du mur de gauche. Toutes les ombres partent vers la droite, et le soleil dessine un carré sur le mur du fond.",
                       "Cinq plans : le tapis roulant et ses objets, le guichet et la suspension, l'âme, les classeurs, les murs."],
                      ["Il dort sur l'horloge arrêtée à 4 h 04,", "dans le carré de soleil."])
    if "b" in keys and "b" in decor.DECORS:
        planche_decor("b", "Décor B, les archives un soir",
                      "Autre heure, autre humeur : les rayonnages d'archives et le parquet fuient vers le fond, la lune est à la fenêtre.",
                      ["Lumière : la lampe du guichet, à gauche. Les ombres partent à l'opposé, vers la droite, et le fond reste bleu et calme.",
                       "Cinq plans : le tapis roulant et ses objets, le guichet et sa lampe, l'âme, l'horloge de parquet, les murs."],
                      ["Il dort tout en haut de l'horloge de parquet,", "la queue dans le vide."], light="#cfd6e6")

def dab(S, w, h, col, seed=1, sw=3.0):
    """Touche de gouache : un pâté un peu irrégulier, du relief, trois traînées de pinceau."""
    r = random.Random(seed)
    pts = []
    for i in range(14):
        a = 2 * math.pi * i / 14
        ca, sa = math.cos(a), math.sin(a)
        k = (abs(ca) ** 3.2 + abs(sa) ** 3.2) ** (-1 / 3.2)
        j = 1 + r.uniform(-0.05, 0.05)
        pts.append((ca * k * w / 2 * j, sa * k * h / 2 * j))
    streak = WHITE if sum(hex2rgb(col)) < 640 else SHADOW          # lisible aussi sur les teintes très claires
    ex = ""
    for k_ in range(3):
        y = -h * 0.24 + k_ * h * 0.22 + r.uniform(-3, 3)
        ex += path("M%s %s Q%s %s %s %s" % (N(-w * 0.37), N(y), N(0), N(y - 6 + r.uniform(-3, 3)), N(w * 0.35), N(y + r.uniform(-3, 3))),
                   stroke=streak, sw=h * 0.075, opacity=".12")
    return vol(S, blob(pts), col, sw=sw, dx=7, dy=6, t=0.2, extra=ex)

def planche_palette():
    muted = mix(INK, PAPER, 0.3)
    S = Svg(1860, 1128)
    header(S, "La palette", "Celle du style A, à peine plus pastel. Derrière chaque touche, la couleur d'avant.")
    base = [("Papier", "#e9e3d3", PAPER, "le fond de tout"), ("Encre", "#3a3330", INK, "le cerne, jamais noir"),
            ("Ocre", "#d9a441", OCRE, "le laiton, la joie"), ("Sarcelle", "#4f8a8b", TEAL, "le métal peint, le tapis"),
            ("Brique", "#b8574a", BRICK, "le tampon, les accents"), ("Bleu poussière", "#5a86b8", BLUE, "la nuit, le regret")]
    y1 = 150
    for i, (name, old, new, use) in enumerate(base):
        cx = 60 + i * 290 + 145
        S.add(at(dab(S, 112, 78, old, seed=i + 20, sw=2.4), cx - 62, y1 + 58, rot=-7))
        S.add(text(cx - 86, y1 + 12, "avant", 25, "Caveat", fill=muted, anchor="end"))
        S.add(text(cx - 78, y1 + 11, old, 17, "Special Elite", fill=muted))
        S.add(ellipse(cx + 26, y1 + 196, 86, 8, fill=SHADOW, opacity=".16", filter="url(#soft6)"))
        S.add(at(dab(S, 204, 142, new, seed=i + 1), cx + 16, y1 + 122, rot=(-3, 2, -2, 3, -1, 2)[i]))
        S.add(text(cx, y1 + 240, name, 28, "Patrick Hand", anchor="middle"))
        S.add(text(cx, y1 + 270, new, 22, "Special Elite", anchor="middle"))
        S.add(text(cx, y1 + 296, use, 20, "Patrick Hand", fill=muted, anchor="middle"))
        for k, (c, lab) in enumerate(((shade(new, 0.24), "ombre"), (new, "base"), (tint(new, 0.4), "lumière"))):
            x = cx - 99 + k * 68
            S.add(rect(x, y1 + 314, 62, 28, r=7, fill=c, stroke=INK, sw=2))
            S.add(text(x + 31, y1 + 360, lab, 16, "Patrick Hand", fill=muted, anchor="middle"))
    y2 = y1 + 416
    S.add(text(60, y2, "Les teintes dérivées", 30, "Special Elite"))
    deriv = [("Crème", CREAM), ("Blanc cassé", WHITE), ("Mur", WALL), ("Rose des joues", BLUSH), ("Bois clair", WOOD), ("Bois foncé", WOOD_D),
             ("Vert tendre", GREEN), ("Lilas", LILAC), ("Ardoise, le chat", SLATE), ("Ombre violette", SHADOW)]
    for i, (name, c) in enumerate(deriv):
        cx = 60 + i * 174 + 87
        S.add(at(dab(S, 116, 86, c, seed=i + 40, sw=2.6), cx, y2 + 74, rot=(-3, 2, -1, 3, -2, 1, -3, 2, -1, 2)[i]))
        S.add(text(cx, y2 + 148, name, 22, "Patrick Hand", anchor="middle"))
        S.add(text(cx, y2 + 172, c, 17, "Special Elite", fill=muted, anchor="middle"))
    y3 = y2 + 230
    S.add(text(60, y3, "Les quatre émotions", 30, "Special Elite"))
    for i, emo in enumerate(("joie", "regret", "fierté", "espoir")):
        cx = 60 + i * 206 + 103
        back = mix(WALL, EMO[emo], 0.16)
        S.add(rect(cx - 82, y3 + 26, 164, 112, r=12, fill=back, stroke=INK, sw=2.4))
        S.add(at(dab(S, 74, 74, EMO[emo], seed=i + 60, sw=2.6), cx, y3 + 80))
        S.add(text(cx, y3 + 170, emo.capitalize(), 24, "Patrick Hand", anchor="middle"))
        S.add(text(cx, y3 + 194, EMO[emo], 17, "Special Elite", fill=muted, anchor="middle"))
        S.add(text(cx - 4, y3 + 218, "étagère", 18, "Patrick Hand", fill=muted, anchor="end"))
        S.add(text(cx + 2, y3 + 218, back, 16, "Special Elite", fill=muted))
    S.add(text(960, y3, "Le relief, en quatre gestes", 30, "Special Elite"))
    ball = ell_d(0, 0, 50, 50)
    steps = ["1. l'aplat", "2. l'ombre, à droite", "3. le cerne brun", "4. le reflet, l'ombre portée"]
    for i, lab in enumerate(steps):
        cx = 960 + i * 210 + 105
        g = ""
        if i == 3:
            g += ellipse(12, 52, 50, 9, fill=SHADOW, opacity=".3", filter="url(#soft3)")
        g += path(ball, fill=OCRE) if i == 0 else vol(S, ball, OCRE, sw=3.2 if i >= 2 else 0, dx=11, dy=10)
        if i == 3:
            g += gloss(-19, -22, 11, 6.5, -38, 0.75) + path("M24 34 Q38 24 42 6", stroke=tint(OCRE, 0.5), sw=3, opacity=".6")
        S.add(at(g, cx, y3 + 88))
        S.add(text(cx, y3 + 176, lab, 22, "Patrick Hand", anchor="middle"))
    S.add(text(960, y3 + 218, "La lumière vient toujours d'en haut à gauche.", 19, "Patrick Hand", fill=muted))
    S.add(text(60, y3 + 266, "Jamais de noir pur ni de gris neutre : les ombres sont violettes (%s mêlé à la couleur), et même le chat est ardoise." % SHADOW,
               22, "Patrick Hand", fill=mix(INK, PAPER, 0.2)))
    render(S.tostring(SCALE), os.path.join(OUT, "planche_v3_palette.png"), svg_out=os.path.join(HERE, "svg", "planche_v3_palette.svg"))

def do_fantomes():
    import fantomes
    planche_fantomes(fantomes.ANIMAUX, "Âmes à poil et à plume",
                     "Dix-huit bêtes, de la souris à l'ours. Sous la toise, personne n'a la même taille ni la même couleur.",
                     "planche_v3_fantomes_1")
    planche_fantomes(fantomes.HUMAINS, "Âmes à chapeau",
                     "Dix-huit humains. Chaque coiffe est posée sur le crâne, un peu de travers, avec son ombre.",
                     "planche_v3_fantomes_2")

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    os.makedirs(os.path.join(HERE, "svg"), exist_ok=True)
    if what in ("fantomes", "all"):
        do_fantomes()
        print("fantomes ok")
    if what in ("objets", "all"):
        planche_objets()
        print("objets ok")
    if what in ("decor", "all"):
        do_decors(tuple(sys.argv[2:]) or ("a", "b"))
        print("decor ok")
    if what in ("palette", "all"):
        planche_palette()
        print("palette ok")
    if what == "test":
        import fantomes
        names = sys.argv[2:] or [f.__name__ for f in fantomes.ANIMAUX + fantomes.HUMAINS]
        cols = min(6, len(names))
        rows = (len(names) + cols - 1) // cols
        S = Svg(60 + cols * 290 + 60, 30 + rows * 418 + 16)
        lineup(S, [getattr(fantomes, n)(S) for n in names], 60, 30, cols)
        render(S.tostring(1.0), os.path.join(TMP, "test.png"), svg_out=os.path.join(TMP, "test.svg"))
        print("ok", S.w, S.h)
