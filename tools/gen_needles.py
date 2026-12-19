#!/usr/bin/env python3
"""Genereert een tegelbare naaldtexture (albedo + normal) voor de procedurele dennen."""
import random, math
import numpy as np
from PIL import Image, ImageDraw

N = 512
random.seed(5)
img = Image.new("RGB", (N, N), (34, 66, 30))
d = ImageDraw.Draw(img)
for _ in range(9000):
    x, y = random.uniform(0, N), random.uniform(0, N)
    ang = math.radians(90 + random.uniform(-38, 38))
    ln = random.uniform(10, 34)
    t = random.random()
    col = (int(30 + 70 * t), int(70 + 90 * t), int(26 + 36 * t))
    if random.random() < 0.05:
        col = (int(96 + 40 * t), int(92 + 36 * t), int(44 + 20 * t))  # droge naalden
    w = random.choice([1, 1, 2])
    for dx in (-N, 0, N):
        for dy in (-N, 0, N):
            d.line([(x + dx, y + dy), (x + dx + math.cos(ang) * ln, y + dy + math.sin(ang) * ln)], fill=col, width=w)
img.save("assets/textures/needles_diff.png")
h = np.asarray(img.convert("L"), dtype=np.float32) / 255.0
gx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
nx, ny, nz = -gx * 4.0, -gy * 4.0, np.ones_like(h)
l = np.sqrt(nx * nx + ny * ny + nz * nz)
nrm = np.stack([nx / l, ny / l, nz / l], -1) * 0.5 + 0.5
Image.fromarray((nrm * 255).astype(np.uint8)).save("assets/textures/needles_nor.png")
print("ok")
