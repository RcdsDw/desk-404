#!/usr/bin/env python3
"""Synthese de tous les sons de Desk 404 (Python standard uniquement).
Usage : python3 tools/make_audio.py  -> ecrit audio/*.wav (mono 16 bits).
Options : --all (musiques et ambiance aussi), --voix (seulement les voix des fantomes, audio/voix_*.wav),
--cycle (seulement les grillons de la nuit et les oiseaux de l'aube, audio/grillons.wav et audio/oiseaux.wav),
--bureau (seulement les petits sons des stagiaires du bureau, audio/crew_*.wav),
--interface (seulement les sons de l'interface du 11 dec. 2026 : onglet, stylo, cran, craie, papillon, confettis,
registre_replie, registre_ouvre).
SFX en 44100 Hz ; musiques et ambiance en 22050 Hz."""
import math
import multiprocessing
import os
import random
import struct
import sys
import wave

SR = 44100
TAU = 2.0 * math.pi
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")


# ---------- outils ----------
def noise(n, rng):
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def lp(x, fc):
    a = 1.0 - math.exp(-TAU * fc / SR)
    y = 0.0
    out = []
    for v in x:
        y += a * (v - y)
        out.append(y)
    return out


def hp(x, fc):
    return [v - w for v, w in zip(x, lp(x, fc))]


def lp_glide(x, f0, f1):
    """Passe-bas d'un pole dont la coupure glisse de f0 a f1 (en echelle logarithmique) : ce qui s'eloigne s'assourdit."""
    y = 0.0
    out = []
    n = max(1, len(x) - 1)
    for i, v in enumerate(x):
        a = 1.0 - math.exp(-TAU * f0 * (f1 / f0) ** (i / n) / SR)
        y += a * (v - y)
        out.append(y)
    return out


def mix_into(dst, src, start=0.0, gain=1.0):
    s = int(start * SR)
    n = len(dst)
    for i, v in enumerate(src):
        j = s + i
        if j >= n:
            break
        dst[j] += v * gain


def tone(freq, dur, tau, gain=1.0, attack=0.01, f_end=None, harm=None):
    """Sinus (+ harmoniques) a decroissance exponentielle, glissando optionnel."""
    n = int(dur * SR)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = freq if f_end is None else freq * (f_end / freq) ** (i / n)
        ph += TAU * f / SR
        s = math.sin(ph)
        if harm:
            for k, a in harm:
                s += a * math.sin(k * ph)
        out.append(s * math.exp(-t / tau) * min(1.0, t / attack) * gain)
    return out


def burst(x, tau):
    return [v * math.exp(-i / SR / tau) for i, v in enumerate(x)]


def fade(x, fin, fout):
    n = len(x)
    a = int(fin * SR)
    b = int(fout * SR)
    for i in range(min(a, n)):
        x[i] *= 0.5 - 0.5 * math.cos(math.pi * i / a)
    for i in range(min(b, n)):
        x[n - 1 - i] *= 0.5 - 0.5 * math.cos(math.pi * i / b)
    return x


def normalize(x, peak):
    m = max(abs(v) for v in x) or 1.0
    return [v * peak / m for v in x]


def max_step(x):
    return max(abs(x[i + 1] - x[i]) for i in range(len(x) - 1))


def write_wav(name, x):
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32767)) for v in x)
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    return "%-9s %5.2fs peak %.2f step %.3f %dKB" % (
        name, len(x) / SR, max(abs(v) for v in x), max_step(x), len(data) // 1024)


RMS_STD = 0.09   # niveau RMS commun des effets (-21 dBFS) : evite les sons nettement plus forts que d'autres
PEAK_MAX = 0.45


def rms_of(x):
    return math.sqrt(sum(v * v for v in x) / len(x)) or 1e-9


def save_sfx(name, x, peak=0.5, fc=4200, fin=0.010, fout=0.03, rms=RMS_STD):
    """Passe-bas doux (3 poles), attaque lissee, niveau RMS homogene (rms), pic plafonne, saut max < 0.10.
    `peak` n'est plus qu'un plafond de pic ; `rms` fixe le volume percu (plus bas = son discret)."""
    # Douceur homogene : coupure aigue plafonnee, attaque >= 12 ms (pas de clic), fin >= 40 ms
    fc = min(fc, 2800)
    peak = min(peak, PEAK_MAX)
    fin = max(fin, 0.012)
    fout = max(fout, 0.04)
    while True:
        y = lp(lp(lp(x, fc * 1.4), fc), fc)
        y = normalize(y, 1.0)
        g = min(rms / rms_of(y), peak)
        y = fade([v * g for v in y], fin, fout)
        if max_step(y) < 0.10 or fc < 700:
            break
        fc *= 0.88
    return write_wav(name, y)


def wrap_add(x, n):
    out = x[:n]
    for i in range(len(x) - n):
        out[i] += x[n + i]
    return out


def xfade_loop(x, n):
    f = len(x) - n
    out = x[:n]
    for i in range(f):
        p = i / f
        out[i] = x[i] * math.sin(p * math.pi / 2) + x[n + i] * math.cos(p * math.pi / 2)
    return out


def reverb(x, wet=0.3):
    out = list(x)
    n = len(x)
    for d, fb in ((0.0297, 0.55), (0.0411, 0.5), (0.0537, 0.45), (0.0713, 0.4)):
        dl = int(d * SR)
        buf = [0.0] * n
        for i in range(n):
            buf[i] = x[i] + (fb * buf[i - dl] if i >= dl else 0.0)
        for i in range(n):
            out[i] += wet * 0.2 * buf[i]
    return out


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


# ---------- effets sonores (palette : squishy, croquant, doux, rond) ----------
def bl(f0, f1, gt, dur, tau, gain=1.0, attack=0.012, harm=None, vib=0.0, vibf=0.0):
    """Bloop : frequence f0 -> f1 (constante de temps gt), decroissance tau, vibrato optionnel."""
    n = int(dur * SR)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = f1 + (f0 - f1) * math.exp(-t / gt)
        if vib:
            f *= 1.0 + vib * math.sin(TAU * vibf * t)
        ph += TAU * f / SR
        sm = math.sin(ph)
        if harm:
            for k, a in harm:
                sm += a * math.sin(k * ph)
        out.append(sm * math.exp(-t / tau) * min(1.0, t / attack) * gain)
    return out


def grains(dur, count, gtau, rng, fc, skew=1.0):
    """Texture croquante : petits grains de bruit filtre, amplitudes aleatoires."""
    n = int(dur * SR)
    out = [0.0] * n
    gl = int(gtau * 7 * SR) + 8
    for _ in range(count):
        g = burst(lp(noise(gl, rng), fc), gtau)
        t = dur * 0.9 * rng.random() ** skew
        mix_into(out, g, t, rng.uniform(0.25, 1.0))
    return out


def make_stamp():
    r = random.Random(1)
    x = [0.0] * int(0.4 * SR)
    mix_into(x, bl(120, 52, 0.05, 0.35, 0.09, 1.0, 0.012, [(2, 0.3)]))
    mix_into(x, bl(340, 130, 0.03, 0.15, 0.04, 0.35, 0.012), 0.0)
    mix_into(x, burst(lp(noise(int(0.25 * SR), r), 800), 0.05), 0.0, 0.5)
    mix_into(x, grains(0.15, 10, 0.004, r, 2000), 0.02, 0.2)
    return save_sfx("stamp", x, 0.5, 2600, 0.012, rms=0.08)


def make_pneu():
    r = random.Random(2)
    n = int(0.85 * SR)
    x = [0.0] * n
    sh = hp(lp(noise(n, r), 2000), 400)
    rise = int(0.45 * SR)
    for i in range(rise + int(0.06 * SR)):
        e = math.sin(i / rise * math.pi / 2) ** 2 if i < rise else math.exp(-(i - rise) / SR / 0.02)
        x[i] += sh[i] * e * 0.4
    mix_into(x, bl(200, 520, 0.03, 0.25, 0.06, 1.0, 0.012, [(2, 0.15)]), 0.5, 0.9)
    mix_into(x, bl(300, 700, 0.025, 0.15, 0.035, 0.4, 0.012), 0.6, 1.0)
    return save_sfx("pneu", x, 0.5, 2600, rms=0.07)


def make_ting():
    x = [0.0] * int(1.1 * SR)
    for ratio, tau, g in ((1.0, 0.4, 1.0), (2.4, 0.2, 0.22), (4.1, 0.08, 0.06)):
        mix_into(x, tone(880.0 * ratio, 1.1, tau, g * (0.5 if ratio > 1 else 1.0), 0.012))
    mix_into(x, bl(300, 520, 0.02, 0.1, 0.03, 0.3), 0.0)
    return save_sfx("ting", x, 0.5, 2600, 0.012, 0.1, rms=0.085)


def make_paper():
    r = random.Random(3)
    n = int(0.55 * SR)
    g = grains(0.55, 90, 0.005, r, 2800, 1.0)
    base = lp(noise(n, r), 2200)
    mod = [abs(v) for v in lp(noise(n, r), 30)]
    m = max(mod)
    x = [(g[i] + 0.15 * base[i] * mod[i] / m) * math.sin(math.pi * i / n) ** 1.2 for i in range(n)]
    return save_sfx("paper", x, 0.45, 2200, 0.015, 0.06, rms=0.06)


def make_click():
    x = bl(260, 620, 0.015, 0.07, 0.022, 1.0, 0.01, [(2, 0.2)])
    return save_sfx("click", x, 0.3, 2600, 0.012, 0.04, rms=0.07)


def make_buy():
    r = random.Random(14)
    x = [0.0] * int(0.8 * SR)
    for k, f in enumerate((523.3, 659.3, 784.0)):
        t = 0.1 * k
        mix_into(x, bl(f * 0.85, f, 0.012, 0.2, 0.06, 0.8, 0.012, [(2, 0.2)]), t)
        mix_into(x, grains(0.06, 5, 0.003, r, 2500), t, 0.15)
    mix_into(x, bl(900, 1046.5, 0.01, 0.5, 0.2, 1.0, 0.012, [(2, 0.18), (3, 0.05)]), 0.34)
    return save_sfx("buy", x, 0.5, 2600, 0.012, 0.1)


def make_error():
    x = bl(300, 105, 0.07, 0.38, 0.14, 1.0, 0.015, [(2, 0.3)], 0.03, 9)
    mix_into(x, bl(500, 200, 0.03, 0.1, 0.03, 0.3, 0.012), 0.0)
    return save_sfx("error", x, 0.5, 2000, 0.015, 0.06, rms=0.085)


def make_fusion():
    x = [0.0] * int(1.2 * SR)
    for k, m in enumerate((57, 60, 64, 69)):
        f = midi(m)
        mix_into(x, bl(f * 0.8, f, 0.04, 1.0, 0.5, 0.8, 0.03, [(2, 0.25), (3, 0.06)]), 0.1 * k)
    return save_sfx("fusion", x, 0.5, 3800, 0.02, 0.1)


def make_reveal():
    x = bl(240, 820, 0.07, 0.32, 0.12, 1.0, 0.015, [(2, 0.12)])
    mix_into(x, bl(360, 1000, 0.05, 0.2, 0.06, 0.4, 0.012), 0.09)
    return save_sfx("reveal", x, 0.5, 2600, 0.015, 0.06, rms=0.08)


def make_piece():
    r = random.Random(5)
    x = [0.0] * int(0.16 * SR)
    mix_into(x, grains(0.14, 16, 0.004, r, 2600, 1.5), 0.0, 0.7)
    mix_into(x, bl(330, 190, 0.02, 0.14, 0.03, 0.8, 0.01), 0.0)
    return save_sfx("piece", x, 0.45, 2400, 0.012, 0.04, rms=0.08)


def make_type(name, seed, f_body, f_lever):
    r = random.Random(seed)
    x = [0.0] * int(0.085 * SR)
    mix_into(x, bl(f_body * 1.4, f_body, 0.012, 0.085, 0.022, 1.0, 0.009, [(2, 0.25)]))
    mix_into(x, burst(lp(noise(int(0.06 * SR), r), f_lever * 0.7), 0.008), 0.02, 0.25)
    return save_sfx(name, x, 0.32, 2400, 0.012, 0.04, rms=0.075)


def make_type_space():
    r = random.Random(9)
    x = [0.0] * int(0.11 * SR)
    mix_into(x, bl(150, 80, 0.025, 0.11, 0.035, 1.0, 0.01, [(2, 0.2)]))
    mix_into(x, burst(lp(noise(int(0.06 * SR), r), 900), 0.01), 0.0, 0.3)
    return save_sfx("type_space", x, 0.35, 1800, 0.012, 0.04, rms=0.075)


def make_type_return():
    r = random.Random(10)
    n = int(0.75 * SR)
    x = [0.0] * n
    sl = hp(lp(noise(int(0.3 * SR), r), 1500), 300)
    for i in range(len(sl)):
        t = i / SR
        sl[i] *= (0.6 + 0.4 * math.sin(TAU * 32 * t)) * math.sin(math.pi * i / len(sl)) ** 2
    mix_into(x, sl, 0.0, 0.4)
    for ratio, tau, g in ((1.0, 0.28, 1.0), (2.4, 0.12, 0.18)):
        mix_into(x, tone(1319 * ratio, 0.5, tau, g, 0.012), 0.27, 0.8)
    return save_sfx("type_return", x, 0.4, 2400, 0.012, 0.08, rms=0.08)


def make_whoosh():
    r = random.Random(12)
    n = int(0.35 * SR)
    sh = hp(lp(noise(n, r), 2000), 300)
    x = [sh[i] * math.sin(math.pi * i / n) ** 2 for i in range(n)]
    return save_sfx("whoosh", x, 0.3, 1800, 0.05, 0.12, rms=0.05)


def make_hover():
    x = bl(420, 640, 0.01, 0.05, 0.015, 1.0, 0.012)
    return save_sfx("hover", x, 0.1, 2000, 0.012, 0.04, rms=0.03)


def make_pick():
    x = [0.0] * int(0.55 * SR)
    mix_into(x, bl(520, 170, 0.03, 0.2, 0.05, 1.0, 0.012, [(2, 0.2)]))
    mix_into(x, tone(1568, 0.45, 0.16, 0.6, 0.012, harm=[(2.0, 0.1)]), 0.1)
    return save_sfx("pick", x, 0.5, 2600, 0.012, 0.08)


def make_grab():
    n = int(0.55 * SR)
    x = [0.0] * n
    mix_into(x, bl(170, 70, 0.03, 0.2, 0.06, 1.0, 0.012, [(2, 0.2)]))
    sp = []
    ph = 0.0
    for i in range(int(0.4 * SR)):
        t = i / SR
        ph += TAU * (240 + 70 * math.sin(TAU * 13 * t) * math.exp(-t / 0.15)) / SR
        sp.append(math.sin(ph) * math.exp(-t / 0.15) * min(1.0, t / 0.015))
    mix_into(x, sp, 0.08, 0.5)
    return save_sfx("grab", x, 0.5, 2600, 0.012, 0.06)


def _belt(name, rising, seed):
    r = random.Random(seed)
    n = int(0.6 * SR)
    fr = hp(lp(lp(noise(n, r), 380), 380), 70)   # souffle grave et doux
    x = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        p = i / n
        e = math.sin(p * math.pi / 2) ** 2 if rising else math.cos(p * math.pi / 2) ** 2
        f = (50 + 40 * p) if rising else (90 - 45 * p)
        ph += TAU * f / SR
        roll = 0.85 + 0.15 * math.sin(TAU * (6 + 4 * (p if rising else 1 - p)) * t)
        x.append((fr[i] * roll * 2.5 + math.sin(ph) * 0.3) * e)
    return save_sfx(name, x, 0.3, 700, 0.06, 0.12, rms=0.06)


def make_belt_start():
    return _belt("belt_start", True, 15)


def make_belt_stop():
    return _belt("belt_stop", False, 16)


def make_purr():
    r = random.Random(17)
    n = SR
    base = lp(hp(noise(n, r), 60), 450)
    x = []
    for i in range(n):
        t = i / SR
        m = (0.55 + 0.45 * math.sin(TAU * 25 * t)) ** 1.5
        x.append(base[i] * m + 0.3 * math.sin(TAU * 50 * t) * m)
    return save_sfx("purr", x, 0.35, 900, 0.1, 0.1, rms=0.08)


def make_egg():
    x = [0.0] * int(0.7 * SR)
    for k, (f, d) in enumerate(((659.3, 0.2), (784.0, 0.2), (1046.5, 0.35))):
        mix_into(x, bl(f * 0.8, f, 0.015, d + 0.1, 0.1 if k < 2 else 0.2, 0.9, 0.012, [(2, 0.2)]), 0.13 * k)
    return save_sfx("egg", x, 0.5, 2600, 0.012, 0.1)


def make_giggle():
    x = [0.0] * int(0.4 * SR)
    for k in range(4):
        f = 620 + 60 * (k % 2) + 20 * k
        mix_into(x, bl(f * 0.85, f, 0.02, 0.1, 0.04, 0.9 - 0.12 * k, 0.012, [(2, 0.4), (3, 0.15)], 0.02, 18), 0.085 * k)
    return save_sfx("giggle", x, 0.35, 2400, 0.012, 0.05, rms=0.08)


def make_coin():
    r = random.Random(18)
    x = [0.0] * int(0.4 * SR)
    mix_into(x, grains(0.08, 8, 0.003, r, 3000), 0.0, 0.3)
    mix_into(x, bl(800, 988, 0.01, 0.2, 0.07, 0.8, 0.01, [(2, 0.2)]), 0.0)
    mix_into(x, bl(1100, 1319, 0.01, 0.3, 0.12, 1.0, 0.01, [(2, 0.15)]), 0.09)
    return save_sfx("coin", x, 0.45, 2500, 0.012, 0.08, rms=0.085)


def make_squeak():
    n = int(0.2 * SR)
    x = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        p = i / n
        f = (560 + 380 * p ** 0.7) * (1 + 0.03 * math.sin(TAU * 30 * t))
        ph += TAU * f / SR
        x.append((math.sin(ph) + 0.3 * math.sin(2 * ph)) * math.sin(math.pi * p) ** 0.7)
    return save_sfx("squeak", x, 0.35, 2200, 0.015, 0.05, rms=0.075)


def make_plop2():
    x = [0.0] * int(0.28 * SR)
    mix_into(x, bl(160, 400, 0.02, 0.2, 0.06, 1.0, 0.012, [(2, 0.15)]))
    mix_into(x, bl(280, 620, 0.02, 0.12, 0.035, 0.4, 0.012), 0.07)
    return save_sfx("plop2", x, 0.45, 2400, 0.012, 0.05)


def make_belt_loop():
    r = random.Random(19)
    """Roulement doux et grave : souffle filtre tres bas, ondulation lente, sans aigu.
    Duree 2 s ; toutes les modulations sont des multiples de 0,5 Hz (cycles entiers) : boucle sans raccord."""
    n = int(2.0 * SR)
    f = int(0.4 * SR)
    pre = int(0.2 * SR)   # amorce jetee (transitoire des filtres)
    raw = noise(n + f + pre, r)
    for fc in (180, 180, 260):
        raw = lp(raw, fc)
    fr = hp(raw[pre:], 45)
    fr = xfade_loop(fr, n)
    x = []
    for i in range(n):
        t = i / SR
        roll = 0.8 + 0.12 * math.sin(TAU * 3.0 * t) + 0.08 * math.sin(TAU * 5.5 * t + 1.0)
        x.append(fr[i] * roll + 0.25 * math.sin(TAU * 50.0 * t) * (0.9 + 0.1 * math.sin(TAU * 1.5 * t)))
    return write_wav("belt_loop", normalize(x, 0.35))


# ---------- musique ----------
def piano(freq, dur, vel, rng, detune):
    n = int(dur * SR)
    out = []
    ph = 0.0
    vph = rng.uniform(0, TAU)
    f = freq * 2 ** ((detune + rng.uniform(-5, 5)) / 1200.0)
    amps = (1.0, 0.4, 0.15, 0.05)
    taus = (1.2, 0.7, 0.4, 0.25)
    for i in range(n):
        t = i / SR
        ph += TAU * f / SR * (1.0 + 0.002 * math.sin(TAU * 4.6 * t + vph) * min(1.0, t / 0.6))
        s = 0.0
        for k in range(4):
            s += amps[k] * math.exp(-t / taus[k]) * math.sin((k + 1) * ph)
        out.append(s * vel * min(1.0, t / 0.02))
    return out


def pad(freq, dur, rng, detune):
    """Nappe lente : sinus + un peu de triangle, deux voix legerement desaccordees."""
    n = int(dur * SR)
    out = [0.0] * n
    edge = min(1.8, dur / 2)
    for d in (-4.0, 4.0):
        f = freq * 2 ** ((detune + d) / 1200.0)
        w = TAU * f / SR
        for i in range(n):
            p = w * i
            t = i / SR
            e = min(1.0, t / edge, (dur - t) / edge)
            e = math.sin(e * math.pi / 2) ** 2
            out[i] += (math.sin(p) - math.sin(3 * p) / 9.0) * e * 0.5
    return out


PATTERNS = [
    [(0, 0), (1, 1), (2, 2), (3, 3)],
    [(0, 0), (0.5, 1), (1.5, 2), (2, 3), (3, 2)],
    [(0, 0), (1, 2), (2, 1), (3, 3)],
    [(0, 0), (1.5, 1), (2.5, 2), (3, 3)],
]

TRACKS = {
    "music1": dict(seed=21, bpm=60, bars=20, detune=-7, melody=[69, 72, 74, 76, 79, 81],
                   chords=[(45, [57, 60, 64, 71]), (41, [57, 60, 64, 72]),
                           (48, [55, 60, 64, 71]), (43, [55, 59, 62, 69])]),
    "music2": dict(seed=22, bpm=66, bars=20, detune=5, melody=[74, 76, 78, 81, 83, 86],
                   chords=[(38, [54, 57, 61, 66]), (47, [54, 57, 62, 66]),
                           (43, [55, 59, 62, 66]), (45, [52, 57, 61, 64])]),
    "music3": dict(seed=23, bpm=72, bars=24, detune=-4, melody=[72, 75, 77, 79, 82, 84],
                   chords=[(39, [55, 58, 62, 67]), (36, [55, 58, 63, 67]),
                           (44, [56, 60, 63, 67]), (46, [58, 62, 65, 68])]),
}


def make_music(name):
    cfg = TRACKS[name]
    r = random.Random(cfg["seed"])
    det = cfg["detune"]
    beat = 60.0 / cfg["bpm"]
    bar = 4 * beat
    bars = cfg["bars"]
    n = int((bars * bar + 3.5) * SR)
    x = [0.0] * n
    chords = cfg["chords"]
    mel = cfg["melody"]
    shk = hp(lp(noise(int(0.09 * SR), r), 8500), 4000)
    shk = [v * math.sin(math.pi * i / len(shk)) ** 2 for i, v in enumerate(shk)]
    for b in range(bars):
        bass, notes = chords[b % 4]
        t0 = b * bar
        last = b >= bars - 2
        mix_into(x, piano(midi(bass), bar * 0.95, 0.8, r, det), t0 + 0.02, 0.22)
        if b % 2 == 0:
            for nt in notes:
                mix_into(x, pad(midi(nt), bar * 2 + 1.2, r, det), max(t0 - 0.6, 0.0), 0.05)
        if not last:
            pat = r.choice(PATTERNS)
            for pos, idx in pat:
                if pos > 0 and r.random() < 0.18:
                    continue
                t = t0 + pos * beat + r.uniform(-0.015, 0.02)
                v = r.uniform(0.55, 0.85) * (0.7 if b == 0 else 1.0)
                mix_into(x, piano(midi(notes[idx]), 2.0, v, r, det), max(t, 0.0), 0.26)
        if b >= 4 and not last and b % 2 == 0 and r.random() < 0.8:
            tm = t0 + r.choice([0.5, 1.0, 1.5]) * beat
            for _ in range(r.randint(2, 3)):
                mix_into(x, piano(midi(r.choice(mel)), 2.4, 0.8, r, det), tm, 0.28)
                tm += r.choice([1.0, 1.5, 2.0]) * beat
        if b >= 6 and b % 8 in (6, 7) and not last and r.random() < 0.7:
            mix_into(x, tone(midi(r.choice(mel) + 12), 2.5, 1.0, 0.1, 0.01,
                             harm=[(4, 0.15), (6, 0.04)]), t0 + r.choice([1.5, 2.5]) * beat)
        if b >= 2 and not last:
            for k in range(4):
                mix_into(x, shk, t0 + (k + 0.5) * beat, 0.035 * (1.0 if k % 2 == 0 else 0.7))
    x = lp(x, 4200)
    x = reverb(x, 0.35)
    # vinyle tres bas
    hiss = hp(lp(noise(n, r), 5500), 700)
    for _ in range(int(n / SR * 5)):
        p = r.randrange(0, n - 100)
        a = r.uniform(0.2, 1.0)
        for j in range(40):
            hiss[p + j] += 12 * a * r.uniform(-1, 1) * math.exp(-j / 8.0)
    hiss = lp(hiss, 5000)
    x = [a + h * 0.006 for a, h in zip(x, hiss)]
    return write_final(name, x)


def write_final(name, x):
    # Les 3 morceaux au meme niveau RMS (-22 dBFS), pic plafonne a 0.6 ; fondu d'entree 0,25 s (pas de clic)
    x = normalize(x, 1.0)
    g = min(0.08 / rms_of(x), 0.6)
    x = fade([v * g for v in x], 0.25, 1.5)
    return write_wav(name, x)


def make_ambience():
    r = random.Random(11)
    n = int(20 * SR)
    f = int(2 * SR)
    x = [0.0] * n
    for i in range(n):
        t = i / SR
        m = 1.0 + 0.15 * math.sin(TAU * 0.1 * t)
        s = (math.sin(TAU * 100 * t) + 0.5 * math.sin(TAU * 200 * t + 1.0)
             + 0.25 * math.sin(TAU * 300 * t + 2.0) + 0.12 * math.sin(TAU * 50 * t))
        x[i] = s * m * 0.04
    hiss = xfade_loop(lp(noise(n + f, r), 1800), n)
    x = [a + b * 0.04 for a, b in zip(x, hiss)]
    tn = hp(lp(noise(int(0.08 * SR), r), 3000), 600)
    tic = fade(burst(tn, 0.006), 0.003, 0.02)   # attaque 3 ms : plus de clic sec
    for s in range(20):
        mix_into(x, tic, s + 0.5, 0.07 if s % 2 == 0 else 0.05)
        mix_into(x, tone(900 if s % 2 == 0 else 750, 0.05, 0.008, 0.015, 0.004), s + 0.5)
    # grincement de chaise tres lointain
    for t0 in (6.3, 14.1):
        m = int(0.6 * SR)
        nz = lp(noise(m, r), 60)
        c = []
        ph = 0.0
        for i in range(m):
            ph += TAU * (170 + 70 * i / m + 25 * nz[i] * 8) / SR
            c.append((math.sin(ph) + 0.4 * math.sin(2 * ph)) * math.sin(math.pi * i / m) ** 2)
        mix_into(x, lp(c, 700), t0, 0.025)
    return write_final_loop("ambience", x)


def write_final_loop(name, x):
    # Ambiance : RMS fixe (-24 dBFS) plutot que le pic (les tics dominaient le pic et rendaient le fond trop bas)
    x = normalize(x, 1.0)
    g = min(0.063 / rms_of(x), 0.6)
    return write_wav(name, [v * g for v in x])


# ---------- le cycle : grillons la nuit, oiseaux a l'aube ----------
# Deux boucles d'ambiance (22050 Hz, comme ambience.wav), sur le bus Ambience : leur volume suit le decor
# (Background.night_k, Background.dawn_k). Lointaines, filtrees, espacees : on les entend sans les ecouter.
# Raccord sans clic : chaque evenement a une enveloppe en cloche, et ce qui deborde de la fin (cris, reverberation)
# est replie sur le debut (wrap_add).
def bell(u):
    """Enveloppe en cloche sur 0..1 : nulle aux deux bouts, ni attaque seche ni coupure."""
    return math.sin(math.pi * u) ** 2


def cricket_chirp(f, pulses, rate, pdur, rng):
    """Un cri de grillon : `pulses` impulsions de sinus (frequence f, a peine glissee), `rate` impulsions par seconde."""
    step = 1.0 / rate
    m = int(pdur * SR)
    out = [0.0] * (int(pulses * step * SR) + m + 4)
    for k in range(pulses):
        s = int(k * step * SR)
        a = 0.75 + 0.25 * math.sin(math.pi * (k + 0.5) / pulses)   # le milieu du cri un peu plus fort
        ph = rng.uniform(0.0, TAU)
        for i in range(m):
            ph += TAU * f * (1.0 + 0.012 * (0.5 - i / m)) / SR
            out[s + i] += math.sin(ph) * bell(i / m) * a
    return out


def make_grillons():
    r = random.Random(404)
    dur = 9.6
    n = int(dur * SR)
    x = [0.0] * (n + int(1.5 * SR))
    # (hauteur, niveau, coupure, cris par seconde, impulsions par cri) : deux grillons pas trop loin, deux au fond
    voices = ((2750.0, 1.0, 3300.0, 1.35, 4), (3050.0, 0.65, 3100.0, 1.1, 3),
              (2550.0, 0.36, 2300.0, 1.6, 5), (2900.0, 0.28, 2100.0, 0.9, 3))
    for f, g, fc, cps, pulses in voices:
        v = [0.0] * len(x)
        t = r.uniform(0.05, 0.6)
        while t < dur - 0.05:
            if r.random() < 0.18:   # un silence de temps en temps : des trilles espacees, pas un sifflement continu
                t += r.uniform(0.8, 1.8)
                continue
            mix_into(v, cricket_chirp(f * r.uniform(0.995, 1.005), pulses, r.uniform(26.0, 32.0), 0.022, r),
                     t, g * r.uniform(0.75, 1.0))
            t += r.uniform(0.85, 1.15) / cps
        v = lp(lp(v, fc), fc * 1.2)
        x = [a + b for a, b in zip(x, v)]
    x = wrap_add(reverb(x, 0.45), n)
    return write_final_loop("grillons", x)


def bird_note(f0, f1, dur, vib=0.0, vibf=0.0, attack=0.25):
    """Une note d'oiseau : sinus glisse de f0 a f1 (en douceur), vibrato optionnel ; monte en `attack`, puis s'eteint."""
    m = int(dur * SR)
    out = []
    ph = 0.0
    for i in range(m):
        u = i / m
        f = f0 + (f1 - f0) * (0.5 - 0.5 * math.cos(math.pi * u))
        if vib:
            f *= 1.0 + vib * math.sin(TAU * vibf * i / SR)
        ph += TAU * f / SR
        if u < attack:
            env = math.sin(0.5 * math.pi * u / attack) ** 2
        else:
            env = math.cos(0.5 * math.pi * (u - attack) / (1.0 - attack)) ** 2
        out.append((math.sin(ph) + 0.12 * math.sin(2.0 * ph)) * env)
    return out


def bird_phrase(kind, rng):
    """Quelques notes d'un petit oiseau : [(decalage en s, note)]."""
    j = rng.uniform(0.97, 1.03)
    if kind == "tiu":      # trois sifflets qui descendent
        return [(0.17 * k, bird_note(3300 * j - 120 * k, 2500 * j - 120 * k, 0.11)) for k in range(3)]
    if kind == "tsip":     # deux petits « tsip » qui montent
        return [(0.21 * k, bird_note(2600 * j, 3400 * j, 0.045, attack=0.3)) for k in range(2)]
    if kind == "tui":      # « tu-i »
        return [(0.0, bird_note(2300 * j, 2450 * j, 0.12)), (0.16, bird_note(2900 * j, 3200 * j, 0.10))]
    return [(0.0, bird_note(2700 * j, 3000 * j, 0.32, vib=0.08, vibf=22.0, attack=0.15))]   # un petit trille


def make_oiseaux():
    r = random.Random(606)
    dur = 10.8
    n = int(dur * SR)
    x = [0.0] * (n + int(1.5 * SR))
    # deux oiseaux : l'un pas loin (encore dehors, derriere la vitre), l'autre au fond ; de longs silences entre eux
    birds = ((1.0, 3600.0, ((0.6, "tiu"), (4.3, "tui"), (7.9, "trille"), (8.5, "tsip"))),
             (0.5, 2500.0, ((2.2, "tsip"), (5.9, "tiu"), (9.4, "tui"))))
    for g, fc, calls in birds:
        v = [0.0] * len(x)
        for t0, kind in calls:
            for dt, note in bird_phrase(kind, r):
                mix_into(v, note, t0 + dt + r.uniform(-0.05, 0.05), g * r.uniform(0.8, 1.0))
        v = lp(lp(v, fc), fc * 1.3)
        x = [a + b for a, b in zip(x, v)]
    x = wrap_add(reverb(x, 0.5), n)
    return write_final_loop("oiseaux", x)


CYCLE_JOBS = ["grillons", "oiseaux"]


# ---------- voix des fantomes : petites syllabes sans mots ----------
# Trois registres (grande, moyenne, petite ame) x cinq voyelles, jouees au rythme de l'ecriture des bulles
# (`Audio.voice_type`), plus deux jappements doux pour le chien du dossier 102. Synthese additive : chaque
# harmonique suit l'enveloppe de trois formants ; pendant l'attaque, la bouche s'ouvre d'une « consonne » vers
# la voyelle (« wa », « me », « li », « yo », « dou »). Rien au-dessus de 3,2 kHz, fondamental dominant.
VOIX_REG = {   # registre : (hauteur Hz, duree s, echelle des formants, pente du spectre, niveau RMS vise)
    "g": (150.0, 0.105, 0.90, 1.00, 0.0593),
    "m": (225.0, 0.085, 1.00, 1.05, 0.0614),
    "p": (335.0, 0.068, 1.14, 1.10, 0.0658),
}
VOIX_VOY = {   # voyelle : (formants de depart, formants tenus, poids des formants 2 et 3, pente de la hauteur)
    "a": ((300.0, 800.0, 2300.0), (720.0, 1250.0, 2500.0), (0.50, 0.08), -0.05),
    "e": ((250.0, 1100.0, 2300.0), (430.0, 1850.0, 2550.0), (0.62, 0.12), -0.03),
    "i": ((260.0, 1650.0, 2500.0), (300.0, 2150.0, 2800.0), (0.55, 0.12), 0.03),
    "o": ((280.0, 1900.0, 2400.0), (440.0, 850.0, 2450.0), (0.45, 0.05), -0.04),
    "u": ((250.0, 1400.0, 2300.0), (320.0, 780.0, 2300.0), (0.30, 0.04), -0.02),
}


def voix_amp(fk, k, fm, w23, wide, tilt):
    """Niveau de l'harmonique k (frequence fk) : un fond grave (le corps de la voix) et trois formants."""
    env = 0.12 / (1.0 + (fk / 500.0) ** 2)
    for fj, bw, wj in zip(fm, (70.0, 95.0, 140.0), (1.0, w23[0], w23[1])):
        d = (fk - fj) / (bw * wide)
        env += wj / math.sqrt(1.0 + d * d)
    if fk > 2300.0:
        env *= 0.5 + 0.5 * math.cos(math.pi * (fk - 2300.0) / 900.0)
    return env / k ** tilt


def voix_syll(f0, dur, f_from, f_to, w23, slope, scale, tilt):
    """Une syllabe : attaque douce (20 % de la duree) ou les formants glissent vers la voyelle, puis elle s'eteint."""
    n = int(dur * SR)
    out = []
    ph = 0.0
    wide = 1.0 + f0 / 700.0
    for i in range(n):
        t = i / SR
        f = f0 * (1.0 + slope * (i / n - 0.5))
        ph += TAU * f / SR
        m = 1.0 - math.exp(-t / (0.2 * dur))
        fm = [(a + (b - a) * m) * scale for a, b in zip(f_from, f_to)]
        s = 0.0
        k = 1
        while k * f < 3200.0:
            s += voix_amp(k * f, k, fm, w23, wide, tilt) * math.sin(k * ph)
            k += 1
        att = 0.5 - 0.5 * math.cos(math.pi * min(t / (0.2 * dur), 1.0))
        dec = math.exp(-max(0.0, t - 0.3 * dur) / (0.55 * dur))
        out.append(s * att * dec)
    return out


def voix_ouaf(f_a, f_b, f_c, dur, seed):
    """Jappement doux : la hauteur monte vite (f_a -> f_b) puis retombe (f_c), la gueule s'ouvre (« ou » vers « a »)
    et se referme, un leger grain, un souffle discret a la fin (le « f »)."""
    n = int(dur * SR)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        p = i / n
        if p < 0.16:
            f = f_a + (f_b - f_a) * math.sin(0.5 * math.pi * p / 0.16)
        else:
            f = f_b + (f_c - f_b) * ((p - 0.16) / 0.84) ** 0.8
        ph += TAU * f / SR
        op = math.sin(math.pi * min(p / 0.72, 1.0)) ** 0.8
        fm = (320.0 + 360.0 * op, 800.0 + 350.0 * op, 2300.0)
        s = 0.0
        k = 1
        while k * f < 3200.0:
            s += voix_amp(k * f, k, fm, (0.5, 0.05), 1.45, 1.0) * math.sin(k * ph)
            k += 1
        grain = 1.0 - 0.18 * (0.5 + 0.5 * math.sin(TAU * 68.0 * t))
        att = 0.5 - 0.5 * math.cos(math.pi * min(t / 0.016, 1.0))
        dec = math.exp(-max(0.0, t - 0.04) / 0.05)
        out.append(s * grain * att * dec)
    nz = hp(lp(lp(noise(n, random.Random(seed)), 1700), 1700), 450)
    lvl = 0.3 * rms_of(out) / rms_of(nz)
    for i in range(n):
        out[i] += nz[i] * lvl * math.sin(math.pi * min(max((i / n - 0.3) / 0.7, 0.0), 1.0)) ** 1.5
    return out


def make_voix(job):
    if job == "voix_ouaf1":
        return save_sfx(job, voix_ouaf(250.0, 330.0, 205.0, 0.14, 31), 0.4, 2400, 0.016, 0.05, rms=0.06)
    if job == "voix_ouaf2":   # plus leger, la fin reste en l'air (« Ouaf ? »)
        return save_sfx(job, voix_ouaf(275.0, 350.0, 300.0, 0.12, 32), 0.4, 2400, 0.016, 0.05, rms=0.06)
    reg, voy = job.split("_")[1:3]
    f0, dur, scale, tilt, rms = VOIX_REG[reg]
    f_from, f_to, w23, slope = VOIX_VOY[voy]
    x = voix_syll(f0, dur, f_from, f_to, w23, slope, scale, tilt)
    return save_sfx(job, x, 0.4, 2600, 0.016, 0.045, rms=rms)


# ---------- stagiaires du bureau : peu de sons, courts, sourds et plus bas que les autres (ils sont nombreux) ----------
def make_crew_tap():
    """Le petit marteau sur le bois : un toc sourd et court."""
    r = random.Random(41)
    x = [0.0] * int(0.16 * SR)
    mix_into(x, bl(240, 125, 0.012, 0.14, 0.026, 1.0, 0.012, [(2, 0.2)]))
    mix_into(x, burst(lp(noise(int(0.05 * SR), r), 900), 0.008), 0.0, 0.35)
    return save_sfx("crew_tap", x, 0.35, 1800, 0.012, 0.05, rms=0.056)


def make_crew_set():
    """La marque est posee : un tok rond et grave, un rien de papier."""
    r = random.Random(42)
    x = [0.0] * int(0.32 * SR)
    mix_into(x, bl(150, 92, 0.03, 0.3, 0.07, 1.0, 0.012, [(2, 0.18)]))
    mix_into(x, bl(300, 205, 0.02, 0.12, 0.035, 0.3, 0.012), 0.015)
    mix_into(x, grains(0.1, 8, 0.004, r, 1600), 0.01, 0.12)
    return save_sfx("crew_set", x, 0.4, 2000, 0.012, 0.06, rms=0.063)


def make_crew_bones():
    """Ils sont contents : trois petits cliquetis d'os, en bois tendre (rien d'un xylophone aigu)."""
    r = random.Random(43)
    x = [0.0] * int(0.36 * SR)
    for k, (f, g) in enumerate(((520, 1.0), (440, 0.8), (590, 0.65))):
        mix_into(x, bl(f * 1.15, f, 0.006, 0.07, 0.018, g, 0.012, [(2.7, 0.18)]), 0.075 * k + 0.01 * r.random())
    return save_sfx("crew_bones", x, 0.3, 1800, 0.012, 0.05, rms=0.052)


def make_crew_brush():
    """Chiffon, plumeau ou balai : un frottement doux, du souffle filtre qui va et vient."""
    r = random.Random(44)
    n = int(0.5 * SR)
    sh = hp(lp(noise(n, r), 1400), 250)
    x = [sh[i] * math.sin(math.pi * i / n) ** 1.5 * (0.7 + 0.3 * math.sin(TAU * 2.0 * i / n)) for i in range(n)]
    return save_sfx("crew_brush", x, 0.3, 1600, 0.04, 0.1, rms=0.05)


def make_crew_water():
    """L'arrosoir : un filet d'eau, quelques gouttes rondes et graves sur la terre."""
    r = random.Random(45)
    n = int(0.9 * SR)
    x = [0.0] * n
    flow = hp(lp(noise(n, r), 1100), 300)
    for i in range(n):
        x[i] += flow[i] * 0.35 * math.sin(math.pi * i / n) ** 0.8
    for k in range(6):
        f = r.uniform(280, 420)
        mix_into(x, bl(f * 0.7, f, 0.01, 0.08, 0.02, r.uniform(0.4, 0.8), 0.012), 0.08 + 0.13 * k + 0.03 * r.random())
    return save_sfx("crew_water", x, 0.35, 1800, 0.03, 0.12, rms=0.05)


# ---------- interface : papier, carton, bois, stylo et craie (11 dec. 2026) ----------
# Un geste, un son, partout : l'onglet, le lot d'achat entoure au stylo, le cran des curseurs de volume, la colonne
# du registre qui se replie et revient, la craie du tableau de la Bourse, le papillon de nuit, les confettis d'une
# curiosite trouvee. Courts, sourds, plus bas que les sons du jeu (on les entend souvent) ; Audio varie leur hauteur.
def make_onglet():
    """L'onglet : un intercalaire de carton bascule du doigt, un « tlac » de papier fort, court et sourd."""
    r = random.Random(61)
    x = [0.0] * int(0.13 * SR)
    mix_into(x, burst(hp(lp(noise(int(0.05 * SR), r), 2600), 700), 0.010), 0.008, 1.6)   # le carton qui claque
    mix_into(x, bl(340, 230, 0.006, 0.07, 0.016, 0.45, 0.008, [(2, 0.2)]), 0.009)      # son corps, sourd et bref
    mix_into(x, burst(hp(lp(noise(int(0.03 * SR), r), 2000), 600), 0.006), 0.042, 0.55)  # il retombe contre les autres
    return save_sfx("onglet", x, 0.35, 2600, 0.012, 0.045, rms=0.05)


def make_stylo():
    """Le lot d'achat choisi s'entoure au stylo (Papier.lot_k_for, 0,4 s) : la bille tourne sur le papier, lente au
    depart et a l'arrivee comme une main, le grain du papier la fait a peine accrocher."""
    r = random.Random(62)
    n = int(0.36 * SR)
    fr = hp(lp(noise(n, r), 2600), 900)        # la bille qui frotte
    body = lp(lp(noise(n, r), 240), 240)        # la feuille sur le bureau, dessous
    jit = lp(noise(n, r), 80)                   # le grain du papier : jamais un frottement regulier
    m = max(abs(v) for v in jit) or 1.0
    x = []
    for i in range(n):
        u = i / n
        v = 6.0 * u * (1.0 - u)                 # vitesse de la main (derivee d'un lissage) : nulle aux deux bouts
        x.append((fr[i] + 2.2 * body[i]) * v * (0.72 + 0.28 * jit[i] / m))
    return save_sfx("stylo", x, 0.3, 2800, 0.02, 0.07, rms=0.038)


def make_cran():
    """Le cran d'un curseur de volume : un « tic » de bois minuscule ; Audio monte sa hauteur avec la valeur."""
    r = random.Random(63)
    x = [0.0] * int(0.065 * SR)
    mix_into(x, bl(1050, 720, 0.004, 0.05, 0.010, 1.0, 0.004, [(2.3, 0.15)]), 0.006)
    mix_into(x, burst(hp(lp(noise(int(0.02 * SR), r), 2400), 800), 0.003), 0.006, 0.4)
    return save_sfx("cran", x, 0.3, 2800, 0.012, 0.04, rms=0.042)


def make_craie():
    """On appelle une ame au tableau de la Bourse : la craie tape l'ardoise (un « toc » mat) et crisse a peine."""
    r = random.Random(64)
    x = [0.0] * int(0.2 * SR)
    mix_into(x, bl(430, 300, 0.006, 0.12, 0.028, 1.0, 0.006, [(2.6, 0.2), (4.1, 0.06)]), 0.005)   # l'ardoise
    scr = hp(lp(noise(int(0.09 * SR), r), 2600), 1200)   # la craie qui accroche
    for i in range(len(scr)):
        t = i / SR
        scr[i] *= math.sin(math.pi * t / 0.09) * (0.6 + 0.4 * math.sin(TAU * 55.0 * t))
    mix_into(x, scr, 0.014, 0.4)
    mix_into(x, grains(0.07, 10, 0.002, r, 2600), 0.012, 0.25)
    return save_sfx("craie", x, 0.35, 2800, 0.012, 0.05, rms=0.05)


def make_papillon():
    """Le papillon de nuit qu'on attrape, ou qui s'envole par la fenetre : quelques battements d'ailes, un souffle."""
    r = random.Random(65)
    n = int(0.34 * SR)
    air = hp(lp(lp(noise(n, r), 900), 900), 140)
    x = []
    for i in range(n):
        t = i / SR
        flap = max(0.0, math.sin(TAU * 13.0 * t + 0.3)) ** 2   # treize battements par seconde
        x.append(air[i] * flap * math.sin(math.pi * i / n) ** 0.8)
    return save_sfx("papillon", x, 0.3, 1400, 0.02, 0.08, rms=0.036)


def make_confettis():
    """Une curiosite trouvee : un « pff » de papier (le cornet de confettis), puis les petits bouts qui retombent."""
    r = random.Random(66)
    dur = 0.85
    x = [0.0] * int(dur * SR)
    puff = hp(lp(noise(int(0.07 * SR), r), 1600), 200)
    for i in range(len(puff)):
        puff[i] *= math.sin(math.pi * i / len(puff)) ** 1.5
    mix_into(x, puff, 0.0, 0.9)
    mix_into(x, bl(180, 110, 0.01, 0.08, 0.025, 0.5, 0.012), 0.004)   # le petit coup sourd du cornet
    for _ in range(34):   # les confettis retombent : des grains de papier, de plus en plus rares
        t = 0.06 + 0.7 * r.random() ** 1.6
        g = burst(hp(lp(noise(int(0.012 * SR), r), 2600), 700), 0.0025)
        mix_into(x, g, t, r.uniform(0.12, 0.4) * (1.0 - 0.6 * t / dur))
    return save_sfx("confettis", x, 0.3, 2800, 0.012, 0.12, rms=0.04)


def _registre(name, opening, seed):
    """La colonne du registre glisse hors de l'ecran (replie) ou revient (ouvre) : une feuille cartonnee qu'on fait
    glisser sur le bureau. Elle part d'une poussee et s'eloigne en s'assourdissant ; elle revient en se rapprochant,
    puis se pose (un « tok » de carton, deux grains de papier)."""
    r = random.Random(seed)
    sl = int(0.34 * SR)
    fr = hp(noise(sl, r), 160)
    fr = lp_glide(lp_glide(fr, 650, 2100), 650, 2100) if opening else lp_glide(lp_glide(fr, 2100, 600), 2100, 600)
    n = int((0.46 if opening else 0.4) * SR)
    x = [0.0] * n
    for i in range(sl):
        u = i / sl
        if opening:   # elle arrive en freinant : le frottement monte, puis tombe d'un coup quand elle se pose
            e = math.sin(0.5 * math.pi * min(1.0, u / 0.75)) ** 2 * (1.0 if u < 0.8 else math.cos(0.5 * math.pi * (u - 0.8) / 0.2))
        else:         # poussee franche, puis elle file et s'eloigne (et s'eteint sans coupure)
            e = math.sin(0.5 * math.pi * min(1.0, u / 0.08)) * math.exp(-max(0.0, u - 0.08) / 0.32)
            e *= math.sin(0.5 * math.pi * min(1.0, (1.0 - u) / 0.15))
        x[i] += fr[i] * e
    if opening:
        mix_into(x, bl(170, 110, 0.015, 0.1, 0.028, 0.55, 0.012, [(2, 0.25)]), 0.27)   # elle se pose : un « tok » mat
        mix_into(x, burst(lp(noise(int(0.06 * SR), r), 420), 0.018), 0.27, 1.1)        # le carton, pas une cloche
        mix_into(x, grains(0.08, 6, 0.003, r, 1800), 0.275, 0.18)
    else:
        mix_into(x, grains(0.05, 5, 0.003, r, 1800), 0.0, 0.2)   # le doigt prend la languette
    return save_sfx(name, x, 0.35, 2400, 0.015, 0.08, rms=0.05)


def make_registre_replie():
    return _registre("registre_replie", False, 67)


def make_registre_ouvre():
    return _registre("registre_ouvre", True, 68)


SFX_JOBS = ["stamp", "pneu", "ting", "paper", "click", "buy", "error", "fusion", "reveal",
            "piece", "type_space", "type_return", "whoosh", "hover", "type1", "type2", "type3",
            "pick", "grab", "belt_start", "belt_stop", "purr", "egg", "giggle", "coin", "squeak",
            "plop2"]
CREW_JOBS = ["crew_tap", "crew_set", "crew_bones", "crew_brush", "crew_water"]
UI_JOBS = ["onglet", "stylo", "cran", "craie", "papillon", "confettis", "registre_replie", "registre_ouvre"]
VOIX_JOBS = ["voix_%s_%s" % (reg, voy) for reg in VOIX_REG for voy in VOIX_VOY] + ["voix_ouaf1", "voix_ouaf2"]


def run_job(job):
    global SR
    if job.startswith("music"):
        SR = 22050
        return make_music(job)
    if job == "ambience":
        SR = 22050
        return make_ambience()
    if job == "belt_loop":
        SR = 22050
        return make_belt_loop()
    if job in CYCLE_JOBS:
        SR = 22050
        return globals()["make_" + job]()
    SR = 44100
    if job.startswith("type") and job[-1].isdigit():
        k = int(job[-1])
        return make_type(job, 30 + k, (170, 210, 250)[k - 1], (1500, 1800, 2100)[k - 1])
    if job.startswith("voix_"):
        return make_voix(job)
    return globals()["make_" + job]()


if __name__ == "__main__":
    jobs = SFX_JOBS + CREW_JOBS + UI_JOBS + VOIX_JOBS + ["belt_loop"]
    if "--all" in sys.argv:
        jobs = ["music1", "music2", "music3", "ambience"] + CYCLE_JOBS + jobs
    if "--voix" in sys.argv:   # seulement les voix des fantomes (les autres fichiers ne sont pas reecrits)
        jobs = VOIX_JOBS
    if "--cycle" in sys.argv:  # seulement les grillons et les oiseaux (les autres fichiers ne sont pas reecrits)
        jobs = CYCLE_JOBS
    if "--bureau" in sys.argv:  # seulement les sons des stagiaires du bureau (les autres fichiers ne sont pas reecrits)
        jobs = CREW_JOBS
    if "--interface" in sys.argv:  # seulement les sons de l'interface (les autres fichiers ne sont pas reecrits)
        jobs = UI_JOBS
    with multiprocessing.Pool(6) as pool:
        for line in pool.imap_unordered(run_job, jobs):
            print(line, flush=True)
