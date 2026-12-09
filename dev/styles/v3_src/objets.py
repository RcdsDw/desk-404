# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — les objets trouvés. Chaque fonction dessine un objet posé sur une étagère :
x = 0 au centre, y = 0 à la surface de la planche, l'objet monte vers les y négatifs. Lumière en haut à gauche."""
from kit import *

BACK = WALL           # ce qu'on voit à travers un trou (anse, anneau de clé)
STEEL = "#aab3c2"
LEAF = "#9cc48d"
LEAF_D = "#6fa37a"
TERRA = "#d39074"

def O(name, emo, svg, w=60):
    return dict(name=name, emo=emo, svg=svg, w=w)

def hl(d, sw=3.0, op=0.7):
    return path(d, stroke=WHITE, sw=sw, opacity=N(op))

# ============================================================ joie
def o_balle(S):
    c = "#dfe391"
    seams = path("M-42 -80 Q-4 -44 -42 -8", stroke=WHITE, sw=5.5) + path("M42 -80 Q4 -44 42 -8", stroke=WHITE, sw=5.5)
    fuzz = "".join(circle(x, y, 1.1, fill=shade(c, 0.3), opacity=".5") for x, y in ((-6, -70), (8, -58), (-10, -40), (6, -26), (0, -50), (-2, -16), (12, -76), (-14, -56), (14, -40)))
    g = vol(S, ell_d(0, -44, 44, 44), c, sw=3, dx=7, dy=6, extra=seams + fuzz) + gloss(-18, -66, 9, 5, -35)
    return O("Balle de tennis", "joie", g, 44)

def o_boite_musique(S):
    lid = vol(S, "M-42 -60 L62 -60 L68 -124 L-36 -124 Z", WOOD_D, sw=3, dx=4, dy=3)
    quilt = "".join(line(x, -125, x + 40, -55, stroke=tint(BRICK, 0.1), sw=1.6, opacity=".55") for x in range(-80, 70, 16))
    quilt += "".join(line(x, -125, x - 40, -55, stroke=tint(BRICK, 0.1), sw=1.6, opacity=".55") for x in range(-20, 130, 16))
    lid += vol(S, "M-33 -67 L54 -67 L59 -117 L-28 -117 Z", tint(BRICK, 0.5), sw=2.2, dx=3, dy=2, t=0.14, extra=quilt)
    top = path("M-52 -50 L52 -50 L62 -62 L-42 -62 Z", fill=tint(BRICK, 0.25), stroke=INK, sw=2.6)
    inlay = line(-60, -33, 60, -33, stroke=shade(WOOD, 0.3), sw=2, opacity=".7") + line(-60, -15, 60, -15, stroke=shade(WOOD, 0.3), sw=2, opacity=".7")
    front = vol(S, rr_d(-52, -50, 104, 50, 5), WOOD, sw=3, dx=5, dy=4, extra=inlay)
    clasp = rect(-7, -56, 14, 15, r=3, fill=OCRE, stroke=INK, sw=2.2) + circle(0, -47, 2, fill=INK)
    crank = path("M52 -26 L70 -26 L70 -42", stroke=INK, sw=6.5) + path("M52 -26 L70 -26 L70 -42", stroke="#c9c4bb", sw=2.6) + circle(70, -45, 5.5, fill=BRICK, stroke=INK, sw=2.2)
    dancer = line(10, -58, 10, -70, stroke=INK, sw=2.6)
    dancer += path("M4 -92 Q-8 -104 6 -112 M16 -92 Q28 -104 14 -112", stroke=INK, sw=5) + path("M4 -92 Q-8 -104 6 -112 M16 -92 Q28 -104 14 -112", stroke=CREAM, sw=2.2)
    dancer += path("M6 -74 L7 -92 Q10 -95 13 -92 L14 -74 Z", fill=CREAM, stroke=INK, sw=2)
    dancer += path("M-8 -72 Q10 -86 28 -72 Q10 -64 -8 -72 Z", fill="#f1a9b3", stroke=INK, sw=2.2)
    dancer += circle(10, -99, 5.6, fill=CREAM, stroke=INK, sw=2) + circle(10, -105.5, 2.6, fill=WOOD_D, stroke=INK, sw=1.4)
    g = lid + top + dancer + crank + front + clasp + note(-40, -92, 0.9, shade(TEAL, 0.3))
    return O("Boîte à musique", "joie", g, 62)

def o_confiture(S):
    jam = "#d0727a"
    body = "M-32 -76 Q-40 -74 -40 -64 L-40 -12 Q-40 0 -28 0 L28 0 Q40 0 40 -12 L40 -64 Q40 -74 32 -76 Z"
    air = rect(-50, -84, 100, 15, fill=tint(jam, 0.72))
    g = vol(S, body, jam, sw=3, dx=6, dy=5, extra=air)
    g += hl("M-31 -60 L-31 -18", 4, 0.55) + hl("M-23 -62 L-23 -48", 2.4, 0.5)
    g += rect(-22, -50, 44, 30, r=4, fill=CREAM, stroke=INK, sw=2.2)
    g += path("M0 -29 C-13 -39 -9 -47 0 -41 C9 -47 13 -39 0 -29 Z", fill=BRICK, stroke=INK, sw=1.6) + path("M-5 -42 L0 -39 L5 -42", stroke=LEAF_D, sw=2.2)
    cloth = "M-45 -79 Q-47 -92 -36 -96 Q0 -105 36 -96 Q47 -92 45 -79 Q33 -69 23 -78 Q11 -68 0 -78 Q-11 -68 -23 -78 Q-33 -69 -45 -79 Z"
    chk = "".join(line(x, -110, x, -60, stroke=BRICK, sw=4, opacity=".45") for x in range(-42, 50, 14))
    chk += "".join(line(-60, y, 60, y, stroke=BRICK, sw=4, opacity=".45") for y in (-98, -86, -74))
    g += vol(S, cloth, CREAM, sw=3, dx=4, dy=3, extra=chk)
    g += path("M-41 -82 Q0 -74 41 -82", stroke=INK, sw=5) + path("M-41 -82 Q0 -74 41 -82", stroke=OCRE, sw=2.2)
    return O("Pot de confiture", "joie", g, 44)

def o_ballon(S):
    c = "#e89492"
    g = path("M0 -50 C10 -36 -10 -28 2 -14 C8 -6 -4 -2 -16 -1", stroke=INK, sw=2.2)
    g += vol(S, "M-6 -48 L6 -48 L2 -57 L-2 -57 Z", c, sw=2.4, dx=1.5, dy=1.5)
    g += vol(S, ell_d(0, -104, 39, 47), c, sw=3, dx=8, dy=7) + gloss(-15, -126, 7, 14, 22) + gloss(-24, -104, 3, 5, 10, 0.45)
    return O("Ballon de baudruche", "joie", g, 30)

def o_toupie(S):
    bands = path("M-56 -60 Q0 -44 56 -60", stroke=TEAL, sw=11) + path("M-46 -40 Q0 -25 46 -40", stroke=OCRE, sw=8) + path("M-30 -22 Q0 -12 30 -22", stroke=BRICK, sw=6)
    body = "M-40 -72 Q-45 -54 -22 -30 L-3 -4 Q0 0 3 -4 L22 -30 Q45 -54 40 -72 Q0 -60 -40 -72 Z"
    g = vol(S, body, CREAM, sw=3, dx=6, dy=4, extra=bands)
    g += vol(S, ell_d(0, -72, 40, 9), tint(WOOD, 0.3), sw=3, dx=4, dy=2)
    g += vol(S, rr_d(-5, -100, 10, 30, 4), WOOD, sw=2.6, dx=2, dy=2) + vol(S, ell_d(0, -102, 9, 7), WOOD_D, sw=2.6, dx=2, dy=2)
    g = rot(g, 13, 0, 0)
    return O("Toupie", "joie", g, 30)

def o_parapluie(S):
    can = "M-64 -60 Q-62 -118 0 -124 Q62 -118 64 -60 Q48 -73 32 -60 Q16 -73 0 -60 Q-16 -73 -32 -60 Q-48 -73 -64 -60 Z"
    dots = "".join(circle(x, y, 4.2, fill=CREAM) for x, y in ((-44, -78), (-22, -98), (-10, -76), (12, -104), (24, -80), (46, -86), (-34, -108), (40, -106), (2, -90)))
    ribs = "".join(path("M0 -124 Q%s -100 %s -60" % (N(x * 0.7), x), stroke=shade(TEAL, 0.4), sw=2, opacity=".55") for x in (-32, 0, 32))
    g = tube("M0 -62 L0 -18 Q0 -3 -10 -3 Q-20 -3 -20 -14", 4.5, WOOD_D, INK, 2.4)
    g += vol(S, can, TEAL, sw=3, dx=7, dy=6, extra=ribs + dots)
    g += line(0, -124, 0, -133, stroke=INK, sw=3.2) + circle(0, -135, 3.4, fill=OCRE, stroke=INK, sw=2)
    return O("Parapluie à pois", "joie", rot(g, 9, 0, 0), 46)

def o_glace(S):
    waf = "#e2b473"
    grid = "".join(line(x, -80, x + 40, 6, stroke=shade(waf, 0.4), sw=1.8, opacity=".6") for x in range(-70, 40, 12))
    grid += "".join(line(x, -80, x - 40, 6, stroke=shade(waf, 0.4), sw=1.8, opacity=".6") for x in range(-30, 80, 12))
    g = vol(S, "M-27 -72 L-3 -4 Q0 2 3 -4 L27 -72 Z", waf, sw=3, dx=5, dy=3, extra=grid)
    s1 = "M-31 -78 Q-33 -106 0 -108 Q33 -106 31 -78 Q25 -66 17 -75 Q9 -62 0 -73 Q-9 -62 -17 -75 Q-25 -66 -31 -78 Z"
    g += vol(S, s1, "#f1b6bb", sw=3, dx=6, dy=5) + gloss(-14, -96, 6, 4, -30)
    s2 = "M-25 -108 Q-27 -134 0 -136 Q27 -134 25 -108 Q19 -98 12 -106 Q5 -96 -2 -105 Q-9 -96 -15 -106 Q-20 -100 -25 -108 Z"
    g += vol(S, s2, CREAM, sw=3, dx=5, dy=4, t=0.18) + gloss(-11, -124, 5, 3.4, -30)
    g += path("M3 -142 Q8 -152 15 -154", stroke=INK, sw=2.2) + vol(S, ell_d(2, -140, 8, 7.5), BRICK, sw=2.4, dx=2, dy=2) + gloss(0, -143, 2.2, 1.5, -30, 0.8)
    return O("Cornet de glace", "joie", rot(g, -7, 0, 0), 26)

# ============================================================ regret
def o_montre(S):
    chain = "M9 -108 C42 -114 64 -74 56 -24 C54 -8 62 -2 72 -1"
    g = path(chain, stroke=INK, sw=6.5, stroke_dasharray="0.1 8.5") + path(chain, stroke=OCRE, sw=3.6, stroke_dasharray="0.1 8.5")
    g += circle(0, -103, 9, stroke=INK, sw=7) + circle(0, -103, 9, stroke=OCRE, sw=3)
    g += vol(S, rr_d(-6.5, -96, 13, 14, 3), OCRE, sw=2.6, dx=2, dy=2)
    g += vol(S, ell_d(0, -42, 42, 42), OCRE, sw=3, dx=7, dy=6)
    g += circle(0, -42, 33, fill=CREAM, stroke=INK, sw=2.4)
    for i in range(12):
        a = math.radians(i * 30)
        r0 = 26 if i % 3 else 23.5
        g += line(math.sin(a) * r0, -42 - math.cos(a) * r0, math.sin(a) * 30, -42 - math.cos(a) * 30, stroke=INK, sw=1.8 if i % 3 else 2.6)
    g += line(0, -42, 12, -35, stroke=INK, sw=3.2) + line(0, -42, 8.5, -62, stroke=INK, sw=2.4) + circle(0, -42, 3.2, fill=BRICK, stroke=INK, sw=1.6)
    g += path("M12 -70 L17 -60 L11 -54 L19 -45", stroke=INK, sw=1.5, opacity=".55") + hl("M-24 -58 Q-18 -68 -8 -71", 2.6, 0.8)
    return O("Montre à gousset", "regret", g, 44)

def o_lettre(S):
    folds = path("M-54 0 L-14 -36 M54 0 L14 -36", stroke=shade(CREAM, 0.4), sw=2, opacity=".7")
    g = vol(S, rr_d(-54, -70, 108, 70, 4), CREAM, sw=3, dx=6, dy=5, t=0.2, extra=folds)
    g += path("M-53 -68 L0 -30 L53 -68", stroke=INK, sw=2.6)
    g += vol(S, ell_d(0, -31, 11.5, 11), BRICK, sw=2.4, dx=2.5, dy=2.5)
    g += path("M0 -26 C-6.5 -31 -4.5 -36 0 -33 C4.5 -36 6.5 -31 0 -26 Z", fill=tint(BRICK, 0.45))
    return O("Lettre", "regret", rot(g, -7, 0, 0), 54)

def o_cadre(S):
    g = vol(S, "M26 -30 L54 0 L40 0 L22 -18 Z", WOOD_D, sw=2.6, dx=2, dy=2)
    orn = "".join(circle(x, y, 3, fill=OCRE) for x, y in ((-37, -109), (37, -109), (-37, -11), (37, -11)))
    g += vol(S, rr_d(-46, -118, 92, 116, 6), WOOD, sw=3, dx=6, dy=5, extra=orn)
    g += rect(-31, -103, 62, 86, r=2, fill="#efe6d2", stroke=INK, sw=2.4)
    g += path("M-31 -103 L31 -103 L31 -97 L-25 -97 L-25 -17 L-31 -17 Z", fill=SHADOW, opacity=".16")
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        cx, cy = sx * 19, -60 + sy * 28
        g += path("M%s %s L%s %s L%s %s Z" % (N(cx), N(cy), N(cx - sx * 9), N(cy), N(cx), N(cy - sy * 9)), fill=shade(CREAM, 0.3), opacity=".8")
    return O("Cadre photo vide", "regret", rot(g, -4, 0, 0), 48)

def o_echarpe(S):
    c = "#8faace"
    def layer(x, y, w):
        st = "".join(rect(x + 14 + i * 26, y - 2, 9, 30, fill=CREAM, opacity=".85") for i in range(5))
        kn = "".join(path("M%s %s l3 4 l3 -4" % (N(x + 8 + i * 9), N(y + 8 + (i % 2) * 7)), stroke=shade(c, 0.35), sw=1.3, opacity=".5") for i in range(int(w / 9)))
        return vol(S, rr_d(x, y, w, 23, 10), c, sw=3, dx=5, dy=4, extra=st + kn)
    g = layer(-58, -23, 116) + layer(-52, -44, 104)
    end = "M22 -62 Q46 -64 52 -44 L58 -8 L34 -4 L30 -40 Q28 -48 20 -48 Z"
    fr = "".join(line(36 + i * 5.5, -6 - i * 0.9, 37 + i * 5.5, 5 - i * 0.9, stroke=INK, sw=4.4) + line(36 + i * 5.5, -6 - i * 0.9, 37 + i * 5.5, 5 - i * 0.9, stroke=c, sw=2) for i in range(5))
    g += fr + vol(S, end, c, sw=3, dx=4, dy=3, extra=path("M28 -22 L62 -27", stroke=CREAM, sw=8, opacity=".85"))
    g += layer(-46, -65, 80)
    return O("Écharpe tricotée", "regret", g, 58)

def o_tasse(S):
    g = path("M30 -56 C60 -60 60 -16 28 -20", stroke=INK, sw=14) + path("M30 -56 C60 -60 60 -16 28 -20", stroke=CREAM, sw=8)
    band = path("M-40 -50 Q0 -41 40 -50", stroke=BLUE, sw=9) + path("M-40 -37 Q0 -28 40 -37", stroke=BLUE, sw=2.4)
    g += vol(S, "M-35 -72 L-30 -9 Q-29 0 -20 0 L20 0 Q29 0 30 -9 L35 -72 Z", CREAM, sw=3, dx=6, dy=4, t=0.2, extra=band)
    g += ellipse(0, -72, 35, 8.5, fill="#dccfb8", stroke=INK, sw=2.8) + ellipse(1, -70, 27, 5.2, fill="#b99a80")
    g += path("M-26 -78 L-17 -65 L-9 -79 Z", fill="#b99a80") + path("M-25 -77.5 L-17 -65 L-9.5 -77", stroke=INK, sw=2.4)
    g += path("M-17 -66 L-20 -52 L-13 -42 L-17 -28", stroke=INK, sw=1.6, opacity=".7") + hl("M-27 -58 L-24 -18", 3, 0.6)
    return O("Tasse ébréchée", "regret", g, 42)

def o_ours(S):
    c, light = "#cfa57a", "#ecd6b6"
    g = ""
    for sg in (-1, 1):
        g += vol(S, ell_d(sg * 27, -116, 12.5, 12.5), c, sw=3, dx=3, dy=3) + circle(sg * 27, -115, 6, fill=light)
        g += vol(S, ell_d(sg * 39, -52, 12, 22, sg * -18), c, sw=3, dx=3, dy=3)
    g += vol(S, ell_d(0, -42, 37, 40), c, sw=3, dx=7, dy=6) + ellipse(0, -38, 22, 25, fill=light, opacity=".8")
    g += rot(rect(6, -56, 17, 17, r=2, fill=tint(BLUE, 0.3), stroke=INK, sw=1.6, stroke_dasharray="3 3"), 12, 14, -48)
    for sg in (-1, 1):
        g += vol(S, ell_d(sg * 29, -11, 20, 13.5, sg * 8), c, sw=3, dx=3, dy=3) + ellipse(sg * 31, -10, 10.5, 7.5, rot=sg * 8, fill=light)
    g += vol(S, ell_d(0, -94, 35, 30), c, sw=3, dx=7, dy=6)
    g += ellipse(0, -84, 14.5, 11, fill=light) + ellipse(0, -89, 5.2, 3.6, fill=INK) + path("M0 -86 L0 -81 M-6 -80 Q0 -75 6 -80", stroke=INK, sw=2.2)
    g += circle(-13, -100, 3.8, fill=INK) + circle(-14, -101.2, 1.2, fill=WHITE) + path("M9 -104 L17 -96 M17 -104 L9 -96", stroke=INK, sw=2.2)
    g += path("M-8 -122 L-3 -118 M4 -123 L7 -118", stroke=shade(c, 0.4), sw=1.6, opacity=".7")
    return O("Ours en peluche usé", "regret", g, 46)

def o_reveil(S):
    g = line(-22, -12, -30, 0, stroke=INK, sw=7) + line(22, -12, 30, 0, stroke=INK, sw=7)
    g += path("M-22 -100 Q0 -124 22 -100", stroke=INK, sw=3.2)
    g += line(0, -90, 0, -106, stroke=INK, sw=3) + circle(0, -108, 4, fill=OCRE, stroke=INK, sw=2)
    for sg in (-1, 1):
        bell = vol(S, "M-18 0 A18 16 0 0 1 18 0 Z", OCRE, sw=2.8, dx=3, dy=2) + circle(0, -16, 3, fill=OCRE, stroke=INK, sw=1.8)
        g += at(bell, sg * 27, -88, rot=sg * 30)
    g += vol(S, ell_d(0, -50, 43, 43), TEAL, sw=3, dx=7, dy=6)
    g += circle(0, -50, 33, fill=CREAM, stroke=INK, sw=2.4)
    for i in range(12):
        a = math.radians(i * 30)
        r0 = 27 if i % 3 else 24
        g += line(math.sin(a) * r0, -50 - math.cos(a) * r0, math.sin(a) * 30.5, -50 - math.cos(a) * 30.5, stroke=INK, sw=1.6 if i % 3 else 2.6)
    g += line(0, -50, 12, -43, stroke=INK, sw=3.4) + line(0, -50, 9.5, -71.5, stroke=INK, sw=2.4) + circle(0, -50, 3, fill=BRICK, stroke=INK, sw=1.6)
    g += hl("M-27 -66 Q-21 -76 -11 -79", 2.6, 0.8)
    return O("Réveil arrêté", "regret", g, 44)

# ============================================================ fierté
def o_medaille(S):
    st = line(-19, -140, 1, -60, stroke=CREAM, sw=7)
    r1 = vol(S, "M30 -130 L8 -130 L-10 -66 L12 -60 Z", BLUE, sw=2.8, dx=3, dy=2, extra=line(19, -140, -1, -60, stroke=CREAM, sw=7))
    r2 = vol(S, "M-30 -130 L-8 -130 L10 -66 L-12 -60 Z", BLUE, sw=2.8, dx=3, dy=2, extra=st)
    g = r1 + r2 + vol(S, rr_d(-35, -137, 70, 11, 4), OCRE, sw=2.6, dx=3, dy=2)
    g += vol(S, ell_d(0, -37, 36, 36), OCRE, sw=3, dx=6, dy=5) + circle(0, -37, 28, stroke=shade(OCRE, 0.35), sw=2.2)
    g += path(star5(0, -37, 17), fill=tint(OCRE, 0.55), stroke=INK, sw=2) + hl("M-24 -50 Q-19 -60 -9 -64", 2.6, 0.8)
    return O("Médaille", "fierté", g, 38)

def o_plume(S):
    ink = "M-40 0 L-44 -26 Q-44 -34 -34 -36 L-30 -45 L-6 -45 L-2 -36 Q8 -34 8 -26 L4 0 Z"
    vane = blob([(-8, -70), (-20, -100), (-10, -134), (22, -158), (34, -128), (28, -96), (10, -72)])
    barbs = "".join(path("M%s %s L%s %s" % (N(-15 + i * 4), N(-48 - i * 14), N(-2 + i * 5 + (12 if i % 2 else -16)), N(-66 - i * 15)), stroke=shade(CREAM, 0.35), sw=1.6, opacity=".7") for i in range(1, 7))
    tipc = ellipse(18, -150, 26, 24, fill=TEAL, opacity=".45", filter="url(#soft6)")
    g = vol(S, vane, CREAM, sw=3, dx=5, dy=4, t=0.2, extra=tipc + barbs)
    g += path("M-18 -46 Q-12 -100 20 -154", stroke=INK, sw=2.4)
    g += path("M-22 -108 L-13 -104 M32 -112 L24 -110", stroke=INK, sw=2)
    g += vol(S, ink, SLATE, sw=3, dx=5, dy=4) + rect(-33, -49, 30, 8, r=3, fill=shade(SLATE, 0.2), stroke=INK, sw=2.4) + hl("M-35 -26 L-33 -8", 3, 0.45)
    return O("Plume", "fierté", at(g, 10, 0), 34)

def o_coupe(S):
    g = ""
    for sg in (-1, 1):
        d = "M%s -88 C%s -92 %s -52 %s -56" % (N(sg * 34), N(sg * 64), N(sg * 62), N(sg * 29))
        g += path(d, stroke=INK, sw=11) + path(d, stroke=STEEL, sw=5.5)
    g += vol(S, rr_d(-26, -11, 52, 11, 4), STEEL, sw=2.8, dx=3, dy=2) + vol(S, "M-9 -10 L-5 -36 L5 -36 L9 -10 Z", STEEL, sw=2.8, dx=2, dy=2)
    g += vol(S, ell_d(0, -36, 11, 5), STEEL, sw=2.6, dx=2, dy=1)
    g += vol(S, "M-37 -98 Q-37 -42 0 -38 Q37 -42 37 -98 Z", STEEL, sw=3, dx=7, dy=5)
    g += ellipse(0, -98, 37, 7.5, fill=shade(STEEL, 0.28), stroke=INK, sw=2.8)
    g += path(star5(0, -70, 10), fill=tint(STEEL, 0.5), stroke=INK, sw=1.8) + hl("M-27 -86 Q-27 -60 -15 -48", 3.4, 0.7)
    return O("Coupe en étain", "fierté", g, 40)

def o_haut_de_forme(S):
    g = vol(S, ell_d(0, -10, 60, 12.5), SLATE, sw=3, dx=5, dy=3)
    band = path("M-44 -24 A38 9 0 0 0 44 -24", stroke=BRICK, sw=15, stroke_linecap="butt")
    g += vol(S, "M-37 -12 L-41 -94 Q0 -82 41 -94 L37 -12 A37 8.5 0 0 1 -37 -12 Z", SLATE, sw=3, dx=7, dy=4, extra=band)
    g += vol(S, ell_d(0, -94, 41, 9.5), tint(SLATE, 0.22), sw=3, dx=4, dy=2) + hl("M-30 -78 L-28 -36", 3.4, 0.4)
    return O("Chapeau haut-de-forme", "fierté", rot(g, 6, 0, 0), 60)

def o_couronne(S):
    c = "#eed583"
    back = "M-44 -30 L-44 -62 L-32 -50 L-20 -72 L-8 -52 L0 -76 L8 -52 L20 -72 L32 -50 L44 -62 L44 -30 Q0 -42 -44 -30 Z"
    g = path(back, fill=shade(c, 0.34), stroke=INK, sw=2.8)
    front = "M-50 -12 L-50 -52 L-36 -34 L-22 -64 L-8 -36 L0 -70 L8 -36 L22 -64 L36 -34 L50 -52 L50 -12 Q0 8 -50 -12 Z"
    crease = path("M-30 -30 L-27 2 M14 -34 L17 4", stroke=shade(c, 0.35), sw=1.6, opacity=".6")
    g += vol(S, front, c, sw=3, dx=6, dy=4, extra=crease)
    g += circle(0, -14, 7.5, fill=BRICK, stroke=INK, sw=2) + circle(-27, -16, 6, fill=TEAL, stroke=INK, sw=2) + circle(27, -16, 6, fill=BLUE, stroke=INK, sw=2)
    g += gloss(-2, -17, 2.4, 1.6, -30, 0.8) + line(44, -30, 44, -22, stroke="#8c8a90", sw=2.4)
    return O("Couronne en carton", "fierté", at(g, 0, -8), 50)

def o_diplome(S):
    edge = path("M-66 -32 L50 -32", stroke=shade(CREAM, 0.35), sw=2, opacity=".7")
    g = vol(S, "M-54 -44 L54 -44 Q64 -44 64 -24 Q64 -4 54 -4 L-54 -4 Q-64 -4 -64 -24 Q-64 -44 -54 -44 Z", CREAM, sw=3, dx=5, dy=5, t=0.2, extra=edge)
    g += ellipse(55, -24, 9.5, 19.5, fill=tint(CREAM, 0.5), stroke=INK, sw=2.6) + path("M55 -36 Q49 -24 55 -14 Q60 -22 56 -28", stroke=INK, sw=1.8)
    g += path("M-56 -42 Q-64 -24 -56 -6", stroke=shade(CREAM, 0.4), sw=2, opacity=".7")
    g += vol(S, rr_d(-10, -47, 20, 46, 4), BRICK, sw=2.8, dx=3, dy=3)
    g += vol(S, "M-6 -6 L-12 16 L-3 11 L2 18 L6 -6 Z", BRICK, sw=2.6, dx=2, dy=2) + bow(0, -47, 0.8, BRICK, 2.4)
    return O("Diplôme roulé", "fierté", at(rot(g, -14, 0, -24), 0, -14), 62)

def o_palette(S):
    pal = blob([(-60, -34), (-54, -64), (-22, -82), (22, -80), (56, -62), (64, -32), (42, -12), (8, -8), (-8, -24), (-30, -10), (-52, -14)])
    g = vol(S, pal, tint(WOOD, 0.25), sw=3, dx=6, dy=5)
    g += ellipse(-28, -32, 10.5, 7.5, rot=-10, fill=BACK, stroke=INK, sw=2.6)
    for x, y, c, r_ in ((-34, -60, OCRE, 20), (-8, -68, BRICK, -10), (20, -64, TEAL, 15), (42, -44, BLUE, 40), (20, -36, CREAM, 0)):
        g += vol(S, ell_d(x, y, 11, 8, r_), c, sw=2.2, dx=2.5, dy=2.5) + gloss(x - 3, y - 3, 2.6, 1.6, -30, 0.7)
    br = vol(S, rr_d(-3.5, -78, 7, 54, 3), WOOD_D, sw=2.2, dx=1.5, dy=1.5) + rect(-4.5, -90, 9, 13, r=1.5, fill="#c9c4bb", stroke=INK, sw=2)
    br += path("M-4.5 -90 Q-6 -101 0 -110 Q6 -101 4.5 -90 Z", fill=BRICK, stroke=INK, sw=2)
    g += at(rot(br, 62, 0, 0), -14, -14)
    return O("Palette de peintre", "fierté", rot(g, -6, 0, 0), 60)

# ============================================================ espoir
def o_cle(S):
    g = vol(S, "M-5 -84 L-5 -6 Q0 0 5 -6 L5 -84 Z", OCRE, sw=2.8, dx=2.5, dy=2)
    g += vol(S, "M5 -34 L25 -34 L25 -25 L17 -25 L17 -19 L25 -19 L25 -9 L5 -9 Z", OCRE, sw=2.8, dx=3, dy=2)
    g += vol(S, rr_d(-8, -90, 16, 9, 3), OCRE, sw=2.6, dx=2, dy=1.5)
    g += vol(S, ring_d(0, -112, 25, 25, 11, 11), OCRE, sw=2.8, dx=3.5, dy=3)
    g += path("M-19 -122 A21 21 0 0 1 6 -132", stroke=tint(OCRE, 0.55), sw=3.4, opacity=".9")
    return O("Clé", "espoir", rot(g, 24, 0, -60), 34)

def o_pousse(S):
    g = tube("M0 -54 Q-4 -80 2 -104", 4, LEAF_D, INK, 2.2)
    g += leaf(2, -102, 34, 18, -52, LEAF, 2.4) + leaf(2, -102, 38, 20, 44, LEAF, 2.4) + leaf(-2, -76, 16, 9, -70, tint(LEAF, 0.3), 2)
    g += vol(S, "M-29 -44 L-23 -4 Q-22 0 -17 0 L17 0 Q22 0 23 -4 L29 -44 Z", TERRA, sw=3, dx=5, dy=4)
    g += vol(S, rr_d(-34, -56, 68, 14, 5), TERRA, sw=3, dx=5, dy=3) + ellipse(0, -55, 27, 4.6, fill="#7b5a4c", stroke=INK, sw=2)
    g += hl("M-22 -38 L-18 -10", 3, 0.5)
    return O("Pousse", "espoir", g, 34)

def o_sablier(S):
    g = ""
    for x in (-29, 29):
        g += line(x, -120, x, -10, stroke=INK, sw=8.5) + line(x, -120, x, -10, stroke=WOOD_D, sw=3.6)
    glass = "M-22 -119 Q-25 -86 -4 -67 Q-2 -65 -4 -63 Q-25 -44 -22 -11 L22 -11 Q25 -44 4 -63 Q2 -65 4 -67 Q25 -86 22 -119 Z"
    g += path(glass, fill=WHITE, opacity=".5")
    g += path("M-16 -96 Q0 -90 16 -96 Q13 -80 3 -68 L-3 -68 Q-13 -80 -16 -96 Z", fill=OCRE) + line(0, -68, 0, -18, stroke=OCRE, sw=2.2)
    g += path("M-21 -11 Q-15 -31 0 -36 Q15 -31 21 -11 Z", fill=OCRE) + path("M-21 -11 Q-15 -31 0 -36", stroke=shade(OCRE, 0.3), sw=1.6, opacity=".6")
    g += path(glass, stroke=INK, sw=2.8) + hl("M-15 -108 Q-17 -92 -8 -80", 3, 0.85) + hl("M-14 -40 Q-17 -30 -16 -20", 2.4, 0.7)
    g += vol(S, rr_d(-36, -131, 72, 12, 4.5), WOOD, sw=3, dx=4, dy=3) + vol(S, rr_d(-36, -12, 72, 12, 4.5), WOOD, sw=3, dx=4, dy=3)
    return O("Sablier", "espoir", g, 38)

def o_valise(S):
    c = "#7fa8a5"
    ex = ""
    for x in (-36, 36):
        ex += rect(x - 7, -90, 14, 100, fill=WOOD_D) + line(x - 7, -90, x - 7, 10, stroke=INK, sw=2) + line(x + 7, -90, x + 7, 10, stroke=INK, sw=2)
        ex += rect(x - 9, -50, 18, 12, r=2, fill=OCRE, stroke=INK, sw=1.8)
    ex += line(-70, -44, 70, -44, stroke=INK, sw=2.2)
    for sx in (-1, 1):
        for sy in (-80, 0):
            ex += circle(sx * 64, sy, 17, fill=OCRE, stroke=INK, sw=2)
    ex += path("M-20 -66 q8 -5 14 2 M10 -18 q8 4 16 -1", stroke=shade(c, 0.45), sw=2, opacity=".7")
    g = path("M-21 -78 Q-21 -100 0 -100 Q21 -100 21 -78", stroke=INK, sw=12.5) + path("M-21 -78 Q-21 -100 0 -100 Q21 -100 21 -78", stroke=WOOD_D, sw=6.5)
    g += vol(S, rr_d(-64, -80, 128, 80, 11), c, sw=3, dx=7, dy=5, extra=ex)
    g += circle(-6, -24, 11.5, fill=CREAM, stroke=INK, sw=2) + path(star5(-6, -24, 7), fill=BRICK)
    g += rot(rect(-2, -70, 27, 15, r=2, fill=tint(OCRE, 0.5), stroke=INK, sw=1.8) + line(3, -65, 20, -65, stroke=INK, sw=1.4) + line(3, -60, 14, -60, stroke=INK, sw=1.4), -9, 11, -62)
    return O("Valise cabossée", "espoir", g, 66)

def o_bougie(S):
    gl = S.rad(0, -108, 46, [(0, tint(OCRE, 0.5), 0.55), (1, OCRE, 0)])
    g = circle(0, -108, 46, fill="url(#%s)" % gl)
    g += circle(47, -11, 9, stroke=INK, sw=7.5) + circle(47, -11, 9, stroke=OCRE, sw=3.2)
    g += vol(S, ell_d(0, -7, 43, 9.5), OCRE, sw=3, dx=5, dy=3) + vol(S, rr_d(-15, -20, 30, 13, 4), OCRE, sw=2.8, dx=3, dy=2)
    g += vol(S, rr_d(-11.5, -86, 23, 68, 5), CREAM, sw=3, dx=4, dy=3, t=0.2)
    g += path("M-12 -82 Q-18 -72 -14 -58 Q-11 -50 -9 -60 L-8 -82 Z", fill=WHITE, stroke=INK, sw=2.2) + path("M6 -84 Q10 -72 12 -78 L12 -84 Z", fill=WHITE, stroke=INK, sw=2)
    g += ellipse(0, -86, 11.5, 4, fill=WHITE, stroke=INK, sw=2.2) + line(0, -86, 0, -95, stroke=INK, sw=2.6)
    g += path("M0 -132 Q15 -111 9 -99 Q0 -90 -9 -99 Q-15 -111 0 -132 Z", fill="#f1c56c", stroke=INK, sw=2.6)
    g += path("M0 -118 Q7 -108 4 -101 Q0 -97 -4 -101 Q-7 -108 0 -118 Z", fill=WHITE, opacity=".85")
    return O("Bougie", "espoir", g, 44)

def o_bouteille(S):
    glass = "M-50 -48 L18 -48 Q29 -48 37 -38 L43 -33 L62 -33 L62 -15 L43 -15 L37 -10 Q29 0 18 0 L-50 0 Q-62 0 -62 -24 Q-62 -48 -50 -48 Z"
    g = vol(S, rr_d(-42, -35, 58, 22, 10), CREAM, sw=2.2, dx=3, dy=3, t=0.2) + rect(-18, -37, 10, 26, r=3, fill=BRICK, stroke=INK, sw=2)
    g += path("M-36 -30 Q-40 -24 -36 -18", stroke=INK, sw=1.6)
    g += path(glass, fill=tint(TEAL, 0.5), opacity=".34") + path(glass, stroke=INK, sw=3)
    g += hl("M-46 -41 L14 -41", 3.4, 0.75) + hl("M-52 -30 Q-55 -24 -52 -16", 2.6, 0.6)
    g += path("M-48 -3 L16 -3 Q28 -4 34 -11", stroke=shade(TEAL, 0.3), sw=3, opacity=".4")
    g += vol(S, rr_d(61, -35, 14, 22, 3.5), WOOD, sw=2.6, dx=2, dy=2) + rect(56, -37, 7, 26, r=2.5, fill=tint(TEAL, 0.35), stroke=INK, sw=2.2)
    return O("Bouteille à la mer", "espoir", at(rot(g, -13, 0, -24), -4, -10), 62)

def o_trefle(S):
    g = tube("M0 -58 Q8 -30 -8 -2", 4, LEAF_D, INK, 2.2)
    heart = "M0 0 C-34 -16 -27 -47 -9 -42 C-3 -40 0 -34 0 -29 C0 -34 3 -40 9 -42 C27 -47 34 -16 0 0 Z"
    for a in (135, 225, 45, 315):
        lf = vol(S, heart, "#93c28a", sw=2.8, dx=4, dy=3) + line(0, -4, 0, -27, stroke=tint(LEAF, 0.5), sw=2)
        g += at(lf, 0, -70, rot=a + 180)
    g += circle(0, -70, 3.5, fill=LEAF_D)
    return O("Trèfle à quatre feuilles", "espoir", g, 40)

OBJETS = [
    ("joie", [o_balle, o_boite_musique, o_confiture, o_ballon, o_toupie, o_parapluie, o_glace]),
    ("regret", [o_montre, o_lettre, o_cadre, o_echarpe, o_tasse, o_ours, o_reveil]),
    ("fierté", [o_medaille, o_plume, o_coupe, o_haut_de_forme, o_couronne, o_diplome, o_palette]),
    ("espoir", [o_cle, o_pousse, o_sablier, o_valise, o_bougie, o_bouteille, o_trefle]),
]
