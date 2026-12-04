#!/usr/bin/env python3
"""Synthese de tous les sons de Desk 404 (Python standard uniquement).
Usage : python3 tools/make_audio.py  -> ecrit audio/*.wav (mono 16 bits).
SFX en 44100 Hz ; musiques et ambiance en 22050 Hz."""
import math
import multiprocessing
import os
import random
import struct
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


def save_sfx(name, x, peak=0.5, fc=4200, fin=0.010, fout=0.03):
    """Passe-bas doux (deux poles), attaque lissee, pic limite, saut max < 0.12."""
    while True:
        y = lp(lp(x, fc), fc)
        y = fade(normalize(y, peak), fin, fout)
        if max_step(y) < 0.11 or fc < 700:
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


# ---------- effets sonores ----------
def make_stamp():
    r = random.Random(1)
    n = int(0.38 * SR)
    x = [0.0] * n
    mix_into(x, tone(90, 0.32, 0.075, 1.0, 0.012, f_end=46))
    c = hp(lp(noise(n, r), 2200), 300)
    mix_into(x, burst(c[:int(0.1 * SR)], 0.015), 0.004, 0.4)
    p = lp(noise(n, r), 900)
    mix_into(x, burst(p[:int(0.22 * SR)], 0.06), 0.0, 0.5)
    return save_sfx("stamp", x, 0.5, 3200)


def make_pneu():
    r = random.Random(2)
    n = int(0.85 * SR)
    x = [0.0] * n
    sh = hp(lp(noise(n, r), 2400), 450)
    rise = int(0.45 * SR)
    for i in range(rise + int(0.06 * SR)):
        e = math.sin(i / rise * math.pi / 2) ** 2 if i < rise else math.exp(-(i - rise) / SR / 0.02)
        x[i] += sh[i] * e * 0.5
    mix_into(x, tone(400, 0.3, 0.07, 1.0, 0.012, f_end=170, harm=[(2, 0.15)]), 0.5, 0.8)
    return save_sfx("pneu", x, 0.5, 3500)


def make_ting():
    f = 1175.0
    x = [0.0] * int(1.1 * SR)
    for ratio, tau, g in ((1.0, 0.35, 1.0), (2.76, 0.18, 0.3), (5.4, 0.08, 0.08)):
        mix_into(x, tone(f * ratio, 1.1, tau, g, 0.01))
    return save_sfx("ting", x, 0.5, 5000, 0.012, 0.08)


def make_paper():
    r = random.Random(3)
    n = int(0.6 * SR)
    base = hp(lp(noise(n, r), 4500), 1200)
    mod = [abs(v) for v in lp(noise(n, r), 40)]
    m = max(mod)
    x = [base[i] * (mod[i] / m) ** 1.5 * math.sin(math.pi * i / n) ** 1.5 for i in range(n)]
    return save_sfx("paper", x, 0.45, 3800, 0.015, 0.06)


def make_click():
    r = random.Random(4)
    n = int(0.07 * SR)
    x = [0.0] * n
    mix_into(x, burst(lp(noise(n, r), 3000), 0.008), 0, 0.4)
    mix_into(x, tone(1300, 0.07, 0.014, 0.6, 0.008))
    return save_sfx("click", x, 0.3, 3800, 0.008, 0.02)


def make_buy():
    x = [0.0] * int(0.55 * SR)
    h = [(2, 0.2), (3, 0.05)]
    mix_into(x, tone(659.3, 0.4, 0.14, 0.8, 0.012, harm=h), 0.0)
    mix_into(x, tone(880.0, 0.45, 0.17, 1.0, 0.012, harm=h), 0.13)
    return save_sfx("buy", x, 0.45, 4500, 0.012, 0.08)


def make_error():
    x = tone(300, 0.38, 0.1, 1.0, 0.015, f_end=185, harm=[(2, 0.25), (3, 0.1)])
    return save_sfx("error", x, 0.45, 2500, 0.015, 0.06)


def make_fusion():
    x = [0.0] * int(1.2 * SR)
    for k, m in enumerate((57, 60, 64, 69)):
        mix_into(x, tone(midi(m), 1.1, 0.5, 0.8, 0.03, harm=[(2, 0.25), (3, 0.08)]), 0.1 * k)
    return save_sfx("fusion", x, 0.5, 4500, 0.02, 0.1)


def make_reveal():
    x = tone(380, 0.3, 0.12, 1.0, 0.015, f_end=950, harm=[(2, 0.12)])
    return save_sfx("reveal", x, 0.45, 4000, 0.015, 0.06)


def make_piece():
    r = random.Random(5)
    n = int(0.16 * SR)
    x = [0.0] * n
    mix_into(x, tone(680, 0.16, 0.022, 1.0, 0.01, f_end=540))
    mix_into(x, tone(1100, 0.1, 0.014, 0.25, 0.01))
    mix_into(x, burst(lp(noise(n, r), 2200), 0.008), 0, 0.3)
    return save_sfx("piece", x, 0.45, 3500, 0.01, 0.04)


def make_type(name, seed, f_body, f_lever):
    r = random.Random(seed)
    n = int(0.085 * SR)
    x = [0.0] * n
    mix_into(x, tone(f_body, 0.085, 0.014, 1.0, 0.008, f_end=f_body * 0.7))
    c = hp(lp(noise(n, r), 2400), 400)
    mix_into(x, burst(c, 0.007), 0.0, 0.35)
    lv = hp(lp(noise(n, r), 1800), 900)
    mix_into(x, burst(lv[:int(0.05 * SR)], 0.01), 0.028, 0.35)
    mix_into(x, tone(f_lever, 0.05, 0.01, 0.15, 0.008), 0.028)
    return save_sfx(name, x, 0.32, 3500, 0.008, 0.03)


def make_type_space():
    r = random.Random(9)
    n = int(0.11 * SR)
    x = [0.0] * n
    mix_into(x, tone(120, 0.11, 0.03, 1.0, 0.01, f_end=75))
    mix_into(x, burst(lp(noise(n, r), 1200), 0.012), 0.0, 0.5)
    return save_sfx("type_space", x, 0.35, 2200, 0.01, 0.04)


def make_type_return():
    r = random.Random(10)
    n = int(0.75 * SR)
    x = [0.0] * n
    sl = hp(lp(noise(int(0.3 * SR), r), 1800), 400)
    for i in range(len(sl)):
        t = i / SR
        sl[i] *= (0.6 + 0.4 * math.sin(TAU * 38 * t)) * math.sin(math.pi * i / len(sl)) ** 2
    mix_into(x, sl, 0.0, 0.5)
    for ratio, tau, g in ((1.0, 0.25, 1.0), (2.76, 0.12, 0.25)):
        mix_into(x, tone(1568 * ratio, 0.5, tau, g, 0.01), 0.27, 0.8)
    return save_sfx("type_return", x, 0.4, 4500, 0.012, 0.08)


def make_whoosh():
    r = random.Random(12)
    n = int(0.35 * SR)
    sh = hp(lp(noise(n, r), 2200), 300)
    x = [sh[i] * math.sin(math.pi * i / n) ** 2 for i in range(n)]
    return save_sfx("whoosh", x, 0.3, 2500, 0.05, 0.12)


def make_hover():
    r = random.Random(13)
    n = int(0.04 * SR)
    x = [0.0] * n
    mix_into(x, tone(1500, 0.04, 0.008, 1.0, 0.008))
    mix_into(x, burst(lp(noise(n, r), 3000), 0.004), 0, 0.2)
    return save_sfx("hover", x, 0.12, 3500, 0.008, 0.015)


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
    x = fade(normalize(x, 0.5), 0.05, 1.5)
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
    tic = burst(tn, 0.006)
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
    return write_wav(name, normalize(x, 0.3))


SFX_JOBS = ["stamp", "pneu", "ting", "paper", "click", "buy", "error", "fusion", "reveal",
            "piece", "type_space", "type_return", "whoosh", "hover", "type1", "type2", "type3"]


def run_job(job):
    global SR
    if job.startswith("music"):
        SR = 22050
        return make_music(job)
    if job == "ambience":
        SR = 22050
        return make_ambience()
    SR = 44100
    if job.startswith("type") and job[-1].isdigit():
        k = int(job[-1])
        return make_type(job, 30 + k, (170, 210, 250)[k - 1], (1500, 1800, 2100)[k - 1])
    return globals()["make_" + job]()


if __name__ == "__main__":
    jobs = ["music1", "music2", "music3", "ambience"] + SFX_JOBS
    with multiprocessing.Pool(6) as pool:
        for line in pool.imap_unordered(run_job, jobs):
            print(line, flush=True)
