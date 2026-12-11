# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — les âmes, deuxième fournée : 24 personnages de plus, pour arriver à 15 par émotion
avec les 36 de fantomes.py. Mêmes conventions : repère local (x = 0 au centre de la tête, y = 0 au sommet du crâne),
chaque fonction g_xxx(S, yeux="base" | "alt") renvoie un dict name, emo, svg, body, top, float.
Entre les deux états, seuls les yeux changent."""
from kit import *
from fantomes import P, yx, clos, ouverts, clos_rond, fiers


def cils(x, y, sg, r=6.0, bas=False, sw=1.8):
    """Deux cils au coin externe d'un œil (sg = -1 gauche, +1 droit). bas=True : sous une paupière close."""
    if bas:
        return (line(x + sg * r * 0.9, y + 1.5, x + sg * (r * 0.9 + 4.5), y + 5, stroke=INK, sw=sw)
                + line(x + sg * r * 0.35, y + 3.5, x + sg * (r * 0.35 + 3), y + 8, stroke=INK, sw=sw))
    return (line(x + sg * r * 0.6, y - r * 0.8, x + sg * (r * 0.6 + 4.5), y - r * 0.8 - 4, stroke=INK, sw=sw)
            + line(x + sg * r * 0.98, y - r * 0.2, x + sg * (r * 0.98 + 5.5), y - r * 0.2 - 2, stroke=INK, sw=sw))


def tache(cx, cy, rx, ry, k=0):
    """Tache irrégulière et ronde (pelage) : six points, toujours les mêmes pour un même k."""
    f = (1.0, 0.8, 1.1, 0.88, 1.14, 0.84)
    pts = []
    for i in range(6):
        a = math.radians(60 * i + k * 23)
        pts.append((cx + math.cos(a) * rx * f[(i + k) % 6], cy + math.sin(a) * ry * f[(i + 2 * k) % 6]))
    return blob(pts)


def papillon(x, y, s=1.0, c1=BLUE, c2=LILAC, r=0.0):
    g = ellipse(-6, -3, 6.5, 5, rot=-25, fill=c1, stroke=INK, sw=1.6) + ellipse(6, -3, 6.5, 5, rot=25, fill=c1, stroke=INK, sw=1.6)
    g += ellipse(-4.5, 4, 4.5, 3.6, rot=20, fill=c2, stroke=INK, sw=1.6) + ellipse(4.5, 4, 4.5, 3.6, rot=-20, fill=c2, stroke=INK, sw=1.6)
    g += line(0, -5, 0, 6, stroke=INK, sw=2.6) + path("M0 -5 q-3 -5 -6 -6 M0 -5 q3 -5 6 -6", stroke=INK, sw=1.2)
    return at(g, x, y, s=s, rot=r)


# ============================================================ bêtes
def g_ecureuil(S, yeux="base"):
    b = Body(wh=48, hh=44, H=120, keys=[(82, 55), (120, 56)], k=2.2, hem=[(1, 11), (1, 13), (1, 11), (1, 13)])
    col, cream, pink, capc = "#cf8559", "#f9ead3", "#e9a3a5", "#9c7658"
    back = ear_tri(-27, 14, 24, 36, -5, col, pink) + ear_tri(27, 14, 24, 36, 5, col, pink)
    tail = blob([(30, 116), (62, 126), (94, 108), (108, 70), (104, 28), (88, -4), (64, -14), (48, -2), (52, 16), (66, 22), (72, 46), (66, 78), (48, 98)])
    core = path("M52 106 Q92 98 92 56 Q92 22 68 2", stroke=tint(col, 0.45), sw=14, opacity=".7")
    back += vol(S, tail, col, sw=3.2, dx=5, dy=4, extra=core)
    # béret en cupule de gland, posé de travers
    capd = "M-21 1 C-23 -25 23 -25 21 1 Q0 10 -21 1 Z"
    hatch = "".join(line(x, -24, x + 12, 8, stroke=shade(capc, 0.4), sw=1.3, opacity=".55") for x in range(-34, 24, 7))
    hatch += "".join(line(x, -24, x - 12, 8, stroke=shade(capc, 0.4), sw=1.3, opacity=".55") for x in range(-22, 36, 7))
    cap = taper([(0, -16), (1, -24), (6, -29)], 5.5, 4, shade(capc, 0.25), INK, 2.2) + vol(S, capd, capc, sw=2.8, dx=3, dy=3, extra=hatch)
    mid = ellipse(-5, 12, 23, 6.5, rot=-13, fill=SHADOW, opacity=".24", filter="url(#soft3)")
    mid += ellipse(0, 124, 30, 42, fill=cream, opacity=".8") + ellipse(0, 67, 25, 15, fill=cream, opacity=".9")
    face = yx(yeux, eyes("big", 0, 51, 40, 0.92, look=(0, -1.5)), clos(0, 51, 40, 1.0))
    face += nose_tri(0, 61, 0.75, "#7d4b3c") + path("M0 64 L0 68 M-7 68 Q-3.5 73 0 68 Q3.5 73 7 68", stroke=INK, sw=2.3)
    face += rect(-3.9, 71.5, 3.6, 6, r=1.1, fill=WHITE, stroke=INK, sw=1.4) + rect(0.3, 71.5, 3.6, 6, r=1.1, fill=WHITE, stroke=INK, sw=1.4)
    face += cheeks(0, 65, 66, 0.95) + whiskers(0, 66, 28, 0.85, sw=1.5, n=2, ln=18)
    if yeux == "fache":       # il boude : sourcils froncés, moue au-dessus des deux dents (âmes fâchées, 9 déc. 2026)
        face = fache(0, 51, 40, 68, 0.92, ms=0.62, cheek=(65, 66, 0.95))
        face += rect(-3.9, 71.5, 3.6, 6, r=1.1, fill=WHITE, stroke=INK, sw=1.4) + rect(0.3, 71.5, 3.6, 6, r=1.1, fill=WHITE, stroke=INK, sw=1.4)
        face += nose_tri(0, 61, 0.75, "#7d4b3c") + whiskers(0, 66, 28, 0.85, sw=1.5, n=2, ln=18)
    svg = ghost(S, b, col, back=back, mid=mid, front=face + at(cap, -5, 8, rot=-13))
    return P("Écureuil", "joie", svg, b, top=26, flo=30)

def g_perroquet(S, yeux="base"):
    b = Body(wh=46, hh=46, H=138, keys=[(92, 58), (138, 48)], k=2.1, hem=[(1, 12), (1.1, 15), (1, 12)])
    col, yel, blu, cream, dark, bill = "#e4877b", "#f0cf73", "#6f95c4", "#fbf3e3", "#5b5262", "#f4e2b8"
    back = taper([(-6, 8), (-16, -12), (-32, -18)], 12, 7, yel, INK, 2.8) + taper([(0, 6), (-2, -20), (-12, -34)], 12, 7, col, INK, 2.8)
    back += taper([(6, 8), (14, -14), (28, -22)], 12, 7, blu, INK, 2.8)
    for sg in (-1, 1):
        wd = blob([(sg * 50, 78), (sg * 76, 90), (sg * 90, 120), (sg * 84, 142), (sg * 66, 134), (sg * 54, 112)])
        bands = path(blob([(sg * 40, 104), (sg * 96, 98), (sg * 100, 150), (sg * 44, 150)]), fill=yel)
        bands += path(blob([(sg * 40, 122), (sg * 100, 116), (sg * 100, 160), (sg * 44, 160)]), fill=blu)
        back += vol(S, wd, col, sw=3.2, extra=bands)
    mid = ellipse(0, 55, 40, 21, fill=cream, opacity=".92") + ellipse(0, 132, 30, 34, fill=tint(col, 0.4), opacity=".6")
    for sg in (-1, 1):
        mid += "".join(line(sg * 31, 60 + i * 4.5, sg * 38, 60 + i * 4.5 - 1, stroke=col, sw=1.6, opacity=".7") for i in range(3))
    face = yx(yeux, eyes("big", 0, 52, 46, 0.9, look=(0, -1.5)), clos(0, 52, 46, 0.95))
    face += ellipse(1, 83, 9.5, 7.5, fill=dark, stroke=INK, sw=2.2)                       # la mandibule, sous le bec
    up = blob([(-14, 60), (0, 54), (14, 60), (13, 74), (4, 90), (-1, 85), (-10, 76)])
    face += vol(S, up, bill, sw=2.8, dx=3, dy=3, extra=path(blob([(7, 93), (-3, 87), (2, 80), (11, 80)]), fill=dark, opacity=".85"))
    face += circle(-5, 62, 1.4, fill=shade(bill, 0.5)) + circle(5, 62, 1.4, fill=shade(bill, 0.5))
    face += cheeks(0, 67, 72, 0.85)
    if yeux == "fache":       # il boude : sourcils froncés, bec pincé, la mandibule avancée en moue (âmes fâchées, 9 déc. 2026)
        face = fache(0, 52, 46, 0, 0.9, cheek=(67, 72, 0.85), mouth_=False)
        face += ellipse(3, 87, 9, 6.5, rot=-14, fill=dark, stroke=INK, sw=2.2)
        up = blob([(-12, 60), (0, 55), (12, 60), (11, 73), (4, 89), (-1, 84), (-8, 75)])
        face += vol(S, up, bill, sw=2.8, dx=3, dy=3, extra=path(blob([(7, 92), (-2, 86), (2, 80), (10, 80)]), fill=dark, opacity=".85"))
        face += circle(-4.5, 62, 1.4, fill=shade(bill, 0.5)) + circle(4.5, 62, 1.4, fill=shade(bill, 0.5))
        face += path("M-14 70 Q-17 72 -18 76 M14 70 Q17 72 18 76", stroke=INK, sw=2.2, stroke_linecap="round")
    svg = ghost(S, b, col, back=back, mid=mid, front=face + note(58, -2, 1.05, shade(blu, 0.3)))
    return P("Perroquet", "joie", svg, b, top=36, flo=30)

def g_loutre(S, yeux="base"):
    b = Body(wh=44, hh=44, H=182, keys=[(84, 43), (132, 50), (182, 54)], k=2.3, lean=-6, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, cream, dark = "#96796a", "#f5e6cf", "#5a4a4a"
    back = "".join(circle(sg * 41, 20, 11, fill=col, stroke=INK, sw=3) + circle(sg * 41, 20, 5.5, fill=shade(col, 0.3)) for sg in (-1, 1))
    back += taper([(28, 160), (60, 170), (86, 154), (94, 128)], 28, 12, col, INK, 3.2)
    mid = path(blob([(-36, 62), (0, 50), (36, 62), (40, 84), (26, 106), (22, 150), (0, 172), (-26, 150), (-28, 106), (-40, 84)]), fill=cream, opacity=".92")
    face = yx(yeux, eyes("happy", 0, 50, 38, 1.0), ouverts(0, 50, 38, 0.95))
    face += ellipse(0, 62, 9.5, 6.8, fill=dark) + circle(-3, 60, 2, fill=WHITE, opacity=".8")
    face += path("M0 69 L0 72", stroke=INK, sw=2.2) + mouth("cat", 0, 72, 0.8, sw=2.4)
    face += whiskers(0, 70, 30, 1.0, sw=1.5, n=3, ln=24) + cheeks(0, 66, 66, 0.9)
    if yeux == "fache":       # elle boude : sourcils froncés, moue sous la truffe (âmes fâchées, 9 déc. 2026)
        face = fache(0, 50, 38, 74, 0.95, ms=0.72, cheek=(66, 66, 0.9))
        face += ellipse(0, 62, 9.5, 6.8, fill=dark) + circle(-3, 60, 2, fill=WHITE, opacity=".8") + path("M0 69 L0 71.5", stroke=INK, sw=2.2)
        face += whiskers(0, 70, 30, 1.0, sw=1.5, n=3, ln=24)
    paws = ""                                                                             # deux petites pattes jointes
    for sg in (-1, 1):
        paws += vol(S, ell_d(sg * 8.5 - 2, 120, 9.5, 7.5, sg * 22), col, sw=2.6, dx=2, dy=2)
        paws += "".join(line(sg * (8.5 + k * 3.5) - 2, 121, sg * (8.5 + k * 3.5) - 2, 125, stroke=INK, sw=1.4) for k in (-1, 0, 1))
    svg = ghost(S, b, col, back=back, mid=mid, front=face + paws)
    return P("Loutre", "joie", svg, b, top=2, flo=24)

def g_koala(S, yeux="base"):
    b = Body(wh=60, hh=52, H=134, keys=[(96, 70), (134, 66)], k=2.5, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, fluff, dark, green = "#a2adb5", "#f6f2ea", "#514a5a", "#9fc3a2"
    back = ""
    for sg in (-1, 1):
        cx, cy = sg * 56, 16
        back += circle(cx, cy, 30, fill=col, stroke=INK, sw=3.2)
        pts = []
        for i in range(20):
            a = math.radians(18 * i)
            r_ = 20 if i % 2 == 0 else 16.5
            pts.append((cx + math.cos(a) * r_, cy + math.sin(a) * r_))
        back += path(blob(pts), fill=fluff, opacity=".92")
    mid = ellipse(0, 138, 42, 40, fill=tint(col, 0.55), opacity=".6") + ellipse(0, 101, 24, 9, fill=fluff, opacity=".75")
    face = brows("sad", 0, 46, 52, 0.95) + yx(yeux, eyes("dot", 0, 62, 54, 1.0, look=(0, 1)), clos(0, 62, 54, 1.0))
    face += vol(S, ell_d(0, 76, 12.5, 16), dark, sw=2.8, dx=3, dy=3) + ellipse(-4, 68, 3, 4.5, rot=20, fill=WHITE, opacity=".7")
    face += mouth("frown", 0, 100, 0.6, sw=2.4) + cheeks(0, 84, 88, 1.0, op=0.5) + tear(37, 80, 0.85)
    if yeux == "fache":       # il boude : sourcils froncés, moue sous le gros nez (âmes fâchées, 9 déc. 2026)
        face = fache(0, 62, 54, 100, 1.0, ms=0.72, cheek=(84, 88, 1.0))
        face += vol(S, ell_d(0, 76, 12.5, 16), dark, sw=2.8, dx=3, dy=3) + ellipse(-4, 68, 3, 4.5, rot=20, fill=WHITE, opacity=".7")
    sprig = path("M34 8 Q42 -6 50 -16", stroke=shade(green, 0.35), sw=2.4)
    sprig += leaf(38, 2, 15, 7.5, -62, green, 2) + leaf(44, -7, 15, 7.5, 48, green, 2) + leaf(50, -16, 15, 7.5, 6, green, 2)
    svg = ghost(S, b, col, back=back, mid=mid, front=face + sprig)
    return P("Koala", "regret", svg, b, top=32, flo=24)

def g_escargot(S, yeux="base"):
    b = Body(wh=40, hh=40, H=98, keys=[(68, 44), (98, 52)], k=2.0, lean=-4, hem=[(1, 10), (1.1, 12), (1, 10)])
    col, shell, shell_d = "#e7cdb6", "#d9a26f", "#b0714f"
    cx, cy = 56, 72
    sp = []
    for i in range(44):
        t = i / 43.0
        a = math.radians(-50 + 900 * t)
        r_ = 35 * (1 - t) ** 0.85
        sp.append((cx + math.cos(a) * r_, cy + math.sin(a) * r_ * 0.95))
    back = vol(S, ell_d(cx, cy, 44, 42), shell, sw=3.2, dx=6, dy=5, extra=path(spline(sp), stroke=shell_d, sw=3.4))
    for sg, tx, ty in ((-1, -31, -30), (1, 22, -37)):                                    # les yeux, au bout des cornes
        back += tube("M%s 10 C%s -6 %s -14 %s %s" % (N(sg * 13), N(sg * 14), N(tx * 0.75), N(tx), N(ty + 7)), 7.5, col, INK, 2.8)
        ouvert = circle(tx, ty, 10.5, fill=WHITE, stroke=INK, sw=2.6) + circle(tx + 0.5, ty + 2.5, 5.2, fill=INK) + circle(tx - 1.6, ty + 0.4, 1.8, fill=WHITE)
        ouvert += lid(tx, ty, 10.5, tint(col, 0.3), sg, inner=-6.5, outer=-1)
        if yeux == "fache":   # il boude : paupière tombée côté nez, petit sourcil froncé sur l'antenne (âmes fâchées, 9 déc. 2026)
            ouvert = circle(tx, ty, 10.5, fill=WHITE, stroke=INK, sw=2.6) + circle(tx - sg * 0.8, ty + 3.2, 5.2, fill=INK) + circle(tx - sg * 1.6, ty + 5.6, 1.6, fill=WHITE, opacity=".9")
            ouvert += lid(tx, ty, 10.5, tint(col, 0.3), sg, inner=1.0, outer=-6.5, sw=3.6)
            ouvert += path("M%s %s Q%s %s %s %s" % (N(tx - sg * 13), N(ty - 3.2), N(tx - sg * 1), N(ty - 12), N(tx + sg * 10), N(ty - 9.5)), stroke=INK, sw=3.6, stroke_linecap="round")
        back += yx(yeux, ouvert, clos_rond(tx, ty, 10.5, tint(col, 0.3)))
    face = mouth("wobble", 0, 56, 0.9, sw=2.8) + cheeks(0, 52, 54, 0.9) + tear(-26, 62, 0.8)
    if yeux == "fache":
        face = cheeks(0, 52, 54, 0.9, col=mix(BLUSH, BRICK, 0.22), op=0.72) + pout(0, 55, 0.8)
    svg = ghost(S, b, col, back=back, front=face)
    return P("Escargot", "regret", svg, b, top=50, flo=24)

def g_ane(S, yeux="base"):
    b = Body(wh=50, hh=56, H=172, keys=[(104, 48), (140, 58), (172, 64)], k=2.2, lean=5, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, dark, cream, pink = "#a79693", "#6f6169", "#f3e8d6", "#e3b3b0"
    # une oreille dressée de travers, l'autre cassée qui retombe
    eL = blob([(-36, 16), (-48, -8), (-58, -32), (-55, -52), (-44, -56), (-33, -40), (-25, -14), (-18, 8)])
    eLi = blob([(-36, 4), (-46, -16), (-51, -36), (-47, -46), (-40, -36), (-32, -14), (-28, 4)])
    eR = blob([(20, 8), (36, -18), (58, -30), (80, -24), (96, -4), (100, 16), (90, 22), (76, 6), (58, -4), (44, 6), (36, 18)])
    eRi = blob([(40, -10), (58, -20), (76, -14), (88, 2), (78, 0), (60, -10), (46, -2)])
    back = vol(S, eL, col, sw=3.2, dx=4, dy=3) + path(eLi, fill=pink, opacity=".85") + vol(S, eR, col, sw=3.2, dx=4, dy=3) + path(eRi, fill=pink, opacity=".85")
    mid = ellipse(0, 104, 36, 30, fill=cream, opacity=".95") + ellipse(4, 182, 44, 44, fill=tint(col, 0.5), opacity=".45")
    tuft = blob([(-17, 8), (-19, -6), (-8, -15), (7, -14), (18, -4), (18, 10), (11, 23), (4, 13), (-3, 27), (-9, 14), (-15, 21)])
    fl = vol(S, tuft, dark, sw=2.8, dx=3, dy=3) + path("M-6 -6 Q-4 6 -4 16 M6 -6 Q8 4 9 13", stroke=tint(dark, 0.3), sw=1.8, opacity=".6")
    face = brows("sad", 0, 52, 46, 0.95) + yx(yeux, eyes("dot", 0, 68, 46, 1.05, look=(0, 1)), clos(0, 68, 46, 1.05))
    face += ellipse(-10, 100, 3.6, 5, rot=12, fill=dark) + ellipse(10, 100, 3.6, 5, rot=-12, fill=dark)
    face += mouth("frown", 0, 117, 0.75, sw=2.6) + cheeks(0, 84, 80, 0.9, op=0.4) + tear(31, 85, 0.9)
    if yeux == "fache":       # il boude : sourcils froncés, moue au bout du museau (âmes fâchées, 9 déc. 2026)
        face = fache(0, 68, 46, 116, 1.05, ms=0.85, cheek=(84, 80, 0.9))
        face += ellipse(-10, 100, 3.6, 5, rot=12, fill=dark) + ellipse(10, 100, 3.6, 5, rot=-12, fill=dark)
    svg = ghost(S, b, col, back=back, mid=mid, front=fl + face + daisy(19, 7, 7.5))
    return P("Âne", "regret", svg, b, top=60, flo=22)

def g_paresseux(S, yeux="base"):
    b = Body(wh=56, hh=50, H=164, keys=[(96, 60), (164, 66)], k=2.4, lean=10, tilt=6, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, mask, dark = "#c1b596", "#f7eedb", "#7c695f"
    back = taper([(-8, 6), (-14, -8), (-24, -12)], 9, 5, col, INK, 2.8) + taper([(-2, 4), (-2, -12), (-8, -20)], 9, 5, col, INK, 2.8)
    back += taper([(5, 6), (10, -8), (20, -12)], 9, 5, col, INK, 2.8)
    mid = path(blob([(-45, 58), (-39, 34), (-17, 24), (0, 30), (17, 24), (39, 34), (45, 58), (36, 86), (0, 100), (-36, 86)]), fill=mask)
    for sg in (-1, 1):
        mid += path(blob([(sg * 8, 58), (sg * 20, 50), (sg * 34, 56), (sg * 47, 76), (sg * 40, 84), (sg * 24, 73), (sg * 12, 68)]), fill=dark, opacity=".9")
    for x, y in ((-44, 118), (38, 126), (-8, 140), (50, 104), (-52, 96), (12, 118)):
        mid += path("M%s %s q-3 8 1 15 M%s %s q-3 7 1 13" % (x, y, x + 9, y + 3), stroke=shade(col, 0.3), sw=2, opacity=".55")
    opened = "".join(ellipse(sg * 22, 62, 6.2, 7, fill=mask) + circle(sg * 22 + 0.5, 63.4, 3.6, fill=INK) + circle(sg * 22 - 1, 61.6, 1.3, fill=WHITE) for sg in (-1, 1))
    face = brows("sad", 0, 41, 40, 0.85, sw=2.4) + yx(yeux, eyes("calm", 0, 62, 44, 0.9, col=mask), opened)
    face += ellipse(0, 75, 8, 6, fill=dark) + circle(-2.5, 73.4, 1.7, fill=WHITE, opacity=".8")
    face += path("M-12 85 Q0 94 12 85", stroke=INK, sw=2.6) + cheeks(0, 86, 60, 0.8, op=0.4) + tear(41, 92, 0.85)
    if yeux == "fache":       # il boude : yeux ouverts sur ses taches, sourcils froncés, moue sous la truffe (âmes fâchées, 9 déc. 2026)
        face = "".join(ellipse(sg * 22, 62.5, 7, 7.6, fill=mask) for sg in (-1, 1))
        face += fache(0, 63, 44, 88, 0.82, ms=0.8, cheek=(86, 60, 0.8))
        face += ellipse(0, 75, 8, 6, fill=dark) + circle(-2.5, 73.4, 1.7, fill=WHITE, opacity=".8")
    svg = ghost(S, b, col, back=back, mid=mid, front=face + papillon(22, -2, 1.05, BLUE, LILAC, 18))
    return P("Paresseux", "regret", svg, b, top=22, flo=20)

def g_coq(S, yeux="base"):
    b = Body(wh=46, hh=46, H=150, keys=[(84, 48), (120, 66), (150, 58)], k=2.1, hem=[(1, 11), (1, 13), (1, 11), (1, 13)])
    col, gold, red, dark = "#74a59c", "#e9c475", BRICK, "#4f7f7c"
    back = ""
    for pts, c, w0 in (([(34, 142), (74, 152), (112, 140), (132, 112), (132, 86)], dark, 17),
                       ([(34, 140), (76, 140), (110, 118), (122, 84), (116, 58)], LILAC, 17),
                       ([(34, 140), (70, 128), (98, 96), (104, 60), (92, 34)], BLUE, 17),
                       ([(36, 136), (60, 112), (78, 78), (76, 44), (62, 22)], red, 15)):
        back += taper(pts, w0, 9, c, INK, 3)                                               # la queue en panache
    for sg in (-1, 1):
        back += vol(S, blob([(sg * 50, 96), (sg * 78, 108), (sg * 86, 136), (sg * 72, 146), (sg * 58, 128)]), dark, sw=3.2)
    comb = blob([(-17, 10), (-22, -8), (-13, -20), (-4, -12), (2, -27), (13, -20), (14, -9), (23, -16), (29, -3), (20, 12), (0, 15)])
    back += rot(vol(S, comb, red, sw=3, dx=3, dy=3), -8, 0, 8)                             # la crête, molle, un peu couchée
    xa, xb = b.xl(98) - 3, b.xr(98) + 3
    cam = "M%s 96 Q0 108 %s 96 L%s 120" % (N(xa), N(xb), N(xb + 4))
    n = 6
    w = (xb - xa + 8) / n
    for i in range(n):                                                                    # bord en plumes, de droite à gauche
        x1 = xb + 4 - (i + 1) * w
        cam += " Q%s %s %s %s" % (N(x1 + w * 0.5), N(120 + 26 + 7 * (1 - abs(i - 2.5) / 2.5)), N(x1), N(120 + 5 * (1 - abs(i - 2) / 3.0)))
    cam += " Z"
    barbs = "".join(path("M%s %s q%s 10 0 22" % (N(xa + 6 + i * w), N(104 + 4 * (1 - abs(i - 2.5) / 2.5)), N(3 if i < 3 else -3)),
                         stroke=shade(gold, 0.35), sw=1.8, opacity=".6") for i in range(n))
    ruff = vol(S, cam, gold, sw=2.8, dx=4, dy=3, extra=barbs)
    face = brows("firm", 0, 46, 38, 0.85) + yx(yeux, fiers(0, 58, 38, 0.9, lid=0.22, look=(0, -0.6)), clos(0, 57, 38, 0.95))
    face += ellipse(-5, 86, 5.5, 9, rot=8, fill=red, stroke=INK, sw=2.2) + ellipse(5, 86, 5.5, 9, rot=-8, fill=red, stroke=INK, sw=2.2)
    face += path("M-9 66 Q0 62 9 66 Q5 78 0 81 Q-5 78 -9 66 Z", fill=OCRE, stroke=INK, sw=2.4) + cheeks(0, 70, 64, 0.85)
    if yeux == "fache":       # il boude : sourcils froncés, bec pincé (âmes fâchées, 9 déc. 2026)
        face = fache(0, 58, 38, 0, 0.95, cheek=(70, 64, 0.85), mouth_=False)
        face += ellipse(-5, 86, 5.5, 9, rot=8, fill=red, stroke=INK, sw=2.2) + ellipse(5, 86, 5.5, 9, rot=-8, fill=red, stroke=INK, sw=2.2)
        face += path("M-7.5 66 Q0 63 7.5 66 Q4 76 0 79 Q-4 76 -7.5 66 Z", fill=OCRE, stroke=INK, sw=2.4) + path("M-5 72.5 Q0 69 5 72.5", stroke=INK, sw=2)
    svg = ghost(S, b, col, back=back, front=ruff + face)
    return P("Coq", "fierté", svg, b, top=24, flo=24)

def g_lion(S, yeux="base"):
    b = Body(wh=56, hh=52, H=174, keys=[(100, 62), (174, 70)], k=2.3, hem=[(1, 13), (1, 15), (1, 13), (1, 15), (1, 13)])
    col, mane, mane_d, cream = "#f0cc88", "#c98652", "#a8683f", "#fbf0d8"
    curls = [(math.cos(math.radians(a)) * 60, 54 + math.sin(math.radians(a)) * 58, 23) for a in range(140, 401, 26)]
    back = "".join(circle(x, y, r, fill=mane, stroke=INK, sw=6.4) for x, y, r in curls) + circle(0, 54, 62, fill=mane)
    back += "".join(circle(x, y, r, fill=mane) for x, y, r in curls)
    back += "".join(path("M%s %s q7 -8 14 0" % (N(x - 7), N(y - 2)), stroke=mane_d, sw=2, opacity=".6") for x, y, r in curls)
    back += "".join(circle(sg * 40, 4, 14, fill=col, stroke=INK, sw=3) + circle(sg * 40, 5, 7.5, fill="#e2a877") for sg in (-1, 1))
    back += tube("M56 150 C86 152 100 132 92 110", 6.5, col, INK, 2.6)
    back += vol(S, blob([(92, 114), (80, 100), (86, 86), (98, 80), (108, 92), (104, 108)]), mane, sw=2.8, dx=3, dy=3)
    mid = ellipse(0, 84, 27, 17, fill=cream, opacity=".95")
    bib = blob([(-65, 90), (-42, 102), (-15, 107), (0, 108), (15, 107), (42, 102), (65, 90), (68, 112), (55, 130), (41, 125), (28, 141), (14, 133),
                (0, 147), (-14, 133), (-28, 141), (-41, 125), (-55, 130), (-68, 112)])
    strands = path("M-42 108 Q-40 118 -45 126 M-22 112 Q-20 124 -24 134 M0 113 Q1 128 0 140 M22 112 Q20 124 24 134 M42 108 Q40 118 45 126",
                   stroke=mane_d, sw=2, opacity=".6")
    face = brows("firm", 0, 49, 44, 0.95) + yx(yeux, fiers(0, 62, 44, 0.95, lid=0.24, look=(0, -0.4)), clos(0, 61, 44, 1.0))
    face += nose_tri(0, 77, 1.25, "#9a5f58") + path("M0 82 L0 87 M-10 87 Q-5 94 0 87 Q5 94 10 87", stroke=INK, sw=2.6)
    face += "".join(circle(sg * x, yy, 1.3, fill=mane_d) for sg in (-1, 1) for x, yy in ((13, 82), (18, 86), (14, 90)))
    face += whiskers(0, 86, 46, 0.9, sw=1.5, n=2, ln=18) + cheeks(0, 76, 86, 0.95, op=0.45)
    if yeux == "fache":       # il boude : sourcils froncés, moue sous la truffe (âmes fâchées, 9 déc. 2026)
        face = fache(0, 62, 44, 90.5, 1.0, ms=0.8, cheek=(76, 86, 0.95)) + nose_tri(0, 77, 1.25, "#9a5f58") + path("M0 82 L0 87", stroke=INK, sw=2.6)
        face += "".join(circle(sg * x, yy, 1.3, fill=mane_d) for sg in (-1, 1) for x, yy in ((13, 82), (18, 86), (14, 90)))
        face += whiskers(0, 86, 46, 0.9, sw=1.5, n=2, ln=18)
    svg = ghost(S, b, col, back=back, mid=mid, front=vol(S, bib, mane, sw=3, dx=4, dy=4, extra=strands) + face)
    return P("Lion", "fierté", svg, b, top=30, flo=20)

def g_lama(S, yeux="base"):
    b = Body(wh=37, hh=40, H=208, keys=[(70, 30), (112, 32), (142, 58), (208, 66)], k=2.2, hem=[(1, 12), (1, 14), (1, 12), (1, 14), (1, 12)])
    col, wool, dark, pink = "#f3e5cd", "#fdf7ea", "#bfa98f", "#e9b9b0"
    back = ""
    for sg in (-1, 1):
        e = blob([(sg * 12, 10), (sg * 14, -14), (sg * 22, -32), (sg * 31, -36), (sg * 36, -24), (sg * 34, -4), (sg * 28, 12)])
        back += vol(S, e, col, sw=3.2, dx=3, dy=3) + path(blob([(sg * 20, 4), (sg * 21, -14), (sg * 27, -27), (sg * 30, -18), (sg * 28, 2)]), fill=pink, opacity=".85")
    knot = blob([(-21, 14), (-25, 0), (-15, -12), (0, -16), (15, -12), (25, 0), (21, 14), (10, 21), (0, 14), (-10, 21)])
    mid = contact(knot, 5, 0.2) + ellipse(0, 62, 21, 15, fill=tint(dark, 0.6), opacity=".85")
    for x, y in ((-34, 150), (22, 146), (-6, 158), (44, 160), (-48, 168)):
        mid += path("M%s %s q6 -8 12 0 q-3 5 -8 2" % (x, y), stroke=shade(col, 0.3), sw=2, opacity=".55")
    ey = yx(yeux, fiers(0, 45, 36, 0.85, lid=0.2, look=(0, -0.4)) + cils(-18, 46, -1, 5.4) + cils(18, 46, 1, 5.4),
            clos(0, 44, 36, 0.9) + cils(-18, 44, -1, bas=True) + cils(18, 44, 1, bas=True))
    face = brows("up", 0, 33, 36, 0.75, sw=2.4) + ey
    face += ellipse(-5, 58, 1.8, 2.6, fill=shade(dark, 0.3)) + ellipse(5, 58, 1.8, 2.6, fill=shade(dark, 0.3))
    face += path("M0 62 L0 67 M-7 67 Q-3.5 72 0 67 Q3.5 72 7 67", stroke=INK, sw=2.3) + cheeks(0, 57, 58, 0.75)
    if yeux == "fache":       # elle boude : sourcils froncés, cils au coin, moue sous le museau (âmes fâchées, 9 déc. 2026)
        face = fache(0, 45, 36, 69.5, 0.85, ms=0.62, cheek=(57, 58, 0.75)) + cils(-18, 47.5, -1, 5) + cils(18, 47.5, 1, 5)
        face += ellipse(-5, 58, 1.8, 2.6, fill=shade(dark, 0.3)) + ellipse(5, 58, 1.8, 2.6, fill=shade(dark, 0.3)) + path("M0 62 L0 67", stroke=INK, sw=2.3)
    pom = path("M%s 114 Q0 134 %s 114" % (N(b.xl(114) - 1), N(b.xr(114) + 1)), stroke=INK, sw=2.2)
    for i in range(7):
        t = i / 6.0
        pom += circle(-30 + 60 * t, 115 + 36 * t * (1 - t), 6.5, fill=(BRICK, OCRE, TEAL)[i % 3], stroke=INK, sw=2.2)
    zig = ""
    for k, c in enumerate((OCRE, CREAM, TEAL)):
        pts = [(-96 + i * 12, 158 + k * 13 + (7 if i % 2 else 0)) for i in range(17)]
        zig += path(poly(pts, closed=False), stroke=c, sw=4)
    rug = scarf(S, b, 176, 46, BRICK, sag=6, grow=3, extra=zig)
    svg = ghost(S, b, col, back=back, mid=mid, front=vol(S, knot, wool, sw=3, dx=4, dy=4, t=0.14) + face + pom + rug)
    return P("Lama", "fierté", svg, b, top=38, flo=16)

def g_girafe(S, yeux="base"):
    b = Body(wh=35, hh=40, H=222, keys=[(62, 24), (122, 25), (156, 52), (222, 60)], k=2.1, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, spot, cream, pink = "#f1cf87", "#c88d5a", "#f9eed8", "#e9b3aa"
    back = ""
    for sg in (-1, 1):
        back += tube("M%s 8 L%s -15" % (N(sg * 13), N(sg * 16)), 7, col, INK, 2.8) + circle(sg * 16.5, -19, 6.5, fill=spot, stroke=INK, sw=2.6)
        e = blob([(sg * 28, 18), (sg * 44, 4), (sg * 62, 2), (sg * 68, 12), (sg * 58, 24), (sg * 40, 30)])
        back += vol(S, e, col, sw=3, dx=3, dy=3) + path(blob([(sg * 38, 18), (sg * 50, 10), (sg * 60, 12), (sg * 52, 20), (sg * 42, 24)]), fill=pink, opacity=".85")
    spots = [(-11, 80, 9, 8), (10, 96, 10, 8), (-10, 113, 9, 8), (13, 128, 10, 9), (-30, 164, 12, 10), (4, 160, 11, 9), (36, 172, 12, 10),
             (-12, 188, 13, 11), (22, 200, 12, 10), (-42, 206, 11, 10), (50, 214, 10, 9), (-6, 222, 12, 9), (-9, 10, 7, 5), (11, 6, 6, 4.5)]
    mid = "".join(path(tache(x, y, rx, ry, i), fill=spot, opacity=".9") for i, (x, y, rx, ry) in enumerate(spots))
    mid += ellipse(0, 60, 21, 14, fill=cream, opacity=".95")
    ey = yx(yeux, eyes("big", 0, 42, 34, 0.86, look=(0, -2)) + cils(-17, 42, -1, 6.9) + cils(17, 42, 1, 6.9), clos(0, 42, 34, 0.9))
    face = brows("up", 0, 29, 34, 0.75, sw=2.4) + ey
    face += circle(-6, 56, 1.5, fill=shade(spot, 0.3)) + circle(6, 56, 1.5, fill=shade(spot, 0.3))
    face += mouth("smile", 0, 62, 0.7, sw=2.4) + cheeks(0, 53, 52, 0.75)
    if yeux == "fache":       # elle boude : sourcils froncés, cils au coin, moue sous les naseaux (âmes fâchées, 9 déc. 2026)
        face = fache(0, 42, 34, 62.5, 0.84, ms=0.6, cheek=(53, 52, 0.75)) + cils(-17, 44.5, -1, 5) + cils(17, 44.5, 1, 5)
        face += circle(-6, 56, 1.5, fill=shade(spot, 0.3)) + circle(6, 56, 1.5, fill=shade(spot, 0.3))
    stripes = "".join(line(x, 110, x - 8, 170, stroke=tint(TEAL, 0.5), sw=4) for x in range(-70, 90, 16))
    sc = scarf(S, b, 138, 14, TEAL, sag=5, grow=3, tail=(12, 30, 13, -10), extra=stripes)
    svg = ghost(S, b, col, back=back, mid=mid, front=face + sc + sparkle(54, -22, 7) + sparkle(70, 30, 4.5))
    return P("Girafe", "espoir", svg, b, top=28, flo=14)

def g_hamster(S, yeux="base"):
    b = Body(wh=50, hh=40, H=96, keys=[(64, 62), (96, 58)], k=2.4, hem=[(1, 9), (1, 11), (1, 9), (1, 11)])
    col, white, pink = "#f3c698", "#fffaf0", "#eeada6"
    back = "".join(circle(sg * 33, 5, 14, fill=col, stroke=INK, sw=3) + circle(sg * 33, 6, 8, fill=pink) for sg in (-1, 1))
    mid = ellipse(0, 6, 24, 13, fill="#e3a56c", opacity=".5")
    mid += ellipse(-26, 62, 27, 20, fill=white, opacity=".92") + ellipse(26, 62, 27, 20, fill=white, opacity=".92") + ellipse(0, 100, 36, 32, fill=white, opacity=".9")
    face = brows("up", 0, 32, 40, 0.75, sw=2.4) + yx(yeux, eyes("big", 0, 44, 40, 0.86, look=(0, -2)), clos(0, 44, 40, 0.9))
    face += ellipse(0, 53, 4, 3, fill="#e58f93") + path("M0 56 L0 59 M-5.5 59 Q-2.7 63 0 59 Q2.7 63 5.5 59", stroke=INK, sw=2)
    face += rect(-3.3, 61.5, 3, 4.6, r=1, fill=WHITE, stroke=INK, sw=1.3) + rect(0.3, 61.5, 3, 4.6, r=1, fill=WHITE, stroke=INK, sw=1.3)
    face += whiskers(0, 58, 22, 0.75, sw=1.4, n=2, ln=20) + cheeks(0, 60, 76, 0.95, op=0.6)
    if yeux == "fache":       # il boude, joues gonflées : sourcils froncés, moue au-dessus des dents (âmes fâchées, 9 déc. 2026)
        face = fache(0, 44, 40, 58.5, 0.86, ms=0.55, cheek=(60, 76, 1.0))
        face += rect(-3.3, 61.8, 3, 4.6, r=1, fill=WHITE, stroke=INK, sw=1.3) + rect(0.3, 61.8, 3, 4.6, r=1, fill=WHITE, stroke=INK, sw=1.3)
        face += ellipse(0, 53, 4, 3, fill="#e58f93") + whiskers(0, 58, 22, 0.75, sw=1.4, n=2, ln=20)
    seed = at(path("M0 -9 Q6.5 -3 5 5 Q0 10 -5 5 Q-6.5 -3 0 -9 Z", fill=CREAM, stroke=INK, sw=2)
              + path("M-2 -4.5 L-2.4 5.5 M2 -4.5 L2.4 5.5", stroke="#6c6470", sw=1.6), 0, 79, rot=10)
    paws = "".join(ellipse(sg * 9, 82, 5.8, 4.6, rot=sg * 25, fill=pink, stroke=INK, sw=2) for sg in (-1, 1))
    svg = ghost(S, b, col, back=back, mid=mid, front=face + seed + paws + sparkle(46, -18, 6.5))
    return P("Hamster", "espoir", svg, b, top=26, flo=36)


BETES = [g_ecureuil, g_perroquet, g_loutre, g_koala, g_escargot, g_ane,
         g_paresseux, g_coq, g_lion, g_lama, g_girafe, g_hamster]
def boudin(pts, w):
    """Chemin fermé d'un boudin d'épaisseur constante le long d'une ligne de points, les deux bouts ronds."""
    L, R = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        a, c = pts[max(0, i - 1)], pts[min(n - 1, i + 1)]
        dx, dy = c[0] - a[0], c[1] - a[1]
        l = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / l * w / 2.0, dx / l * w / 2.0
        L.append((p[0] + nx, p[1] + ny))
        R.append((p[0] - nx, p[1] - ny))
    def tip(a, c):
        dx, dy = c[0] - a[0], c[1] - a[1]
        l = math.hypot(dx, dy) or 1.0
        return (c[0] + dx / l * w * 0.5, c[1] + dy / l * w * 0.5)
    return blob(L + [tip(pts[-2], pts[-1])] + R[::-1] + [tip(pts[1], pts[0])])


def arc_sag(xa, xb, y, sag, n=8):
    """Points d'une courbe qui pend entre (xa, y) et (xb, y), flèche sag au milieu."""
    return [(xa + (xb - xa) * i / float(n), y + 4 * sag * (i / float(n)) * (1 - i / float(n))) for i in range(n + 1)]


def perles(pts, r=4.0, col=WHITE, sw=1.6):
    return "".join(circle(x, y, r, fill=col, stroke=INK, sw=sw) + circle(x - r * 0.3, y - r * 0.3, r * 0.3, fill=WHITE, opacity=".9") for x, y in pts)


# ============================================================ humains
def g_nageuse(S, yeux="base"):
    b = Body(wh=52, hh=50, H=150, keys=[(100, 60), (150, 62)], k=2.3, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, capc, hair, drop = "#bfe6ea", "#f0907f", "#b5683f", tint(BLUE, 0.5)
    d, edge, L, R = skullcap(b, 32, 25, grow=3, lift=5, sag=6)
    cap = vol(S, d, capc, sw=3, dx=5, dy=4) + path(edge, stroke=shade(capc, 0.4), sw=2, opacity=".6", transform="translate(0 -7)")
    cap += daisy(-27, 9, 8.5, WHITE, OCRE) + daisy(3, -1, 9.5, WHITE, OCRE) + daisy(31, 11, 8, WHITE, OCRE)
    locks = taper([(R[0] - 7, R[1] + 1), (R[0] - 2, R[1] + 13), (R[0] - 9, R[1] + 22)], 8, 4.5, hair, INK, 2.4)
    locks += taper([(L[0] + 9, L[1] + 1), (L[0] + 5, L[1] + 11), (L[0] + 11, L[1] + 18)], 7, 4.5, hair, INK, 2.4)
    yb = 118
    arc = arc_sag(b.xl(yb) - 12, b.xr(yb) + 12, yb - 4, 7)
    stripes = ""
    for i in (1, 3, 5, 7):
        (x0, y0), (x1, y1) = arc[i - 1], arc[i + 1] if i < 8 else arc[i]
        px, py = arc[i]
        dx, dy = x1 - x0, y1 - y0
        l = math.hypot(dx, dy) or 1.0
        stripes += line(px + dy / l * 24, py - dx / l * 24, px - dy / l * 24, py + dx / l * 24, stroke=BRICK, sw=15, stroke_linecap="butt")
    ring = vol(S, boudin(arc, 27), WHITE, sw=3, dx=5, dy=5, t=0.2, extra=stripes)
    ring += path(spline([(x, y - 7) for x, y in arc[1:-1]]), stroke=WHITE, sw=3, opacity=".7")
    face = brows("up", 0, 52, 40, 0.85) + yx(yeux, eyes("big", 0, 65, 40, 0.95, look=(0, -1)), clos(0, 65, 40, 1.0)) + freckles(0, 76, 58)
    face += mouth("grin", 0, 77, 0.85, sw=2.6) + cheeks(0, 80, 70, 0.9)
    if yeux == "fache":       # elle boude sous son bonnet : sourcils froncés, moue (âmes fâchées, 9 déc. 2026)
        face = fache(0, 65, 40, 78, 0.95, ms=0.78, cheek=(80, 70, 0.9)) + freckles(0, 76, 58)
    drops = "".join(circle(x, y, r, fill=drop, stroke=mix(BLUE, INK, 0.3), sw=1.4) + circle(x - r * 0.3, y - r * 0.3, r * 0.3, fill=WHITE)
                    for x, y, r in ((64, 14, 4), (76, 34, 2.8), (-66, 26, 3.4), (-58, 2, 2.4)))
    svg = ghost(S, b, col, mid=contact(d, 6, 0.22), front=locks + cap + face + ring + drops)
    return P("Nageuse", "joie", svg, b, top=10, flo=26)

def g_boulanger(S, yeux="base"):
    b = Body(wh=58, hh=54, H=170, keys=[(112, 78), (170, 80)], k=2.4, hem=[(1, 13), (1, 15), (1, 13), (1, 15), (1, 13)])
    col, white, crust, crumb = "#efc99c", "#fffaf0", "#d99c58", "#f6dfae"
    y = 24
    w = b._w(y, 1) + 3
    iry = w * 0.17
    band_d = "M%s %s L%s %s L%s %s L%s %s A%s %s 0 0 1 %s %s Z" % (N(-w), N(y), N(-w - 1), N(y - 15), N(w + 1), N(y - 15), N(w), N(y), N(w), N(iry), N(-w), N(y))
    top_d = blob([(-w + 1, y - 13), (-w + 2, y - 27), (-w + 13, y - 37), (-13, y - 34), (0, y - 26), (13, y - 35), (w - 12, y - 38), (w - 1, y - 27), (w, y - 13), (0, y - 8)])
    crease = path("M0 %s Q3 %s 0 %s" % (y - 27, y - 19, y - 12), stroke=shade(white, 0.3), sw=2, opacity=".7")
    piping = path("M%s %s A%s %s 0 0 0 %s %s" % (N(-w - 2), N(y - 4), N(w + 2), N(iry), N(w + 2), N(y - 4)), stroke=OCRE, sw=3.5, stroke_linecap="butt")
    calot = rot(vol(S, top_d, white, sw=3, dx=6, dy=5, t=0.2, extra=crease) + vol(S, band_d, white, sw=3, dx=4, dy=3, t=0.2, extra=piping), 7, 0, y)
    scores = "".join(line(-7, yy + 6, 7, yy - 6, stroke=crumb, sw=5.5) for yy in (-128, -106, -84, -62, -40))
    back = at(vol(S, rr_d(-10.5, -150, 21, 150, 10.5), crust, sw=3, dx=4, dy=4, extra=scores), 46, 152, rot=24)      # la baguette, sous le bras
    mid = contact(band_d, 6, 0.2, tr="rotate(7 0 %s)" % y)
    mid += path("M-37 126 Q0 134 37 126 L41 250 L-41 250 Z", fill=white, stroke=INK, sw=2.6)
    mid += path("M-18 152 L18 152 L16 172 Q0 177 -16 172 Z", fill=tint(col, 0.55), stroke=INK, sw=2.2)
    mid += ellipse(-52, 150, 10, 5, rot=-24, fill=WHITE, opacity=".7") + ellipse(54, 138, 8, 4.5, rot=28, fill=WHITE, opacity=".7")
    checks = "".join(line(x, 90, x, 132, stroke=tint(BLUE, 0.62), sw=3.2) for x in range(-90, 96, 11))
    checks += "".join(path("M-100 %s Q0 %s 100 %s" % (yy, yy + 12, yy), stroke=tint(BLUE, 0.62), sw=3) for yy in (103, 111))
    neck = vol(S, "M-3 113 L-17 131 L-1 126 Z", BLUE, sw=2.4, dx=2, dy=2) + vol(S, "M3 113 L17 131 L1 126 Z", BLUE, sw=2.4, dx=2, dy=2)
    neck += scarf(S, b, 108, 13, BLUE, sag=6, grow=2, extra=checks) + vol(S, ell_d(0, 116, 6.5, 5.5), BLUE, sw=2.4, dx=2, dy=2)
    face = brows("up", 0, 56, 46, 0.95) + yx(yeux, eyes("happy", 0, 69, 46, 1.05), ouverts(0, 69, 46, 1.0))
    face += mouth("grin", 0, 80, 0.9, sw=2.6) + cheeks(0, 84, 90, 1.1, op=0.6)
    face += ellipse(-33, 60, 8.5, 4.5, rot=-25, fill=WHITE, opacity=".85") + ellipse(30, 96, 6, 3.4, rot=20, fill=WHITE, opacity=".8")
    if yeux == "fache":       # il boude sous sa toque : sourcils froncés, moue, la farine sur la joue (âmes fâchées, 9 déc. 2026)
        face = ellipse(-33, 60, 8.5, 4.5, rot=-25, fill=WHITE, opacity=".85") + ellipse(30, 96, 6, 3.4, rot=20, fill=WHITE, opacity=".8")
        face += fache(0, 69, 46, 82, 1.05, ms=0.88, cheek=(84, 90, 1.1))
    svg = ghost(S, b, col, back=back, mid=mid, front=calot + face + neck)
    return P("Boulanger", "joie", svg, b, top=20, flo=22)

def g_detective(S, yeux="base"):
    b = Body(wh=50, hh=54, H=192, keys=[(112, 52), (160, 58), (192, 64)], k=2.3, lean=-8, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, felt, band, trench = "#cbbfc9", "#8f7d76", "#5a5062", "#e3d3ae"
    y = 27
    w = b._w(y, 1) + 3
    iry = w * 0.17
    pts = []
    for i in range(20):
        a_ = math.radians(18 * i)
        m = 1 + 0.05 * math.sin(3 * a_ + 0.6)
        pts.append((math.cos(a_) * (w + 23) * m, y + math.sin(a_) * 11.5 * m))
    brim_d = blob(pts)
    crown = "M%s %s C%s %s %s %s %s %s Q%s %s %s %s C%s %s %s %s %s %s A%s %s 0 0 1 %s %s Z" % (
        N(-w), N(y), N(-w - 3), N(y - 27), N(-w + 6), N(y - 41), N(-13), N(y - 38), N(0), N(y - 29), N(13), N(y - 39),
        N(w - 6), N(y - 42), N(w + 3), N(y - 27), N(w), N(y), N(w), N(iry), N(-w), N(y))
    ex = path("M%s %s A%s %s 0 0 0 %s %s" % (N(-w - 2), N(y - 6), N(w + 2), N(iry), N(w + 2), N(y - 6)), stroke=band, sw=9.5, stroke_linecap="butt")
    ex += path("M0 %s Q2 %s -1 %s" % (y - 32, y - 24, y - 14), stroke=shade(felt, 0.45), sw=2.2, opacity=".65")
    hat = rot(vol(S, brim_d, felt, sw=3, dx=4, dy=3) + vol(S, crown, felt, sw=3, dx=5, dy=4, extra=ex), -9, 0, y)
    mid = contact(brim_d, 7, 0.27, tr="rotate(-9 0 %s)" % y)
    mid += path("M-110 110 Q0 100 110 110 L110 270 L-110 270 Z", fill=trench)                 # l'imper
    mid += path("M-21 104 L-3 144 L15 104 Z", fill=WHITE)
    mid += path("M-7 106 L-3 112 L1 106 Z M-6.5 112 L-3 140 L0.5 112 Z", fill=band, stroke=INK, sw=1.6)
    for sg in (-1, 1):
        mid += path(poly([(-3 + sg * 18, 103), (-3 + sg * 45, 110), (-3 + sg * 33, 127), (-3 + sg * 39, 133), (-3, 146)]), fill=tint(trench, 0.3), stroke=INK, sw=2.2)
    mid += path("M-3 146 Q-6 200 -10 262", stroke=INK, sw=2.2, opacity=".8")
    mid += "".join(circle(-4 + sg * 13, 152, 3.6, fill=shade(trench, 0.3), stroke=INK, sw=1.6) for sg in (-1, 1))
    collar = ""
    belt = scarf(S, b, 168, 12, shade(trench, 0.16), sag=5, grow=2) + rect(-15, 165, 18, 16, r=3, fill=OCRE, stroke=INK, sw=2.4)
    belt += rect(-10.5, 169.5, 9, 7, r=1.5, fill=shade(trench, 0.16), stroke=INK, sw=1.6)
    face = brows("sad", 0, 59, 40, 0.9) + yx(yeux, eyes("dot", 0, 72, 40, 0.95, look=(0.8, 1)), clos(0, 72, 40, 0.95))
    face += ellipse(0, 92, 30, 12, fill=SLATE, opacity=".12")
    face += "".join(circle(x, yy, 1.1, fill=SLATE, opacity=".5") for x, yy in ((-22, 89), (-14, 95), (-6, 98), (4, 98), (13, 95), (21, 89), (-18, 83), (18, 83), (-9, 91), (9, 91)))
    face += mouth("flat", 1, 87, 0.85, sw=2.6) + tear(-27, 87, 0.85)
    if yeux == "fache":       # il boude sous son feutre : sourcils froncés, moue dans la barbe de trois jours (âmes fâchées, 9 déc. 2026)
        face = ellipse(0, 92, 30, 12, fill=SLATE, opacity=".12")
        face += "".join(circle(x, yy, 1.1, fill=SLATE, opacity=".5") for x, yy in ((-22, 89), (-14, 95), (-6, 98), (4, 98), (13, 95), (21, 89), (-18, 83), (18, 83), (-9, 91), (9, 91)))
        face += fache(0, 72, 40, 87, 0.95, ms=0.8, cheek=(84, 64, 0.85))
    svg = ghost(S, b, col, mid=mid, front=hat + face + collar + belt)
    return P("Détective", "regret", svg, b, top=24, flo=20)

def g_pecheur(S, yeux="base"):
    b = Body(wh=56, hh=52, H=160, keys=[(104, 66), (160, 70)], k=2.4, lean=5, hem=[(1, 13), (1, 14), (1, 13), (1, 14)])
    col, yel, white, vest = "#93b3c6", "#f0cf73", "#f8f4ec", "#c2b189"
    y = 27
    w = b._w(y, 1) + 3
    st = ellipse(0, y, (w + 15) * 0.86, 14 * 0.8, stroke=shade(yel, 0.35), sw=1.6, opacity=".55") + ellipse(0, y, (w + 15) * 0.72, 14 * 0.58, stroke=shade(yel, 0.35), sw=1.6, opacity=".55")
    hat, brim_d = brim_hat(S, b, y, 31, yel, brim=15, bry=14, grow=3, wavy=0.03, flare=-4, brim_extra=st,
                           extra=path("M%s %s A%s %s 0 0 0 %s %s" % (N(-w - 2), N(y - 9), N(w + 2), N(w * 0.17), N(w + 2), N(y - 9)), stroke=shade(yel, 0.3), sw=1.8, opacity=".7"))
    bob = at(path("M-6 0 A6 6 0 0 1 6 0 Z", fill=BRICK, stroke=INK, sw=1.8) + path("M-6 0 A6 6 0 0 0 6 0 Z", fill=WHITE, stroke=INK, sw=1.8)
             + line(0, -6, 0, -12, stroke=INK, sw=1.8), 0, 0)
    hat += at(bob, w - 16, y - 13, rot=18)
    back = tube("M-52 170 L76 -32", 4.4, WOOD_D, INK, 2.2)                                    # la canne
    back += path("M76 -32 Q96 -4 88 30", stroke=INK, sw=1.4) + at(bob, 88, 38, s=1.1) + path("M88 45 l0 8 q0 5 -5 4", stroke=INK, sw=1.6)
    mid = contact(brim_d, 7, 0.25, tr="rotate(6 0 %s)" % y)
    mid += path("M-110 112 Q0 102 110 112 L110 260 L-110 260 Z", fill=vest)                    # le gilet à poches
    mid += path("M-20 100 L2 130 L24 100 Z", fill=col) + path("M-20 104 L2 130 L24 104", stroke=INK, sw=2.2) + path("M2 130 L4 250", stroke=INK, sw=2.2)
    for sg in (-1, 1):
        x = 2 + sg * 34
        mid += rect(x - 15, 134, 30, 24, r=4, fill=tint(vest, 0.3), stroke=INK, sw=2.2) + path("M%s 141 L%s 141" % (x - 15, x + 15), stroke=INK, sw=2)
        mid += circle(x, 141, 2.6, fill=OCRE, stroke=INK, sw=1.4)
    beard = blob([(-48, 68), (-40, 82), (-24, 91), (0, 94), (24, 91), (40, 82), (48, 68), (55, 86), (49, 105), (40, 101), (34, 117), (22, 112), (13, 127),
                  (0, 120), (-13, 127), (-22, 112), (-34, 117), (-40, 101), (-49, 105), (-55, 86)])
    hairs = path("M-36 92 Q-33 100 -36 108 M-18 98 Q-15 108 -18 117 M0 100 Q2 110 0 118 M18 98 Q15 108 18 117 M36 92 Q33 100 36 108", stroke=shade(white, 0.32), sw=2, opacity=".75")
    face = brows("sad", 0, 55, 44, 0.95) + yx(yeux, eyes("dot", 0, 69, 44, 1.0, look=(0, 1)), clos(0, 69, 44, 1.0))
    face += vol(S, beard, white, sw=2.8, dx=4, dy=3, t=0.18, extra=hairs)
    face += mouth("wobble", 0, 84, 0.8, sw=2.6) + cheeks(0, 78, 82, 0.9, op=0.45) + tear(31, 80, 0.85)
    if yeux == "fache":       # il boude : sourcils froncés, moue au-dessus de la barbe (âmes fâchées, 9 déc. 2026)
        face = fache(0, 69, 44, 0, 1.0, mouth_=False) + vol(S, beard, white, sw=2.8, dx=4, dy=3, t=0.18, extra=hairs)
        face += cheeks(0, 78, 82, 0.9, col=mix(BLUSH, BRICK, 0.22), op=0.72) + pout(0, 84, 0.8)
    svg = ghost(S, b, col, back=back, mid=mid, front=rot(hat, 6, 0, y) + face)
    return P("Pêcheur", "regret", svg, b, top=38, flo=22)

def g_rockeur(S, yeux="base"):
    b = Body(wh=50, hh=54, H=184, keys=[(112, 52), (184, 62)], k=2.3, lean=6, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hair, leather = "#efe6e2", "#4d465c", "#5d5870"
    d, edge, L, R = skullcap(b, 60, 60, grow=2.5, lift=3, front=[(-42, 64), (-38, 36), (-23, 23), (0, 27), (23, 23), (38, 36), (42, 64)])
    hairs = vol(S, d, hair, sw=3, dx=4, dy=3)
    quiff = blob([(-40, 20), (-50, 2), (-44, -16), (-22, -28), (8, -31), (36, -25), (54, -10), (55, 6), (43, 14), (32, 6), (20, 16), (-6, 23)])
    shine = path("M-38 0 Q-20 -20 10 -22 Q30 -21 42 -10", stroke=tint(hair, 0.5), sw=4.5, opacity=".6")
    shine += path("M-26 12 Q-4 -6 22 -8", stroke=tint(hair, 0.35), sw=2.6, opacity=".6") + path("M34 6 Q42 -2 40 -10", stroke=tint(hair, 0.35), sw=2.2, opacity=".6")
    hairs += rot(vol(S, quiff, hair, sw=3, dx=5, dy=4, extra=shine), -8, 0, 10)
    mid = contact(d, 5, 0.2)
    mid += path("M-110 122 Q0 110 110 122 L110 270 L-110 270 Z", fill=leather)                # le blouson
    mid += path("M-20 112 L3 152 L26 112 Z", fill=WHITE)
    mid += path("M-21 113 L-42 132 L-9 154 L3 152 Z", fill=tint(leather, 0.18), stroke=INK, sw=2.2) + path("M27 113 L48 132 L15 154 L3 152 Z", fill=tint(leather, 0.18), stroke=INK, sw=2.2)
    mid += path("M3 152 L6 262", stroke=tint(leather, 0.55), sw=2.4, stroke_dasharray="2 5")
    pick = path("M-16 114 Q3 138 22 114", stroke=INK, sw=1.6) + at(path("M-5.5 -4 Q0 -7.5 5.5 -4 Q4.5 3.5 0 7.5 Q-4.5 3.5 -5.5 -4 Z", fill=OCRE, stroke=INK, sw=1.8), 3, 131)
    lens = ""
    for sg in (-1, 1):
        x = sg * 19
        ld = "M%s 76 Q%s 73 %s 76 Q%s 88 %s 92 Q%s 94 %s 89 Q%s 84 %s 76 Z" % (N(x - 14), N(x), N(x + 14), N(x + 14), N(x + 6), N(x - 5), N(x - 12), N(x - 15), N(x - 14))
        lens += path(ld, fill=hair, fill_opacity=".93", stroke=INK, sw=2.6) + path("M%s 80 q5 -3 11 -2" % N(x - 8), stroke=WHITE, sw=2, opacity=".55")
    lens += path("M-5 78 Q0 75 5 78", stroke=INK, sw=2.6)
    face = brows("sad", 0, 51, 38, 0.9) + yx(yeux, eyes("dot", 0, 64, 38, 0.9, look=(0, 1.2)), clos(0, 64, 38, 0.9))
    face += lens + mouth("frown", 0, 103, 0.7, sw=2.6) + tear(31, 100, 0.85)
    if yeux == "fache":       # il boude par-dessus ses lunettes noires : sourcils froncés, moue (âmes fâchées, 9 déc. 2026)
        face = fache(0, 64, 38, 103, 0.9, ms=0.75, cheek=(98, 76, 0.85)) + lens
    svg = ghost(S, b, col, mid=mid, front=hairs + face + pick)
    return P("Rockeur", "regret", svg, b, top=38, flo=20)

def g_dormeuse(S, yeux="base"):
    b = Body(wh=54, hh=50, H=130, keys=[(92, 62), (130, 66)], k=2.3, lean=7, hem=[(1, 12), (1, 13), (1, 12), (1, 13)])
    col, capc, stripe, maskc = "#cfd0ef", "#e59a92", "#fbe3da", "#6fa3a0"
    d, edge, L, R = skullcap(b, 21, 15, grow=3.5, lift=6, sag=4)
    tail_pts = [(4, -2), (32, -13), (57, -3), (70, 21), (71, 44)]
    back = ring_tail(S, tail_pts, 46, 13, capc, stripe, rings=(0.34, 0.52, 0.7, 0.87), rw=7)       # la pointe du bonnet retombe
    back += circle(71, 55, 11, fill=CREAM, stroke=INK, sw=2.8) + path("M65 51 q3 -4 7 -1 M72 59 q4 -1 5 -5", stroke=shade(CREAM, 0.3), sw=1.8)
    ribs = "".join(path("M-80 %s Q0 %s 80 %s" % (yy, yy - 12, yy), stroke=stripe, sw=4.5) for yy in (2, 14))
    cap = vol(S, d, capc, sw=3, dx=4, dy=4, extra=ribs) + tube(edge, 9.5, WHITE, INK, 2.6)
    md = "M-31 -6 Q-31 -10 -25 -10 L-7 -9 Q0 -6 7 -9 L25 -10 Q31 -10 31 -6 Q32 6 21 9 Q8 10 0 2 Q-8 10 -21 9 Q-32 6 -31 -6 Z"
    msk = path("M-31 -3 L-60 -8 M31 -3 L60 -10", stroke=INK, sw=6) + path("M-31 -3 L-60 -8 M31 -3 L60 -10", stroke=shade(maskc, 0.2), sw=3)
    msk += vol(S, md, maskc, sw=2.6, dx=3, dy=3)
    msk += path("M-23 -1 Q-16 4 -9 -1 M9 -1 Q16 4 23 -1", stroke=CREAM, sw=2) + path("M-21 2 l-2 3 M-16 3.5 l0 3.5 M-11 2 l2 3 M11 2 l-2 3 M16 3.5 l0 3.5 M21 2 l2 3", stroke=CREAM, sw=1.5)
    def demi(x, sg):
        return circle(x, 67, 6.6, fill=INK) + circle(x - 1.6, 69.6, 1.8, fill=WHITE, opacity=".9") + lid(x, 67, 6.6, col, sg, inner=-0.5, outer=1.5, sw=2.4)
    face = brows("sad", 0, 54, 40, 0.85) + yx(yeux, demi(-20, -1) + demi(20, 1), clos(0, 67, 40, 1.0))
    face += mouth("wobble", 0, 84, 0.7, sw=2.6) + cheeks(0, 80, 70, 0.9) + tear(-31, 82, 0.8)
    if yeux == "fache":       # réveillée, elle boude : sourcils froncés sous le masque relevé, moue (âmes fâchées, 9 déc. 2026)
        face = fache(0, 67, 40, 85, 1.0, ms=0.75, cheek=(80, 70, 0.9))
    mid = contact(d, 6, 0.22)
    mid += "".join(circle(x, yy, 3, fill=tint(col, 0.6), opacity=".9") for x, yy in ((-40, 118), (-12, 126), (22, 120), (48, 128), (-28, 138), (6, 142), (36, 144), (-52, 134)))
    pj = ""
    for sg in (-1, 1):
        pj += path("M3 109 Q%s 103 %s 104 L%s 119 Q%s 119 3 114 Z" % (N(3 + sg * 12), N(3 + sg * 27), N(3 + sg * 30), N(3 + sg * 14)), fill=WHITE, stroke=INK, sw=2.4)
    pj += circle(3, 124, 3.4, fill=capc, stroke=INK, sw=1.6) + circle(4, 137, 3.4, fill=capc, stroke=INK, sw=1.6)
    zz = text(-78, 6, "z", 26, "Patrick Hand", fill=mix(INK, col, 0.25)) + text(-92, -14, "z", 19, "Patrick Hand", fill=mix(INK, col, 0.4))
    svg = ghost(S, b, col, back=back, mid=mid, front=cap + at(msk, 0, 35, rot=-5) + face + pj + zz)
    return P("Dormeuse", "regret", svg, b, top=38, flo=22)

def g_diva(S, yeux="base"):
    b = Body(wh=58, hh=56, H=184, keys=[(116, 84), (184, 92)], k=2.4, hem=[(1, 14), (1, 15), (1, 14), (1, 15), (1, 14), (1, 15)])
    col, hair, lilas = "#e8aaa6", "#8a4b47", tint(LILAC, 0.55)
    d, edge, L, R = skullcap(b, 58, 58, grow=4, lift=5, front=[(-47, 62), (-43, 38), (-25, 22), (0, 29), (25, 22), (43, 38), (47, 62)])
    sw1 = path("M-26 -8 Q-4 -24 26 -12 M-18 0 Q2 -10 22 -2", stroke=shade(hair, 0.4), sw=2, opacity=".6")
    sw2 = path("M-12 -36 Q4 -46 20 -36", stroke=shade(hair, 0.4), sw=2, opacity=".6")
    buns = vol(S, ell_d(3, -33, 25, 16), hair, sw=3, dx=4, dy=3, extra=sw2) + vol(S, ell_d(0, -9, 38, 22), hair, sw=3, dx=5, dy=4, extra=sw1)
    buns += perles([(-24, -19), (-12, -25), (1, -27), (14, -25), (26, -19)], 3.6)
    hairs = buns + vol(S, d, hair, sw=3, dx=5, dy=4) + path("M0 2 Q-2 14 0 27", stroke=shade(hair, 0.4), sw=2, opacity=".6")
    ear = "".join(line(sg * 59, 60, sg * 59, 70, stroke=INK, sw=1.8) + perles([(sg * 59, 75)], 5.2) for sg in (-1, 1))
    ey = yx(yeux, fiers(0, 68, 44, 1.0, lid=0.26, look=(-0.6, -0.3)) + cils(-22, 69.5, -1, 6) + cils(22, 69.5, 1, 6),
            clos(0, 67, 44, 1.0) + cils(-22, 67, -1, bas=True) + cils(22, 67, 1, bas=True))
    face = "".join(ellipse(sg * 22, 61, 11, 4.6, rot=sg * -8, fill=TEAL, opacity=".32") for sg in (-1, 1))
    face += brows("up", 0, 52, 44, 0.9, sw=2.4) + ey + mouth("o", 0, 86, 2.3) + path("M-8 86 Q0 80 8 86", stroke=mix(BRICK, INK, 0.3), sw=2.2)
    face += cheeks(0, 84, 86, 1.05, op=0.6) + circle(25, 92, 1.7, fill=INK)
    if yeux == "fache":       # elle boude : sourcils froncés sous le fard, cils au coin, moue au rouge (âmes fâchées, 9 déc. 2026)
        face = "".join(ellipse(sg * 22, 61, 11, 4.6, rot=sg * -8, fill=TEAL, opacity=".32") for sg in (-1, 1))
        face += fache(0, 68, 44, 0, 1.0, cheek=(84, 86, 1.05), mouth_=False) + cils(-22, 70.5, -1, 6) + cils(22, 70.5, 1, 6)
        face += pout(0, 86, 0.95, lip=mix(BRICK, INK, 0.12)) + circle(25, 92, 1.7, fill=INK)
    neck = perles(arc_sag(-40, 40, 116, 7, 9), 4.2) + perles(arc_sag(-30, 30, 124, 9, 7), 4.2)
    boa = ""
    xa, xb = b.xl(146) - 8, b.xr(146) + 8
    puffs = arc_sag(xa, xb, 140, 13, 8)
    for i in (0, 8, 1, 7, 2, 6, 3, 5, 4):
        boa += vol(S, ell_d(puffs[i][0], puffs[i][1], 16, 13.5), WHITE if i % 2 else lilas, sw=2.6, dx=3, dy=3)
    for i, (x, y_) in enumerate(((xa + 6, 158), (xa + 2, 174), (xa + 8, 188))):
        boa += vol(S, ell_d(x, y_, 14 - i, 12 - i), lilas if i % 2 else WHITE, sw=2.6, dx=3, dy=3)
    notes = note(88, 26, 1.2, mix(BRICK, INK, 0.25)) + note(104, -8, 0.95, INK) + note(-96, 36, 1.0, shade(TEAL, 0.3))
    svg = ghost(S, b, col, mid=contact(d, 5, 0.2), front=hairs + ear + face + neck + boa + notes)
    return P("Diva", "fierté", svg, b, top=52, flo=18)

def g_catcheur(S, yeux="base"):
    b = Body(wh=60, hh=52, H=156, keys=[(78, 61), (106, 88), (134, 86), (156, 74)], k=2.7, hem=[(1, 13), (1, 14), (1, 13), (1, 14), (1, 13)])
    col, maskc, trim, capec, belt = "#e9b98f", TEAL, OCRE, BRICK, "#5d5870"
    cape = blob([(-56, 88), (-90, 98), (-112, 132), (-112, 170), (-88, 182), (-62, 172), (62, 172), (88, 182), (112, 170), (112, 132), (90, 98), (56, 88)])
    folds = path("M-92 110 Q-98 140 -94 176 M92 110 Q98 140 94 176", stroke=shade(capec, 0.4), sw=2.2, opacity=".6")
    back = vol(S, cape, capec, sw=3.2, dx=6, dy=5, extra=folds)
    d, edge, L, R = skullcap(b, 84, 84, grow=2, lift=3, sag=5)
    holes = ""
    for sg in (-1, 1):
        hd = blob([(sg * 9, 59), (sg * 18, 49), (sg * 33, 48), (sg * 41, 58), (sg * 31, 67), (sg * 15, 67)])
        holes += path(hd, fill=col, stroke=INK, sw=7) + path(hd, fill=col, stroke=trim, sw=3.4)
    md = blob([(-17, 76), (0, 72), (17, 76), (15, 87), (0, 91), (-15, 87)])
    holes += path(md, fill=col, stroke=INK, sw=7) + path(md, fill=col, stroke=trim, sw=3.4)
    deco = path("M0 -6 L0 16", stroke=trim, sw=7) + path("M-70 40 Q-40 30 -22 44 M70 40 Q40 30 22 44", stroke=tint(maskc, 0.4), sw=4, opacity=".8")
    mask = vol(S, d, maskc, sw=3, dx=5, dy=4, extra=deco) + holes + path(star5(0, 30, 10.5), fill=trim, stroke=INK, sw=2.2)
    face = yx(yeux, eyes("dot", 0, 58, 48, 0.95, look=(0, -0.5)), clos(0, 58, 48, 0.95)) + mouth("smile", 0, 78, 0.85, sw=2.6)
    if yeux == "fache":       # il boude sous le masque : sourcils froncés, moue dans le trou de la bouche (âmes fâchées, 9 déc. 2026)
        face = fache(0, 59.5, 48, 80, 0.92, ms=0.8)
        holes = ""                                                                            # les trous des yeux froncés eux aussi
        for sg in (-1, 1):
            hd = blob([(sg * 9, 61), (sg * 17, 54), (sg * 33, 47), (sg * 41, 57), (sg * 31, 67), (sg * 15, 67)])
            holes += path(hd, fill=col, stroke=INK, sw=7) + path(hd, fill=col, stroke=trim, sw=3.4)
        holes += path(md, fill=col, stroke=INK, sw=7) + path(md, fill=col, stroke=trim, sw=3.4)
        mask = vol(S, d, maskc, sw=3, dx=5, dy=4, extra=deco) + holes + path(star5(0, 30, 10.5), fill=trim, stroke=INK, sw=2.2)
    knot = scarf(S, b, 100, 10, capec, sag=6, grow=3) + vol(S, ell_d(0, 108, 8.5, 7), capec, sw=2.4, dx=2, dy=2)
    cein = scarf(S, b, 136, 17, belt, sag=5, grow=2)
    cein += "".join(rect(sg * 38 - 8, 133 + 3, 16, 14, r=3, fill=trim, stroke=INK, sw=2.2) for sg in (-1, 1))
    cein += vol(S, ell_d(0, 142, 21, 15), trim, sw=2.8, dx=3, dy=3) + path(star5(0, 142, 8), fill=WHITE, stroke=INK, sw=1.8)
    svg = ghost(S, b, col, back=back, mid=contact(d, 5, 0.18), front=mask + face + knot + cein)
    return P("Catcheur", "fierté", svg, b, top=6, flo=22)

def g_maire(S, yeux="base"):
    b = Body(wh=52, hh=52, H=174, keys=[(108, 58), (174, 68)], k=2.3, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hair, lips = "#dccdbd", "#6b4a40", mix(BRICK, INK, 0.3)
    d, edge, L, R = skullcap(b, 76, 76, grow=4, lift=5, front=[(-46, 80), (-42, 50), (-31, 30), (-9, 19), (15, 27), (33, 25), (42, 47), (46, 80)])
    hairs = vol(S, d, hair, sw=3, dx=5, dy=4) + path("M-9 19 Q-6 6 4 -3 M-30 32 Q-40 44 -44 62 M34 27 Q42 42 44 62", stroke=tint(hair, 0.35), sw=2, opacity=".6")
    ear = perles([(-51, 87), (51, 87)], 4.6)
    mid = contact(d, 5, 0.2)
    p0, p1 = (-80, 100), (80, 172)                                                            # l'écharpe tricolore, en travers
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    l = math.hypot(dx, dy)
    nx, ny = -dy / l, dx / l
    def band(off, c, w):
        return line(p0[0] + nx * off, p0[1] + ny * off, p1[0] + nx * off, p1[1] + ny * off, stroke=c, sw=w, stroke_linecap="butt")
    mid += band(0, INK, 33) + band(-9.5, BLUE, 9.5) + band(0, WHITE, 9.5) + band(9.5, BRICK, 9.5)
    kx, ky = b.xr(160) - 12, 163
    fringe = "".join(line(kx - 8 + i * 4, ky + 6, kx - 9 + i * 4.4, ky + 22, stroke=INK, sw=4.6) + line(kx - 8 + i * 4, ky + 6, kx - 9 + i * 4.4, ky + 22, stroke=OCRE, sw=2.4) for i in range(5))
    fringe += vol(S, ell_d(kx, ky, 10.5, 8.5), OCRE, sw=2.4, dx=2, dy=2)
    lav = taper([(-3, 110), (-10, 124), (-8, 137)], 9, 7, WHITE, INK, 2.4) + taper([(3, 110), (9, 123), (6, 135)], 9, 7, WHITE, INK, 2.4) + bow(0, 106, 0.85, col=WHITE, sw=2.4)
    face = brows("up", 0, 53, 38, 0.8, sw=2.4) + yx(yeux, fiers(0, 65, 38, 0.88, lid=0.18, look=(0, -0.5)), clos(0, 64, 38, 0.92))
    face += mouth("smile", 0, 80, 0.8, col=lips, sw=3) + cheeks(0, 78, 64, 0.85)
    if yeux == "fache":       # il boude : sourcils froncés, moue (âmes fâchées, 9 déc. 2026)
        face = fache(0, 65, 38, 81, 0.92, ms=0.8, cheek=(78, 64, 0.85))
    svg = ghost(S, b, col, mid=mid, front=hairs + ear + face + fringe + lav)
    return P("Maire", "fierté", svg, b, top=8, flo=22)

def g_savante(S, yeux="base"):
    b = Body(wh=50, hh=50, H=142, keys=[(100, 56), (142, 62)], k=2.3, hem=[(1, 12), (1, 13), (1, 12), (1, 13)])
    col, hair, coat, rim, elas = "#d9efc9", "#e2955f", "#fffaf0", TEAL, "#55506a"
    back = ""
    longs = (26, 20, 30, 22, 28, 24, 32, 22, 28, 24, 30, 20, 26)
    for i, a in enumerate(range(150, 391, 20)):                                              # cheveux en pétard
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        sgn = 1 if i % 2 else -1
        r1, r2 = 48 + longs[i] * 0.5, 48 + longs[i]
        back += taper([(ca * 38, 44 + sa * 38), (ca * r1 - sa * 5 * sgn, 44 + sa * r1 + ca * 5 * sgn), (ca * r2, 44 + sa * r2)], 23, 13, hair, INK, 3)
    d, edge, L, R = skullcap(b, 38, 38, grow=3, lift=4, front=[(-37, 31), (-23, 17), (-8, 25), (8, 15), (23, 25), (37, 29)])
    hairs = vol(S, d, hair, sw=3, dx=4, dy=4) + path("M-20 4 Q-8 -4 6 2 M10 8 Q22 2 32 12", stroke=tint(hair, 0.4), sw=2, opacity=".6")
    mid = contact(d, 5, 0.2)
    mid += path("M-110 112 Q0 100 110 112 L110 260 L-110 260 Z", fill=coat)                   # la blouse
    mid += path("M-19 100 L0 132 L19 100 Z", fill=tint(TEAL, 0.45)) + path("M-19 102 L-36 126 L-7 142 L0 132 M19 102 L36 126 L7 142 L0 132", stroke=INK, sw=2.2)
    mid += path("M0 132 L0 250", stroke=INK, sw=2) + "".join(circle(8, yy, 3.2, fill=CREAM, stroke=INK, sw=1.6) for yy in (150, 168))
    mid += rect(18, 144, 26, 24, r=3, fill=coat, stroke=INK, sw=2.2)
    mid += "".join(rect(22 + i * 6.5, 136, 5, 12, r=2, fill=c, stroke=INK, sw=1.6) for i, c in enumerate((BRICK, BLUE, OCRE)))
    for sg in (-1, 1):
        mid += path("M%s 62 L%s 58" % (N(sg * 36), N(sg * 70)), stroke=INK, sw=10) + path("M%s 62 L%s 58" % (N(sg * 36), N(sg * 70)), stroke=elas, sw=5.5)
    gog = ""
    for sg in (-1, 1):
        x = sg * 21
        gog += circle(x, 62, 17.5, fill=WHITE, fill_opacity=".42", stroke=INK, sw=8.5) + circle(x, 62, 17.5, stroke=rim, sw=4.6)
        gog += path("M%s 54 q4 -8 12 -9" % N(x - 11), stroke=WHITE, sw=2.2, opacity=".85")
    gog += path("M-4 60 Q0 57 4 60", stroke=INK, sw=7) + path("M-4 60 Q0 57 4 60", stroke=rim, sw=3.4)
    face = yx(yeux, eyes("big", 0, 63, 42, 0.95, look=(0, -1.5)), clos(0, 63, 42, 0.95)) + gog
    face += mouth("grin", 0, 85, 0.72, sw=2.4) + cheeks(0, 88, 76, 0.85)
    face += ellipse(34, 94, 8, 4.6, rot=-20, fill=SLATE, opacity=".28") + ellipse(-22, 38, 6, 3.4, rot=25, fill=SLATE, opacity=".22")
    if yeux == "fache":       # elle boude derrière ses lunettes : sourcils froncés, moue (âmes fâchées, 9 déc. 2026)
        face = gog + fache(0, 64, 42, 0, 0.92, cheek=(88, 76, 0.85), mouth_=False) + pout(0, 86, 0.8)     # sourcils nets sur le verre
        face += ellipse(34, 94, 8, 4.6, rot=-20, fill=SLATE, opacity=".28") + ellipse(-22, 38, 6, 3.4, rot=25, fill=SLATE, opacity=".22")
    svg = ghost(S, b, col, back=back, mid=mid, front=hairs + face + sparkle(-80, -18, 6) + sparkle(84, 14, 7.5) + sparkle(70, -42, 5, BLUE))
    return P("Savante", "espoir", svg, b, top=40, flo=26)

def g_exploratrice(S, yeux="base"):
    b = Body(wh=52, hh=52, H=164, keys=[(106, 58), (164, 66)], k=2.3, lean=-4, hem=[(1, 12), (1, 14), (1, 12), (1, 14)])
    col, hatc, hair, strap, metal = "#dccf9f", "#f3e9cc", "#a8623f", "#8f6f5e", "#5d5870"
    y = 25
    w = b._w(y, 1) + 3
    hat, brim_d = brim_hat(S, b, y, 30, hatc, band=TEAL, bh=8, brim=30, bry=13, grow=3, wavy=0.05)
    hat += leaf(w - 12, y - 9, 17, 8.5, 34, GREEN, 2)
    fr = path(blob([(-45, 27), (45, 27), (43, 45), (27, 41), (11, 48), (-7, 42), (-25, 47), (-43, 43)]), fill=hair, stroke=INK, sw=2.4)
    braids = ""
    for sg in (-1, 1):
        for i in range(5):
            yy = 60 + i * 13
            x = (b.xr(yy) + 2) if sg > 0 else (b.xl(yy) - 2)
            braids += ellipse(x, yy, 9.5, 8.2, rot=sg * (24 if i % 2 else -24), fill=hair, stroke=INK, sw=2.4)
        xe = (b.xr(126) + 2) if sg > 0 else (b.xl(126) - 2)
        braids += taper([(xe, 126), (xe + sg * 2, 138), (xe + sg * 6, 146)], 9, 4, hair, INK, 2.4) + rect(xe - 6, 121, 12, 7, r=2.5, fill=TEAL, stroke=INK, sw=2)
    mid = contact(brim_d, 7, 0.25, tr="rotate(7 0 %s)" % y)
    mid += path("M-47 36 Q-40 84 -2 106 Q38 84 47 36", stroke=strap, sw=2.2) + circle(-2, 106, 4.4, fill=OCRE, stroke=INK, sw=1.8)
    cx = -2
    jum = path("M%s 104 L%s 126 M%s 104 L%s 126" % (cx - 30, cx - 15, cx + 30, cx + 15), stroke=INK, sw=6) + path(
        "M%s 104 L%s 126 M%s 104 L%s 126" % (cx - 30, cx - 15, cx + 30, cx + 15), stroke=strap, sw=3)
    jum += rect(cx - 6, 128, 12, 12, r=2, fill=shade(metal, 0.1), stroke=INK, sw=2.2) + circle(cx, 124, 4.6, fill=OCRE, stroke=INK, sw=1.8)
    for sg in (-1, 1):
        jum += vol(S, ell_d(cx + sg * 14, 136, 14, 14), metal, sw=2.8, dx=3, dy=3)
        jum += circle(cx + sg * 14, 136, 8.8, fill=tint(BLUE, 0.45), stroke=INK, sw=1.8) + path("M%s 132 q3 -4 8 -4" % N(cx + sg * 14 - 6), stroke=WHITE, sw=2, opacity=".85")
    face = brows("up", 0, 55, 40, 0.85) + yx(yeux, eyes("big", 0, 67, 40, 0.92, look=(0.5, -1.5)), clos(0, 67, 40, 1.0)) + freckles(0, 77, 56)
    face += mouth("smile", 0, 82, 0.85) + cheeks(0, 82, 70, 0.9)
    if yeux == "fache":       # elle boude sous son chapeau : sourcils froncés, moue (âmes fâchées, 9 déc. 2026)
        face = fache(0, 67, 40, 83.5, 0.92, ms=0.8, cheek=(82, 70, 0.9)) + freckles(0, 77, 56)
    svg = ghost(S, b, col, mid=mid, front=fr + rot(hat, 7, 0, y) + braids + face + jum + sparkle(72, -6, 6.5))
    return P("Exploratrice", "espoir", svg, b, top=16, flo=24)

def g_voyante(S, yeux="base"):
    b = Body(wh=54, hh=52, H=164, keys=[(100, 66), (164, 80)], k=2.3, hem=[(1, 12), (1, 14), (1, 12), (1, 14), (1, 12)])
    col, scarfc, hair, shawl = "#bfa3d8", "#5f9a98", "#5b4868", "#59608f"
    back = ""
    puffs = [(57, 58, 15), (64, 78, 14), (57, 96, 13)]
    for sg in (-1, 1):
        back += "".join(circle(sg * x, y, r, fill=hair, stroke=INK, sw=6) for x, y, r in puffs) + "".join(circle(sg * x, y, r, fill=hair) for x, y, r in puffs)
        back += "".join(path("M%s %s q6 -7 12 0" % (N(sg * x - 6), N(y + 1)), stroke=tint(hair, 0.3), sw=2, opacity=".6") for x, y, r in puffs)
    d, edge, L, R = skullcap(b, 40, 31, grow=3, lift=5, sag=7)
    stars = sparkle(-30, 13, 5.5) + sparkle(6, 1, 5) + sparkle(34, 14, 4.5) + circle(-10, 22, 2, fill=OCRE) + circle(22, 26, 2, fill=OCRE) + circle(-44, 30, 2, fill=OCRE)
    kx, ky = L[0] + 1, L[1] + 2
    back += taper([(kx - 3, ky), (kx - 21, ky + 14), (kx - 27, ky + 36)], 13, 8, scarfc, INK, 2.8) + taper([(kx - 2, ky + 3), (kx - 11, ky + 25), (kx - 7, ky + 47)], 13, 8, scarfc, INK, 2.8)
    ban = vol(S, d, scarfc, sw=3, dx=5, dy=4, extra=stars) + vol(S, ell_d(kx - 2, ky + 1, 8, 7.5), scarfc, sw=2.8, dx=2, dy=2)
    qx, qy = (L[0] + R[0]) / 2.0, (L[1] + R[1]) / 2.0 + 14
    for i in range(1, 8):
        t = i / 8.0
        x = (1 - t) ** 2 * L[0] + 2 * t * (1 - t) * qx + t * t * R[0]
        yy = (1 - t) ** 2 * L[1] + 2 * t * (1 - t) * qy + t * t * R[1]
        ban += circle(x, yy + 4.5, 4.2, fill=OCRE, stroke=INK, sw=1.6) + circle(x - 1.2, yy + 3.3, 1.2, fill=WHITE, opacity=".8")
    rings = "".join(circle(sg * 55, 88, 8.5, stroke=INK, sw=6) + circle(sg * 55, 88, 8.5, stroke=OCRE, sw=3) for sg in (-1, 1))
    mid = contact(d, 6, 0.22)
    mid += path("M-120 112 Q0 98 120 112 L120 270 L-120 270 Z", fill=shawl)
    mid += "".join(sparkle(x, yy, r, tint(OCRE, 0.3)) for x, yy, r in ((-52, 128, 5), (50, 122, 4.5), (-66, 156, 4), (64, 152, 5), (-34, 160, 3.5), (36, 166, 3.5)))
    glow = S.rad(-7, 122, 34, [(0, WHITE, 0.98), (0.55, tint(BLUE, 0.6), 0.9), (1, LILAC, 0.92)])
    ball = circle(0, 130, 36, fill=WHITE, opacity=".5", filter="url(#soft6)")
    ball += path("M-17 150 Q0 143 17 150 L21 160 Q0 166 -21 160 Z", fill=OCRE, stroke=INK, sw=2.4)
    ball += circle(0, 130, 23, fill="url(#%s)" % glow, stroke=INK, sw=2.8) + path("M-15 120 Q-11 110 -1 108", stroke=WHITE, sw=3.4, opacity=".9")
    ball += sparkle(5, 133, 7, tint(OCRE, 0.2)) + circle(-7, 139, 1.6, fill=WHITE, opacity=".9")
    ey = yx(yeux, eyes("big", 0, 66, 40, 0.9, look=(0, -1.5)) + cils(-20, 66, -1, 7.2) + cils(20, 66, 1, 7.2),
            clos(0, 66, 40, 0.95) + cils(-20, 66, -1, bas=True) + cils(20, 66, 1, bas=True))
    face = brows("up", 0, 53, 40, 0.8, sw=2.4) + ey + mouth("soft", 0, 82, 0.9, sw=2.6) + cheeks(0, 80, 68, 0.9) + circle(-24, 90, 1.6, fill=INK)
    if yeux == "fache":       # elle boude : sourcils froncés, cils au coin, moue (âmes fâchées, 9 déc. 2026)
        face = fache(0, 66, 40, 83, 0.9, ms=0.8, cheek=(80, 68, 0.9)) + cils(-20, 68.5, -1, 5.2) + cils(20, 68.5, 1, 5.2) + circle(-24, 90, 1.6, fill=INK)
    svg = ghost(S, b, col, back=back, mid=mid, front=ban + rings + face + ball + sparkle(78, 2, 6.5))
    return P("Voyante", "espoir", svg, b, top=8, flo=24)


GENS = [g_nageuse, g_boulanger, g_detective, g_pecheur, g_rockeur, g_dormeuse,
        g_diva, g_catcheur, g_maire, g_savante, g_exploratrice, g_voyante]
NOUVEAUX = BETES + GENS
