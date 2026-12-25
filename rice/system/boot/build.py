#!/usr/bin/env python3
"""Draws the boot screen into rice-arch/: a steaming bowl of rice, a progress bar and a password field. Needs python-pillow."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

N = 36          # frames, rice-arch.script has the same number
W, H, X = 500, 360, 3  # size of a frame, drawn X times bigger
OUT = Path(__file__).resolve().parent / "rice-arch"
WHITE = (255, 255, 255, 255)


def steam(n):
    """Three wisps that wave once per round and fade towards the top."""
    layer = Image.new("RGBA", (W * X, H * X), (255, 255, 255, 0))
    d = ImageDraw.Draw(layer)
    for k, x0 in enumerate((200, 250, 300)):
        for i in range(260):
            t = i / 259
            x = x0 + 13 * t ** 0.6 * math.sin(2 * math.pi * (1.1 * t - n / N) + k * 2.1)
            y, r = 172 - 118 * t, 5.5 - 2.5 * t
            a = round(190 * math.sin(math.pi * min(1, t * 1.15 + 0.08)) ** 1.5) if t * 1.15 + 0.08 < 1 else 0
            d.ellipse([(x - r) * X, (y - r) * X, (x + r) * X, (y + r) * X], fill=(255, 255, 255, a))
    return layer.filter(ImageFilter.GaussianBlur(1.2 * X))


def bowl():
    layer = Image.new("RGBA", (W * X, H * X), (255, 255, 255, 0))
    d = ImageDraw.Draw(layer)
    box = lambda *b: [v * X for v in b]
    for x, y, r in ((190, 214, 26), (222, 202, 28), (256, 196, 30), (290, 204, 27), (314, 216, 24)):  # rice
        d.ellipse(box(x - r, y - r, x + r, y + r), fill=(205, 208, 214, 255))
    d.rectangle(box(0, 222, W, H), fill=(255, 255, 255, 0))
    d.pieslice(box(142, 120, 358, 336), 0, 180, fill=WHITE)
    d.rounded_rectangle(box(130, 222, 370, 236), 7 * X, fill=WHITE)
    d.rounded_rectangle(box(210, 328, 290, 344), 5 * X, fill=WHITE)
    d.arc(box(158, 136, 342, 320), 20, 70, fill=(190, 194, 202, 255), width=5 * X)
    return layer


def main():
    still = bowl()
    for n in range(N):
        Image.alpha_composite(steam(n), still).resize((W, H), Image.LANCZOS).save(OUT / f"frame-{n}.png", optimize=True)


if __name__ == "__main__":
    main()
