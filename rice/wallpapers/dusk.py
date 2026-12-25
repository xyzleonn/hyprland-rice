#!/usr/bin/env python3
"""Draws dusk.jpg, the wallpaper of a fresh install without an own picture. Needs python-numpy and python-pillow."""
from pathlib import Path
import numpy as np
from PIL import Image

W, H = 2560, 1440
rng = np.random.default_rng(11)


def color(text):
    return np.array([int(text[i:i + 2], 16) for i in (1, 3, 5)], float)


def ridge(base, height, rough):
    """The height of a mountain line for every column: waves that get finer and lower."""
    x, y = np.linspace(0, 1, W), np.zeros(W)
    for octave in range(8):
        waves = 2 ** octave * 1.3
        y += rough ** octave * np.sin(2 * np.pi * (waves * x * rng.uniform(0.8, 1.2) + rng.random()))
    return base - height * y / np.abs(y).max()


yy, xx = np.mgrid[0:H, 0:W].astype(float)
stops = [(0, "#141b38"), (0.3, "#2f3a68"), (0.52, "#7d6a9c"), (0.68, "#e0958f"), (0.8, "#f7c795")]
img = np.stack([np.interp(yy / H, [s for s, _ in stops], [color(c)[k] for _, c in stops]) for k in range(3)], -1)
for x, y, light in zip(rng.integers(0, W, 260), rng.integers(0, H // 2, 260), rng.uniform(30, 150, 260)):  # stars
    img[y:y + 2, x:x + 2] += light * (1 - y / (H / 2))
far = np.hypot(xx - 1830, yy - 800)
img += (np.exp(-far / 330) * 70)[..., None] * color("#ffdfb0") / 255
img = np.where((far < 74)[..., None], color("#fff0d2"), img)
for base, height, rough, tone in ((930, 95, 0.52, "#a9789a"), (1030, 100, 0.5, "#75588c"), (1140, 90, 0.5, "#4a4175"), (1250, 80, 0.48, "#2b2c55"), (1350, 60, 0.46, "#161a38")):
    line = ridge(base, height, rough)
    cover = np.clip(yy - line[None, :], 0, 1)[..., None]
    haze = np.clip((yy - line[None, :]) / 420, 0, 1)[..., None] * 0.22  # lighter towards the valley
    img = img * (1 - cover) + (color(tone) * (1 - haze) + color("#e0a7a4") * haze) * cover
img += rng.normal(0, 1.3, (H, W, 1))  # against stripes in the sky
Image.fromarray(img.clip(0, 255).astype("uint8")).save(Path(__file__).with_name("dusk.jpg"), quality=90)
