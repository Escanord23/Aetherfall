#!/usr/bin/env python3
"""Draw the launcher icon (an Aether crystal) at 1024px and export mipmap sizes."""
from PIL import Image, ImageDraw, ImageFilter
import os, math, random

S = 1024
OUT = os.path.join(os.path.dirname(__file__), 'app', 'res')

# Background: rounded square with a soft diagonal indigo gradient.
bg = Image.new('RGBA', (S, S), (0, 0, 0, 0))
small = Image.new('RGB', (64, 64))
px = small.load()
for y in range(64):
    for x in range(64):
        t = (x / 63 + y / 63) / 2
        px[x, y] = (int(27 - 17 * t), int(33 - 21 * t), int(74 - 46 * t))
grad = small.resize((S, S), Image.BICUBIC).convert('RGBA')
mask = Image.new('L', (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), radius=230, fill=255)
bg.paste(grad, (0, 0), mask)

# Glow behind the crystal.
glow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
for r, a in ((390, 22), (300, 34), (220, 46), (150, 55)):
    gd.ellipse((512 - r, 488 - r, 512 + r, 488 + r), fill=(80, 220, 255, a))
glow = glow.filter(ImageFilter.GaussianBlur(48))
bg.alpha_composite(Image.composite(glow, Image.new('RGBA', (S, S), (0, 0, 0, 0)), mask))

d = ImageDraw.Draw(bg)

# Gold ring around the crystal.
ring = Image.new('RGBA', (S, S), (0, 0, 0, 0))
rd = ImageDraw.Draw(ring)
rd.ellipse((512 - 348, 488 - 348, 512 + 348, 488 + 348), outline=(255, 190, 92, 120), width=26)
ring = ring.filter(ImageFilter.GaussianBlur(16))
bg.alpha_composite(ring)
d.ellipse((512 - 348, 488 - 348, 512 + 348, 488 + 348), outline=(255, 205, 110, 255), width=13)
d.ellipse((512 - 334, 488 - 334, 512 + 334, 488 + 334), outline=(255, 235, 180, 90), width=4)

# Faceted Aether crystal.
top = (512, 176); ur = (700, 452); lr = (628, 752); bottom = (512, 846); ll = (396, 752); ul = (324, 452); mid = (512, 520)
facets = [
    ([top, ul, mid], (166, 246, 255, 255)),
    ([top, mid, ur], (98, 214, 255, 255)),
    ([ul, ll, mid], (86, 170, 255, 255)),
    ([ur, mid, lr], (47, 118, 240, 255)),
    ([ll, bottom, mid], (102, 219, 248, 255)),
    ([mid, lr, bottom], (31, 84, 201, 255)),
]
# soft outer stroke glow
cg = Image.new('RGBA', (S, S), (0, 0, 0, 0))
ImageDraw.Draw(cg).line([top, ur, lr, bottom, ll, ul, top], fill=(150, 235, 255, 180), width=30, joint='curve')
bg.alpha_composite(cg.filter(ImageFilter.GaussianBlur(20)))
for pts, col in facets:
    d.polygon(pts, fill=col)
d.line([top, ur, lr, bottom, ll, ul, top], fill=(230, 252, 255, 255), width=12, joint='curve')
d.line([mid, top], fill=(235, 253, 255, 190), width=7)
d.line([mid, lr], fill=(190, 236, 255, 120), width=6)
d.line([mid, ll], fill=(190, 236, 255, 120), width=6)

# Crystal highlights.
d.polygon([(488, 250), (556, 250), (540, 420), (470, 420)], fill=(255, 255, 255, 150))
d.ellipse((446, 330, 486, 380), fill=(255, 255, 255, 235))

def star(draw, cx, cy, r, col):
    pts = []
    for i in range(8):
        a = -math.pi / 2 + i * math.pi / 4
        rr = r if i % 2 == 0 else r * 0.3
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    draw.polygon(pts, fill=col)

star(d, 762, 274, 46, (255, 232, 150, 255))
star(d, 268, 760, 34, (190, 244, 255, 255))
star(d, 790, 710, 22, (255, 255, 255, 210))
star(d, 232, 300, 20, (255, 255, 255, 190))

# Corner sparkle dots.
random.seed(7)
for _ in range(26):
    x = random.randint(110, 914); y = random.randint(110, 914)
    if (x - 512) ** 2 + (y - 488) ** 2 > 390 ** 2:
        r = random.choice((3, 4, 5, 7))
        d.ellipse((x - r, y - r, x + r, y + r), fill=(200, 240, 255, random.randint(70, 160)))

bg = bg.resize((512, 512), Image.LANCZOS)
sizes = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
for name, size in sizes.items():
    folder = os.path.join(OUT, 'mipmap-' + name)
    os.makedirs(folder, exist_ok=True)
    bg.resize((size, size), Image.LANCZOS).save(os.path.join(folder, 'ic_launcher.png'))
    print('icon', name, size)
bg.save(os.path.join(os.path.dirname(__file__), 'icon-preview.png'))
