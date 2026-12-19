#!/usr/bin/env python3
"""Componeert het rustige verkenningsthema (A Aeolisch, 4/4, ~54 bpm, 24 maten, naadloze loop). Geen drums.
Gebruik: python3 tools/compose_explore.py <uitvoermap>   (schrijft explore.wav)"""
import sys, numpy as np

SR = 44100
BPM = 54.0
BEAT = 60.0 / BPM
BAR = 4 * BEAT
NBARS = 24
N = int(NBARS * BAR * SR)
TAIL = int(5.0 * SR)
rng = np.random.default_rng(21)

def hz(m): return 440.0 * 2 ** ((m - 69) / 12.0)

def env(n, a, r, sustain=1.0):
    e = np.ones(n) * sustain
    na, nr = int(a * SR), int(r * SR)
    if na > 0: e[:min(na, n)] *= np.linspace(0, 1, min(na, n)) ** 1.5
    if nr > 0: e[max(n - nr, 0):] *= np.linspace(1, 0, min(nr, n)) ** 1.5
    return e

class Track:
    def __init__(self): self.L = np.zeros(N + TAIL); self.R = np.zeros(N + TAIL)
    def add(self, x, start, pan=0.0, gain=1.0):
        i = int(start * SR)
        if i >= N + TAIL: return
        x = x[: N + TAIL - i]
        l = np.cos((pan + 1) * np.pi / 4); r = np.sin((pan + 1) * np.pi / 4)
        self.L[i:i + len(x)] += x * l * gain
        self.R[i:i + len(x)] += x * r * gain

def flute(m, dur, vib=1.0):
    n = int((dur + 0.3) * SR); t = np.arange(n) / SR
    f = hz(m) * (1 + 0.0045 * vib * np.sin(2 * np.pi * 5.3 * t) * np.clip((t - 0.25) / 0.5, 0, 1))
    ph = np.cumsum(2 * np.pi * f / SR)
    s = np.sin(ph) + 0.28 * np.sin(2 * ph) + 0.11 * np.sin(3 * ph) + 0.04 * np.sin(4 * ph)
    breath = np.diff(rng.standard_normal(n + 1)) * 0.05
    s = s + breath * np.clip(1.5 - t * 6, 0.3, 1.5)
    return s * env(n, 0.07, 0.3) * 0.22

def horn(m, dur):
    n = int((dur + 0.5) * SR); t = np.arange(n) / SR
    f = hz(m) * (1 + 0.002 * np.sin(2 * np.pi * 4.6 * t))
    ph = np.cumsum(2 * np.pi * f / SR); s = np.zeros(n)
    for h in range(1, 11):
        if hz(m) * h < 3000: s += np.sin(h * ph) / h ** 1.25
    return s * env(n, 0.22, 0.5) * 0.16

def pad_voice(m, dur):
    n = int((dur + 1.6) * SR); t = np.arange(n) / SR; s = np.zeros(n)
    for cents in (-11, -5, 0, 5, 11):
        f = hz(m) * 2 ** (cents / 1200.0) * (1 + 0.0015 * np.sin(2 * np.pi * (0.2 + abs(cents) * 0.01) * t))
        ph = np.cumsum(2 * np.pi * f / SR) + rng.uniform(0, 6.28)
        for h in range(1, 14):
            if f.mean() * h < 2200: s += np.sin(h * ph) / h ** 1.1
    return s * env(n, 1.0, 1.5) * 0.028

def pluck(m, dur=2.2):
    n = int(dur * SR); t = np.arange(n) / SR; s = np.zeros(n); f = hz(m)
    for h in range(1, 9):
        s += np.sin(2 * np.pi * f * h * (1 + 0.0004 * h * h) * t) / h * np.exp(-t * (2.6 + h * 1.1))
    return s * 0.30 * (1 - np.exp(-t * 400))

def drum(deep=1.0):
    n = int(1.4 * SR); t = np.arange(n) / SR
    f = 46 + 70 * np.exp(-t * 18)
    s = np.sin(np.cumsum(2 * np.pi * f / SR)) * np.exp(-t * 4.2)
    nz = np.convolve(rng.standard_normal(n), np.ones(24) / 24, "same") * np.exp(-t * 22) * 0.5
    return (s + nz) * 0.7 * deep

def drone(m, length):
    n = int(length * SR); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * hz(m) * t) + 0.35 * np.sin(2 * np.pi * hz(m) * 2 * t) + 0.2 * np.sin(2 * np.pi * hz(m + 7) * t)
    return s * (0.85 + 0.15 * np.sin(2 * np.pi * 0.07 * t)) * env(n, 4.0, 4.0) * 0.055

CH = {  # bas, pad (A Aeolisch)
    "Am": (33, [45, 52, 57, 60]), "F": (29, [41, 48, 53, 57]), "C": (36, [48, 55, 60, 64]),
    "G": (31, [43, 50, 55, 59]), "Dm": (38, [50, 57, 62, 65]), "Em": (40, [52, 59, 64, 67]),
}
PROG = ["Am", "F", "C", "G", "Am", "F", "Dm", "Em"]
# (maat, begin in tellen, duur in tellen, midi): ijle, zangerige hoofdlijn
MEL = [(0,0,3,69),(0,3,1,72),(1,0,2,72),(1,2,2,69),(2,0,3,67),(2,3,1,64),(3,0,4,62),
       (4,0,2,64),(4,2,2,69),(5,0,3,72),(5,3,1,74),(6,0,2,72),(6,2,2,65),(7,0,4,64)]
MEL2 = [(0,0,2,76),(0,2,2,72),(1,0,3,74),(1,3,1,72),(2,0,2,67),(2,2,2,71),(3,0,4,69),
        (4,0,3,72),(4,3,1,71),(5,0,2,69),(5,2,2,67),(6,0,2,65),(6,2,2,69),(7,0,4,64)]

fl, hn, pd, hp, dr, dn = Track(), Track(), Track(), Track(), Track(), Track()
# fraseringen: 0 alleen pad+harp, 1 + fluit, 2 + hoorn, in laag (fluit octaaf hoger)
for pi in range(3):
    base = pi * 8 * BAR
    lvl = (0.7, 0.9, 0.85)[pi]
    for b, ch in enumerate(PROG):
        bass, notes = CH[ch]; t0 = base + b * BAR
        for k, m in enumerate(notes):
            pd.add(pad_voice(m, BAR * 1.05), t0, pan=-0.5 + k * 0.33, gain=lvl)
        pd.add(pad_voice(bass, BAR * 1.05), t0, gain=lvl * 1.1)
        pool = [notes[0] + 12, notes[1] + 12, notes[2] + 12, notes[3] + 12, notes[2] + 12, notes[1] + 12]
        for e in range(8):
            if (pi == 0 and e % 2 == 1) or (pi > 0 and e % 4 == 3 and b % 2 == 1): continue
            hp.add(pluck(pool[e % 6], 2.6), t0 + e * BEAT / 2, pan=-0.5 + 0.14 * e, gain=lvl * 0.75)
    if pi >= 1:
        for (bar, st, du, m) in (MEL if pi == 1 else MEL2):
            t0 = base + bar * BAR + st * BEAT
            fl.add(flute(m, du * BEAT, 1.2), t0, pan=0.1, gain=lvl)
            if pi == 2: hn.add(horn(m - 24, du * BEAT), t0, pan=-0.15, gain=0.8)
dn.add(drone(33, NBARS * BAR + 3), 0, gain=1.0)
dn.add(drone(45, NBARS * BAR + 3), 0, gain=0.7)

def fft_reverb(x, rt60=3.4, damp=5000.0):
    L = int(rt60 * SR * 1.1); t = np.arange(L) / SR
    out = []
    for ch in range(2):
        ir = rng.standard_normal(L) * np.exp(-t * 6.91 / rt60) * np.clip(t * 60, 0, 1)
        spec = np.fft.rfft(ir); fr = np.fft.rfftfreq(L, 1 / SR); spec *= np.exp(-fr / damp)
        out.append(np.fft.irfft(spec, L))
    return out

def conv(sig, ir):
    n = len(sig) + len(ir) - 1; sz = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(sig, sz) * np.fft.rfft(ir, sz), sz)[:len(sig)]

def formant(x):  # zachte "aah" voor het strijkerspad
    sp = np.fft.rfft(x); fr = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.exp(-((fr - 700) / 220) ** 2) + 0.6 * np.exp(-((fr - 1150) / 260) ** 2) + 0.25 * np.exp(-((fr - 2600) / 400) ** 2)
    return np.fft.irfft(sp * g, len(x))

irL, irR = fft_reverb(None)
def wet(tr, amount):
    return conv(tr.L, irL) * amount, conv(tr.R, irR) * amount

stems = {"fl": (fl, 1.0, 0.45), "hn": (hn, 0.9, 0.40), "pd": (pd, 1.0, 0.35), "hp": (hp, 0.9, 0.5), "dn": (dn, 1.0, 0.2)}
L = np.zeros(N + TAIL); R = np.zeros(N + TAIL)
for name, (tr, g, w) in stems.items():
    wl, wr = wet(tr, w)
    L += g * (tr.L + wl); R += g * (tr.R + wr)
# strijkerskoor-achtige laag uit het pad
cL, cR = formant(pd.L), formant(pd.R)
L += 0.55 * cL; R += 0.55 * cR
dl, drr = wet(dr, 0.25)
L += dr.L + dl; R += dr.R + drr
# naadloze loop: staart over het begin heen
L[:TAIL] += L[N:N + TAIL]; R[:TAIL] += R[N:N + TAIL]
L, R = L[:N], R[:N]
peak = max(np.abs(L).max(), np.abs(R).max())
g = 0.89 / peak
L *= g; R *= g
out = np.stack([L, R], 1)
rms = np.sqrt((out ** 2).mean())
print(f"duur {N / SR:.1f}s, piek {np.abs(out).max():.2f}, rms {20 * np.log10(rms):.1f} dBFS, loop-sprong {np.abs(out[0] - out[-1]).max():.4f}")
import soundfile as sf
sf.write(sys.argv[1] + "/explore.wav", out.astype(np.float32), SR, subtype="PCM_16")
