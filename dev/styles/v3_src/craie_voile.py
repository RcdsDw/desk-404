# -*- coding: utf-8 -*-
"""Desk 404 · le voile de craie du tableau de la Bourse (`BoardLettres`) : la trace que laisse le coup de chiffon quand
une valeur est effacée, avant qu'elle pâlisse. Même main que l'ardoise (`d12v2_props.lettres_tableau`, ses « traces de
craie à peine visibles ») : des traits de craie #f3eee2 larges et très légers, rendus par librsvg au double de la taille
du jeu ; ici plus serrés, adoucis, et piqués d'un grain de craie à graine fixe (sur l'opacité seulement).
Sortie : art/bourse/voile.png (72 × 18 px du jeu, bords fondus : on peut n'en poser qu'un morceau).

    python3 craie_voile.py
"""
import os, random
from PIL import Image, ImageChops, ImageFilter
from kit import *
import export_decor as ed

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(REPO, "art", "bourse", "voile.png")
K = ed.K
W, H = 72, 18
CHALK = "#f3eee2"


def voile(S):
    rnd = random.Random(8710)
    g = ""
    # le passage du chiffon : quelques traînées larges, de gauche à droite, de longueurs inégales, qui se recouvrent à
    # peine (le voile n'est pas un rectangle : il a des bords en dents et des creux)
    for k_ in range(5):
        y = 4.0 + k_ * 2.6 + rnd.uniform(-0.6, 0.6)
        x0 = 6.0 + rnd.uniform(0.0, 9.0)
        ln = W - 12.0 - (x0 - 6.0) - rnd.uniform(0.0, 9.0)
        g += path("M%s %s q%s %s %s %s" % (N(x0), N(y), N(ln * 0.5), N(rnd.uniform(-2.2, 1.6)), N(ln), N(rnd.uniform(-1.0, 1.0))),
                  stroke=CHALK, sw=rnd.uniform(2.6, 4.2), opacity="%.3f" % rnd.uniform(0.13, 0.24), **{"stroke-linecap": "round"})
    # quelques fils plus nets : la poussière que le chiffon étire
    for k_ in range(7):
        y = 3.0 + rnd.uniform(0.0, 12.0)
        x0 = 6.0 + rnd.uniform(0.0, 30.0)
        ln = rnd.uniform(12.0, 30.0)
        g += path("M%s %s q%s %s %s %s" % (N(x0), N(y), N(ln * 0.5), N(rnd.uniform(-0.8, 0.8)), N(ln), N(rnd.uniform(-0.5, 0.5))),
                  stroke=CHALK, sw=rnd.uniform(0.6, 1.0), opacity="%.3f" % rnd.uniform(0.20, 0.34), **{"stroke-linecap": "round"})
    return g


def export():
    im = ed.draw(voile, W, H)
    rgb, a = im.convert("RGB"), im.getchannel("A")
    a = a.filter(ImageFilter.GaussianBlur(0.55 * K))
    # grain de craie : un bruit par pixel du jeu, adouci, qui troue un peu le voile ; et de grandes nuances (des creux)
    rnd = random.Random(8711)
    fw, fh = im.size[0] // K, im.size[1] // K
    nz = Image.frombytes("L", (fw, fh), rnd.randbytes(fw * fh)).point(lambda v: 150 + v * 105 // 255)
    nz = nz.resize(im.size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.35 * K))
    a = ImageChops.multiply(a, nz)
    cw, ch = fw // 6 + 2, fh // 4 + 2
    cl = Image.frombytes("L", (cw, ch), rnd.randbytes(cw * ch)).point(lambda v: 95 + v * 160 // 255)
    cl = cl.resize(im.size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.5 * K))
    a = ImageChops.multiply(a, cl)
    # bords fondus (gauche, droite, haut, bas)
    fade = Image.new("L", im.size, 255)
    px = fade.load()
    mx, my = 7 * K, 3 * K
    for y in range(im.size[1]):
        ky = min(1.0, min(y + 1, im.size[1] - y) / float(my))
        for x in range(im.size[0]):
            kx = min(1.0, min(x + 1, im.size[0] - x) / float(mx))
            px[x, y] = int(255 * kx * ky)
    a = ImageChops.multiply(a, fade)
    flat = Image.new("RGB", im.size, hex2rgb(CHALK))
    out = Image.merge("RGBA", (*flat.split(), a))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT, optimize=True)
    print(OUT.replace(REPO + os.sep, ""), out.size, "opacité max", a.getextrema()[1])


if __name__ == "__main__":
    export()
