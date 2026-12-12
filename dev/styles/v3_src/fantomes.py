# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — les âmes. Chaque fonction dessine un personnage dans son repère local
(x = 0 au centre de la tête, y = 0 au sommet du crâne) et renvoie un dict : name, emo, svg, body, top, float."""
from kit import *

def P(name, emo, svg, body, top=0, flo=24):
    return dict(name=name, emo=emo, svg=svg, body=body, top=top, float=flo)

# ------------------------------------------------------------ yeux animés
# Chaque âme se dessine dans deux états : yeux="base" (celui des planches) et yeux="alt", l'autre état des yeux,
# que le jeu montre un instant. Une âme aux yeux ouverts les ferme (clignement) ; une âme qui sourit les yeux clos
# les ouvre. Seuls les yeux changent : tout le reste du dessin est identique au pixel près.
def yx(yeux, base, alt):
    return alt if yeux == "alt" else base

def clos(cx, cy, gap, s=1.0, col=INK):
    """Clignement : deux paupières closes (arcs tombants) à la place d'yeux ouverts."""
    return eyes("calm", cx, cy + 1.0 * s, gap, s, col=col)

def ouverts(cx, cy, gap, s=1.0, col=INK, look=(0, -0.5)):
    """Deux yeux ouverts, pour une âme qui les garde clos en souriant."""
    return eyes("dot", cx, cy, gap, s, col=col, look=look)

def fiers(cx, cy, gap, s=1.0, lid=0.2, look=(0.0, 0.0), col=INK):
    """Deux yeux ouverts et fiers (kit.eye_fier) : les âmes de Fierté (11 déc. 2026, avant : yeux clos, « endormies »).
    Leur état alt est le clignement (clos)."""
    return "".join(eye_fier(cx + sg * gap / 2.0, cy, sg, s, col, lid=lid, look=look) for sg in (-1, 1))

def clos_rond(x, y, r, col, sw=2.6):
    """Œil rond à paupière (hibou, grenouille, poisson) : la paupière recouvre tout le globe."""
    return circle(x, y, r, fill=col, stroke=INK, sw=sw) + path(
        "M%s %s Q%s %s %s %s" % (N(x - r * 0.72), N(y + r * 0.12), N(x), N(y + r * 0.62), N(x + r * 0.72), N(y + r * 0.12)), stroke=INK, sw=sw)

# ============================================================ animaux
def g_chat(S, yeux="base"):
    # Chat roux tigré. Le chat noir est réservé à celui qui dort sur le guichet : il n'y en a aucun parmi les clients.
    b = Body(wh=60, hh=54, H=168, keys=[(105, 64), (168, 70)], k=2.15, hem=[(1, 13), (1, 15), (1, 13), (1, 15)])
    col, dark, cream, pink = "#efb679", "#cf8748", "#fbeeda", "#e9a3a5"
    back = ear_tri(-33, 14, 36, 42, -6, col, pink) + ear_tri(33, 14, 36, 42, 6, col, pink)
    back += ring_tail(S, [(38, 152), (64, 154), (84, 138), (88, 112), (78, 94)], 15, 12, col, dark, rings=(0.28, 0.5, 0.72), rw=6.5)
    mid = ellipse(0, 158, 36, 50, fill=cream, opacity=".7") + ellipse(0, 81, 21, 13, fill=cream, opacity=".85")
    mid += path("M-14 6 Q-13 18 -10 27 M0 0 L0 24 M14 6 Q13 18 10 27", stroke=dark, sw=5, opacity=".8")
    for sg in (-1, 1):
        mid += path("M%s 62 Q%s 66 %s 64 M%s 74 Q%s 77 %s 78" % (N(sg * 64), N(sg * 54), N(sg * 45), N(sg * 66), N(sg * 56), N(sg * 48)),
                    stroke=dark, sw=4, opacity=".7")
        for i, yy in enumerate((102, 121, 140)):
            mid += path("M%s %s Q%s %s %s %s" % (N(sg * 76), N(yy - 5), N(sg * 60), N(yy + 1), N(sg * (48 - i * 3)), N(yy + 9)),
                        stroke=dark, sw=5.5, opacity=".75")
    face = yx(yeux, eyes("happy", 0, 62, 46, 1.15), ouverts(0, 62, 46, 1.05))
    face += nose_tri(0, 75, 0.8, pink)
    face += mouth("cat", 0, 80, 0.75, sw=2.4)
    face += whiskers(0, 79, 32, 1.0, sw=1.6, n=2, ln=20)
    face += cheeks(0, 77, 80, 1.0, op=0.5)
    if yeux == "fache":       # il boude : sourcils froncés, moue (planche du 9 déc. 2026)
        face = fache(0, 63, 46, 81, 1.1, ms=0.75, cheek=(77, 80, 1.0)) + nose_tri(0, 75, 0.8, pink)
        face += whiskers(0, 79, 32, 1.0, sw=1.6, n=2, ln=20)
    svg = ghost(S, b, col, back=back, mid=mid, front=face)
    return P("Chat roux", "joie", svg, b, top=32, flo=26)

def g_chien(S, yeux="base"):
    b = Body(wh=66, hh=60, H=186, keys=[(120, 72), (186, 78)], k=2.3, hem=[(1, 14), (1.2, 16), (1, 13), (1.1, 16)])
    col, ear = "#dcae7a", "#b8835a"
    ears_ = ""
    for sg in (-1, 1):
        pts = [(sg * 36, 5), (sg * 58, 3), (sg * 77, 30), (sg * 81, 70), (sg * 70, 97), (sg * 56, 92), (sg * 52, 60), (sg * 45, 30)]
        ears_ += vol(S, blob(pts), ear, sw=3.2, dx=4, dy=3)
    mid = ellipse(0, 88, 28, 22, fill="#f4e2c4")
    mid += ellipse(-24, 62, 15, 18, rot=-12, fill=mix(ear, col, 0.3))
    face = brows("sad", 0, 45, 48, 1.0) + yx(yeux, eyes("dot", 0, 62, 48, 1.08, look=(0, 1)), clos(0, 62, 48, 1.1))
    face += ellipse(0, 78, 8.5, 6, fill=INK) + circle(-2.6, 76.3, 1.7, fill=WHITE, opacity=".8")
    face += path("M0 84 L0 90", stroke=INK, sw=2.4) + mouth("frown", 0, 95, 0.9, sw=2.6)
    face += tear(27, 79, 0.9)
    collar = scarf(S, b, 124, 11, BRICK, sag=9, grow=2) + circle(0, 146, 7, fill=OCRE, stroke=INK, sw=2.4) + circle(-2, 144, 1.8, fill=WHITE, opacity=".7")
    if yeux == "fache":       # il boude : sourcils froncés, moue sous la truffe (âmes fâchées, lot 2)
        face = fache(0, 62, 48, 92, 1.12, ms=0.85, cheek=(82, 64, 0.95))
        face += ellipse(0, 78, 8.5, 6, fill=INK) + circle(-2.6, 76.3, 1.7, fill=WHITE, opacity=".8") + path("M0 84 L0 88.5", stroke=INK, sw=2.4)
    svg = ghost(S, b, col, mid=mid, front=collar + ears_ + face)
    return P("Chien", "regret", svg, b, top=4, flo=22)

def g_souris(S, yeux="base"):
    b = Body(wh=44, hh=42, H=116, keys=[(80, 47), (116, 50)], k=2.1, hem=[(1, 10), (1, 12), (1, 10)])
    col, pink = "#b4c0d4", "#eab5b3"
    back = ""
    for sg in (-1, 1):
        back += circle(sg * 38, 4, 25, fill=col, stroke=INK, sw=3.2) + circle(sg * 38, 4, 15.5, fill=pink)
    back += tube("M34 102 C66 114 86 96 72 80 C62 70 50 82 60 90", 4.2, "#e8aaa8", INK, 2.2)
    face = yx(yeux, eyes("big", 0, 50, 36, 0.92, look=(0, -1.5)), clos(0, 50, 36, 1.0)) + cheeks(0, 62, 60, 0.85)
    face += rect(-3.7, 68.5, 3.4, 5.5, r=1, fill=WHITE, stroke=INK, sw=1.4) + rect(0.3, 68.5, 3.4, 5.5, r=1, fill=WHITE, stroke=INK, sw=1.4)
    face += ellipse(0, 60.5, 4.4, 3.3, fill="#e58f93") + path("M0 64 L0 67.5", stroke=INK, sw=2)
    face += path("M-6 67 Q0 70.5 6 67", stroke=INK, sw=2.2)
    face += whiskers(0, 63, 18, 0.8, sw=1.5, n=2, ln=22)
    if yeux == "fache":       # elle boude : sourcils froncés, moue au-dessus des deux dents (planche du 9 déc. 2026)
        face = fache(0, 51, 36, 66, 0.95, ms=0.6, cheek=(62, 60, 0.85))
        face += rect(-3.7, 69.5, 3.4, 5.5, r=1, fill=WHITE, stroke=INK, sw=1.4) + rect(0.3, 69.5, 3.4, 5.5, r=1, fill=WHITE, stroke=INK, sw=1.4)
        face += ellipse(0, 60.5, 4.4, 3.3, fill="#e58f93") + whiskers(0, 63, 18, 0.8, sw=1.5, n=2, ln=22)
    svg = ghost(S, b, col, back=back, front=face + sparkle(44, -24, 6.5))
    return P("Souris", "espoir", svg, b, top=24, flo=34)

def g_lapin(S, yeux="base"):
    b = Body(wh=50, hh=52, H=172, keys=[(108, 54), (172, 62)], k=2.05, lean=5, hem=[(1, 12), (1, 14), (1.1, 12), (1, 14)])
    col, pink = "#f5ddd3", "#eeaeb0"
    back = path(blob([(-33, 14), (-42, -22), (-38, -58), (-27, -72), (-17, -58), (-12, -22), (-13, 14)]), fill=col, stroke=INK, sw=3.2)
    back += path(blob([(-28, 2), (-33, -24), (-31, -50), (-27, -59), (-22, -50), (-20, -24), (-20, 2)]), fill=pink)
    back += path(blob([(12, 14), (15, -18), (25, -44), (39, -53), (52, -46), (45, -30), (39, -6), (36, 14)]), fill=col, stroke=INK, sw=3.2)
    back += path(blob([(20, 2), (22, -18), (30, -37), (38, -41), (34, -22), (30, 2)]), fill=pink)
    back += vol(S, blob([(29, -46), (43, -59), (62, -53), (77, -33), (79, -14), (69, -11), (57, -27), (42, -37)]), col, sw=3.2, dx=3, dy=3, t=0.16)
    back += circle(58, 150, 15, fill=WHITE, stroke=INK, sw=3)
    face = yx(yeux, eyes("happy", 0, 64, 40, 1.05), ouverts(0, 64, 40, 1.0)) + cheeks(0, 77, 66, 0.95)
    face += nose_tri(0, 75, 0.75, "#e58f93") + path("M0 78 L0 83 M-7 83 Q-3.5 88 0 83 Q3.5 88 7 83", stroke=INK, sw=2.3)
    face += rect(-4.2, 86.5, 3.9, 6.5, r=1.2, fill=WHITE, stroke=INK, sw=1.5) + rect(0.3, 86.5, 3.9, 6.5, r=1.2, fill=WHITE, stroke=INK, sw=1.5)
    face += whiskers(0, 80, 26, 0.9, sw=1.5, n=2, ln=20)
    if yeux == "fache":       # il boude : sourcils froncés, moue au-dessus des deux dents (âmes fâchées, lot 2)
        face = fache(0, 64, 40, 83.5, 1.05, ms=0.7, cheek=(77, 66, 0.95))
        face += nose_tri(0, 75, 0.75, "#e58f93") + path("M0 78 L0 80.5", stroke=INK, sw=2.3)
        face += rect(-4.2, 87.6, 3.9, 5.6, r=1.2, fill=WHITE, stroke=INK, sw=1.5) + rect(0.3, 87.6, 3.9, 5.6, r=1.2, fill=WHITE, stroke=INK, sw=1.5)
        face += whiskers(0, 80, 26, 0.9, sw=1.5, n=2, ln=20)
    svg = ghost(S, b, col, back=back, front=face)
    return P("Lapin", "joie", svg, b, top=74, flo=24)

def g_hibou(S, yeux="base"):
    b = Body(wh=72, hh=48, H=150, keys=[(96, 80), (150, 72)], k=3.0, hem=[(1, 11), (1, 13), (1, 12), (1, 13), (1, 11)])
    col, dark, cream = "#b99b7b", "#8f7257", "#f5e8cf"
    back = ear_tri(-52, 18, 34, 34, -12, col, None) + ear_tri(52, 18, 34, 34, 12, col, None)
    for sg in (-1, 1):
        back += vol(S, blob([(sg * 70, 74), (sg * 92, 98), (sg * 90, 134), (sg * 72, 150), (sg * 64, 110)]), dark, sw=3.2)
    mid = path("M-76 6 Q-40 16 0 44 Q40 16 76 6 L76 -10 L-76 -10 Z", fill=dark, opacity=".55")
    mid += circle(-27, 58, 27, fill=cream) + circle(27, 58, 27, fill=cream)
    for r_ in range(3):
        n = 5 - r_
        mid += path(scallops(-n * 11, n * 11, 100 + r_ * 15, n, 5.5), stroke=dark, sw=2.4, opacity=".7")
    face = ""
    for sg in (-1, 1):
        x = sg * 27
        if yeux == "alt":
            face += clos_rond(x, 58, 13.5, cream)
            continue
        face += circle(x, 58, 13.5, fill=WHITE, stroke=INK, sw=2.6)
        face += circle(x - sg * 1.5, 61, 7.5, fill=INK) + circle(x - sg * 1.5 - 2.5, 58.5, 2.5, fill=WHITE)
        face += lid(x, 58, 13.5, cream, sg, inner=-7, outer=0)
    face += path("M-7 68 Q0 64 7 68 Q3 82 0 84 Q-3 82 -7 68 Z", fill=OCRE, stroke=INK, sw=2.4)
    face += tear(44, 78, 0.85)
    if yeux == "fache":       # il boude : paupières en biais, sourcils froncés au-dessus des grands yeux, bec pincé (lot 2)
        face = ""
        for sg in (-1, 1):
            x = sg * 27
            face += circle(x, 58, 13.5, fill=WHITE, stroke=INK, sw=2.6)
            face += circle(x - sg * 1.5, 61, 7.5, fill=INK) + circle(x - sg * 1.5 - 1.8, 64, 2.2, fill=WHITE, opacity=".9")
            face += lid(x, 58, 13.5, cream, sg, inner=-1, outer=-9)
            face += path("M%s 46 Q%s 38.5 %s 35.5" % (N(sg * 11), N(sg * 26), N(sg * 42)), stroke=INK, sw=4.2, stroke_linecap="round")
        face += cheeks(0, 77, 82, 1.0, col=mix(BLUSH, BRICK, 0.22), op=0.72)
        face += path("M-5.5 68.5 Q0 65 5.5 68.5 Q2.4 78.5 0 80.5 Q-2.4 78.5 -5.5 68.5 Z", fill=OCRE, stroke=INK, sw=2.4)
        face += path("M-3 74.5 Q0 72.6 3 74.5", stroke=INK, sw=1.6, stroke_linecap="round")
    svg = ghost(S, b, col, back=back, mid=mid, front=face, glint=False)
    return P("Hibou", "regret", svg, b, top=18, flo=22)

def g_renard(S, yeux="base"):
    b = Body(wh=56, hh=50, H=168, keys=[(86, 68), (126, 58), (168, 64)], k=2.0, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, dark, cream = "#e49d6e", "#7b564b", "#f9eedb"
    back = ear_tri(-34, 16, 38, 52, -9, col, dark) + ear_tri(34, 16, 38, 52, 9, col, dark)
    tail = blob([(40, 150), (68, 162), (98, 146), (110, 110), (98, 72), (80, 60), (72, 84), (78, 112), (62, 134)])
    tip = path(blob([(60, 96), (76, 86), (96, 90), (116, 96), (112, 50), (70, 44)]), fill=cream)
    back += vol(S, tail, col, sw=3.2, extra=tip)
    mid = path(blob([(-74, 86), (-44, 68), (-12, 80), (0, 74), (12, 80), (44, 68), (74, 86), (52, 108), (22, 114), (0, 104), (-22, 114), (-52, 108)]), fill=cream)
    face = brows("firm", 0, 51, 44, 0.95) + yx(yeux, fiers(0, 65, 44, 0.95, lid=0.24, look=(0.8, 0)), clos(0, 64, 44, 1.0))
    face += ellipse(0, 81, 7, 5, fill=INK) + circle(-2.2, 79.6, 1.5, fill=WHITE, opacity=".8")
    face += mouth("smirk", 1, 90, 0.8, sw=2.6)
    if yeux == "fache":       # il boude : sourcils froncés, moue sous la truffe (âmes fâchées, lot 2)
        face = fache(0, 65, 44, 90, 1.0, ms=0.75, cheek=(80, 68, 0.9))
        face += ellipse(0, 81, 7, 5, fill=INK) + circle(-2.2, 79.6, 1.5, fill=WHITE, opacity=".8")
    svg = ghost(S, b, col, back=back, mid=mid, front=face)
    return P("Renard", "fierté", svg, b, top=40, flo=24)

def g_ours(S, yeux="base"):
    b = Body(wh=80, hh=66, H=204, keys=[(130, 92), (204, 96)], k=2.5, hem=[(1, 14), (1.1, 16), (1, 14), (1.1, 16), (1, 14)])
    col, cream = "#ab8262", "#eedcbd"
    back = ""
    for sg in (-1, 1):
        back += circle(sg * 60, 10, 25, fill=col, stroke=INK, sw=3.2) + circle(sg * 60, 10, 13.5, fill="#d3a58d")
    mid = ellipse(0, 96, 33, 26, fill=cream) + ellipse(0, 176, 52, 46, fill=cream, opacity=".5")
    face = brows("up", 0, 55, 46, 1.0) + yx(yeux, eyes("dot", 0, 72, 46, 1.1, look=(0, -1)), clos(0, 72, 46, 1.1))
    face += ellipse(0, 86, 11, 7.5, fill=INK) + circle(-3.2, 84, 2.1, fill=WHITE, opacity=".8")
    face += path("M0 93 L0 99 M-10 99 Q-5 106 0 99 Q5 106 10 99", stroke=INK, sw=2.6)
    face += cheeks(0, 92, 104, 1.1, op=0.45)
    if yeux == "fache":       # il boude : sourcils froncés, moue sous la truffe (planche du 9 déc. 2026)
        face = fache(0, 72, 46, 101, 1.15, ms=0.85, cheek=(92, 104, 1.1))
        face += ellipse(0, 86, 11, 7.5, fill=INK) + circle(-3.2, 84, 2.1, fill=WHITE, opacity=".8") + path("M0 93 L0 98", stroke=INK, sw=2.6)
    svg = ghost(S, b, col, back=back, mid=mid, front=face)
    return P("Ours", "espoir", svg, b, top=16, flo=20)

def g_grenouille(S, yeux="base"):
    b = Body(wh=60, hh=40, H=102, keys=[(72, 68), (102, 64)], k=2.7, hem=[(1, 10), (1, 12), (1, 10), (1, 12)])
    col, belly = "#a9c998", "#f0f1cb"
    back = circle(-30, 4, 22, fill=col, stroke=INK, sw=3.2) + circle(30, 4, 22, fill=col, stroke=INK, sw=3.2)
    mid = ellipse(0, 104, 42, 30, fill=belly, opacity=".85")
    mid += circle(-8, 22, 3, fill=shade(col, 0.2), opacity=".6") + circle(6, 16, 2.4, fill=shade(col, 0.2), opacity=".6") + circle(14, 26, 2, fill=shade(col, 0.2), opacity=".6")
    face = ""
    for sg in (-1, 1):
        face += circle(sg * 30, 7, 19.5, fill=col)
        face += yx(yeux, circle(sg * 30, 3, 14, fill=WHITE, stroke=INK, sw=2.6) + eye_big(sg * 30, 4, 8.5, look=(0, -1)),
                   clos_rond(sg * 30, 3, 14, tint(col, 0.3)))
    face += circle(-5, 40, 1.6, fill=INK) + circle(5, 40, 1.6, fill=INK)
    face += path("M-36 52 Q0 80 36 52", stroke=INK, sw=3.2) + path("M-39 50 Q-37 54 -33 54 M39 50 Q37 54 33 54", stroke=INK, sw=2.4)
    face += cheeks(0, 58, 96, 0.95, op=0.6)
    if yeux == "fache":       # elle boude : paupières en biais, sourcils froncés au-dessus des yeux, moue (lot 2)
        face = ""
        for sg in (-1, 1):
            x = sg * 30
            face += circle(x, 7, 19.5, fill=col)
            face += circle(x, 3, 14, fill=WHITE, stroke=INK, sw=2.6) + eye_big(x, 5, 8.5, look=(0, 1))
            face += lid(x, 3, 14, tint(col, 0.3), sg, inner=-1, outer=-9)
            face += path("M%s -2.5 Q%s -10 %s -11.5" % (N(sg * 15), N(sg * 28), N(sg * 41)), stroke=INK, sw=3.6, stroke_linecap="round")
        face += circle(-5, 40, 1.6, fill=INK) + circle(5, 40, 1.6, fill=INK)
        face += cheeks(0, 56, 96, 0.95, col=mix(BLUSH, BRICK, 0.22), op=0.72) + pout(0, 54, 1.25)
    svg = ghost(S, b, col, back=back, mid=mid, front=face, glint=False)
    return P("Grenouille", "joie", svg, b, top=20, flo=30)

def g_pingouin(S, yeux="base"):
    b = Body(wh=50, hh=52, H=150, keys=[(104, 68), (150, 60)], k=2.0, hem=[(1, 11), (1, 13), (1, 11), (1, 13)])
    col, belly = "#62749a", "#f8f2e4"
    back = ""
    for sg in (-1, 1):
        back += vol(S, blob([(sg * 56, 84), (sg * 80, 100), (sg * 90, 130), (sg * 76, 138), (sg * 60, 118)]), col, sw=3.2)
    mid = path(blob([(0, 44), (16, 34), (36, 44), (44, 70), (50, 110), (46, 170), (-46, 170), (-50, 110), (-44, 70), (-36, 44), (-16, 34)]), fill=belly)
    face = brows("up", 0, 50, 40, 0.9) + yx(yeux, fiers(0, 62, 40, 0.9, lid=0.16, look=(0, -0.6)), clos(0, 61, 40, 0.95))
    face += path("M-9 70 Q0 66 9 70 Q5 82 0 85 Q-5 82 -9 70 Z", fill=OCRE, stroke=INK, sw=2.4)
    face += cheeks(0, 74, 62, 0.9)
    sc = scarf(S, b, 100, 15, BRICK, sag=5, tail=(24, 34, 15, -12),
               extra="".join(line(x, 80, x - 8, 130, stroke=tint(BRICK, 0.55), sw=4) for x in range(-70, 90, 20)))
    if yeux == "fache":       # il boude : sourcils froncés, bec pincé (âmes fâchées, lot 2)
        face = fache(0, 62, 40, 0, 0.95, mouth_=False, cheek=(74, 62, 0.9))
        face += path("M-7.5 70.5 Q0 66.5 7.5 70.5 Q4 80.5 0 83 Q-4 80.5 -7.5 70.5 Z", fill=OCRE, stroke=INK, sw=2.4)
        face += path("M-4.2 77 Q0 74.4 4.2 77", stroke=INK, sw=1.8, stroke_linecap="round")
    svg = ghost(S, b, col, back=back, mid=mid, front=face + sc)
    return P("Pingouin", "fierté", svg, b, top=4, flo=22)

def g_poisson(S, yeux="base"):
    b = Body(wh=48, hh=50, H=122, keys=[(86, 56), (122, 42)], k=2.0, hem=[(1, 12, -0.2), (1, 15), (1, 12, 0.2)])
    col, fin, belly = "#8cbccb", "#6399ae", "#e9f3ef"
    rays = "".join(line(-4 + i * 7, 8, -12 + i * 9, -30, stroke=shade(fin, 0.3), sw=1.6, opacity=".7") for i in range(4))
    back = vol(S, blob([(-24, 12), (-12, -24), (10, -36), (22, -12), (28, 14)]), fin, sw=3.2, extra=rays)
    for sg in (-1, 1):
        back += vol(S, blob([(sg * 48, 80), (sg * 76, 64), (sg * 86, 86), (sg * 72, 102), (sg * 52, 98)]), fin, sw=3.2)
    mid = ellipse(0, 114, 34, 34, fill=belly, opacity=".7")
    for r_ in range(3):
        mid += path(scallops(-33 + (r_ % 2) * 5.5, 33 + (r_ % 2) * 5.5, 92 + r_ * 11, 6, 4), stroke=fin, sw=2, opacity=".75")
    face = ""
    for sg in (-1, 1):
        face += yx(yeux, circle(sg * 20, 54, 13, fill=WHITE, stroke=INK, sw=2.6) + eye_big(sg * 20, 53, 7.5, look=(0.5, -1.5)),
                   clos_rond(sg * 20, 54, 13, tint(col, 0.35)))
    face += mouth("o", 0, 73, 1.0) + cheeks(0, 72, 62, 0.85)
    bub = circle(46, -14, 5, stroke=fin, sw=2.2, fill=WHITE, fill_opacity=".5") + circle(58, -36, 7.5, stroke=fin, sw=2.2, fill=WHITE, fill_opacity=".5") + circle(48, -56, 4, stroke=fin, sw=2, fill=WHITE, fill_opacity=".5")
    if yeux == "fache":       # il boude : paupières en biais, sourcils froncés au-dessus des grands yeux, moue (lot 2)
        face = ""
        for sg in (-1, 1):
            x = sg * 20
            face += circle(x, 54, 13, fill=WHITE, stroke=INK, sw=2.6) + eye_big(x, 56, 7.5, look=(0, 0.5))
            face += lid(x, 54, 13, tint(col, 0.35), sg, inner=-1, outer=-8.5)
            face += path("M%s 41.5 Q%s 35.5 %s 33" % (N(sg * 6.5), N(sg * 19), N(sg * 34)), stroke=INK, sw=3.6, stroke_linecap="round")
        face += cheeks(0, 72, 62, 0.85, col=mix(BLUSH, BRICK, 0.22), op=0.72) + pout(0, 71, 0.95)
    svg = ghost(S, b, col, back=back, mid=mid, front=face + bub)
    return P("Poisson", "espoir", svg, b, top=38, flo=38)

def g_herisson(S, yeux="base"):
    b = Body(wh=54, hh=46, H=108, keys=[(78, 60), (108, 58)], k=2.2, hem=[(1, 10), (1, 12), (1, 10), (1, 12)])
    col, spk, spk2 = "#eed6b4", "#9c7c62", "#b89878"
    def spikes(rx, ry, n, dr, a0=150, a1=390):
        pts = []
        for i in range(2 * n + 1):
            a = math.radians(a0 + (a1 - a0) * i / (2.0 * n))
            r_ = 1.0 if i % 2 == 0 else 1.0 + dr
            pts.append((math.cos(a) * rx * r_, 56 + math.sin(a) * ry * r_))
        return poly(pts)
    back = path(spikes(62, 58, 13, 0.24), fill=spk, stroke=INK, sw=3)
    zig = [(-40 + i * 8, (24 if i % 2 else 12) + abs(i - 5) * 1.6) for i in range(1, 10)]
    d, edge, L, R = skullcap(b, 30, 30, grow=2.5, lift=4, front=zig)
    hood = path(d, fill=spk2, stroke=INK, sw=3)
    for i in range(7):
        a = math.radians(205 + i * 21.5)
        hood += line(math.cos(a) * 34, 44 + math.sin(a) * 30, math.cos(a) * 44, 44 + math.sin(a) * 40, stroke=spk, sw=2.4)
    ears_ = "".join(circle(sg * 47, 27, 10, fill=col, stroke=INK, sw=2.8) + circle(sg * 47, 27, 5, fill="#e9b4a8") for sg in (-1, 1))
    face = brows("sad", 0, 46, 36, 0.8) + yx(yeux, eyes("dot", 0, 58, 36, 0.9, look=(0, 1)), clos(0, 58, 36, 0.9))
    face += ellipse(0, 69, 7, 5.2, fill=INK) + circle(-2, 67.6, 1.5, fill=WHITE, opacity=".8")
    face += mouth("frown", 0, 80, 0.6, sw=2.4) + cheeks(0, 70, 66, 0.9)
    lf = leaf(34, -4, 20, 10, 38, OCRE)
    if yeux == "fache":       # il boude : sourcils froncés, moue sous la truffe (âmes fâchées, lot 2)
        face = fache(0, 58, 36, 79, 0.92, ms=0.65, cheek=(70, 66, 0.9))
        face += ellipse(0, 69, 7, 5.2, fill=INK) + circle(-2, 67.6, 1.5, fill=WHITE, opacity=".8")
    svg = ghost(S, b, col, back=back, mid=contact(d, 5, 0.22), front=hood + ears_ + face + lf)
    return P("Hérisson", "regret", svg, b, top=24, flo=30)

def g_tortue(S, yeux="base"):
    # La carapace est dans son dos (11 déc. 2026 ; avant, un grand disque brun sur le ventre) : elle dépasse des épaules
    # et des flancs, avec son rebord d'écailles ; devant, le plastron crème et ses plaques.
    b = Body(wh=44, hh=46, H=162, keys=[(72, 40), (112, 56), (162, 60)], k=2.2, hem=[(1, 11), (1, 13), (1, 11), (1, 13)])
    col, shell, plast = "#a8c69b", "#b98f5e", "#f2e3b4"
    cy, rx, rim, pd = 100, 78, 11, 28        # centre et demi-largeur de la carapace, largeur du rebord, profondeur des plaques
    def dome(a, d=0.0):       # point du bord de la carapace (un œuf large aux épaules, effilé vers le bas), rentré de d
        c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
        ry = 56 if s_ < 0 else 66
        return (math.copysign(abs(c) ** 0.75, c) * (rx - d), cy + math.copysign(abs(s_) ** 0.75, s_) * (ry - d * 0.9))
    def ring(a0, a1, d0, d1, n=5):      # morceau de couronne, entre les angles a0, a1 et les retraits d0, d1
        return blob([dome(a0 + (a1 - a0) * j / n, d0) for j in range(n + 1)] + [dome(a1 - (a1 - a0) * j / n, d1) for j in range(n + 1)])
    dk, lt = shade(shell, 0.34), tint(shell, 0.3)
    sc = ""
    for k_ in range(12):      # les grandes plaques du dos, plus claires, séparées par un sillon
        a0 = -180 + k_ * 30
        sc += path(ring(a0 + 2.5, a0 + 27.5, rim + 2.5, rim + pd), fill=lt, opacity=".65")
    sc += path(blob([dome(i * 360.0 / 36, rim) for i in range(36)]), stroke=dk, sw=2.6, opacity=".9")
    for i in range(12):       # le rebord et ses taches claires (celles de la planche validée)
        sc += circle(*dome(i * 30.0 + 15.0, rim * 0.5), r=3.0, fill=tint(shell, 0.4), opacity=".8")
    shp = blob([dome(i * 360.0 / 36) for i in range(36)])
    back = vol(S, shp, shell, sw=3.2, dx=6, dy=5, extra=sc)
    back += group(path(b.outline(), fill=SHADOW, opacity=".3", transform="translate(5 4)", filter="url(#soft3)"),
                  clip_path="url(#%s)" % S.clip(shp))     # l'ombre du corps sur la carapace
    pl = blob([(0, 89), (22, 91), (34, 101), (38, 118), (35, 138), (24, 153), (0, 159), (-24, 153), (-35, 138), (-38, 118), (-34, 101), (-22, 91)])
    plates = path("M0 91 L0 158 M-37 109 Q0 117 37 109 M-37 129 Q0 137 37 129 M-30 147 Q0 153 30 147", stroke=shade(plast, 0.35), sw=2.2, opacity=".8")
    face = brows("up", 0, 44, 34, 0.8) + yx(yeux, fiers(0, 54, 34, 0.85, lid=0.14, look=(0, -0.5)), clos(0, 53, 34, 0.9)) + mouth("smile", 0, 65, 0.75, sw=2.6) + cheeks(0, 64, 56, 0.8)
    mid = path("M-30 84 Q0 92 30 84", stroke=shade(col, 0.3), sw=2, opacity=".6")
    mid += vol(S, pl, plast, sw=2.6, dx=3, dy=3, extra=plates)
    if yeux == "fache":       # elle boude : sourcils froncés, moue (âmes fâchées, lot 2)
        face = fache(0, 54, 34, 63, 0.86, ms=0.64, cheek=(63, 56, 0.8))
    svg = ghost(S, b, col, back=back, mid=mid, front=face)
    return P("Tortue", "fierté", svg, b, top=0, flo=22)

def g_canard(S, yeux="base"):
    b = Body(wh=52, hh=50, H=138, keys=[(96, 62), (138, 62)], k=2.1, hem=[(1, 11), (1, 13), (1, 11), (1, 13)])
    col, bill = "#f3de96", "#e9a35d"
    back = taper([(-2, 6), (-8, -12), (-20, -18)], 9, 5, col, INK, 2.8) + taper([(2, 6), (2, -16), (-6, -27)], 9, 5, col, INK, 2.8) + taper([(6, 6), (12, -10), (24, -14)], 9, 5, col, INK, 2.8)
    for sg in (-1, 1):
        back += vol(S, blob([(sg * 54, 78), (sg * 78, 92), (sg * 84, 120), (sg * 68, 128), (sg * 58, 108)]), mix(col, bill, 0.25), sw=3.2)
    face = yx(yeux, eyes("happy", 0, 54, 44, 1.0), ouverts(0, 54, 44, 1.0)) + cheeks(0, 66, 76, 0.95)
    face += path("M-17 78 Q0 98 17 78 Z", fill=mix(BRICK, INK, 0.3), stroke=INK, sw=2.6)
    face += vol(S, blob([(-25, 72), (-12, 63), (0, 61), (12, 63), (25, 72), (22, 80), (0, 83), (-22, 80)]), bill, sw=2.8, dx=3, dy=3)
    face += circle(-4, 68, 1.4, fill=shade(bill, 0.5)) + circle(4, 68, 1.4, fill=shade(bill, 0.5))
    if yeux == "fache":       # il boude : sourcils froncés, bec pincé, le bas du bec avancé en moue (lot 2)
        face = fache(0, 55, 44, 0, 1.0, mouth_=False, cheek=(66, 76, 0.95))
        face += vol(S, blob([(-12, 75), (0, 73), (12, 75), (10, 81.5), (0, 84.5), (-10, 81.5)]), shade(bill, 0.12), sw=2.6, dx=2, dy=2)
        face += vol(S, blob([(-21, 73), (-11, 64.5), (0, 62.5), (11, 64.5), (21, 73), (16, 77.5), (0, 75.5), (-16, 77.5)]), bill, sw=2.8, dx=3, dy=3)
        face += circle(-4, 68, 1.4, fill=shade(bill, 0.5)) + circle(4, 68, 1.4, fill=shade(bill, 0.5))
    svg = ghost(S, b, col, back=back, front=face)
    return P("Canard", "joie", svg, b, top=28, flo=26)

def g_cochon(S, yeux="base"):
    b = Body(wh=66, hh=56, H=146, keys=[(104, 78), (146, 72)], k=2.4, hem=[(1, 13), (1, 14), (1, 13), (1, 14)])
    col, dark = "#f1bbb6", "#de979b"
    back = tube("M62 118 C88 116 96 92 80 88 C66 86 64 102 78 104", 5, dark, INK, 2.4)
    ears_ = ""
    for sg in (-1, 1):
        e = blob([(sg * 30, 10), (sg * 40, -14), (sg * 66, -16), (sg * 68, 12), (sg * 56, 30)])
        ears_ += vol(S, e, col, sw=3.2, dx=3, dy=3)
        ears_ += path(blob([(sg * 44, -6), (sg * 60, -8), (sg * 62, 10), (sg * 54, 20)]), fill=dark, opacity=".7")
    face = brows("up", 0, 46, 54, 0.9) + yx(yeux, eyes("big", 0, 60, 54, 0.95, look=(0, -1.5)), clos(0, 60, 54, 1.05))
    face += vol(S, ell_d(0, 82, 22, 15.5), dark, sw=2.8, dx=3, dy=3)
    face += ellipse(-7.5, 82, 3.2, 5, fill="#a9626d") + ellipse(7.5, 82, 3.2, 5, fill="#a9626d")
    face += mouth("soft", 0, 102, 1.0, sw=2.6) + cheeks(0, 84, 96, 1.05, col="#e58f93", op=0.6)
    if yeux == "fache":       # il boude : sourcils froncés, moue sous le groin (âmes fâchées, lot 2)
        face = fache(0, 60, 54, 103, 1.05, ms=0.85, cheek=(84, 96, 1.05))
        face += vol(S, ell_d(0, 82, 22, 15.5), dark, sw=2.8, dx=3, dy=3)
        face += ellipse(-7.5, 82, 3.2, 5, fill="#a9626d") + ellipse(7.5, 82, 3.2, 5, fill="#a9626d")
    svg = ghost(S, b, col, back=back, front=ears_ + face + sparkle(-62, -18, 6.5))
    return P("Cochon", "espoir", svg, b, top=18, flo=24)

def g_mouton(S, yeux="base"):
    b = Body(wh=56, hh=52, H=154, keys=[(100, 64), (154, 66)], k=2.2, hem=[(1, 13), (1, 14), (1, 13), (1, 14)])
    col, facec = "#f5eedd", "#a8948e"
    back = ""
    for a in range(170, 371, 25):
        x, y = math.cos(math.radians(a)) * 56, 50 + math.sin(math.radians(a)) * 52
        back += circle(x, y, 19, fill=col, stroke=INK, sw=3.2)
    mid = ellipse(0, 72, 37, 35, fill=facec)
    for cx_, cy_ in ((-38, 122), (30, 132), (-8, 142), (44, 112), (-46, 96)):
        mid += path("M%s %s q6 -8 12 0 q-3 5 -8 2" % (cx_, cy_), stroke=shade(col, 0.3), sw=2, opacity=".6")
    tuft = blob([(-46, 30), (-52, 12), (-36, -6), (-14, -12), (10, -12), (34, -6), (50, 10), (46, 30), (32, 38), (16, 30), (0, 40), (-16, 30), (-32, 38)])
    ears_ = ""
    for sg in (-1, 1):
        ears_ += vol(S, blob([(sg * 34, 52), (sg * 58, 46), (sg * 74, 58), (sg * 60, 70), (sg * 38, 64)]), facec, sw=2.8, dx=3, dy=3)
    face = brows("up", 0, 58, 34, 0.75, col="#3a3230") + yx(yeux, eyes("big", 0, 70, 34, 0.9, look=(0, -1.5)), clos(0, 70, 34, 0.95, col="#3a3230"))
    face += path("M-4 84 L0 88 L4 84 M0 88 L0 93 M-6 95 Q0 100 6 95", stroke="#3a3230", sw=2.4) + cheeks(0, 86, 52, 0.8, col="#e59c94", op=0.7)
    bell = path("M-64 112 Q0 132 64 112", stroke=INK, sw=10.5) + path("M-64 112 Q0 132 64 112", stroke=TEAL, sw=5.5)
    bell += path("M-9 138 Q-9 124 0 124 Q9 124 9 138 Z", fill=OCRE, stroke=INK, sw=2.4) + circle(0, 139, 2.6, fill=INK)
    if yeux == "fache":       # il boude : sourcils froncés, moue sous le nez (âmes fâchées, lot 2)
        face = fache(0, 70, 34, 96, 0.92, ms=0.7, col="#3a3230", cheek=(86, 52, 0.8))
        face += path("M-4 84 L0 88 L4 84 M0 88 L0 92.5", stroke="#3a3230", sw=2.4)
    svg = ghost(S, b, col, back=back, mid=mid + bell + contact(tuft, 5, 0.2), front=ears_ + vol(S, tuft, col, sw=3.2, dx=4, dy=4, t=0.14) + face)
    return P("Mouton", "espoir", svg, b, top=22, flo=24)

def g_elephant(S, yeux="base"):
    b = Body(wh=64, hh=60, H=192, keys=[(122, 74), (192, 82)], k=2.3, hem=[(1, 14), (1, 16), (1, 14), (1, 16), (1, 14)])
    col, pink = "#bab7cd", "#e9bcc0"
    back = ""
    for sg in (-1, 1):
        e = [(sg * 46, 18), (sg * 86, 6), (sg * 112, 40), (sg * 106, 90), (sg * 78, 108), (sg * 52, 92)]
        back += vol(S, blob(e), col, sw=3.2)
        back += path(blob([(sg * (62 + (x - sg * 62 * 1.0) * sg * 0.62) if False else (sg * 80 + (x - sg * 80) * 0.6), 56 + (y - 56) * 0.62) for x, y in e]), fill=pink, opacity=".85")
    tr = [(0, 66), (-2, 98), (3, 126), (18, 142), (33, 136), (33, 121)]
    trunk = taper(tr, 27, 14, col, INK, 3.2) + ellipse(0, 66, 12.5, 9, fill=col)
    for y_ in (92, 106, 120):
        trunk += path("M-9 %s Q0 %s 9 %s" % (y_, y_ + 4, y_ - 1), stroke=shade(col, 0.35), sw=2, opacity=".7")
    tusks = taper([(-20, 96), (-23, 110), (-30, 118)], 9, 4, CREAM, INK, 2.4) + taper([(20, 96), (25, 110), (33, 116)], 9, 4, CREAM, INK, 2.4)
    face = brows("sad", 0, 50, 68, 1.0) + yx(yeux, eyes("dot", 0, 66, 68, 1.05, look=(0, 1)), clos(0, 66, 68, 1.05)) + tear(-44, 84, 0.9)
    if yeux == "fache":       # il boude : sourcils froncés, joues roses, et il souffle « pff » par la trompe (lot 2)
        face = fache(0, 66, 68, 0, 1.1, mouth_=False, cheek=(86, 92, 1.0))
        face += circle(40, 113, 2.4, fill=WHITE, stroke=INK, sw=1.6) + circle(46.5, 106.5, 3.2, fill=WHITE, stroke=INK, sw=1.6) + circle(54.5, 98, 4.2, fill=WHITE, stroke=INK, sw=1.6)
    svg = ghost(S, b, col, back=back, front=tusks + trunk + face)
    return P("Éléphant", "regret", svg, b, top=4, flo=20)

def g_raton(S, yeux="base"):
    b = Body(wh=58, hh=50, H=156, keys=[(96, 64), (156, 66)], k=2.1, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, dark, cream = "#b0aca9", "#615966", "#f6eee0"
    back = ear_tri(-38, 16, 34, 34, -6, col, dark) + ear_tri(38, 16, 34, 34, 6, col, dark)
    back += ring_tail(S, [(40, 138), (72, 150), (98, 132), (102, 100), (90, 76)], 24, 17, col, dark)
    mid = path(blob([(-70, 40), (-30, 30), (0, 46), (30, 30), (70, 40), (70, 60), (-70, 60)]), fill=cream, opacity=".9")
    for sg in (-1, 1):
        mid += path(blob([(sg * 3, 60), (sg * 20, 46), (sg * 46, 46), (sg * 72, 58), (sg * 66, 78), (sg * 32, 82), (sg * 10, 74)]), fill=dark)
    mid += ellipse(0, 88, 24, 19, fill=cream)
    # yeux ouverts et fiers (11 déc. 2026) : le blanc crème sur le masque, la pupille en coin, la paupière du masque un peu baissée
    proud = "".join(ellipse(sg * 25, 62, 6.4, 7.4, fill=cream) + circle(sg * 25 + 1.7, 63.6, 3.7, fill=INK) + circle(sg * 25 + 0.5, 62.6, 1.3, fill=WHITE)
                    + lid(sg * 25, 62, 7.4, dark, sg, inner=-3.4, outer=-3.0, sw=2.2) for sg in (-1, 1))
    face = yx(yeux, proud, clos(0, 61, 50, 0.95, col=cream)) + ellipse(0, 79, 7, 5, fill=INK) + circle(-2.2, 77.6, 1.5, fill=WHITE, opacity=".8")
    face += mouth("smirk", 1, 88, 0.8, sw=2.6) + whiskers(0, 88, 34, 0.9, sw=1.5, n=2, ln=18)
    if yeux == "fache":       # il boude : yeux et sourcils froncés en crème sur le masque, moue sous la truffe (lot 2)
        face = fache(0, 62, 50, 0, 0.95, col=cream, mouth_=False, cheek=(86, 58, 0.8))
        face += "".join(circle(sg * 25, 64.6, 2.7, fill=INK) + circle(sg * 25 - 0.9, 63.8, 0.9, fill=WHITE) for sg in (-1, 1))
        face += ellipse(0, 79, 7, 5, fill=INK) + circle(-2.2, 77.6, 1.5, fill=WHITE, opacity=".8")
        face += pout(0, 88, 0.75) + whiskers(0, 88, 34, 0.9, sw=1.5, n=2, ln=18)
    svg = ghost(S, b, col, back=back, mid=mid, front=face)
    return P("Raton laveur", "fierté", svg, b, top=22, flo=24)

def g_chauve_souris(S, yeux="base"):
    b = Body(wh=44, hh=42, H=110, keys=[(78, 46), (110, 42)], k=2.1, hem=[(1, 10), (1, 13), (1, 10)])
    col, wing, pink = "#978aae", "#7c7096", "#dba9b9"
    back = ear_tri(-27, 14, 30, 46, -9, col, pink) + ear_tri(27, 14, 30, 46, 9, col, pink)
    for sg in (-1, 1):
        d = "M%s 56 Q%s 36 %s 30 Q%s 54 %s 74 Q%s 66 %s 84 Q%s 78 %s 98 Z" % (
            N(sg * 38), N(sg * 70), N(sg * 104), N(sg * 100), N(sg * 86), N(sg * 76), N(sg * 66), N(sg * 56), N(sg * 40))
        ribs = line(sg * 40, 58, sg * 86, 74, stroke=shade(wing, 0.35), sw=2, opacity=".7") + line(sg * 40, 60, sg * 66, 84, stroke=shade(wing, 0.35), sw=2, opacity=".7")
        back += vol(S, d, wing, sw=3.2, extra=ribs)
    face = yx(yeux, eyes("big", 0, 50, 34, 0.9, look=(0, -1)), clos(0, 50, 34, 0.95)) + cheeks(0, 60, 56, 0.8)
    face += path("M-9 64 Q0 73 9 64", stroke=INK, sw=2.6)
    face += path("M-6.5 66 L-4.5 71.5 L-2.5 67.5 Z M6.5 66 L4.5 71.5 L2.5 67.5 Z", fill=WHITE, stroke=INK, sw=1.2)
    if yeux == "fache":       # elle boude : sourcils froncés, moue, les deux crocs dépassent (lot 2)
        face = fache(0, 51, 34, 0, 0.95, mouth_=False, cheek=(60, 56, 0.8))
        face += path("M-6 66 L-4.6 70.2 L-3.3 66.6 Z M6 66 L4.6 70.2 L3.3 66.6 Z", fill=WHITE, stroke=INK, sw=1.2)
        face += pout(0, 65, 0.62)
    svg = ghost(S, b, col, back=back, front=face)
    return P("Chauve-souris", "joie", svg, b, top=34, flo=44)

# ============================================================ humains
def g_stagiaire(S, yeux="base"):
    b = Body(wh=50, hh=54, H=198, keys=[(110, 50), (160, 55), (198, 62)], k=2.4, lean=-7,
             hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hair = "#f4eee0", "#8a6249"
    d, edge, L, R = skullcap(b, 40, 32, grow=2.5, lift=5, front=[(-38, 28), (-20, 9), (4, 20), (30, 27)])
    hairs = vol(S, d, hair, sw=3, dx=4, dy=4) + path("M-18 10 Q-2 -2 22 2", stroke=shade(hair, 0.4), sw=2, opacity=".6")
    cow = taper([(4, -2), (9, -15), (22, -20)], 10, 5, hair, INK, 2.6)
    face = yx(yeux, eyes("dot", 0, 69, 38, 0.82), clos(0, 69, 38, 0.82)) + glasses(0, 68, 38, 13.5) + mouth("smile", 0, 88, 0.8) + cheeks(0, 86, 62, 0.85)
    badge = at(rect(-15, -9, 30, 18, r=3, fill=CREAM, stroke=INK, sw=2) + path("M-15 -4 L-15 -6 Q-15 -9 -12 -9 L12 -9 Q15 -9 15 -6 L15 -4 Z", fill=BRICK, stroke=INK, sw=2)
               + line(-9, 1.5, 9, 1.5, stroke=INK, sw=1.6, opacity=".7") + line(-9, 5.5, 3, 5.5, stroke=INK, sw=1.6, opacity=".7")
               + rect(-4, -13.5, 8, 5.5, r=1.5, fill="#c9c4bb", stroke=INK, sw=1.6), 20, 150, rot=-7)   # badge neutre : « 404 » est le guichet du joueur
    if yeux == "fache":       # il boude : sourcils froncés au-dessus des lunettes, moue (âmes fâchées, lot 2)
        face = "".join(eye_fache(sg * 19, 70, sg, 4.4, 5.4, sw=0) for sg in (-1, 1)) + glasses(0, 68, 38, 13.5)
        face += "".join(path("M%s 55.5 Q%s 49.9 %s 47.5" % (N(sg * 7), N(sg * 19), N(sg * 31)), stroke=INK, sw=3.4, stroke_linecap="round") for sg in (-1, 1))
        face += cheeks(0, 86, 62, 0.85, col=mix(BLUSH, BRICK, 0.22), op=0.72) + pout(0, 88, 0.75)
    svg = ghost(S, b, col, mid=contact(d, 5, 0.2), front=cow + hairs + face + bow(0, 122, 1.0) + badge)
    return P("Stagiaire", "espoir", svg, b, top=22, flo=22)

def g_vieille_dame(S, yeux="base"):
    b = Body(wh=52, hh=50, H=136, keys=[(88, 62), (136, 72)], k=2.2, lean=6, hem=[(1, 11), (1, 13), (1, 11), (1, 13), (1, 11)])
    col, hair, shawl = "#cdc4e2", "#f3eff3", BRICK
    d, edge, L, R = skullcap(b, 38, 38, grow=3, lift=4, front=[(-34, 27), (-14, 13), (0, 21), (14, 13), (34, 27)])
    bun = circle(0, -15, 17, fill=hair, stroke=INK, sw=3) + path("M-9 -21 Q0 -28 9 -21 M-6 -13 Q0 -18 6 -13", stroke=shade(hair, 0.4), sw=2)
    hairs = vol(S, d, hair, sw=3, dx=4, dy=3, t=0.2) + path("M0 -3 L0 20", stroke=shade(hair, 0.4), sw=2)
    xa, xb = b.xl(86) - 4, b.xr(86) + 4
    xc, xd = b.xl(124) - 4, b.xr(124) + 4
    mx = (xa + xb) / 2 + 2
    sh = "M%s 84 Q%s 98 %s 108 Q%s 98 %s 84 L%s 122 Q%s 134 %s 150 Q%s 134 %s 122 Z" % (
        N(xa), N(mx - 14), N(mx), N(mx + 14), N(xb), N(xd), N(mx + 30), N(mx), N(mx - 30), N(xc))
    fr = ""
    for i in range(1, 8):
        t = i / 8.0
        for sg in (-1, 1):
            x0 = mx + sg * (1 - t) * (xd - mx if sg > 0 else mx - xc)
            y0 = 150 - (1 - t) * 26 - 4 * t * (1 - t) * 4
            fr += line(x0, y0 - 3, x0 + sg * 1.5, y0 + 8, stroke=shade(shawl, 0.12), sw=2.6)
    dots = "".join(circle(mx + dx_, 118 + dy_, 2.4, fill=tint(shawl, 0.6)) for dx_, dy_ in ((-34, -8), (-18, 6), (18, 6), (34, -8), (0, 20), (-44, 6), (44, 6)))
    shawl_ = fr + vol(S, sh, shawl, sw=2.8, dx=4, dy=3, extra=dots) + circle(mx, 110, 6.5, fill=OCRE, stroke=INK, sw=2.4) + circle(mx - 2, 108, 1.8, fill=WHITE, opacity=".8")
    face = brows("up", 0, 49, 34, 0.8) + yx(yeux, fiers(0, 61, 34, 0.8, lid=0.16, look=(0, -0.4)), clos(0, 60, 34, 0.85)) + glasses(0, 61, 34, 11.5, sw=2.4) + mouth("smile", 0, 76, 0.7, sw=2.6) + cheeks(0, 74, 62, 0.85)
    if yeux == "fache":       # elle boude derrière ses lunettes : sourcils froncés au-dessus des montures, moue (agent fache3)
        face = "".join(eye_fache_seul(sg * 17, 61, sg, 0.85) for sg in (-1, 1)) + glasses(0, 61, 34, 11.5, sw=2.4)
        face += "".join(sourcil_fache(sg * 17, 61, sg, 0.85, up=9) for sg in (-1, 1)) + joues_fache(0, 74, 62, 0.85) + pout(0, 77, 0.65)
    svg = ghost(S, b, col, mid=contact(d, 5, 0.2), front=bun + hairs + face + shawl_)
    return P("Vieille dame", "fierté", svg, b, top=34, flo=22)

def g_enfant(S, yeux="base"):
    b = Body(wh=48, hh=46, H=112, keys=[(80, 50), (112, 54)], k=2.3, hem=[(1, 10), (1, 12), (1, 10), (1, 12)])
    col, cap, band, hair = "#f9dcc5", TEAL, OCRE, "#b0764f"
    d, edge, L, R = skullcap(b, 27, 20, grow=3.5, lift=7, sag=5)
    ribs = "".join(path("M%s 30 Q%s 4 %s -10" % (x, N(x * 0.85), N(x * 0.35)), stroke=shade(cap, 0.3), sw=2, opacity=".55") for x in (-34, -17, 0, 17, 34))
    locks = "".join(taper([(x, 26), (x + 2, 36), (x + 7, 40)], 10, 4, hair, INK, 2.4) for x in (-13, -2, 9))
    pom = circle(9, -15, 12.5, fill=CREAM, stroke=INK, sw=2.8) + path("M3 -19 q3 -4 7 -1 M10 -11 q4 -1 5 -5", stroke=shade(CREAM, 0.3), sw=1.8)
    beanie = pom + vol(S, d, cap, sw=3, dx=4, dy=4, extra=ribs) + tube(edge, 9.5, band, INK, 2.6)
    face = yx(yeux, eyes("dot", 0, 61, 36, 0.95, look=(0, -0.5)), clos(0, 61, 36, 0.95)) + freckles(0, 70, 52) + cheeks(0, 73, 62, 0.8, op=0.45)
    face += mouth("grin", 0, 72, 0.78, sw=2.6) + rect(-3.6, 72.6, 7.2, 4.4, r=1, fill=WHITE)
    if yeux == "fache":       # il boude sous son bonnet : sourcils froncés, moue (agent fache3)
        face = fache(0, 61, 36, 73, 0.95, ms=0.72, cheek=(73, 62, 0.8)) + freckles(0, 70, 52)
    svg = ghost(S, b, col, mid=contact(d, 6, 0.22), front=locks + beanie + face)
    return P("Enfant", "joie", svg, b, top=30, flo=30)

def g_cuisinier(S, yeux="base"):
    b = Body(wh=60, hh=56, H=184, keys=[(118, 86), (184, 88)], k=2.3, hem=[(1, 14), (1, 15), (1, 14), (1, 15), (1, 14)])
    col, white, mou = "#f8ecd0", "#fffaf0", "#8a6249"
    y = 25
    w = b._w(y, 1) + 3
    iry = w * 0.17
    band_d = "M%s %s L%s %s L%s %s L%s %s A%s %s 0 0 1 %s %s Z" % (N(-w), N(y), N(-w - 2), N(y - 30), N(w + 2), N(y - 30), N(w), N(y), N(w), N(iry), N(-w), N(y))
    puff = blob([(-w - 2, y - 26), (-w - 17, y - 42), (-w - 9, y - 66), (-24, y - 79), (4, y - 83), (w - 8, y - 73), (w + 16, y - 52), (w + 6, y - 27), (0, y - 20)])
    creases = "".join(path("M%s %s Q%s %s %s %s" % (x, y - 28, N(x * 1.25), y - 44, N(x * 1.1), y - 58), stroke=shade(white, 0.3), sw=2, opacity=".7") for x in (-30, -8, 16, 36))
    pleat = "".join(line(x, y - 32, x, y + 12, stroke=shade(white, 0.28), sw=1.8, opacity=".6") for x in (-36, -18, 0, 18, 36))
    toque = rot(vol(S, puff, white, sw=3, dx=6, dy=5, t=0.2, extra=creases) + vol(S, band_d, white, sw=3, dx=4, dy=3, t=0.2, extra=pleat), 6, 0, y)
    face = brows("up", 0, 59, 46, 0.95) + yx(yeux, fiers(0, 71, 46, 0.95, lid=0.2, look=(0, -0.5)), clos(0, 70, 46, 1.0)) + cheeks(0, 86, 86, 1.05)
    face += mouth("soft", 0, 98, 0.9, sw=2.6)
    for sg in (-1, 1):
        face += path(blob([(0, 86), (sg * 10, 80), (sg * 23, 84), (sg * 33, 79), (sg * 31, 89), (sg * 19, 94), (sg * 6, 92)]), fill=mou, stroke=INK, sw=2.4)
    neck = vol(S, "M-30 108 Q0 121 30 108 L5 142 Q0 146 -5 142 Z", BRICK, sw=2.8, dx=4, dy=3)
    neck += vol(S, ell_d(0, 115, 7.5, 6), BRICK, sw=2.4, dx=2, dy=2)
    mid = contact(band_d, 6, 0.2, tr="rotate(6 0 %s)" % y)
    for sg in (-1, 1):
        for yy in (158, 180):
            mid += circle(sg * 15, yy, 5, fill=shade(col, 0.16), stroke=INK, sw=2)
    if yeux == "fache":       # il boude sous sa moustache : sourcils froncés, moue juste dessous (agent fache3)
        face = fache(0, 71, 46, 100, 1.0, ms=0.85, cheek=(86, 86, 1.05))
        for sg in (-1, 1):
            face += path(blob([(0, 86), (sg * 10, 80), (sg * 23, 84), (sg * 33, 79), (sg * 31, 89), (sg * 19, 94), (sg * 6, 92)]), fill=mou, stroke=INK, sw=2.4)
    svg = ghost(S, b, col, mid=mid, front=toque + face + neck)
    return P("Cuisinier", "fierté", svg, b, top=60, flo=20)

def g_pompier(S, yeux="base"):
    b = Body(wh=62, hh=56, H=166, keys=[(110, 70), (166, 74)], k=2.6, hem=[(1, 13), (1, 15), (1, 13), (1, 15)])
    col, red = "#f1dda6", BRICK
    y = 28
    hat, brim_d = brim_hat(S, b, y, 42, red, brim=14, bry=9.5, grow=4)
    crest = vol(S, "M-7 %s L-6 %s Q0 %s 6 %s L7 %s Q0 %s -7 %s Z" % (y + 6, y - 35, y - 44, y - 35, y + 6, y + 10, y + 6), tint(red, 0.18), sw=2.6, dx=2, dy=2)
    badge = path("M-11 %s L11 %s L11 %s Q11 %s 0 %s Q-11 %s -11 %s Z" % (y - 24, y - 24, y - 12, y - 3, y + 2, y - 3, y - 12), fill=OCRE, stroke=INK, sw=2.4)
    badge += text(0, y - 9, "4", 13, "Special Elite", anchor="middle")
    helmet = rot(hat + crest + badge, -5, 0, y)
    mid = contact(brim_d, 6, 0.24, tr="rotate(-5 0 %s)" % y)
    for yy in (130, 152):
        mid += path("M-100 %s Q0 %s 100 %s" % (yy, yy + 9, yy), stroke=mix(OCRE, INK, 0.25), sw=11) + path("M-100 %s Q0 %s 100 %s" % (yy, yy + 9, yy), stroke="#fbf4c9", sw=6.5)
    face = brows("up", 0, 58, 48, 1.0) + yx(yeux, eyes("big", 0, 72, 48, 0.95, look=(0, -1.5)), clos(0, 72, 48, 1.05)) + mouth("smile", 0, 90, 0.85) + cheeks(0, 88, 84, 0.95)
    if yeux == "fache":       # il boude sous son casque : sourcils froncés, moue (agent fache3)
        face = fache(0, 72, 48, 90, 1.0, ms=0.85, cheek=(88, 84, 0.95))
    svg = ghost(S, b, col, mid=mid, front=helmet + face + sparkle(60, -8, 6.5))
    return P("Pompier", "espoir", svg, b, top=22, flo=22)

def g_marin(S, yeux="base"):
    b = Body(wh=54, hh=54, H=176, keys=[(118, 58), (176, 66)], k=2.2, lean=-4, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, navy, white = "#c8dbec", "#5f7198", "#fffaf0"
    y = 23
    w = b._w(y, 1) + 3
    iry = w * 0.17
    band_d = "M%s %s L%s %s L%s %s L%s %s A%s %s 0 0 1 %s %s Z" % (N(-w), N(y), N(-w - 1), N(y - 17), N(w + 1), N(y - 17), N(w), N(y), N(w), N(iry), N(-w), N(y))
    top = blob([(-w - 8, y - 15), (-w - 15, y - 29), (-w + 4, y - 41), (0, y - 45), (w - 4, y - 41), (w + 15, y - 29), (w + 8, y - 15), (0, y - 8)])
    rib = taper([(-w + 4, y - 4), (-w - 13, y + 18), (-w - 10, y + 42)], 9, 7, navy, INK, 2.6) + taper([(-w + 2, y - 4), (-w - 4, y + 22), (-w + 3, y + 46)], 9, 7, navy, INK, 2.6)
    cap = vol(S, top, white, sw=3, dx=6, dy=5, t=0.2) + vol(S, band_d, navy, sw=3, dx=4, dy=3)
    cap += vol(S, ell_d(1, y - 47, 9.5, 9), BRICK, sw=2.6, dx=2.5, dy=2.5)
    mid = contact(band_d, 6, 0.22, tr="rotate(-7 0 %s)" % y)
    for yy in range(118, 200, 17):
        mid += path("M-100 %s Q0 %s 100 %s" % (yy, yy + 9, yy), stroke=navy, sw=6, opacity=".8")
    neck = scarf(S, b, 100, 12, navy, sag=8, grow=2) + vol(S, "M-8 110 L8 110 L11 130 L0 138 L-11 130 Z", BRICK, sw=2.6, dx=3, dy=2)
    face = brows("sad", 0, 56, 44, 0.95) + yx(yeux, eyes("dot", 0, 70, 44, 1.0, look=(0, 1)), clos(0, 70, 44, 1.0)) + mouth("wobble", 0, 86, 0.8, sw=2.6) + tear(-27, 85, 0.9)
    if yeux == "fache":       # il boude, la larme est partie : sourcils froncés, moue (agent fache3)
        face = fache(0, 70, 44, 87, 1.0, ms=0.8, cheek=(84, 72, 0.9))
    svg = ghost(S, b, col, back=rot(rib, -7, 0, y), mid=mid, front=rot(cap, -7, 0, y) + face + neck)
    return P("Marin", "regret", svg, b, top=28, flo=22)

def g_clown(S, yeux="base"):
    b = Body(wh=62, hh=58, H=156, keys=[(104, 74), (156, 70)], k=2.2, hem=[(1, 13), (1, 14), (1, 13), (1, 14)])
    col, hair = "#fcf6ea", "#eba661"
    puffs = [(62, 30, 21), (78, 50, 19), (64, 64, 18)]
    back = ""
    for sg in (-1, 1):
        back += "".join(circle(sg * x, y, r, fill=hair, stroke=INK, sw=6) for x, y, r in puffs)
        back += "".join(circle(sg * x, y, r, fill=hair) for x, y, r in puffs)
        back += "".join(path("M%s %s q%s -7 %s 0" % (N(sg * x - 6), N(y + 2), 6, 12), stroke=shade(hair, 0.35), sw=2, opacity=".6") for x, y, r in puffs)
    mid = ellipse(0, 97, 30, 16, fill=tint(BLUSH, 0.45)) + ellipse(-30, 12, 24, 7, rot=-22, fill=SHADOW, opacity=".24", filter="url(#soft3)")
    face = yx(yeux, eyes("happy", 0, 70, 48, 1.05), ouverts(0, 69, 48, 1.0))
    for sg in (-1, 1):
        x = sg * 24
        face += path("M%s 50 L%s 59 L%s 59 Z" % (x, x - 4, x + 4), fill=TEAL, stroke=INK, sw=1.6) + path("M%s 88 L%s 78 L%s 78 Z" % (x, x - 3.5, x + 3.5), fill=TEAL, stroke=INK, sw=1.6)
    face += path("M-22 92 Q0 114 22 92", stroke=INK, sw=3.2) + path("M-25 90 q1 5 6 5 M25 90 q-1 5 -6 5", stroke=INK, sw=2.4)
    face += vol(S, ell_d(0, 82, 11, 10.5), BRICK, sw=2.8, dx=3, dy=3) + ellipse(-3.5, 78, 2.6, 1.9, rot=-30, fill=WHITE, opacity=".85")
    ruff = ""
    xs = [b.xl(124) - 4 + i * (b.xr(124) - b.xl(124) + 8) / 6.0 for i in range(7)]
    for i in (0, 6, 1, 5, 2, 4, 3):
        yy = 124 + 9 * (1 - abs(i - 3) / 3.0)
        ruff += vol(S, ell_d(xs[i], yy, 15, 12), tint(TEAL, 0.35) if i % 2 else tint(OCRE, 0.35), sw=2.6, dx=3, dy=3)
    mini = vol(S, ell_d(0, 0, 25, 7), "#5d5870", sw=2.8, dx=3, dy=2)
    mini += vol(S, "M-16 0 C-17 -34 17 -34 16 0 A16 4 0 0 1 -16 0 Z", "#5d5870", sw=2.8, dx=3, dy=3,
                extra=path("M-18 -5 A16 4 0 0 0 18 -5", stroke=BRICK, sw=7, stroke_linecap="butt"))
    mini += daisy(13, -9, 7.5)
    if yeux == "fache":       # il boude sous son maquillage : sourcils froncés, la moue remplace le sourire peint (agent fache3)
        face = fache(0, 70, 48, 101, 1.05, ms=1.0, cheek=(88, 88, 0.9))
        for sg in (-1, 1):
            x = sg * 24
            face += path("M%s 44 L%s 53 L%s 53 Z" % (x, x - 4, x + 4), fill=TEAL, stroke=INK, sw=1.6) + path("M%s 88 L%s 78 L%s 78 Z" % (x, x - 3.5, x + 3.5), fill=TEAL, stroke=INK, sw=1.6)
        face += vol(S, ell_d(0, 82, 11, 10.5), BRICK, sw=2.8, dx=3, dy=3) + ellipse(-3.5, 78, 2.6, 1.9, rot=-30, fill=WHITE, opacity=".85")
    svg = ghost(S, b, col, back=back, mid=mid, front=face + ruff + at(mini, -30, 7, rot=-22))
    return P("Clown", "joie", svg, b, top=26, flo=24)

def g_grand_pere(S, yeux="base"):
    b = Body(wh=52, hh=56, H=194, keys=[(112, 50), (160, 54), (194, 60)], k=2.2, lean=10, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, capc, white = "#cbd2da", "#8fa7a0", "#f6f2ea"
    y = 25
    W = b._w(y, 1)
    cap_d = blob([(-W - 5, y), (-W - 10, y - 16), (-W + 6, y - 35), (-4, y - 42), (W - 8, y - 39), (W + 9, y - 25), (W + 8, y - 5), (30, y + 2), (0, y + 6), (-30, y + 3)])
    visor = blob([(-34, y + 1), (0, y + 5), (36, y - 1), (34, y + 10), (4, y + 18), (-28, y + 13)])
    tw = "".join(line(-90 + i * 13, -30, -70 + i * 13, 44, stroke=shade(capc, 0.4), sw=1.4, opacity=".45") for i in range(14))
    tw += "".join(line(-90 + i * 13, 44, -70 + i * 13, -30, stroke=tint(capc, 0.5), sw=1.4, opacity=".45") for i in range(14))
    cap = rot(vol(S, visor, shade(capc, 0.25), sw=2.8, dx=3, dy=2) + vol(S, cap_d, capc, sw=3, dx=5, dy=4, extra=tw) + circle(-2, y - 41, 4.2, fill=shade(capc, 0.2), stroke=INK, sw=2), -6, 0, y)
    face = ""
    for sg in (-1, 1):
        face += ellipse(sg * 20, 55, 11.5, 4.6, rot=sg * 16, fill=white, stroke=INK, sw=2.2)
        face += path(blob([(0, 84), (sg * 12, 79), (sg * 26, 85), (sg * 31, 98), (sg * 21, 94), (sg * 8, 92)]), fill=white, stroke=INK, sw=2.4)
    face += yx(yeux, eyes("dot", 0, 68, 40, 0.9, look=(0, 1)), clos(0, 68, 40, 0.9)) + tear(31, 84, 0.85)
    stripes = "".join(line(x, 90, x - 8, 150, stroke=tint(OCRE, 0.6), sw=4) for x in range(-80, 100, 18))
    sc = scarf(S, b, 118, 15, OCRE, sag=5, tail=(-14, 40, 15, 8), extra=stripes)
    if yeux == "fache":       # il boude : gros sourcils blancs froncés, moue sous la moustache, plus de larme (agent fache3)
        face = joues_fache(0, 77, 72, 0.85)
        for sg in (-1, 1):
            face += ellipse(sg * 20, 56, 11.5, 4.6, rot=-sg * 18, fill=white, stroke=INK, sw=2.2) + eye_fache_seul(sg * 20, 68, sg, 0.9)
            face += path(blob([(0, 84), (sg * 12, 79), (sg * 26, 85), (sg * 31, 98), (sg * 21, 94), (sg * 8, 92)]), fill=white, stroke=INK, sw=2.4)
        face += pout(0, 99, 0.8)
    svg = ghost(S, b, col, mid=contact(cap_d, 7, 0.22, tr="rotate(-6 0 %s)" % y), front=cap + face + sc)
    return P("Grand-père", "regret", svg, b, top=22, flo=20)

def g_danseuse(S, yeux="base"):
    b = Body(wh=44, hh=48, H=176, keys=[(88, 37), (124, 40), (176, 50)], k=2.1, lean=-5, hem=[(1, 11), (1, 13), (1, 11), (1, 12)])
    col, hair, tutu = "#f6d5d8", "#8a6249", "#f2aab5"
    d, edge, L, R = skullcap(b, 34, 34, grow=2.5, lift=4, front=[(-30, 26), (-12, 14), (0, 11), (12, 14), (30, 26)])
    bun = circle(0, -13, 15, fill=hair, stroke=INK, sw=3) + path("M-8 -18 Q0 -25 8 -18", stroke=shade(hair, 0.4), sw=2)
    hairs = bun + vol(S, d, hair, sw=3, dx=4, dy=3) + bow(13, -3, 0.5, col=TEAL, sw=2.2)
    mx = b.dx(124)
    back = vol(S, ell_d(mx, 126, 64, 15), shade(tutu, 0.12), sw=2.8)
    skirt = ""
    for i in (0, 6, 1, 5, 2, 4, 3):
        x = mx - 54 + i * 18
        skirt += vol(S, ell_d(x, 131 + 5 * (1 - abs(i - 3) / 3.0), 15, 12), tint(tutu, 0.25), sw=2.6, dx=3, dy=3)
    for i in (0, 5, 1, 4, 2, 3):
        x = mx - 40 + i * 16
        skirt += vol(S, ell_d(x, 122 + 3 * (1 - abs(i - 2.5) / 2.5), 12.5, 10), tint(tutu, 0.5), sw=2.4, dx=2.5, dy=2.5)
    skirt += scarf(S, b, 111, 8, BRICK, sag=3, grow=2)
    face = brows("up", 0, 49, 30, 0.7, sw=2.2) + yx(yeux, eyes("big", 0, 60, 30, 0.86, look=(0, -1.5)), clos(0, 60, 30, 0.9))
    face += lashes(-15, 60, 6.9, -1) + lashes(15, 60, 6.9, 1) + mouth("soft", 0, 73, 0.8, sw=2.6) + cheeks(0, 71, 52, 0.75)
    if yeux == "fache":       # elle boude : sourcils froncés, moue, cils gardés (agent fache3)
        face = fache(0, 60, 30, 74, 0.86, ms=0.68, cheek=(71, 52, 0.75)) + lashes(-15, 60, 6.9, -1) + lashes(15, 60, 6.9, 1)
    svg = ghost(S, b, col, back=back, mid=contact(d, 5, 0.2), front=hairs + face + skirt + sparkle(46, 6, 6.5))
    return P("Danseuse", "espoir", svg, b, top=30, flo=24)

def g_magicien(S, yeux="base"):
    b = Body(wh=50, hh=52, H=182, keys=[(110, 54), (182, 72)], k=2.1, hem=[(1, 13), (1, 15), (1, 13), (1, 15), (1, 13)])
    col, hatc, white = "#bcc3e6", "#7181b8", "#fbf7ee"
    y = 25
    w = b._w(y, 1) + 3
    pts = []
    for i in range(20):
        a_ = math.radians(18 * i)
        m = 1 + 0.05 * math.sin(3 * a_ + 0.6)
        pts.append((math.cos(a_) * (w + 30) * m, y + math.sin(a_) * 14 * m))
    brim_d = blob(pts)
    cone = taper_d([(0, y + 3), (1, y - 24), (7, y - 48), (22, y - 65), (43, y - 67), (56, y - 54)], 2 * w, 13)
    stars = sparkle(-22, y - 16, 6.5) + sparkle(12, y - 36, 5) + sparkle(28, y - 12, 4.5)
    stars += path("M%s %s A%s %s 0 0 0 %s %s" % (N(-w - 2), N(y - 5), N(w + 2), N(w * 0.17), N(w + 2), N(y - 5)), stroke=OCRE, sw=8, stroke_linecap="butt")
    fold = path("M12 %s Q22 %s 27 %s" % (y - 47, y - 50, y - 60), stroke=shade(hatc, 0.45), sw=2.2, opacity=".7")
    hat = vol(S, brim_d, hatc, sw=3, dx=4, dy=3) + vol(S, cone, hatc, sw=3, dx=5, dy=4, extra=stars) + fold + sparkle(61, y - 43, 7.5)
    beard = blob([(-37, 76), (-19, 85), (0, 81), (19, 85), (37, 76), (39, 100), (29, 128), (13, 150), (-1, 161), (-8, 150), (-22, 130), (-37, 102)])
    strands = path("M-16 100 Q-12 122 -4 142 M2 96 Q4 120 2 146 M18 100 Q16 118 10 134", stroke=shade(white, 0.3), sw=2, opacity=".7")
    face = cheeks(0, 74, 66, 0.9) + vol(S, beard, white, sw=3, dx=5, dy=4, t=0.18, extra=strands)
    for sg in (-1, 1):
        face += path(blob([(0, 81), (sg * 12, 75), (sg * 27, 80), (sg * 15, 89)]), fill=white, stroke=INK, sw=2.4)
        face += path(blob([(sg * 8, 55), (sg * 18, 49), (sg * 30, 53), (sg * 33, 59), (sg * 20, 55), (sg * 10, 59)]), fill=white, stroke=INK, sw=2.2)
    face += yx(yeux, fiers(0, 67, 38, 0.9, lid=0.24, look=(0.6, 0)), clos(0, 66, 38, 0.95))
    if yeux == "fache":       # il boude dans sa barbe : sourcils broussailleux froncés, moue sous la moustache (agent fache3)
        face = joues_fache(0, 74, 66, 0.9) + vol(S, beard, white, sw=3, dx=5, dy=4, t=0.18, extra=strands)
        for sg in (-1, 1):
            face += path(blob([(0, 81), (sg * 12, 75), (sg * 27, 80), (sg * 15, 89)]), fill=white, stroke=INK, sw=2.4) + eye_fache_seul(sg * 19, 67, sg, 0.95)
            face += path(blob([(sg * 7, 60), (sg * 16, 53), (sg * 29, 47), (sg * 34, 52), (sg * 21, 56), (sg * 10, 63)]), fill=white, stroke=INK, sw=2.2)
        face += pout(0, 92, 0.7)
    svg = ghost(S, b, col, mid=contact(brim_d, 6, 0.24, tr="rotate(-5 0 %s)" % y), front=rot(hat, -5, 0, y) + face)
    return P("Magicien", "fierté", svg, b, top=50, flo=22)

def g_pirate(S, yeux="base"):
    b = Body(wh=64, hh=56, H=172, keys=[(110, 78), (172, 76)], k=2.6, hem=[(1, 13), (1, 15), (1, 13), (1, 15), (1, 13)])
    col, red, dark = "#aed4c9", BRICK, "#4f4960"
    d, edge, L, R = skullcap(b, 38, 28, grow=3, lift=5, sag=6)
    dots = "".join(circle(x, yy, 3.2, fill=CREAM) for x, yy in ((-44, 22), (-26, 4), (-6, 20), (12, 0), (30, 18), (48, 8), (-12, -6), (-52, 40), (56, 30)))
    kx, ky = R[0] - 1, R[1] + 2
    tails = taper([(kx + 3, ky), (kx + 20, ky + 12), (kx + 27, ky + 32)], 12, 8, red, INK, 2.8) + taper([(kx + 2, ky + 3), (kx + 11, ky + 24), (kx + 8, ky + 44)], 12, 8, red, INK, 2.8)
    ban = vol(S, d, red, sw=3, dx=5, dy=4, extra=dots) + path(edge, stroke=shade(red, 0.4), sw=2, opacity=".6", transform="translate(0 -7)")
    ban += vol(S, ell_d(kx + 2, ky + 1, 8, 7.5), red, sw=2.8, dx=2, dy=2)
    mid = contact(d, 6, 0.22) + path("M-80 44 L24 70 L80 62", stroke=dark, sw=4.5)
    face = brows("firm", -25, 60, 0, 1.0)[:0]
    face += path("M-33 60 L-17 64", stroke=INK, sw=2.8) + yx(yeux, eye_arc(-25, 74, 16, 6, True, INK, 3.2), eye_dot(-25, 74, 5.2, 6.4, look=(0, -0.5)))
    face += vol(S, ell_d(25, 72, 14.5, 12.5, -8), dark, sw=2.8, dx=3, dy=3)
    face += mouth("grin", 0, 88, 1.05, sw=2.6) + rect(2, 89.5, 6.5, 6, r=1.2, fill=OCRE, stroke=INK, sw=1.4) + cheeks(0, 90, 92, 1.0, op=0.45)
    ex = b.xl(92) + 1
    ring = circle(ex, 96, 7, stroke=INK, sw=6) + circle(ex, 96, 7, stroke=OCRE, sw=3)
    belt = scarf(S, b, 140, 14, "#8f6f5e", sag=5, grow=2) + rect(-10, 137, 20, 17, r=3, fill=OCRE, stroke=INK, sw=2.4) + rect(-4.5, 142, 9, 7, r=1.5, fill="#8f6f5e", stroke=INK, sw=1.6)
    if yeux == "fache":       # il boude : un sourcil froncé sur l'œil visible, le bandeau reste, moue (agent fache3)
        face = eye_fache(-25, 74, -1) + vol(S, ell_d(25, 72, 14.5, 12.5, -8), dark, sw=2.8, dx=3, dy=3)
        face += joues_fache(0, 90, 92, 1.0) + pout(0, 90, 0.9)
    svg = ghost(S, b, col, back=tails, mid=mid, front=ban + face + ring + belt)
    return P("Pirate", "joie", svg, b, top=8, flo=22)

def g_facteur(S, yeux="base"):
    b = Body(wh=54, hh=54, H=168, keys=[(110, 60), (168, 66)], k=2.3, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, blue, dark = "#f2ddb0", BLUE, "#55506a"
    y = 23
    w = b._w(y, 1) + 3
    visor = blob([(-w + 2, y + 2), (0, y + 9), (w - 2, y + 2), (w - 9, y + 17), (0, y + 24), (-w + 9, y + 17)])
    iry = w * 0.17
    crown = "M%s %s L%s %s Q0 %s %s %s L%s %s A%s %s 0 0 1 %s %s Z" % (N(-w), N(y), N(-w - 4), N(y - 31), N(y - 44), N(w + 4), N(y - 31), N(w), N(y), N(w), N(iry), N(-w), N(y))
    band = path("M%s %s A%s %s 0 0 0 %s %s" % (N(-w - 2), N(y - 6), N(w + 2), N(iry), N(w + 2), N(y - 6)), stroke=OCRE, sw=9, stroke_linecap="butt")
    env = rect(-10, y - 30, 20, 13, r=2, fill=CREAM, stroke=INK, sw=2) + path("M-10 %s L0 %s L10 %s" % (y - 29, y - 21, y - 29), stroke=INK, sw=1.8)
    kepi = rot(vol(S, visor, dark, sw=2.8, dx=3, dy=2) + vol(S, crown, blue, sw=3, dx=5, dy=4, extra=band) + env, -4, 0, y)
    mid = contact(visor, 6, 0.24, tr="rotate(-4 0 %s)" % y)
    mid += path("M-70 84 L70 152", stroke=INK, sw=13) + path("M-70 84 L70 152", stroke=WOOD_D, sw=8)
    letter = at(rect(-13, -9, 26, 18, r=2, fill=CREAM, stroke=INK, sw=2.2) + path("M-13 -8 L0 2 L13 -8", stroke=INK, sw=1.8)
                + path("M4 2 q2.5 -3 5 0 q-2.5 4 -5 0", fill=BRICK), 36, 131, rot=14)
    bag = letter + vol(S, "M14 138 Q14 132 20 132 L56 132 Q62 132 62 138 L60 164 Q59 170 53 170 L23 170 Q17 170 16 164 Z", WOOD, sw=2.8, dx=4, dy=3)
    bag += path("M15 146 Q38 158 61 146", stroke=INK, sw=2.4) + circle(38, 153, 3, fill=OCRE, stroke=INK, sw=1.6)
    face = brows("up", 0, 58, 42, 0.9) + yx(yeux, eyes("big", 0, 70, 42, 0.92, look=(0, -1.5)), clos(0, 70, 42, 1.0)) + mouth("smile", 0, 86, 0.85) + cheeks(0, 84, 74, 0.9)
    if yeux == "fache":       # il boude : sourcils froncés, moue (planche du 9 déc. 2026)
        face = fache(0, 70, 42, 86, 0.98, ms=0.8, cheek=(84, 74, 0.9))
    svg = ghost(S, b, col, mid=mid, front=kepi + face + bag)
    return P("Facteur", "espoir", svg, b, top=24, flo=22)

def g_jardinier(S, yeux="base"):
    b = Body(wh=58, hh=54, H=156, keys=[(104, 72), (156, 78)], k=2.3, hem=[(1, 13), (1, 14), (1, 13), (1, 14), (1, 13)])
    col, straw, apron = "#d3e3bb", "#ecd592", tint(TEAL, 0.25)
    y = 21
    w = b._w(y, 1) + 3
    weave = "".join(path("M%s %s A%s %s 0 0 0 %s %s" % (N(-w - 2), N(y - 12 - i * 9), N(w + 2), N(w * 0.17), N(w + 2), N(y - 12 - i * 9)), stroke=shade(straw, 0.35), sw=1.6, opacity=".55") for i in range(4))
    bw = ellipse(0, y, (w + 38) * 0.84, 16 * 0.8, stroke=shade(straw, 0.35), sw=1.6, opacity=".5") + ellipse(0, y, (w + 38) * 0.68, 16 * 0.6, stroke=shade(straw, 0.35), sw=1.6, opacity=".5")
    hat, brim_d = brim_hat(S, b, y, 38, straw, band=BRICK, bh=10, brim=38, bry=16, extra=weave, brim_extra=bw)
    hat += daisy(w - 14, y - 15, 8.5)
    bib = "M-32 112 Q0 118 32 112 L36 240 L-36 240 Z"
    mid = contact(brim_d, 7, 0.25, tr="rotate(5 0 %s)" % y)
    mid += path("M-31 114 Q0 96 31 114", stroke=INK, sw=6.5) + path("M-31 114 Q0 96 31 114", stroke=apron, sw=3)
    mid += path(bib, fill=apron, stroke=INK, sw=2.6) + path("M-17 140 L17 140 L15 162 Q0 167 -15 162 Z", fill=tint(apron, 0.3), stroke=INK, sw=2.2)
    sprout = path("M0 142 Q-1 132 1 124", stroke=shade(TEAL, 0.2), sw=2.6) + leaf(1, 126, 14, 8, -42, "#9cc48d", 2) + leaf(1, 126, 14, 8, 40, "#9cc48d", 2)
    face = yx(yeux, eyes("happy", 0, 68, 46, 1.05), ouverts(0, 68, 46, 1.0)) + mouth("smile", 0, 82, 1.0) + cheeks(0, 82, 86, 1.1, op=0.6)
    if yeux == "fache":       # il boude sous son chapeau : sourcils froncés, moue (planche du 9 déc. 2026)
        face = fache(0, 69, 46, 84, 1.05, ms=0.85, cheek=(82, 86, 1.1))
    svg = ghost(S, b, col, mid=mid, front=rot(hat, 5, 0, y) + face + sprout)
    return P("Jardinier", "joie", svg, b, top=22, flo=24)

def g_musicienne(S, yeux="base"):
    b = Body(wh=50, hh=52, H=166, keys=[(100, 50), (166, 62)], k=2.2, lean=-5, hem=[(1, 12), (1, 14), (1, 12), (1, 13)])
    col, hair, cup = "#e9cce1", "#7f6188", TEAL
    d, edge, L, R = skullcap(b, 100, 100, grow=6, lift=6,
                             front=[(-52, 106), (-39, 96), (-38, 44), (-22, 33), (0, 36), (22, 33), (38, 44), (39, 96), (52, 106)])
    hairs = vol(S, d, hair, sw=3, dx=5, dy=4)
    hairs += path("M-20 34 Q-14 14 2 4 M10 35 Q12 18 22 8", stroke=tint(hair, 0.35), sw=2, opacity=".6")
    arc = "M-59 58 C-62 -30 62 -30 59 58"
    phones = tube(arc, 6.5, "#55506a", INK, 2.6)
    for sg in (-1, 1):
        phones += vol(S, "M%s 40 q%s 0 %s 9 l0 22 q0 9 %s 9 q%s 0 %s -9 l0 -22 q0 -9 %s -9 Z" % (N(sg * 59), N(sg * 9), N(sg * 9), N(-sg * 9), N(-sg * 9), N(-sg * 9), N(sg * 9)), cup, sw=2.8, dx=2.5, dy=3)
        phones += circle(sg * 59, 60, 4.5, fill=OCRE, stroke=INK, sw=1.8)
    notes = note(74, 6, 1.15, shade(TEAL, 0.3)) + note(92, -24, 0.9, INK) + note(-80, -6, 0.95, mix(BRICK, INK, 0.2))
    face = yx(yeux, eyes("happy", 0, 66, 36, 0.95), ouverts(0, 66, 36, 0.9)) + mouth("grin", 0, 78, 0.7, sw=2.4) + cheeks(0, 78, 60, 0.85)
    mid = contact(d, 5, 0.2)
    mid += path("M-70 128 Q0 142 70 128", stroke=tint(hair, 0.55), sw=3, opacity=".8") + path("M-70 138 Q0 152 70 138", stroke=tint(hair, 0.55), sw=3, opacity=".8")
    if yeux == "fache":       # elle boude sous son casque audio : sourcils froncés, moue (agent fache3)
        face = fache(0, 66, 36, 79, 0.95, ms=0.7, cheek=(78, 60, 0.85))
    svg = ghost(S, b, col, mid=mid, front=hairs + phones + face + notes)
    return P("Musicienne", "joie", svg, b, top=22, flo=24)

def g_bibliothecaire(S, yeux="base"):
    b = Body(wh=48, hh=54, H=192, keys=[(112, 48), (192, 60)], k=2.4, lean=4, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hair, card = "#c7ddd9", "#b79a86", tint(TEAL, 0.12)
    d, edge, L, R = skullcap(b, 40, 40, grow=2.5, lift=4, front=[(-33, 31), (-14, 17), (0, 13), (14, 17), (33, 31)])
    pencil = rot(rect(-30, -3.5, 50, 7, r=1.5, fill=OCRE, stroke=INK, sw=2) + path("M20 -3.5 L30 0 L20 3.5 Z", fill=CREAM, stroke=INK, sw=2)
                 + rect(-36, -3.5, 7, 7, r=2, fill=BLUSH, stroke=INK, sw=2), 18, 0, 0)
    bun = circle(0, -19, 19, fill=hair, stroke=INK, sw=3) + path("M-10 -26 Q0 -34 10 -26 M-8 -16 Q0 -23 8 -16", stroke=shade(hair, 0.4), sw=2)
    hairs = bun + at(pencil, 2, -21) + vol(S, d, hair, sw=3, dx=4, dy=3)
    gl = ""
    for sg in (-1, 1):
        x = sg * 18
        gl += path("M%s 61 Q%s 56 %s 57 Q%s 60 %s 68 Q%s 76 %s 74 Q%s 72 %s 61 Z" % (
            N(x - sg * 13), N(x - sg * 4), N(x + sg * 15), N(x + sg * 15), N(x + sg * 11), N(x), N(x - sg * 9), N(x - sg * 14), N(x - sg * 13)),
            fill=WHITE, fill_opacity=".4", stroke=INK, sw=2.6)
    gl += path("M-5 63 Q0 60 5 63", stroke=INK, sw=2.4)
    chain = path("M-32 62 Q-47 92 -34 110 M32 62 Q47 92 34 110", stroke=mix(OCRE, INK, 0.25), sw=1.8)
    chain += "".join(circle(sg * x, yy, 2.2, fill=OCRE, stroke=INK, sw=1) for sg in (-1, 1) for x, yy in ((37.5, 76), (40.5, 92), (36, 107)))
    face = brows("sad", 0, 51, 36, 0.8, sw=2.4) + yx(yeux, eyes("dot", 0, 67, 36, 0.72, look=(0, 1)), clos(0, 67, 36, 0.75)) + gl + mouth("flat", 0, 84, 0.8, sw=2.6) + cheeks(0, 80, 60, 0.7, op=0.4)
    mid = contact(d, 5, 0.2)
    mid += path("M-90 98 L-3 118 L-5 260 L-90 260 Z", fill=card, stroke=INK, sw=2.4) + path("M90 98 L3 118 L5 260 L90 260 Z", fill=card, stroke=INK, sw=2.4)
    mid += "".join(circle(13, yy, 4, fill=CREAM, stroke=INK, sw=1.8) for yy in (136, 156, 176))
    if yeux == "fache":       # elle boude derrière ses lunettes : sourcils froncés au-dessus des montures, moue (agent fache3)
        face = "".join(eye_fache_seul(sg * 18, 67, sg, 0.75) for sg in (-1, 1)) + gl
        face += "".join(sourcil_fache(sg * 18, 67, sg, 0.8, up=10) for sg in (-1, 1)) + joues_fache(0, 80, 60, 0.7) + pout(0, 85, 0.65)
    svg = ghost(S, b, col, mid=mid, front=hairs + chain + face)
    return P("Bibliothécaire", "regret", svg, b, top=40, flo=20)

def g_chevalier(S, yeux="base"):
    b = Body(wh=58, hh=52, H=172, keys=[(108, 66), (172, 68)], k=2.9, hem=[(1, 13), (1, 15), (1, 13), (1, 15)])
    col, steel = "#dadde6", "#a7b3c6"
    d, edge, L, R = skullcap(b, 74, 74, grow=4, lift=6, front=[(-39, 70), (-37, 42), (-19, 33), (0, 32), (19, 33), (37, 42), (39, 70)])
    riv = "".join(circle(x, 24 - abs(x) * 0.05, 2.3, fill=shade(steel, 0.4)) for x in (-45, -30, -15, 15, 30, 45))
    riv += line(0, -8, 0, 31, stroke=shade(steel, 0.35), sw=2.2, opacity=".7")
    helm = vol(S, d, steel, sw=3, dx=6, dy=4, extra=riv)
    helm += vol(S, "M-6.5 29 L-5.5 57 Q0 63 5.5 57 L6.5 29 Z", steel, sw=2.6, dx=2, dy=2)
    pl = blob([(-6, 0), (-12, -22), (-4, -44), (16, -56), (40, -54), (58, -40), (64, -22), (54, -27), (46, -20), (38, -30), (28, -22), (22, -32), (14, -18), (12, 0)])
    barbs = path("M2 -4 Q-2 -34 22 -46 Q42 -52 58 -32 M8 -24 Q12 -38 26 -42 M30 -34 Q40 -40 50 -34", stroke=shade(BRICK, 0.4), sw=2, opacity=".65")
    plume = vol(S, pl, BRICK, sw=3, dx=4, dy=3, extra=barbs)
    face = yx(yeux, fiers(0, 49, 36, 0.85, lid=0.22, look=(0, -0.4)), clos(0, 48, 36, 0.9)) + brows("firm", 0, 40, 36, 0.75, sw=2.4) + mouth("smirk", 1, 70, 0.75, sw=2.6) + cheeks(0, 64, 46, 0.7, op=0.45)
    mid = contact(d, 6, 0.22)
    mid += path("M-31 106 L31 106 L31 250 L-31 250 Z", fill=CREAM, stroke=INK, sw=2.4)
    mid += path("M0 148 C-16 132 -26 148 0 166 C26 148 16 132 0 148 Z", fill=BRICK, stroke=INK, sw=2.2)
    gorget = scarf(S, b, 96, 15, steel, sag=6, grow=3)
    if yeux == "fache":       # il boude dans son heaume : sourcils froncés, moue sous le nasal (agent fache3)
        face = fache(0, 49, 36, 70, 0.9, ms=0.7, cheek=(64, 46, 0.7))
    svg = ghost(S, b, col, back=plume, mid=mid, front=helm + face + gorget)
    return P("Chevalier", "fierté", svg, b, top=58, flo=20)

def g_astronaute(S, yeux="base"):
    b = Body(wh=50, hh=50, H=152, keys=[(108, 66), (152, 66)], k=2.2, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col = "#f4f0e8"
    glass = S.rad(-18, 30, 96, [(0, WHITE, 0.55), (0.6, tint(BLUE, 0.55), 0.22), (1, BLUE, 0.3)])
    bubble = circle(0, 52, 68, fill="url(#%s)" % glass, stroke=INK, sw=3)
    bubble += path("M-50 26 Q-40 -2 -12 -9", stroke=WHITE, sw=5, opacity=".9") + circle(-55, 40, 3, fill=WHITE, opacity=".9")
    ant = line(30, -9, 40, -28, stroke=INK, sw=3) + circle(41, -31, 5.5, fill=BRICK, stroke=INK, sw=2.4)
    ring = scarf(S, b, 116, 17, "#dcd7cd", sag=6, grow=8, extra=path("M-100 116 Q0 128 100 116", stroke=BRICK, sw=3.5))
    mid = path("M-26 132 h52 a6 6 0 0 1 6 6 v20 a6 6 0 0 1 -6 6 h-52 a6 6 0 0 1 -6 -6 v-20 a6 6 0 0 1 6 -6 Z", fill="#dcd7cd", stroke=INK, sw=2.4)
    mid += circle(-17, 148, 5, fill=BRICK, stroke=INK, sw=1.8) + circle(0, 148, 5, fill=OCRE, stroke=INK, sw=1.8) + circle(17, 148, 5, fill=TEAL, stroke=INK, sw=1.8)
    face = brows("up", 0, 50, 38, 0.85) + yx(yeux, eyes("big", 0, 62, 38, 0.95, look=(0.5, -1.5)), clos(0, 62, 38, 1.0)) + mouth("o", 0, 76, 0.8) + cheeks(0, 76, 66, 0.9)
    if yeux == "fache":       # il boude dans sa bulle : sourcils froncés, moue (agent fache3)
        face = fache(0, 62, 38, 77, 0.95, ms=0.75, cheek=(76, 66, 0.9))
    svg = ghost(S, b, col, back=ant, mid=mid, front=face + bubble + ring + sparkle(84, -4, 7) + sparkle(-86, 30, 5, BLUE))
    return P("Astronaute", "espoir", svg, b, top=20, flo=34)

def g_peintre(S, yeux="base"):
    b = Body(wh=56, hh=54, H=164, keys=[(106, 66), (164, 72)], k=2.2, lean=5, hem=[(1, 13), (1, 14), (1, 13), (1, 14)])
    col, beret = "#f6e0ca", "#6d8f8d"
    y = 24
    W = b._w(y, 1)
    ber = blob([(-W - 3, y), (-W - 12, y - 14), (-W + 2, y - 34), (-12, y - 44), (22, y - 44), (W + 12, y - 34), (W + 24, y - 14), (W + 12, y + 2), (22, y + 5), (-20, y + 5)])
    bandd = "M%s %s Q0 %s %s %s" % (N(-W - 3), N(y), N(y + 12), N(W + 6), N(y + 1))
    brush = rot(rect(-3, -44, 6, 34, r=2.5, fill=WOOD, stroke=INK, sw=2.2) + rect(-4, -52, 8, 10, r=1.5, fill="#c9c4bb", stroke=INK, sw=2)
                + path("M-4 -52 Q-5 -62 0 -70 Q5 -62 4 -52 Z", fill=BLUE, stroke=INK, sw=2), 24, 0, 0)
    hat = vol(S, ber, beret, sw=3, dx=6, dy=5) + path(bandd, stroke=INK, sw=9) + path(bandd, stroke=shade(beret, 0.3), sw=4.5)
    hat += taper([(-4, y - 43), (-2, y - 52), (4, y - 56)], 6, 4, beret, INK, 2.4)
    dabs = [(-30, 120, OCRE, 9, 6, 20), (22, 132, TEAL, 8, 5.5, -15), (-8, 150, BRICK, 9, 6, 8), (38, 158, BLUE, 7, 5, 30), (-40, 168, tint(TEAL, 0.3), 7, 5, -20), (8, 110, BLUSH, 6, 4, 0)]
    mid = contact(ber, 7, 0.22, tr="rotate(-7 0 %s)" % y)
    mid += "".join(ellipse(x, yy, rx, ry, rot=r_, fill=c, opacity=".9") for x, yy, c, rx, ry, r_ in dabs)
    face = brows("up", 0, 58, 44, 0.9) + yx(yeux, fiers(0, 70, 44, 0.9, lid=0.18, look=(-0.6, -0.4)), clos(0, 69, 44, 0.95)) + ellipse(33, 84, 7, 4, rot=-20, fill=TEAL, opacity=".85")
    face += path("M0 86 Q-9 80 -18 85 Q-25 89 -28 83 M0 86 Q9 80 18 85 Q25 89 28 83", stroke=INK, sw=3) + mouth("soft", 0, 93, 0.8, sw=2.6) + cheeks(-2, 82, 76, 0.85, op=0.4)
    if yeux == "fache":       # il boude : sourcils froncés, moustache qui tombe, moue dessous (agent fache3)
        face = fache(0, 70, 44, 96, 0.95, ms=0.75, cheek=(82, 76, 0.85)) + ellipse(33, 84, 7, 4, rot=-20, fill=TEAL, opacity=".85")
        face += path("M0 86 Q-9 80 -18 85 Q-24 88 -27 94 M0 86 Q9 80 18 85 Q24 88 27 94", stroke=INK, sw=3)
    svg = ghost(S, b, col, back=at(brush, 50, 40), mid=mid, front=rot(hat, -7, 0, y) + face)
    return P("Peintre", "fierté", svg, b, top=26, flo=22)

ANIMAUX = [g_chat, g_chien, g_souris, g_lapin, g_hibou, g_renard,
           g_ours, g_grenouille, g_pingouin, g_poisson, g_herisson, g_tortue,
           g_canard, g_cochon, g_mouton, g_elephant, g_raton, g_chauve_souris]
HUMAINS = [g_stagiaire, g_vieille_dame, g_enfant, g_cuisinier, g_pompier, g_marin,
           g_clown, g_grand_pere, g_danseuse, g_magicien, g_pirate, g_facteur,
           g_jardinier, g_musicienne, g_bibliothecaire, g_chevalier, g_astronaute, g_peintre]
