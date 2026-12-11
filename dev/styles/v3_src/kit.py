# -*- coding: utf-8 -*-
"""Desk 404 · planches V3 — boîte à outils de dessin (SVG écrit à la main, rendu hors écran par librsvg).
Aucune dépendance au jeu : tout est ici, dans dev/styles/v3_src/."""
import math, os, ctypes

# ------------------------------------------------------------------ palette
# Palette A « à peine plus pastel » : chaque teinte de A est mêlée à 13-15 % de crème.
PAPER = "#ece6d8"   # A : #e9e3d3
INK   = "#443b37"   # A : #3a3330
OCRE  = "#ddb05c"   # A : #d9a441
TEAL  = "#6a9c9a"   # A : #4f8a8b
BRICK = "#c47062"   # A : #b8574a
BLUE  = "#7397c0"   # A : #5a86b8
CREAM = "#f6f0e2"
WHITE = "#fffaf0"
BLUSH = "#e59c94"
WOOD  = "#c79a6b"
WOOD_D = "#a67c52"
SLATE = "#4b4862"   # le « noir » du chat : ardoise violette, jamais un noir pur
SHADOW = "#4b3f58"  # teinte d'ombre commune (violet-brun) : toutes les ombres tirent vers elle
LILAC = "#a99bc4"
GREEN = "#9cc48d"
WALL  = "#d6ccb9"
EMO = {"joie": OCRE, "regret": BLUE, "fierté": LILAC, "espoir": "#8dbb97"}

def hex2rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

def rgb2hex(r, g, b):
    c = lambda v: max(0, min(255, int(round(v))))
    return "#%02x%02x%02x" % (c(r), c(g), c(b))

def mix(a, b, t):
    A_, B_ = hex2rgb(a), hex2rgb(b)
    return rgb2hex(*(A_[i] + (B_[i] - A_[i]) * t for i in range(3)))

def shade(c, t=0.22):
    return mix(c, SHADOW, t)

def tint(c, t=0.4):
    return mix(c, WHITE, t)

# ------------------------------------------------------------------ SVG de base
def N(v):
    s = "%.1f" % v
    return s[:-2] if s.endswith(".0") else s

def A(**kw):
    out = []
    for k, v in kw.items():
        if v is None:
            continue
        k = k.rstrip('_').replace('_', '-')
        if isinstance(v, float):
            v = N(v)
        out.append('%s="%s"' % (k, v))
    return " ".join(out)

def path(d, fill="none", stroke=None, sw=None, **kw):
    if stroke and sw is None:
        sw = 3.0
    return '<path d="%s" %s/>' % (d, A(fill=fill, stroke=stroke, stroke_width=sw, **kw))

def circle(cx, cy, r, fill="none", stroke=None, sw=None, **kw):
    if stroke and sw is None:
        sw = 3.0
    return '<circle %s/>' % A(cx=float(cx), cy=float(cy), r=float(r), fill=fill, stroke=stroke, stroke_width=sw, **kw)

def ellipse(cx, cy, rx, ry, rot=0, fill="none", stroke=None, sw=None, **kw):
    if stroke and sw is None:
        sw = 3.0
    tr = 'rotate(%s %s %s)' % (N(rot), N(cx), N(cy)) if rot else None
    return '<ellipse %s/>' % A(cx=float(cx), cy=float(cy), rx=float(rx), ry=float(ry), fill=fill, stroke=stroke,
                               stroke_width=sw, transform=tr, **kw)

def rect(x, y, w, h, r=0, fill="none", stroke=None, sw=None, **kw):
    if stroke and sw is None:
        sw = 3.0
    return '<rect %s/>' % A(x=float(x), y=float(y), width=float(w), height=float(h), rx=float(r) if r else None,
                            fill=fill, stroke=stroke, stroke_width=sw, **kw)

def line(x1, y1, x2, y2, stroke=INK, sw=3.0, **kw):
    return '<line %s/>' % A(x1=float(x1), y1=float(y1), x2=float(x2), y2=float(y2), stroke=stroke, stroke_width=sw, **kw)

def group(content, **kw):
    return '<g %s>%s</g>' % (A(**kw), content)

def at(content, x=0, y=0, s=1.0, rot=0, **kw):
    tr = 'translate(%s %s)' % (N(x), N(y))
    if rot:
        tr += ' rotate(%s)' % N(rot)
    if s != 1.0:
        tr += ' scale(%s)' % ("%.3f" % s)
    return '<g transform="%s" %s>%s</g>' % (tr, A(**kw), content)

def text(x, y, s, size=20, font="Patrick Hand", fill=INK, anchor="start", **kw):
    s = s.replace("&", "&amp;").replace("<", "&lt;")
    return '<text %s>%s</text>' % (A(x=float(x), y=float(y), font_family=font, font_size=float(size), fill=fill,
                                     text_anchor=anchor, **kw), s)

# ------------------------------------------------------------------ courbes
def pt(p):
    return "%s %s" % (N(p[0]), N(p[1]))

def spline_seg(pts, closed=False, t=1 / 6.0):
    """Catmull-Rom -> Bézier cubiques, sans le « M » initial (le point courant est pts[0])."""
    n = len(pts)
    def P(i):
        return pts[i % n] if closed else pts[max(0, min(n - 1, i))]
    out = []
    for i in range(n if closed else n - 1):
        p0, p1, p2, p3 = P(i - 1), P(i), P(i + 1), P(i + 2)
        c1 = (p1[0] + (p2[0] - p0[0]) * t, p1[1] + (p2[1] - p0[1]) * t)
        c2 = (p2[0] - (p3[0] - p1[0]) * t, p2[1] - (p3[1] - p1[1]) * t)
        out.append("C%s %s %s" % (pt(c1), pt(c2), pt(p2)))
    return " ".join(out)

def spline(pts, closed=False):
    return "M%s %s%s" % (pt(pts[0]), spline_seg(pts, closed), " Z" if closed else "")

def blob(pts):
    return spline(pts, True)

def poly(pts, closed=True):
    return "M" + " L".join(pt(p) for p in pts) + (" Z" if closed else "")

def arc_pts(cx, cy, rx, ry, a0, a1, n=12, rot=0):
    """Points d'un arc d'ellipse (degrés, 0 = droite, sens horaire à l'écran)."""
    out = []
    cr, sr = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        x, y = rx * math.cos(a), ry * math.sin(a)
        out.append((cx + x * cr - y * sr, cy + x * sr + y * cr))
    return out

def rot_pt(p, ang, c=(0, 0)):
    a = math.radians(ang)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a))

def tube(d, w, col, out=INK, ow=3.0, **kw):
    """Trait épais cerné (queue, corde, tuyau) : deux passes, bouts ronds."""
    return path(d, stroke=out, sw=w + 2 * ow, **kw) + path(d, stroke=col, sw=w, **kw)

def taper_d(pts, w0, w1, cap=True):
    """Chemin fermé d'un ruban qui s'affine le long d'une ligne de points (queue, mèche), bout arrondi."""
    L, R = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        a = pts[max(0, i - 1)]
        b = pts[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / l, dx / l
        w = (w0 + (w1 - w0) * i / (n - 1)) / 2.0
        L.append((p[0] + nx * w, p[1] + ny * w))
        R.append((p[0] - nx * w, p[1] - ny * w))
    a, b = pts[-2], pts[-1]
    dx, dy = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dy) or 1.0
    tip = (b[0] + dx / l * w1 * 0.55, b[1] + dy / l * w1 * 0.55)
    return blob(L + ([tip] if cap else []) + R[::-1])

def taper(pts, w0, w1, col, out=INK, ow=3.0, cap=True):
    return path(taper_d(pts, w0, w1, cap), fill=col, stroke=out, sw=ow)

def ring_tail(S, pts, w0, w1, col, dark, rings=(0.3, 0.5, 0.7, 0.9), rw=8.0, out=INK, ow=3.0):
    """Queue annelée (raton laveur) : ruban + anneaux sombres rognés par la queue."""
    d = taper_d(pts, w0, w1)
    cid = S.clip(d)
    n = len(pts)
    segs = ""
    for t in rings:
        f = t * (n - 1)
        i = min(n - 2, int(f))
        u = f - i
        px, py = pts[i][0] + (pts[i + 1][0] - pts[i][0]) * u, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * u
        dx, dy = pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]
        l = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / l * (w0 + w1), dx / l * (w0 + w1)
        segs += line(px - nx, py - ny, px + nx, py + ny, stroke=dark, sw=rw, stroke_linecap="butt")
    return path(d, fill=col) + group(segs, clip_path="url(#%s)" % cid) + path(d, stroke=out, sw=ow)

# ------------------------------------------------------------------ document
class Svg:
    def __init__(self, w, h, bg=PAPER):
        self.w, self.h, self.bg = w, h, bg
        self.defs, self.body, self._n = [], [], 0
        self.defs.append('<filter id="soft1" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.2"/></filter>')
        self.defs.append('<filter id="soft3" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="3"/></filter>')
        self.defs.append('<filter id="soft6" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="6"/></filter>')
        self.defs.append('<filter id="soft12" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="12"/></filter>')
        self.defs.append('<filter id="soft24" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="24"/></filter>')
        # ombre portée d'une silhouette sur le mur derrière elle (lumière en haut à gauche)
        self.defs.append('<filter id="cast" x="-30%" y="-30%" width="170%" height="170%">'
                         '<feColorMatrix type="matrix" values="0 0 0 0 0.29  0 0 0 0 0.25  0 0 0 0 0.35  0 0 0 0.26 0"/>'
                         '<feGaussianBlur stdDeviation="3.5"/><feOffset dx="9" dy="5"/></filter>')

    def uid(self, p="i"):
        self._n += 1
        return "%s%d" % (p, self._n)

    def add(self, s):
        self.body.append(s)

    def clip(self, d, transform=None):
        i = self.uid("c")
        self.defs.append('<clipPath id="%s"><path d="%s" %s/></clipPath>' % (i, d, A(transform=transform)))
        return i

    def lin(self, x1, y1, x2, y2, stops, units="userSpaceOnUse"):
        i = self.uid("g")
        st = "".join('<stop offset="%s" stop-color="%s" stop-opacity="%s"/>' % (N(o), c, N(a)) for o, c, a in stops)
        self.defs.append('<linearGradient id="%s" gradientUnits="%s" x1="%s" y1="%s" x2="%s" y2="%s">%s</linearGradient>'
                         % (i, units, N(x1), N(y1), N(x2), N(y2), st))
        return i

    def rad(self, cx, cy, r, stops, units="userSpaceOnUse", tr=None):
        i = self.uid("r")
        st = "".join('<stop offset="%s" stop-color="%s" stop-opacity="%s"/>' % (N(o), c, N(a)) for o, c, a in stops)
        self.defs.append('<radialGradient id="%s" gradientUnits="%s" cx="%s" cy="%s" r="%s" %s>%s</radialGradient>'
                         % (i, units, N(cx), N(cy), N(r), A(gradientTransform=tr), st))
        return i

    def tostring(self, scale=1.0):
        return ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" '
                'stroke-linecap="round" stroke-linejoin="round">'
                '<defs>%s</defs><rect width="100%%" height="100%%" fill="%s"/>%s</svg>'
                % (int(self.w * scale), int(self.h * scale), self.w, self.h, "".join(self.defs), self.bg, "".join(self.body)))

# ------------------------------------------------------------------ rendu hors écran
_fonts_loaded = False

def load_fonts():
    global _fonts_loaded
    if _fonts_loaded:
        return
    fdir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", "fonts"))
    fc = ctypes.CDLL("libfontconfig.so.1")
    fc.FcConfigAppFontAddDir.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
    fc.FcConfigAppFontAddDir(None, fdir.encode())
    _fonts_loaded = True

def render(svg_str, out_png, grain=True, svg_out=None):
    """SVG -> PNG par librsvg (aucune fenêtre, aucun serveur d'affichage), puis grain de papier."""
    load_fonts()
    import gi
    gi.require_version('Rsvg', '2.0')
    from gi.repository import Rsvg
    from PIL import Image
    if svg_out:
        with open(svg_out, "w") as fh:
            fh.write(svg_str)
    h = Rsvg.Handle.new_from_data(svg_str.encode("utf-8"))
    pb = h.get_pixbuf()
    W, H = pb.get_width(), pb.get_height()
    mode = "RGBA" if pb.get_has_alpha() else "RGB"
    im = Image.frombuffer(mode, (W, H), pb.get_pixels(), "raw", mode, pb.get_rowstride(), 1).convert("RGB")
    if grain:
        im = paper_grain(im)
    im.save(out_png)
    return im

def paper_grain(im, fine=7, cloud=5):
    """Grain de papier propre : un grain fin + de grandes nuances très douces (matière gouache), sans hachures."""
    from PIL import Image, ImageChops, ImageFilter
    w, h = im.size
    n1 = Image.effect_noise((w, h), fine).filter(ImageFilter.GaussianBlur(0.4))
    n2 = Image.effect_noise((w // 5 + 2, h // 5 + 2), cloud).resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(2))
    n3 = Image.effect_noise((w // 48 + 2, h // 48 + 2), cloud * 0.8).resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(20))
    for nz in (n1, n2, n3):
        im = ImageChops.overlay(im, Image.merge("RGB", (nz, nz, nz)))
    return im

# ------------------------------------------------------------------ corps de fantôme
class Body:
    """Silhouette d'un fantôme : dôme (superellipse), flancs passant par des largeurs clés, ourlet en lobes.
    Repère local : x = 0 au centre de la tête, y = 0 au sommet du crâne, y = H à la naissance de l'ourlet."""

    def __init__(self, wh=64, hh=58, H=180, keys=None, k=2.0, lean=0.0, hem=None, tilt=0.0):
        self.wh, self.hh, self.H, self.k, self.lean, self.tilt = float(wh), float(hh), float(H), k, lean, tilt
        ks = [(self.hh, self.wh, self.wh)]
        for kk in (keys or [(H, wh * 1.08)]):
            ks.append((kk[0], kk[1], kk[1]) if len(kk) == 2 else tuple(kk))
        if ks[-1][0] < H:
            ks.append((H, ks[-1][1], ks[-1][2]))
        self.ks = ks
        self.hem = [tuple(l) + (0.0,) * (3 - len(l)) for l in (hem or [(1, 14)] * 4)]
        self.depth = max(l[1] for l in self.hem)
        self.bottom = self.H + self.depth + abs(tilt) / 2
        self.maxw = max(max(k_[1], k_[2]) for k_ in ks)

    def dx(self, y):
        if y <= self.hh:
            return 0.0
        u = min(1.0, (y - self.hh) / max(1e-6, self.H - self.hh))
        return self.lean * u * u

    def _w(self, y, side):
        if y <= self.hh:
            u = max(0.0, min(1.0, (self.hh - y) / self.hh))
            return self.wh * (1 - u ** self.k) ** (1.0 / self.k)
        ks = self.ks
        y = min(y, ks[-1][0])
        def slope(j):
            if j == 0:
                return 0.0
            if j == len(ks) - 1:
                return (ks[j][side] - ks[j - 1][side]) / (ks[j][0] - ks[j - 1][0])
            return (ks[j + 1][side] - ks[j - 1][side]) / (ks[j + 1][0] - ks[j - 1][0])
        for i in range(len(ks) - 1):
            if ks[i][0] <= y <= ks[i + 1][0]:
                y0, y1, w0, w1 = ks[i][0], ks[i + 1][0], ks[i][side], ks[i + 1][side]
                h = y1 - y0
                t = (y - y0) / h
                m0, m1 = slope(i), slope(i + 1)
                return ((2 * t ** 3 - 3 * t ** 2 + 1) * w0 + (t ** 3 - 2 * t ** 2 + t) * h * m0
                        + (-2 * t ** 3 + 3 * t ** 2) * w1 + (t ** 3 - t ** 2) * h * m1)
        return ks[-1][side]

    def xl(self, y):
        return self.dx(y) - self._w(y, 1)

    def xr(self, y):
        return self.dx(y) + self._w(y, 2)

    def outline(self, ox=0.0, oy=0.0):
        """Chemin fermé (décalé de ox, oy)."""
        k, hh, wh, H = self.k, self.hh, self.wh, self.H
        dome = []
        for i in range(1, 9):
            a = math.radians(90 - i * 10)
            dome.append((wh * math.cos(a) ** (2.0 / k), hh - hh * math.sin(a) ** (2.0 / k)))
        yl, yr = H - self.tilt / 2.0, H + self.tilt / 2.0
        def side(yend, fx):
            ys, n = [], max(4, int((yend - hh) / 16))
            for i in range(n + 1):
                ys.append(hh + (yend - hh) * i / n)
            return [(fx(y), y) for y in ys]
        left = side(yl, self.xl)[::-1]                      # du bas vers hh
        right = side(yr, self.xr)                           # de hh vers le bas
        pts = left + [(-x, y) for x, y in dome[::-1]] + [(0.0, 0.0)] + dome + right
        pts = [(x + ox, y + oy) for x, y in pts]
        d = spline(pts)
        # ourlet : de droite à gauche
        x1, x0 = self.xr(yr) + ox, self.xl(yl) + ox
        tot = sum(l[0] for l in self.hem)
        cur_x, cur_y = x1, yr + oy
        acc = 0.0
        for wt, dep, sk in self.hem[::-1]:
            acc += wt
            nx = x1 + (x0 - x1) * acc / tot
            ny = yr + oy + (yl - yr) * acc / tot
            w = nx - cur_x
            d += " C%s %s %s %s %s %s" % (N(cur_x + 0.14 * w + sk * abs(w)), N(cur_y + dep * 1.34),
                                           N(nx - 0.14 * w + sk * abs(w)), N(ny + dep * 1.34), N(nx), N(ny))
            cur_x, cur_y = nx, ny
        return d + " Z"

def ghost(S, body, color, back="", mid="", front="", out=INK, sw=3.2, shade_c=None, light_c=None,
          fade=(0.58, 0.30), halo=1.0, shade_t=0.24, glint=True):
    """Assemble un fantôme : halo, corps peint (une ombre, un liseré de lumière), ourlet qui s'estompe.
    back : derrière le corps ; mid : peint sur le corps et rogné par lui ; front : par-dessus."""
    b = body
    d = b.outline()
    cid = S.clip(d)
    sc = shade_c or shade(color, shade_t)
    lc = light_c or tint(color, 0.45)
    W = 2 * b.maxw
    y0, y1 = b.H * fade[0], b.bottom + 4
    gm = S.lin(0, y0, 0, y1, [(0, "#fff", 1), (0.5, "#fff", (1 + fade[1]) / 2), (1, "#fff", fade[1])])
    mk = S.uid("m")
    S.defs.append('<mask id="%s" maskUnits="userSpaceOnUse" x="%s" y="%s" width="%s" height="%s">'
                  '<rect x="%s" y="%s" width="%s" height="%s" fill="url(#%s)"/></mask>'
                  % (mk, N(-W * 1.8), N(-W * 1.2), N(W * 3.6), N(b.bottom + W * 1.2 + 80),
                     N(-W * 1.8), N(-W * 1.2), N(W * 3.6), N(b.bottom + W * 1.2 + 80), gm))
    wc = tint(color, 0.72)
    wash = S.lin(0, b.H * 0.48, 0, b.bottom, [(0, wc, 0), (1, wc, 0.62)])
    inner = path(d, fill=color)
    inner += group(
        path(d + " " + b.outline(-W * 0.17, -b.H * 0.035), fill=sc, fill_rule="evenodd", opacity=".8", filter="url(#soft3)")
        + path(d + " " + b.outline(W * 0.05, b.H * 0.045), fill=lc, fill_rule="evenodd", opacity=".65", filter="url(#soft1)")
        + mid
        + rect(-W * 1.5, b.H * 0.48, 3 * W, b.bottom, fill="url(#%s)" % wash),
        clip_path="url(#%s)" % cid)
    if glint:
        inner += ellipse(-b.wh * 0.50, b.hh * 0.40, b.wh * 0.085, b.hh * 0.22, rot=28, fill=WHITE, opacity=".6")
    if sw:
        inner += path(d, stroke=out, sw=sw)
    g = ""
    if halo:
        g += path(d, fill=WHITE, stroke=WHITE, sw=16, opacity=N(0.62 * halo), filter="url(#soft12)")
    g += group(back + inner + front, mask="url(#%s)" % mk)
    return g

def ground_shadow(w, y=0, op=0.16):
    return ellipse(0, y, w, 6.5, fill=INK, opacity=N(op), filter="url(#soft3)")

# ------------------------------------------------------------------ visages
def eye_dot(x, y, rx=5.0, ry=6.2, col=INK, hl=True, look=(0, 0)):
    s = ellipse(x, y, rx, ry, fill=col)
    if hl:
        s += circle(x - rx * 0.32 + look[0], y - ry * 0.38 + look[1], rx * 0.36, fill=WHITE, opacity=".92")
    return s

def eye_big(x, y, r=8.0, col=INK, look=(0, -1), iris=None):
    s = circle(x, y, r, fill=col)
    if iris:
        s += circle(x, y, r * 0.72, fill=iris) + circle(x + look[0] * 0.6, y + look[1] * 0.6, r * 0.42, fill=col)
    s += circle(x - r * 0.34 + look[0], y - r * 0.36 + look[1], r * 0.36, fill=WHITE)
    s += circle(x + r * 0.36 + look[0], y + r * 0.34 + look[1], r * 0.16, fill=WHITE, opacity=".85")
    return s

def eye_arc(x, y, w=14.0, h=6.0, up=True, col=INK, sw=3.2):
    y0 = y + (h * 0.5 if up else -h * 0.5)
    cy = y0 - 2 * h if up else y0 + 2 * h
    return path("M%s %s Q%s %s %s %s" % (N(x - w / 2), N(y0), N(x), N(cy), N(x + w / 2), N(y0)), stroke=col, sw=sw)

def eyes(kind, cx, cy, gap, s=1.0, col=INK, **kw):
    out = ""
    for sg in (-1, 1):
        x = cx + sg * gap / 2.0
        if kind == "dot":
            out += eye_dot(x, cy, 5.0 * s, 6.2 * s, col, **kw)
        elif kind == "big":
            out += eye_big(x, cy, 8.0 * s, col, **kw)
        elif kind == "happy":
            out += eye_arc(x, cy, 15.0 * s, 5.5 * s, True, col, 3.2 * min(1.2, max(0.8, s)))
        elif kind == "calm":
            out += eye_arc(x, cy, 15.0 * s, 4.5 * s, False, col, 3.2 * min(1.2, max(0.8, s)))
    return out

def brows(kind, cx, cy, gap, s=1.0, col=INK, sw=2.8):
    """kind : 'sad' (pointes intérieures relevées), 'up' (arcs hauts), 'firm' (pointes intérieures basses)."""
    out = ""
    for sg in (-1, 1):
        x = cx + sg * gap / 2.0
        if kind == "sad":
            out += path("M%s %s Q%s %s %s %s" % (N(x - sg * 7 * s), N(cy - 3.5 * s), N(x), N(cy - 2.5 * s), N(x + sg * 7 * s), N(cy + 2.5 * s)), stroke=col, sw=sw)
        elif kind == "up":
            out += path("M%s %s Q%s %s %s %s" % (N(x - 7 * s), N(cy + 1.5 * s), N(x), N(cy - 4.5 * s), N(x + 7 * s), N(cy + 1.5 * s)), stroke=col, sw=sw)
        elif kind == "firm":
            out += path("M%s %s L%s %s" % (N(x - sg * 7 * s), N(cy + 2.5 * s), N(x + sg * 7 * s), N(cy - 2 * s)), stroke=col, sw=sw)
    return out

def mouth(kind, x, y, s=1.0, col=INK, sw=3.0):
    if kind == "smile":
        return path("M%s %s Q%s %s %s %s" % (N(x - 8 * s), N(y), N(x), N(y + 9 * s), N(x + 8 * s), N(y)), stroke=col, sw=sw)
    if kind == "soft":
        return path("M%s %s Q%s %s %s %s" % (N(x - 5.5 * s), N(y), N(x), N(y + 5 * s), N(x + 5.5 * s), N(y)), stroke=col, sw=sw)
    if kind == "frown":
        return path("M%s %s Q%s %s %s %s" % (N(x - 7 * s), N(y + 4 * s), N(x), N(y - 4.5 * s), N(x + 7 * s), N(y + 4 * s)), stroke=col, sw=sw)
    if kind == "wobble":
        return path("M%s %s Q%s %s %s %s T%s %s" % (N(x - 9 * s), N(y + 2 * s), N(x - 4.5 * s), N(y - 4 * s), N(x), N(y + 1 * s), N(x + 9 * s), N(y + 1 * s)), stroke=col, sw=sw)
    if kind == "smirk":
        return path("M%s %s Q%s %s %s %s" % (N(x - 7 * s), N(y + 1 * s), N(x + 2 * s), N(y + 7 * s), N(x + 9 * s), N(y - 3 * s)), stroke=col, sw=sw)
    if kind == "o":
        return ellipse(x, y + 2 * s, 3.6 * s, 4.6 * s, fill=mix(BRICK, INK, 0.55))
    if kind == "cat":
        return path("M%s %s Q%s %s %s %s Q%s %s %s %s" % (N(x - 9 * s), N(y), N(x - 4.5 * s), N(y + 7 * s), N(x), N(y), N(x + 4.5 * s), N(y + 7 * s), N(x + 9 * s), N(y)), stroke=col, sw=sw)
    if kind == "grin":
        d = "M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (N(x - 10 * s), N(y), N(x), N(y + 3 * s), N(x + 10 * s), N(y), N(x), N(y + 19 * s), N(x - 10 * s), N(y))
        return (path(d, fill=mix(BRICK, INK, 0.5), stroke=col, sw=sw * 0.9)
                + ellipse(x, y + 8.5 * s, 4.6 * s, 2.8 * s, fill=BLUSH))
    if kind == "flat":
        return line(x - 6 * s, y + 1, x + 6 * s, y + 1, stroke=col, sw=sw)
    return ""

def cheeks(cx, cy, gap, s=1.0, col=BLUSH, op=0.55):
    return "".join(ellipse(cx + sg * gap / 2.0, cy, 8.5 * s, 5.2 * s, fill=col, opacity=N(op)) for sg in (-1, 1))

def tear(x, y, s=1.0):
    d = "M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
        N(x), N(y - 7 * s), N(x + 5.5 * s), N(y), N(x + 4 * s), N(y + 4 * s), N(x), N(y + 9 * s), N(x - 4 * s), N(y + 4 * s),
        N(x - 5.5 * s), N(y), N(x), N(y - 7 * s))
    return path(d, fill=tint(BLUE, 0.45), stroke=mix(BLUE, INK, 0.3), sw=1.6) + circle(x - 1.2 * s, y + 3 * s, 1.3 * s, fill=WHITE, opacity=".9")

def sparkle(x, y, r=7.0, col=OCRE):
    d = "M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
        N(x), N(y - r), N(x + r * 0.12), N(y - r * 0.12), N(x + r), N(y), N(x + r * 0.12), N(y + r * 0.12), N(x), N(y + r),
        N(x - r * 0.12), N(y + r * 0.12), N(x - r), N(y), N(x - r * 0.12), N(y - r * 0.12), N(x), N(y - r))
    return path(d, fill=col, stroke=mix(col, INK, 0.35), sw=1.2)

def whiskers(cx, cy, gap, s=1.0, col=INK, sw=1.8, n=2, ln=20):
    out = ""
    for sg in (-1, 1):
        x = cx + sg * gap / 2.0
        for i in range(n):
            a = (-10 + 20 * i / max(1, n - 1)) if n > 1 else 0
            x2 = x + sg * ln * s * math.cos(math.radians(a))
            y2 = cy + ln * s * math.sin(math.radians(a))
            out += path("M%s %s Q%s %s %s %s" % (N(x), N(cy + (i - (n - 1) / 2.0) * 4 * s), N((x + x2) / 2), N((cy + y2) / 2 - 2 * s), N(x2), N(y2)), stroke=col, sw=sw)
    return out

def ear_tri(x, yb, w, h, lean=0.0, col=SLATE, inner=BLUSH, out=INK, sw=3.2):
    """Oreille en triangle doux (chat, renard) : pointe arrondie, base cachée derrière le crâne."""
    tx, ty = x + lean, yb - h
    def shape(sc):
        ww, hh_ = w * sc, h * sc
        bx, by = x + lean * (1 - sc) * 0.5, yb - h * (1 - sc) * 0.18
        t = (bx + lean * sc, by - hh_)
        return "M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
            N(bx - ww / 2), N(by), N(t[0] - ww * 0.20), N(t[1] + hh_ * 0.30), N(t[0] - 2.6 * sc), N(t[1] + 2.4 * sc),
            N(t[0]), N(t[1] - 1.6 * sc), N(t[0] + 2.6 * sc), N(t[1] + 2.4 * sc),
            N(t[0] + ww * 0.20), N(t[1] + hh_ * 0.30), N(bx + ww / 2), N(by))
    return path(shape(1.0), fill=col, stroke=out, sw=sw) + (path(shape(0.56), fill=inner) if inner else "")

def nose_tri(x, y, s=1.0, col=INK):
    d = "M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
        N(x - 5 * s), N(y - 3 * s), N(x), N(y - 5 * s), N(x + 5 * s), N(y - 3 * s),
        N(x + 4.5 * s), N(y + 1 * s), N(x), N(y + 4 * s), N(x - 4.5 * s), N(y + 1 * s), N(x - 5 * s), N(y - 3 * s))
    return path(d, fill=col)

# ------------------------------------------------------------------ coiffes et accessoires
def skullcap(b, yl, yr=None, grow=3.0, sag=8.0, lift=4.0, n=7, front=None):
    """Calotte qui épouse le crâne (bonnet, bandana, casque, cheveux) : du bord gauche (hauteur yl) au bord
    droit (yr) par-dessus le dôme, un peu plus large que la tête (grow) pour se lire comme un objet posé dessus.
    sag > 0 : le bord avant plonge au milieu (coiffe vue de légèrement au-dessus) ; sag < 0 : frange relevée.
    Renvoie (chemin fermé, chemin du bord avant, point gauche, point droit)."""
    yr = yl if yr is None else yr
    k, wh, hh = b.k, b.wh, b.hh
    def ang(y):
        u = max(0.0, min(1.0, (hh - y) / hh))
        return math.degrees(math.asin(u ** (k / 2.0)))
    def Pd(a, sg):
        a_ = math.radians(a)
        return (sg * (wh * math.cos(a_) ** (2.0 / k) + grow), hh - hh * math.sin(a_) ** (2.0 / k) - lift * math.sin(a_))
    def side(y_end, sg):
        out = []
        if y_end > hh:
            m = max(1, int((y_end - hh) / 14))
            for i in range(m):
                y = y_end - (y_end - hh) * i / m
                out.append(((b.xl(y) - grow) if sg < 0 else (b.xr(y) + grow), y))
        a0 = ang(min(y_end, hh))
        out += [Pd(a0 + (90 - a0) * i / n, sg) for i in range(n)]
        return out
    left, right = side(yl, -1), side(yr, 1)
    pts = left + [(0.0, -lift)] + right[::-1]
    L, R = pts[0], pts[-1]
    if front:                                   # bord avant dessiné à la main (frange, visière...) : points de L vers R
        fp = [L] + list(front) + [R]
        d = spline(pts) + " " + spline_seg(fp[::-1]) + " Z"
        return d, spline(fp), L, R
    q = "Q%s %s" % (N((L[0] + R[0]) / 2), N((L[1] + R[1]) / 2 + 2 * sag))
    d = spline(pts) + " %s %s %s Z" % (q, N(L[0]), N(L[1]))
    edge = "M%s %s %s %s %s" % (N(L[0]), N(L[1]), q, N(R[0]), N(R[1]))
    return d, edge, L, R

def brim_front(cx, cy, rx, ry, rot=0.0, irx=None, iry=5.0):
    """Moitié avant d'un bord de chapeau : croissant entre l'ellipse du bord et la base de la calotte."""
    irx = rx * 0.6 if irx is None else irx
    return blob(arc_pts(cx, cy, rx, ry, 0, 180, 10, rot) + arc_pts(cx, cy, irx, iry, 180, 0, 6, rot)[1:-1])

def contact(d, dy=7.0, op=0.26, tr=None):
    """Ombre de contact d'une coiffe sur le crâne (à placer dans la couche « mid », rognée par le corps)."""
    t = "translate(0 %s)" % N(dy) + ((" " + tr) if tr else "")
    return path(d, fill=SHADOW, opacity=N(op), transform=t, filter="url(#soft3)")

def daisy(x, y, r=7.0, petal=CREAM, heart=OCRE, n=6):
    s = ""
    for i in range(n):
        a = 360.0 * i / n
        px, py = x + math.cos(math.radians(a)) * r * 0.62, y + math.sin(math.radians(a)) * r * 0.62
        s += ellipse(px, py, r * 0.52, r * 0.36, rot=a, fill=petal, stroke=INK, sw=1.4)
    return s + circle(x, y, r * 0.36, fill=heart, stroke=INK, sw=1.4)

def bow(x, y, s=1.0, col=BRICK, sw=2.6):
    out = ""
    for sg in (-1, 1):
        out += path(blob([(x + sg * 3 * s, y), (x + sg * 21 * s, y - 10 * s), (x + sg * 24 * s, y + 1 * s),
                          (x + sg * 21 * s, y + 11 * s)]), fill=col, stroke=INK, sw=sw)
    return out + rect(x - 5 * s, y - 6 * s, 10 * s, 12 * s, r=3.5 * s, fill=shade(col, 0.15), stroke=INK, sw=sw)

def nub(x, y, r=6.5, col=CREAM):
    return circle(x, y, r, fill=col, stroke=INK, sw=2.8)

def note(x, y, s=1.0, col=INK):
    return (ellipse(x, y, 5 * s, 3.8 * s, rot=-20, fill=col) + line(x + 4.3 * s, y - 1 * s, x + 4.3 * s, y - 18 * s, stroke=col, sw=2.2 * s)
            + path("M%s %s q%s %s %s %s" % (N(x + 4.3 * s), N(y - 18 * s), N(7 * s), N(2 * s), N(8 * s), N(9 * s)), stroke=col, sw=2.2 * s))

# ------------------------------------------------------------------ volume et petites formes
def vol(S, d, col, out=INK, sw=2.8, dx=5.0, dy=4.0, t=0.24, extra="", soft=True, tr=None):
    """Volume gouache d'une forme : ombre à droite et en bas (une copie claire décalée vers la lumière, rognée
    par la forme), motifs éventuels (extra) rognés eux aussi, puis le cerne."""
    cid = S.clip(d)
    lit = path(d, fill=col, transform="translate(%s %s)" % (N(-dx), N(-dy)), filter="url(#soft1)" if soft else None)
    g = path(d, fill=shade(col, t)) + group(lit + extra, clip_path="url(#%s)" % cid) + (path(d, stroke=out, sw=sw) if sw else "")
    return group(g, transform=tr) if tr else g

def ell_d(cx, cy, rx, ry, rot=0.0, n=16):
    return blob(arc_pts(cx, cy, rx, ry, 0, 360.0 * (n - 1) / n, n - 1, rot))

def mirror(pts):
    return [(-x, y) for x, y in pts]

def scallops(x0, x1, y, n, dep=6.0):
    w = (x1 - x0) / float(n)
    d = "M%s %s" % (N(x0), N(y))
    for i in range(n):
        d += " q%s %s %s 0" % (N(w / 2), N(dep * 2), N(w))
    return d

def lid(x, y, r, col, sg, inner=-3.0, outer=2.0, sw=2.6, out=INK):
    """Paupière : recouvre le haut d'un œil rond. sg = -1 œil gauche, +1 œil droit ; inner / outer = hauteur du
    bord de la paupière côté nez / côté tempe par rapport au centre (négatif = plus haut)."""
    R = r + 1.4
    xi = x - sg * math.sqrt(max(0.0, R * R - inner * inner))
    xo = x + sg * math.sqrt(max(0.0, R * R - outer * outer))
    a, b_ = ((xi, y + inner), (xo, y + outer)) if sg > 0 else ((xo, y + outer), (xi, y + inner))
    large = 1 if (inner + outer) / 2.0 > 0 else 0
    d = "M%s %s A%s %s 0 %d 1 %s %s Z" % (N(a[0]), N(a[1]), N(R), N(R), large, N(b_[0]), N(b_[1]))
    return path(d, fill=col) + line(a[0], a[1], b_[0], b_[1], stroke=out, sw=sw)

def leaf(x, y, l=18.0, w=9.0, rot=0.0, col=TEAL, sw=2.2):
    d = "M0 0 Q%s %s 0 %s Q%s %s 0 0 Z" % (N(w), N(-l * 0.5), N(-l), N(-w), N(-l * 0.5))
    return at(path(d, fill=col, stroke=INK, sw=sw) + line(0, -2, 0, -l * 0.8, stroke=shade(col, 0.35), sw=1.3), x, y, rot=rot)

def scarf(S, b, y, h=15.0, col=BRICK, sag=6.0, grow=3.0, tail=None, extra=""):
    """Écharpe / col / ceinture qui fait le tour du corps à la hauteur y. tail = (x, longueur, largeur, angle)."""
    xl_, xr_ = b.xl(y) - grow, b.xr(y) + grow
    mx = (xl_ + xr_) / 2.0
    d = "M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (
        N(xl_), N(y - h / 2), N(mx), N(y - h / 2 + 2 * sag), N(xr_), N(y - h / 2),
        N(xr_), N(y + h / 2), N(mx), N(y + h / 2 + 2 * sag), N(xl_), N(y + h / 2))
    out = ""
    if tail:
        tx, tl, tw, ta = tail
        u = (tx - xl_) / max(1.0, xr_ - xl_)
        ty = y + 4 * sag * u * (1 - u)
        td = "M%s 0 L%s %s Q0 %s %s %s L%s 0 Z" % (N(-tw / 2), N(-tw / 2 - 1), N(tl), N(tl + 5), N(tw / 2 + 1), N(tl), N(tw / 2))
        out += at(vol(S, td, col, sw=2.6, dx=3, dy=2), tx, ty, rot=ta)
    return out + vol(S, d, col, sw=2.6, dx=3, dy=3, extra=extra)

def glasses(cx, cy, gap, r=13.0, sw=2.6, col=INK, glass=WHITE, op=0.35, ry=None):
    ry = r if ry is None else ry
    s = ""
    for sg in (-1, 1):
        s += ellipse(cx + sg * gap / 2.0, cy, r, ry, fill=glass, fill_opacity=N(op), stroke=col, sw=sw)
        s += path("M%s %s q%s %s %s %s" % (N(cx + sg * gap / 2.0 - r * 0.55), N(cy - ry * 0.25), N(r * 0.2), N(-ry * 0.4), N(r * 0.55), N(-ry * 0.45)),
                  stroke=WHITE, sw=1.8, opacity=".8")
    b0 = gap / 2.0 - r
    return s + path("M%s %s Q%s %s %s %s" % (N(cx - b0), N(cy - 2), N(cx), N(cy - 6), N(cx + b0), N(cy - 2)), stroke=col, sw=sw)

def freckles(cx, cy, gap, col="#c98d6f"):
    s = ""
    for sg in (-1, 1):
        for dx_, dy_ in ((-4, 0), (1, -3), (5, 1)):
            s += circle(cx + sg * gap / 2.0 + dx_, cy + dy_, 1.25, fill=col)
    return s

def rot(content, a, px=0.0, py=0.0):
    return '<g transform="rotate(%s %s %s)">%s</g>' % (N(a), N(px), N(py), content)

def lashes(x, y, r, sg, col=INK, sw=2.0):
    return (line(x + sg * r * 0.62, y - r * 0.78, x + sg * (r * 0.62 + 4.5), y - r * 0.78 - 4, stroke=col, sw=sw)
            + line(x + sg * r * 0.98, y - r * 0.2, x + sg * (r * 0.98 + 5.5), y - r * 0.2 - 2, stroke=col, sw=sw))

def brim_hat(S, b, y, crown_h, col, band=None, bh=9.0, brim=24.0, bry=None, grow=3.0, flat=False, flare=0.0,
             extra="", brim_col=None, brim_extra="", wavy=0.0):
    """Chapeau à bord, posé sur le crâne : y = hauteur où le bord croise le front ; la calotte est un peu plus large
    que la tête à cette hauteur et l'englobe. Renvoie (dessin, chemin du bord pour l'ombre de contact)."""
    w = b._w(y, 1) + grow
    rx = w + brim
    ry = bry if bry else rx * 0.19
    iry = w * 0.17
    if wavy:
        pts = []
        for i in range(20):
            a = math.radians(18 * i)
            m = 1 + wavy * math.sin(3 * a + 0.6)
            pts.append((math.cos(a) * rx * m, y + math.sin(a) * ry * m))
        brim_d = blob(pts)
    else:
        brim_d = ell_d(0, y, rx, ry)
    if flat:
        wt = w + flare
        crown = "M%s %s L%s %s Q0 %s %s %s L%s %s A%s %s 0 0 1 %s %s Z" % (
            N(-w), N(y), N(-wt), N(y - crown_h + 5), N(y - crown_h - 7), N(wt), N(y - crown_h + 5), N(w), N(y), N(w), N(iry), N(-w), N(y))
    else:
        crown = "M%s %s C%s %s %s %s %s %s A%s %s 0 0 1 %s %s Z" % (
            N(-w), N(y), N(-w - flare), N(y - crown_h * 1.33), N(w + flare), N(y - crown_h * 1.33), N(w), N(y), N(w), N(iry), N(-w), N(y))
    ex = extra
    if band:
        ex += path("M%s %s A%s %s 0 0 0 %s %s" % (N(-w - 2), N(y - bh / 2 - 1), N(w + 2), N(iry), N(w + 2), N(y - bh / 2 - 1)),
                   stroke=band, sw=bh, stroke_linecap="butt")
    g = vol(S, brim_d, brim_col or col, sw=3, dx=4, dy=3, extra=brim_extra) + vol(S, crown, col, sw=3, dx=5, dy=4, extra=ex)
    return g, brim_d

def cast(content):
    """Ombre portée de la silhouette sur le mur, puis le dessin lui-même."""
    return group(content, filter="url(#cast)") + content

def gloss(x, y, rx, ry, rot=0.0, op=0.6):
    return ellipse(x, y, rx, ry, rot=rot, fill=WHITE, opacity=N(op))

def rr_d(x, y, w, h, r):
    """Rectangle arrondi en chemin (pour vol / clip)."""
    return "M%s %s h%s a%s %s 0 0 1 %s %s v%s a%s %s 0 0 1 %s %s h%s a%s %s 0 0 1 %s %s v%s a%s %s 0 0 1 %s %s Z" % (
        N(x + r), N(y), N(w - 2 * r), N(r), N(r), N(r), N(r), N(h - 2 * r), N(r), N(r), N(-r), N(r),
        N(-(w - 2 * r)), N(r), N(r), N(-r), N(-r), N(-(h - 2 * r)), N(r), N(r), N(r), N(-r))

def star5(x, y, r, r2=None, rot=-90.0):
    r2 = r * 0.45 if r2 is None else r2
    pts = []
    for i in range(10):
        a = math.radians(rot + i * 36)
        rr = r if i % 2 == 0 else r2
        pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
    return poly(pts)

def ring_d(cx, cy, rx, ry, irx, iry, n=16):
    """Anneau avec un vrai trou (le contour intérieur tourne dans l'autre sens)."""
    outer = arc_pts(cx, cy, rx, ry, 0, 360.0 * (n - 1) / n, n - 1)
    inner = arc_pts(cx, cy, irx, iry, 0, 360.0 * (n - 1) / n, n - 1)[::-1]
    return blob(outer) + " " + blob(inner)


# ------------------------------------------------------------ l'âme fâchée (planche du 9 déc. 2026)
def _clip_below(pts, a, b):
    """Garde la partie du polygone `pts` sous la droite (a, b) (y plus grand), avec les points de coupe."""
    def side(p):
        return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
    s0 = 1.0 if side((a[0], a[1] + 100.0)) > 0 else -1.0
    out = []
    for i in range(len(pts)):
        p, q = pts[i], pts[(i + 1) % len(pts)]
        sp, sq_ = side(p) * s0, side(q) * s0
        if sp >= 0:
            out.append(p)
        if (sp >= 0) != (sq_ >= 0):
            t = sp / (sp - sq_)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def eye_fache(x, y, sg, rx=5.2, ry=6.4, col=INK, cut=0.5, sw=3.4, brow=True):
    """Œil fâché, pour rire : le point de l'œil rogné en biais par le haut (plus bas côté nez), sous un sourcil épais
    froncé qui suit la coupe ; un petit reflet en bas garde le regard tendre. sg = -1 œil gauche, 1 œil droit."""
    xi, xo = x - sg * (rx + 1.0), x + sg * (rx + 1.0)            # côté nez, côté tempe
    yi, yo = y - ry * (0.62 - cut), y - ry * (0.62 + cut * 0.55)
    poly = _clip_below(arc_pts(x, y, rx, ry, 0, 348.75, 31), (xi, yi), (xo, yo))
    s = path("M" + " L".join(pt(p) for p in poly) + " Z", fill=col)
    s += circle(x - sg * rx * 0.05, y + ry * 0.32, rx * 0.3, fill=WHITE, opacity=".9")
    if not brow:
        return s
    lift = sw * 0.75 + 1.2
    a, b = (xi - sg * 1.2, yi - lift + 0.6), (xo + sg * 2.4, yo - lift - 1.0)
    c = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0 - 1.6)
    s += path("M%s Q%s %s" % (pt(a), pt(c), pt(b)), stroke=col, sw=sw, stroke_linecap="round")
    return s


def pout(x, y, s=1.0, col=INK, sw=2.8, lip=None):
    """La moue boudeuse : une petite bouche en accent circonflexe arrondi, la lèvre du bas avancée en dessous."""
    lip = lip or mix(BLUSH, BRICK, 0.35)
    g = ellipse(x, y + 3.4 * s, 4.4 * s, 2.5 * s, fill=lip, stroke=col, sw=sw * 0.62)
    g += path("M%s %s Q%s %s %s %s" % (N(x - 6.5 * s), N(y + 3.2 * s), N(x), N(y - 3.6 * s), N(x + 6.5 * s), N(y + 3.2 * s)),
              stroke=col, sw=sw, stroke_linecap="round")
    return g


def fache(cx, ey, gap, my, s=1.0, ms=None, col=INK, cheek=None, mouth_=True, brow=True):
    """Visage fâché complet (expression « fache ») : deux yeux fâchés sous des sourcils froncés, la moue boudeuse, et
    les joues un peu plus roses (il boude, il ne mord pas). cheek = (y, écart, échelle) pour gonfler les joues."""
    g = "".join(eye_fache(cx + sg * gap / 2.0, ey, sg, 5.2 * s, 6.4 * s, col, sw=3.4 * min(1.25, max(0.8, s)), brow=brow)
                for sg in (-1, 1))
    if cheek:
        g += cheeks(cx, cheek[0], cheek[1], cheek[2], col=mix(BLUSH, BRICK, 0.22), op=0.72)
    if mouth_:
        g += pout(cx, my, ms or s, col)
    return g


# --- agent fache3 (9 déc. 2026) : l'expression « fache » en pièces, pour les lunettes et les sourcils dessinés ---
def eye_fache_seul(x, y, sg, s=1.0, col=INK, cut=0.5):
    """L'œil fâché de eye_fache, SANS son sourcil (le sourcil se pose à part : sourcil_fache, ou celui de l'âme)."""
    rx, ry = 5.2 * s, 6.4 * s
    xi, xo = x - sg * (rx + 1.0), x + sg * (rx + 1.0)
    yi, yo = y - ry * (0.62 - cut), y - ry * (0.62 + cut * 0.55)
    poly = _clip_below(arc_pts(x, y, rx, ry, 0, 348.75, 31), (xi, yi), (xo, yo))
    g = path("M" + " L".join(pt(p) for p in poly) + " Z", fill=col)
    return g + circle(x - sg * rx * 0.05, y + ry * 0.32, rx * 0.3, fill=WHITE, opacity=".9")


def sourcil_fache(x, y, sg, s=1.0, up=0.0, col=INK, sw=None, cut=0.5):
    """Le sourcil froncé de eye_fache pour l'œil (x, y), seul, remonté de `up` (au-dessus des montures de lunettes)."""
    rx, ry = 5.2 * s, 6.4 * s
    sw = sw or 3.4 * min(1.25, max(0.8, s))
    xi, xo = x - sg * (rx + 1.0), x + sg * (rx + 1.0)
    yi, yo = y - ry * (0.62 - cut) - up, y - ry * (0.62 + cut * 0.55) - up
    lift = sw * 0.75 + 1.2
    a, b = (xi - sg * 1.2, yi - lift + 0.6), (xo + sg * 2.4, yo - lift - 1.0)
    c = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0 - 1.6)
    return path("M%s Q%s %s" % (pt(a), pt(c), pt(b)), stroke=col, sw=sw, stroke_linecap="round")


def joues_fache(cx, cy, gap, s=1.0):
    """Les joues un peu plus roses de l'âme qui boude (les mêmes que kit.fache)."""
    return cheeks(cx, cy, gap, s, col=mix(BLUSH, BRICK, 0.22), op=0.72)


# --- agent ames (11 déc. 2026) : l'œil ouvert et fier des âmes de Fierté (avant : yeux clos, on lisait « endormie ») ---
def eye_fier(x, y, sg, s=1.0, col=INK, lid=0.2, look=(0.0, 0.0), sw=None, lid_col=None):
    """Œil ouvert et fier : le point d'encre ovale des autres âmes, dont la paupière du haut, à peine baissée, coupe le
    dessus d'un trait droit qui déborde vers la tempe (l'air content de soi, pas endormi), un gros reflet sous la
    paupière et un petit en bas. lid = part de l'œil couverte (0 : rond ; 0,3 : très satisfait). sg = -1 œil gauche,
    1 œil droit ; look décale les reflets (le regard). lid_col : couleur du trait de paupière (INK par défaut)."""
    rx, ry = 5.3 * s, 6.7 * s
    yc = y - ry + 2 * ry * lid
    xi, xo = x - sg * (rx + 1.2), x + sg * (rx + 1.2)
    poly = _clip_below(arc_pts(x, y, rx, ry, 0, 348.75, 31), (xi, yc), (xo, yc))
    g = path("M" + " L".join(pt(p) for p in poly) + " Z", fill=col)
    sw = sw or 2.7 * min(1.2, max(0.8, s))
    a, b = (xi - sg * 0.4, yc + 0.4), (xo + sg * 2.4, yc - 1.0 * s)
    c = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0 - 1.4 * s)
    g += path("M%s Q%s %s" % (pt(a), pt(c), pt(b)), stroke=lid_col or col, sw=sw, stroke_linecap="round")
    g += circle(x - rx * 0.28 + look[0], yc + ry * 0.36 + 0.6 + look[1], rx * 0.36, fill=WHITE, opacity=".95")
    g += circle(x + rx * 0.36 + look[0] * 0.5, y + ry * 0.42, rx * 0.17, fill=WHITE, opacity=".85")
    return g
