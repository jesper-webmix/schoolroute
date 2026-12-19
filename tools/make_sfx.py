#!/usr/bin/env python3
"""Synthetiseert voetstappen, springen/landen en omgevingsgeluiden (wind, vogels, krekels, water).
Gebruik: python3 tools/make_sfx.py <uitvoermap>  (schrijft .wav; daarna naar ogg met ffmpeg)"""
import sys, os, numpy as np
import soundfile as sf

SR = 44100
rng = np.random.default_rng(11)
out = sys.argv[1]
os.makedirs(out, exist_ok=True)

def save(name, x, stereo=False):
    x = np.asarray(x, dtype=np.float64)
    m = np.abs(x).max()
    if m > 0: x = x / m * 0.9
    sf.write(os.path.join(out, name + ".wav"), x.astype(np.float32), SR, subtype="PCM_16")

def bandpass(x, lo, hi):
    sp = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.exp(-(np.maximum(lo - f, 0) / (lo * 0.5 + 1)) ** 2) * np.exp(-(np.maximum(f - hi, 0) / (hi * 0.5 + 1)) ** 2)
    return np.fft.irfft(sp * g, len(x))

def lowpass(x, fc): return bandpass(x, 1, fc)

def noise(n): return rng.standard_normal(n)

def step_grass(v):
    n = int(0.32 * SR); t = np.arange(n) / SR
    s = bandpass(noise(n), 1400 + 300 * v, 5200) * np.exp(-t * 17) * (1 - np.exp(-t * 700))
    s += 0.5 * np.sin(2 * np.pi * (70 + 12 * v) * t) * np.exp(-t * 38)
    rustle = bandpass(noise(n), 3000, 8000) * np.exp(-((t - 0.07) / 0.05) ** 2) * 0.3
    return s + rustle

def step_dirt(v):
    n = int(0.30 * SR); t = np.arange(n) / SR
    s = bandpass(noise(n), 500, 3200) * np.exp(-t * 22) * (1 - np.exp(-t * 900))
    grit = np.zeros(n)
    for _ in range(18):
        i = int(rng.uniform(0.005, 0.12) * SR); grit[i:i + 60] += rng.standard_normal(min(60, n - i)) * rng.uniform(0.2, 0.8)
    s += bandpass(grit, 1500, 6500) * 0.9
    s += 0.7 * np.sin(2 * np.pi * (85 + 15 * v) * t) * np.exp(-t * 34)
    return s

def land(kind):
    n = int(0.5 * SR); t = np.arange(n) / SR
    f = 95 * np.exp(-t * 8) + 40
    s = np.sin(np.cumsum(2 * np.pi * f / SR)) * np.exp(-t * 9)
    s += bandpass(noise(n), 300 if kind == "dirt" else 900, 2500 if kind == "dirt" else 5000) * np.exp(-t * 14) * 0.8
    return s

def whoosh():
    n = int(0.45 * SR); t = np.arange(n) / SR
    x = noise(n)
    sp = np.fft.rfft(x); f = np.fft.rfftfreq(n, 1 / SR)
    sweep = 300 + 900 * (t / t[-1])
    # bewegende bandpass door kort stukje per blok
    y = np.zeros(n); blk = 2048
    for i in range(0, n - blk, blk // 2):
        c = sweep[i]; seg = bandpass(x[i:i + blk] * np.hanning(blk), c * 0.6, c * 1.8); y[i:i + blk] += seg
    return y * np.sin(np.pi * t / t[-1]) ** 1.5

for i in range(4):
    save(f"step_grass_{i+1}", step_grass(i / 3.0))
    save(f"step_dirt_{i+1}", step_dirt(i / 3.0))
save("land_grass", land("grass")); save("land_dirt", land("dirt"))
save("jump", whoosh())

# ---- periodieke lussen (FFT-ruis is periodiek, LFO's passen in de lusduur) ----
def periodic_noise(T, shape):
    n = int(T * SR); f = np.fft.rfftfreq(n, 1 / SR)
    ph = np.exp(2j * np.pi * rng.random(len(f)))
    return np.fft.irfft(shape(np.maximum(f, 1.0)) * ph, n)

def lfo(T, terms):
    n = int(T * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for k, a in terms: y += a * np.sin(2 * np.pi * k / T * t + rng.uniform(0, 6.28))
    return y

# wind (24 s)
T = 24.0
chans = []
for ch in range(2):
    w = periodic_noise(T, lambda f: (1 / f ** 0.9) * np.exp(-f / 700.0) * (1 + 1.5 * np.exp(-((f - 260) / 120) ** 2)))
    w /= np.abs(w).max()
    am = 0.55 + 0.45 * (lfo(T, [(2, 0.5), (5, 0.3), (11, 0.15)]) * 0.5 + 0.5)
    chans.append(w * am)
save("wind_loop", np.stack(chans, 1))

# water (20 s)
T = 20.0
chans = []
for ch in range(2):
    w = periodic_noise(T, lambda f: np.exp(-((np.log(f) - np.log(550)) / 1.0) ** 2) / (f ** 0.2))
    w /= np.abs(w).max()
    am = 0.6 + 0.4 * (lfo(T, [(5, 0.5), (9, 0.4), (14, 0.3)]) * 0.5 + 0.5)
    chans.append(w * am)
save("water_loop", np.stack(chans, 1))

# krekels (12 s): pulserende hoge tonen, periodiek
T = 12.0; n = int(T * SR); t = np.arange(n) / SR
chans = []
for ch in range(2):
    y = np.zeros(n)
    for fc, rate in ((4300, 29), (4700, 33), (5100, 26)):
        r = rate + ch * 1.3
        gate = (np.sin(2 * np.pi * (round(r * T) / T) * t) > 0.55) * 1.0
        gate = np.convolve(gate, np.ones(40) / 40, "same")
        slow = 0.5 + 0.5 * np.sin(2 * np.pi * (round(0.3 * T) / T) * t + rng.uniform(0, 6))
        y += np.sin(2 * np.pi * fc * t) * gate * slow * 0.35
    chans.append(y)
save("crickets_loop", np.stack(chans, 1))

# vogels (losse oproepen)
def chirp(f0, f1, dur, vib=0.0):
    n = int(dur * SR); t = np.arange(n) / SR
    f = f0 + (f1 - f0) * (t / dur) ** 0.8 + vib * np.sin(2 * np.pi * 38 * t)
    ph = np.cumsum(2 * np.pi * f / SR)
    return (np.sin(ph) + 0.3 * np.sin(2 * ph)) * np.sin(np.pi * t / dur) ** 0.7

def call(spec):
    parts = []
    for (f0, f1, d, gap, vib) in spec:
        parts.append(chirp(f0, f1, d, vib)); parts.append(np.zeros(int(gap * SR)))
    y = np.concatenate(parts)
    # lichte galm
    ir = noise(int(0.5 * SR)) * np.exp(-np.arange(int(0.5 * SR)) / SR * 9); ir[0] = 1.0
    sp = np.fft.rfft(y, len(y) + len(ir)) * np.fft.rfft(ir, len(y) + len(ir))
    return np.fft.irfft(sp, len(y) + len(ir))

BIRDS = [
    [(3200, 4200, .09, .05, 0)] * 3 + [(3600, 2600, .15, .0, 0)],
    [(2400, 3600, .12, .09, 0), (2600, 3800, .12, .09, 0), (2400, 3600, .12, .2, 0), (4200, 4400, .25, .0, 90)],
    [(5200, 3800, .07, .04, 0)] * 6,
    [(1800, 2600, .22, .1, 40), (2600, 1900, .22, .12, 40), (1800, 2800, .30, .0, 60)],
    [(3000, 3000, .05, .05, 400)] * 5 + [(3400, 4400, .18, .0, 0)],
]
for i, b in enumerate(BIRDS):
    save(f"bird_{i+1}", call(b))
print("sfx klaar")
