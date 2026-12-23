#!/usr/bin/env python3
"""Turn the flat grey "Tree_dark" picture into the dark, moonlit wallpaper of this theme.
usage: make-night.py in.png out.png      needs: python-numpy, python-pillow"""
import sys
import numpy as np
from PIL import Image

def blur(a, s):
    """Gaussian blur along both axes, mirrored at the edges."""
    r = min(int(4 * s + .5) | 1, min(a.shape) - 1)
    k = np.exp(-np.arange(-r, r + 1) ** 2 / (2 * s * s)); k = (k / k.sum()).astype(np.float32)
    for _ in range(2):
        p = np.pad(a, ((0, 0), (r, r)), "reflect"); n = p.shape[1] + 2 * r
        a = np.fft.irfft(np.fft.rfft(p, n) * np.fft.rfft(k, n), n)[:, 2 * r:2 * r + a.shape[1]].astype(np.float32).T
    return a

def step(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

I = np.asarray(Image.open(sys.argv[1]).convert("L"), np.float32) / 255
H, W = I.shape
if (W, H) != (1920, 1080):
    sys.exit(f"expected a 1920x1080 picture, got {W}x{H}")
L = I ** 2.2
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
HZ = 934; mx, my, mr = 1335., 906., 54.                       # horizon; the moon
d = np.hypot(x - mx, y - my); up = (y < HZ).astype(np.float32)
row = L[:, 900].copy(); row[HZ:] = row[HZ - 2]; k = np.hanning(23)
row = np.convolve(np.pad(row, 11, "edge"), k / k.sum(), "valid")[:, None].astype(np.float32)
R = L / row                                                   # every shape relative to the old sky, so edges stay clean
R = np.where(np.abs(R - 1) < .045, 1, R)
# new sky: near black above, a low haze at the horizon, light spreading from the moon
sky = .0026 + .0115 * step(y, 300, HZ) ** 1.7 + .052 * np.exp(-d / 100) + .026 * np.exp(-d / 300)
near = np.exp(-d / 420)                                       # how much moonlight reaches a thing
tree = step(x, 1195, 1235) * step(y, 415, 435)
lum = np.clip(R - 1.04, 0, None)
petal = lum * tree * (d > mr + 6)
above = sky * np.minimum(R, 1) ** 1.15 + petal * (.020 + .36 * near ** 1.25) + lum * (1 - tree) * (.016 + .05 * near)
# water and hills
below = L / row[HZ - 2] * sky[HZ - 1][None, :] * (1 - .45 * step(y, HZ, HZ + 75))
path = np.exp(-((x - mx) / (46 + .9 * np.clip(y - HZ, 0, None))) ** 2)
water = (y >= HZ) * step(L, .055, .10) * (1 - tree * step(x, 1640, 1700))
below = below + water * path * (.030 + .42 * step(I, .60, .85)) * (1 - .6 * step(y, HZ, HZ + 110))
out = above * up + below * (1 - up)
# the moon itself: soft shading, slightly dimmer to one side
disc = (1 - step(d, mr - 1.5, mr + .5)) * up; rng = np.random.default_rng(4); m = np.zeros((H, W), np.float32)
for s, a in ((16, 1.), (8, .5), (4, .25)):
    n = blur(rng.standard_normal((H, W)).astype(np.float32), s); m += a * n / n.std()
moon = .37 * (1 - .34 * (d / mr) ** 2) * (1 - .36 * step(m, -.3, 1.7)); out = out * (1 - disc) + moon * disc
t = step(out, .0, .35)[..., None]
C = (out[..., None] * ((1 - t) * np.array([.78, .86, 1.26]) + t * np.array([.97, .985, 1.05]))).astype(np.float32)
src = (out * step(out, .035, .17)).astype(np.float32)
for s, k, c in ((5, .34, (.95, .97, 1.05)), (18, .50, (.86, .90, 1.14)), (60, .78, (.74, .80, 1.24)), (150, .85, (.68, .74, 1.28))):
    C = C + blur(src, s)[..., None] * k * np.array(c)         # bloom
v = np.hypot((x - 1200) / 1500, (y - 760) / 1000); C *= (1 - .45 * step(v, .45, 1.15))[..., None]
C = np.clip((1 - np.exp(-C * 1.35)) / (1 - np.exp(-1.35)), 0, 1) ** (1 / 2.2)
C += (rng.random(C.shape[:2]) - rng.random(C.shape[:2]))[..., None] / 255   # fine noise, so the dark sky has no bands
Image.fromarray((np.clip(C, 0, 1) * 255 + .5).astype(np.uint8), "RGB").save(sys.argv[2])
