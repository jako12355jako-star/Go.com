#!/usr/bin/env python3
"""Dust Valley Royale asset pack: resize generated images, build procedural
road/water textures and particle sprites with PIL/numpy (tileable where needed)."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import os

BASE = os.path.expanduser("~/workspace/battle-royale/assets")
rng = np.random.default_rng(42)

def tileable_noise(size, octaves=(4, 8, 16, 32), weights=(0.5, 0.25, 0.15, 0.10)):
    """Periodic value noise via FFT-friendly wrapping: random grids tiled with np.roll blending."""
    h = w = size
    out = np.zeros((h, w), dtype=np.float64)
    for freq, wt in zip(octaves, weights):
        # random grid, bilinear-interpolated with wrap-around (periodic)
        grid = rng.random((freq + 1, freq + 1))
        grid[-1, :] = grid[0, :]
        grid[:, -1] = grid[:, 0]
        yy, xx = np.mgrid[0:h, 0:w]
        gx = xx / w * freq
        gy = yy / h * freq
        x0 = gx.astype(int) % freq
        y0 = gy.astype(int) % freq
        fx = gx - gx.astype(int)
        fy = gy - gy.astype(int)
        v00 = grid[y0, x0]; v10 = grid[y0, (x0 + 1) % freq]
        v01 = grid[(y0 + 1) % freq, x0]; v11 = grid[(y0 + 1) % freq, (x0 + 1) % freq]
        # smoothstep
        sx = fx * fx * (3 - 2 * fx); sy = fy * fy * (3 - 2 * fy)
        val = (v00 * (1 - sx) + v10 * sx) * (1 - sy) + (v01 * (1 - sx) + v11 * sx) * sy
        out += wt * val
    out /= sum(weights)
    return out

def finish_resize(src, dst, size, crop_169=False):
    im = Image.open(src).convert("RGB")
    if crop_169:
        w, h = im.size
        target_w = int(h * 16 / 9)
        x0 = (w - target_w) // 2
        im = im.crop((x0, 0, x0 + target_w, h))
    im = im.resize(size, Image.LANCZOS)
    im.save(dst)
    print(dst, im.size)

# --- generated images -> required names/sizes ---
finish_resize(f"{BASE}/images/media-generation-logo-0-0fbd4458-ae05-434a-968f-440f53336a45.png",
              f"{BASE}/images/logo.png", (1024, 1024))
finish_resize(f"{BASE}/images/media-generation-menu-background-0-a8bc8f05-1a8f-48f8-93b5-4eed885bc74c.png",
              f"{BASE}/images/menu_background.png", (1920, 1080), crop_169=True)
finish_resize(f"{BASE}/textures/media-generation-grass-0-597b40b8-a88e-4cac-830e-39de9d5d8ac3.png",
              f"{BASE}/textures/grass.png", (512, 512))
finish_resize(f"{BASE}/textures/media-generation-dirt-0-b3640fdb-a05a-446e-a998-e74260af2184.png",
              f"{BASE}/textures/dirt.png", (512, 512))
# remove the raw generated files (renamed copies now in place)
for f in ["images/media-generation-logo-0-0fbd4458-ae05-434a-968f-440f53336a45.png",
          "images/media-generation-menu-background-0-a8bc8f05-1a8f-48f8-93b5-4eed885bc74c.png",
          "textures/media-generation-grass-0-597b40b8-a88e-4cac-830e-39de9d5d8ac3.png",
          "textures/media-generation-dirt-0-b3640fdb-a05a-446e-a998-e74260af2184.png"]:
    os.remove(f"{BASE}/{f}")

# --- procedural tileable textures: road + water ---
# road: dark asphalt, fine grain + lighter aggregate speckle, dashed centre line running vertically (tiles vertically)
n = tileable_noise(512)
base = np.zeros((512, 512, 3))
asphalt = 52 + 26 * n
base[:, :, 0] = asphalt; base[:, :, 1] = asphalt * 1.02; base[:, :, 2] = asphalt * 1.08
speck = rng.random((512, 512))
base[speck > 0.985] += 28  # aggregate
base[speck < 0.012] -= 18
# edge lines (solid, near left/right edges) + centre dashed line
base[:, 18:24, :] = 190; base[:, 488:494, :] = 190
dash = np.zeros((512, 512), bool)
dash[::64, :] = False
for y0 in range(0, 512, 128):
    dash[y0:y0 + 64, 252:260] = True
base[dash] = 210
Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).save(f"{BASE}/textures/road.png")
print("road.png 512x512 procedural")

# water: deep blue-teal with layered wave noise + light sparkle
n1 = tileable_noise(512, octaves=(4, 8, 16), weights=(0.5, 0.3, 0.2))
n2 = tileable_noise(512, octaves=(8, 16, 32), weights=(0.5, 0.3, 0.2))
r = 18 + 22 * n1 + 10 * n2
g = 78 + 34 * n1 + 14 * n2
b = 118 + 44 * n1 + 18 * n2
img = np.stack([r, g, b], axis=2)
spark = rng.random((512, 512))
img[spark > 0.997] += 60
Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(f"{BASE}/textures/water.png")
print("water.png 512x512 procedural")

# --- particles (128x128 RGBA) ---
def radial(size=128, inner=1.0, power=2.0, colour=(255, 255, 255)):
    yy, xx = np.mgrid[0:size, 0:size]
    cx = cy = (size - 1) / 2
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / (size / 2)
    a = np.clip(1 - d, 0, 1) ** power * inner
    # irregular puff edge: modulate by low-freq noise
    mod = 0.75 + 0.25 * tileable_noise(size, octaves=(4, 8), weights=(0.6, 0.4))
    a = np.clip(a * mod, 0, 1)
    rgba = np.zeros((size, size, 4), np.uint8)
    for i, c in enumerate(colour):
        rgba[:, :, i] = c
    rgba[:, :, 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")

# dust: warm tan puff
radial(colour=(216, 186, 140), power=1.8).save(f"{BASE}/particles/dust.png")
# smoke: mid grey puff, denser core
radial(colour=(150, 150, 150), power=1.5).save(f"{BASE}/particles/smoke.png")
# muzzle: yellow-white flash star — radial core + 4 spikes
size = 128
yy, xx = np.mgrid[0:size, 0:size]
cx = cy = (size - 1) / 2
dx, dy = xx - cx, yy - cy
d = np.sqrt(dx ** 2 + dy ** 2) / (size / 2)
core = np.clip(1 - d, 0, 1) ** 1.2
ang = np.arctan2(dy, dx)
spikes = np.maximum(np.abs(np.cos(2 * ang)), np.abs(np.sin(2 * ang)))  # 8-point star
star = np.clip(core * (0.45 + 0.55 * spikes ** 6), 0, 1)
a = np.clip(star, 0, 1)
rgba = np.zeros((size, size, 4), np.uint8)
rgba[:, :, 0] = 255; rgba[:, :, 1] = 214; rgba[:, :, 2] = 110
rgba[:, :, 3] = (a * 255).astype(np.uint8)
Image.fromarray(rgba, "RGBA").save(f"{BASE}/particles/muzzle.png")
print("particles done: dust, smoke, muzzle (procedural, 128x128 RGBA)")
print("ALL IMAGE WORK DONE")
