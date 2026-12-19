#!/usr/bin/env python3
"""Genereert een tegelbare bladtextuur voor struiken."""
import random, math
from PIL import Image, ImageDraw

N = 512
random.seed(11)
img = Image.new("RGB", (N, N), (14, 36, 12))
d = ImageDraw.Draw(img)
for _ in range(2600):
    x, y = random.uniform(0, N), random.uniform(0, N)
    a = random.uniform(0, math.pi)
    l, w = random.uniform(14, 28), random.uniform(5, 10)
    t = random.random()
    col = (int(26 + 60 * t), int(66 + 90 * t), int(22 + 34 * t))
    if random.random() < 0.04:
        col = (int(120 + 60 * t), int(80 + 30 * t), int(24))
    pts = []
    for k in range(10):
        s = k / 9
        pts.append((s * l, math.sin(s * math.pi) * w / 2))
    pts += [(p[0], -p[1]) for p in reversed(pts)]
    c, s_ = math.cos(a), math.sin(a)
    poly = [(x + px * c - py * s_, y + px * s_ + py * c) for px, py in pts]
    for dx in (-N, 0, N):
        for dy in (-N, 0, N):
            d.polygon([(px + dx, py + dy) for px, py in poly], fill=col)
img.save("assets/textures/leaves_diff.png")
print("ok")
