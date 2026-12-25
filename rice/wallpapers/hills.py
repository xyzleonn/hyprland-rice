#!/usr/bin/env python3
"""Draws kawaii-hills.png: pastel hills in big pixels. Needs Pillow. Everything here is drawn from scratch."""
import math, random
from pathlib import Path
from PIL import Image, ImageDraw

W, H, DOT = 640, 360, 4
rnd = random.Random(7)
img = Image.new("RGB", (W, H))
px = img.load()

def mix(a, b, t): return tuple(round(x + (y - x) * t) for x, y in zip(a, b))
def ramp(stops, t):
    t = min(max(t, 0), 1) * (len(stops) - 1); i = min(int(t), len(stops) - 2)
    return mix(stops[i], stops[i + 1], t - i)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
def step(x, y, t, n):  # n colors with dithering in between
    v = min(max(t, 0), 1) * (n - 1)
    return min(int(v + BAYER[y % 4][x % 4] / 16), n - 1) / (n - 1)

SKY = [(164, 170, 240), (206, 176, 242), (244, 170, 220), (255, 178, 208), (255, 212, 214)]
for y in range(H):
    for x in range(W):
        px[x, y] = ramp(SKY, step(x, y, y / 250, 12))

def cloud(cx, cy, s):
    puffs = [(0, 0, 15), (-17, 4, 11), (18, 3, 12), (-31, 9, 7), (33, 9, 7), (7, -9, 10)]
    for y in range(cy - int(26 * s), cy + int(12 * s)):
        for x in range(cx - int(44 * s), cx + int(44 * s)):
            if not (0 <= x < W and 0 <= y < H): continue
            inside = any((x - cx - dx * s) ** 2 + (y - cy - dy * s) ** 2 < (r * s) ** 2 for dx, dy, r in puffs)
            if inside and y < cy + 11 * s:
                low = (y - cy) / (11 * s)
                px[x, y] = (246, 222, 242) if low > 0.55 else (255, 240, 248) if low > 0.05 else (255, 252, 254)
for c in ((96, 84, 1.3), (262, 48, 0.8), (404, 96, 1.1), (560, 58, 1.4), (330, 140, 0.6), (24, 150, 0.7), (612, 150, 0.7)): cloud(*c)

def hill(base, waves, light, dark, depth):
    tops = [round(base - sum(a * math.sin(x / w + p) for a, w, p in waves)) for x in range(W)]
    for x in range(W):
        slope = tops[min(x + 6, W - 1)] - tops[max(x - 6, 0)]
        for y in range(max(tops[x], 0), H):
            t = (y - tops[x]) / depth + slope / 26
            px[x, y] = mix(light, dark, step(x, y, t, 6))
        if tops[x] < H: px[x, tops[x]] = mix(light, (255, 255, 255), 0.45)
    return tops
hill(218, [(16, 60, 0.4), (6, 23, 1)], (214, 200, 238), (190, 182, 228), 90)
hill(246, [(26, 98, 2.6), (5, 31, 0)], (196, 226, 214), (166, 206, 204), 100)
front = hill(286, [(34, 128, 5.2), (4, 40, 2)], (216, 236, 200), (164, 208, 178), 110)

def stamp(rows, inks, x, y, dot=1):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c in inks:
                for a in range(dot):
                    for b in range(dot):
                        u, v = x + i * dot + a, y + j * dot + b
                        if 0 <= u < W and 0 <= v < H: px[u, v] = inks[c]
FLOWER = [".p.", "pyp", ".p."]
for _ in range(150):
    x = rnd.randrange(4, W - 6); y = rnd.randrange(front[x] + 8, H - 3) if front[x] + 8 < H - 3 else H - 4
    p = rnd.choice([(255, 170, 200), (255, 255, 255), (222, 186, 255), (255, 214, 160)])
    stamp(FLOWER, {"p": p, "y": (255, 226, 120)}, x, y)
for _ in range(260):
    x = rnd.randrange(0, W - 3); y = front[x] + 5 + int(rnd.random() * (H - front[x]))
    stamp(["#.#", ".#."], {"#": (140, 190, 160)}, x, y)

HEART = [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
STAR = ["...#...", "...#...", ".#####.", "..###..", ".##.##."]
for x, y, d, c in ((214, 104, 2, (255, 160, 194)), (352, 74, 1, (255, 176, 206)), (470, 150, 1, (255, 160, 194)), (150, 34, 1, (255, 190, 214))):
    stamp(HEART, {"#": c}, x, y, d)
for x, y, d in ((300, 96, 1), (420, 40, 2), (186, 62, 1), (520, 120, 1), (60, 40, 1), (596, 104, 1)):
    stamp(STAR, {"#": (255, 246, 190)}, x, y, d)

# the bunny of the notes window, sitting on the hill
HALF = ["...####......", "..#wwww#.####", ".#wwwwww#wwww", ".#wwpwwwwwwww", "#wwpw##wwwwww", "#wpw#.#wwwwww", "#wpw#.#wwEwww",
        "#wpw#.#wwewww", "#wpw#.#ppwwwm", "#www#..#wwwww", "#www#...#####", ".#w#...#wwwww", "..#...#wwwwww", "......#ww#www", ".......######"]
bunny = [r + r[::-1][1:] for r in HALF]
bx = 338
stamp(bunny, {"#": (150, 104, 150), "w": (255, 250, 252), "E": (74, 68, 102), "e": (74, 68, 102), "p": (255, 169, 196), "m": (224, 122, 155)},
      bx, front[bx + 25] - 25, 2)

out = Path(__file__).with_name("kawaii-hills.png")
img.resize((W * DOT, H * DOT), Image.NEAREST).quantize(255, dither=Image.Dither.NONE).save(out, optimize=True)
print(out, out.stat().st_size // 1024, "KB")
