#!/usr/bin/env python3
"""Stage 40: build the white, tintable FX textures used by the transformation
magic circle and the four redesigned special attacks.

Every texture is a white RGBA PNG whose alpha carries the art, so the game can
tint it per element at runtime (CanvasItem.modulate) with additive or normal
blending. Run from the repo root:

    python3 tools/make_stage40_fx_tex.py
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "tex")
SS = 4  # supersample factor


def canvas(w, h):
    img = Image.new("L", (w * SS, h * SS), 0)
    return img, ImageDraw.Draw(img)


def finish(img, name, w, h, blur=0.0):
    img = img.resize((w, h), Image.LANCZOS)
    if blur > 0.0:
        img = img.filter(ImageFilter.GaussianBlur(blur))
    rgba = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    rgba.putalpha(img)
    path = os.path.abspath(os.path.join(OUT, name))
    rgba.save(path)
    print("wrote", path, rgba.size)


def line(d, pts, width, val=255):
    d.line([(x * SS, y * SS) for x, y in pts], fill=val, width=max(1, int(round(width * SS))), joint="curve")
    r = width * SS * 0.5
    for x, y in (pts[0], pts[-1]):
        d.ellipse([x * SS - r, y * SS - r, x * SS + r, y * SS + r], fill=val)


def ring(d, cx, cy, r, width, val=255, a0=0.0, a1=2 * math.pi, steps=150):
    pts = []
    for i in range(steps + 1):
        t = a0 + (a1 - a0) * i / steps
        pts.append((cx + math.cos(t) * r, cy + math.sin(t) * r))
    d.line([(x * SS, y * SS) for x, y in pts], fill=val, width=max(1, int(round(width * SS))), joint="curve")


def disc(d, cx, cy, r, val=255):
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=val)


def dot_ring(d, cx, cy, r, w, val=255):
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], outline=val, width=max(1, int(round(w * SS))))


# ------------------------------------------------------------------ magic circle border
def make_border():
    W = 256
    img, d = canvas(W, W)
    c = W / 2
    ring(d, c, c, 120, 3.4, 250)
    ring(d, c, c, 112.5, 1.7, 210)
    ring(d, c, c, 101, 1.2, 150)
    ring(d, c, c, 95, 1.0, 90)
    # tick marks around the rim: long every 30 deg, medium every 15, short every 7.5
    for i in range(48):
        a = i * 2 * math.pi / 48
        r0 = 113.5
        r1 = 120 if i % 4 == 0 else (117 if i % 2 == 0 else 115)
        w = 2.4 if i % 4 == 0 else 1.3
        v = 250 if i % 4 == 0 else 170
        line(d, [(c + math.cos(a) * r0, c + math.sin(a) * r0), (c + math.cos(a) * r1, c + math.sin(a) * r1)], w, v)
    # cardinal diamonds on the rim
    for i in range(4):
        a = i * math.pi / 2
        px, py = c + math.cos(a) * 116.5, c + math.sin(a) * 116.5
        s = 6.5
        pts = []
        for k in range(4):
            b = a + k * math.pi / 2
            pts.append((px + math.cos(b) * (s if k % 2 == 0 else s * 0.62), py + math.sin(b) * (s if k % 2 == 0 else s * 0.62)))
        d.polygon([(x * SS, y * SS) for x, y in pts], fill=255)
        dot_ring(d, px, py, 10, 1.4, 150)
    # diagonal markers: small circles and arcs between the cardinal points
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        px, py = c + math.cos(a) * 116.5, c + math.sin(a) * 116.5
        dot_ring(d, px, py, 4.6, 1.8, 235)
        disc(d, px, py, 1.5, 255)
        ring(d, c, c, 107, 1.5, 120, a - 0.28, a + 0.28, 40)
    # small dots between ticks on the inner edge
    for i in range(24):
        a = i * 2 * math.pi / 24 + math.pi / 24
        disc(d, c + math.cos(a) * 98, c + math.sin(a) * 98, 1.5, 180)
    finish(img, "mfx_border.png", W, W)


# ------------------------------------------------------------------ rune ring
RUNES = [
    [[(-0.55, -1), (-0.55, 1)], [(-0.55, -0.85), (0.55, -0.3)], [(-0.55, 0.05), (0.55, 0.6)]],
    [[(-0.55, 1), (-0.55, -0.25), (0, -1), (0.55, -0.25), (0.55, 1)]],
    [[(-0.6, -1), (-0.6, 1)], [(-0.6, -0.55), (0.55, -0.95)], [(-0.6, 0.05), (0.55, -0.35)]],
    [[(-0.6, 1), (-0.6, -0.5), (0.55, -1)], [(-0.6, -0.5), (0.55, 0.05)], [(-0.6, 0.3), (0.55, 0.9)]],
    [[(-0.6, -1), (-0.6, 1)], [(-0.6, -0.6), (0.5, -0.1), (-0.6, 0.35)], [(0.0, 0.05), (0.6, 1)]],
    [[(0.55, -1), (-0.55, -0.5), (-0.55, 0.4), (0.55, 1)]],
    [[(0.55, -1), (-0.55, 0), (0.55, 1)], [(-0.55, 0), (0.55, 0)]],
    [[(-0.55, -1), (-0.55, 1)], [(-0.55, -1), (0.55, 0), (-0.55, 1)]],
    [[(-0.6, -1), (-0.6, 1)], [(0.6, -1), (0.6, 1)], [(-0.6, 0.15), (0.6, -0.15)]],
    [[(-0.55, -1), (0.55, 0.1), (-0.55, 1)], [(0.55, -1), (0.55, 1)]],
    [[(-0.55, -1), (0, -0.25), (0.55, -1), (0.55, 1)]],
    [[(-0.6, -0.9), (0, -0.2), (0.6, -0.9)], [(0, -0.2), (0, 1)], [(-0.6, 0.5), (0, 0.95), (0.6, 0.5)]],
]


def make_runes():
    W = 256
    img, d = canvas(W, W)
    c = W / 2
    R = 77.0
    n = len(RUNES)
    for i, strokes in enumerate(RUNES):
        a = i * 2 * math.pi / n - math.pi / 2
        px, py = c + math.cos(a) * R, c + math.sin(a) * R
        # glyphs sit upright for the reader: rotate with the ring
        rot = a + math.pi / 2
        cs, sn = math.cos(rot), math.sin(rot)
        sc = 9.0  # half height of the glyph box
        for st in strokes:
            pts = []
            for gx, gy in st:
                lx, ly = gx * sc * 0.8, gy * sc
                pts.append((px + lx * cs - ly * sn, py + lx * sn + ly * cs))
            line(d, pts, 2.3, 242)
        # every third rune gets a small orbit dot
        if i % 3 == 0:
            disc(d, c + math.cos(a) * (R + 13.5), c + math.sin(a) * (R + 13.5), 1.9, 210)
    # faint connectors between runes
    ring(d, c, c, R + 13.5, 1.0, 80)
    finish(img, "mfx_runes.png", W, W)


# ------------------------------------------------------------------ inner core geometry
def make_core():
    W = 256
    img, d = canvas(W, W)
    c = W / 2
    # hexagram
    for off in (0.0, math.pi / 3):
        pts = []
        for k in range(4):
            a = -math.pi / 2 + off + k * 2 * math.pi / 3
            pts.append((c + math.cos(a) * 74, c + math.sin(a) * 74))
        line(d, pts, 2.0, 205)
    # hexagram vertex nodes
    for k in range(6):
        a = -math.pi / 2 + k * math.pi / 3
        px, py = c + math.cos(a) * 74, c + math.sin(a) * 74
        dot_ring(d, px, py, 4.2, 1.6, 235)
        disc(d, px, py, 1.4, 255)
    # inner circle and spokes
    ring(d, c, c, 44, 1.9, 215)
    for k in range(12):
        a = k * math.pi / 6 + math.pi / 12
        r0 = 44 if k % 2 == 0 else 50
        line(d, [(c + math.cos(a) * r0, c + math.sin(a) * r0), (c + math.cos(a) * 66, c + math.sin(a) * 66)], 1.4, 150)
    # centre star: four point diamond and small ring
    ring(d, c, c, 16, 1.8, 235)
    pts = [(c, c - 26), (c + 6, c - 5), (c + 24, c), (c + 6, c + 5), (c, c + 26), (c - 6, c + 5), (c - 24, c), (c - 6, c - 5)]
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=200)
    disc(d, c, c, 4.2, 255)
    # arcs between the triple points
    for k in range(6):
        a = -math.pi / 2 + k * math.pi / 3 + math.pi / 6
        ring(d, c, c, 58, 1.2, 120, a - 0.22, a + 0.22, 24)
    finish(img, "mfx_core.png", W, W)


# ------------------------------------------------------------------ Inferno flame ring
def make_flame_ring():
    W = 256
    img, d = canvas(W, W)
    c = W / 2
    n = 14
    for i in range(n):
        a = i * 2 * math.pi / n
        base_r = 66.0
        h = 34.0 if i % 2 == 0 else 24.0
        half = 0.105 if i % 2 == 0 else 0.085
        # tongue: base arc + two curved sides meeting in a swaying tip
        left, right, tip = [], [], []
        for k in range(13):
            t = k / 12.0
            sway = 0.12 * math.sin(t * 3.0 + i * 1.7)
            theta = a + sway * t
            rr = base_r + h * (t ** 1.25)
            tip.append((c + math.cos(theta) * rr, c + math.sin(theta) * rr))
            bl = a - half * (1.0 - t * 0.92)
            br = a + half * (1.0 - t * 0.92)
            rl = base_r + h * (t ** 1.25) * 0.92
            left.append((c + math.cos(bl) * rl, c + math.sin(bl) * rl))
            right.append((c + math.cos(br) * rl, c + math.sin(br) * rl))
        pts = left + tip[::-1] + right[::-1]
        d.polygon([(x * SS, y * SS) for x, y in pts], fill=205 if i % 2 == 0 else 165)
        # inner hot core of each tongue
        pts2 = []
        for k in range(7):
            t = k / 6.0
            rr = base_r + h * 0.55 * t
            pts2.append((c + math.cos(a + 0.025 * math.sin(t * 5 + i)) * rr, c + math.sin(a + 0.025 * math.sin(t * 5 + i)) * rr))
        line(d, pts2, 2.6, 255)
    ring(d, c, c, 62, 2.6, 220)
    ring(d, c, c, 58, 1.2, 130)
    # dashed outer spark ring
    for i in range(28):
        a0 = i * 2 * math.pi / 28
        ring(d, c, c, 113, 1.4, 120 if i % 2 == 0 else 70, a0, a0 + 0.10, 6)
    finish(img, "mfx_flame_ring.png", W, W)


# ------------------------------------------------------------------ Tidal Wave crest
def make_wave_crest():
    W, H = 256, 128
    img, d = canvas(W, H)
    # main body: a long swell that rises into a curled crest at the right
    top = []
    for k in range(41):
        t = k / 40.0
        x = 10 + 168 * t
        y = 92 - 62 * (t ** 1.6)
        top.append((x, y))
    # curl: arc over the top and back down
    curl_c = (186, 44)
    curl_r = 20
    for k in range(1, 21):
        t = k / 20.0
        a = -math.pi * 0.55 + t * math.pi * 1.15
        top.append((curl_c[0] - 6 + math.cos(a) * curl_r * (0.35 + 0.65 * t), curl_c[1] + math.sin(a) * curl_r * (0.55 + 0.45 * t)))
    body = top + [(216, 104), (10, 104)]
    d.polygon([(x * SS, y * SS) for x, y in body], fill=170)
    # bright upper edge
    line(d, top[:41], 4.0, 240)
    # foam curl: spiral of discs rolling forward from the crest
    for k in range(26):
        t = k / 25.0
        a = -math.pi * 0.5 + t * math.pi * 1.9
        r = 17 - 11 * t
        px = 188 + math.cos(a) * r
        py = 50 + math.sin(a) * r
        disc(d, px, py, 2.4 + 2.0 * (1 - t), 220)
    # secondary swells behind the main crest
    for j, (x0, hh) in enumerate([(8, 22), (48, 16), (86, 12)]):
        pts = []
        for k in range(21):
            t = k / 20.0
            pts.append((x0 + 70 * t, 88 - hh * math.sin(math.pi * t)))
        line(d, pts, 3.0, 180 - j * 35)
    # foam dots and spray thrown ahead of the crest
    import random
    random.seed(40)
    for i in range(34):
        px = 196 + random.random() * 52
        py = 28 + random.random() * 72 - (px - 196) * 0.3
        disc(d, px, py, 1.2 + random.random() * 2.6, 200 + random.randint(0, 55))
    for i in range(18):
        px = 20 + random.random() * 165
        py = 36 + random.random() * 24 - (px / 256.0) * 14
        disc(d, px, py, 0.9 + random.random() * 1.5, 170)
    # under-water trailing lines
    for j in range(4):
        y0 = 70 + j * 8
        pts = []
        for k in range(26):
            t = k / 25.0
            pts.append((18 + 172 * t, y0 + 5 * math.sin(t * 6 + j) - 12 * t * t))
        line(d, pts, 1.6, 120)
    finish(img, "mfx_wave_crest.png", W, H, 0.35)


# ------------------------------------------------------------------ Stone Guard pieces
def make_stone_plate():
    W, H = 64, 40
    img, d = canvas(W, H)
    pts = [(8, 22), (13, 8), (30, 4), (52, 9), (58, 22), (50, 34), (28, 37), (12, 33)]
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=205)
    # rim highlight
    line(d, pts + [pts[0]], 3.0, 250)
    # facets
    d.polygon([(x * SS, y * SS) for x, y in [(14, 11), (30, 7), (34, 18), (18, 21)]], fill=235)
    d.polygon([(x * SS, y * SS) for x, y in [(36, 20), (52, 12), (55, 23), (40, 30)]], fill=170)
    d.polygon([(x * SS, y * SS) for x, y in [(15, 24), (32, 22), (33, 34), (18, 31)]], fill=170)
    # cracks carved through the alpha
    for seg in [[(30, 7), (34, 18), (40, 30)], [(34, 18), (18, 21)], [(14, 11), (16, 23)]]:
        d.line([(x * SS, y * SS) for x, y in seg], fill=0, width=int(1.6 * SS), joint="curve")
    finish(img, "mfx_stone_plate.png", W, H)


def make_guard_shell():
    W = 256
    img, d = canvas(W, W)
    c = W / 2
    # outer rim with gaps at the six plate anchors
    for k in range(6):
        a0 = k * math.pi / 3 + 0.10
        a1 = (k + 1) * math.pi / 3 - 0.10
        ring(d, c, c, 119, 5.0, 245, a0, a1, 60)
        ring(d, c, c, 111, 1.6, 170, a0, a1, 60)
        am = k * math.pi / 3
        px, py = c + math.cos(am) * 119, c + math.sin(am) * 119
        d.polygon([(x * SS, y * SS) for x, y in [(px, py - 7), (px + 5, py), (px, py + 7), (px - 5, py)]], fill=255)
    # hex lattice clipped to the inside of the shell
    sd = 30.0
    hh = sd * math.sqrt(3)
    mask = Image.new("L", (W * SS, W * SS), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse([(c - 108) * SS, (c - 108) * SS, (c + 108) * SS, (c + 108) * SS], fill=255)
    lat, ld = canvas(W, W)
    for r in range(-4, 5):
        for col in range(-4, 5):
            cx = c + col * sd * 1.5
            cy = c + r * hh + (hh / 2 if col % 2 else 0)
            pts = []
            for i in range(6):
                a = i * math.pi / 3
                pts.append((cx + math.cos(a) * sd * 0.94, cy + math.sin(a) * sd * 0.94))
            ld.line([(x * SS, y * SS) for x, y in pts] + [(pts[0][0] * SS, pts[0][1] * SS)], fill=150, width=int(2.2 * SS), joint="curve")
    # keep only the part inside the shell
    from PIL import ImageChops
    lat = ImageChops.multiply(lat, mask)
    img = ImageChops.lighter(img, lat)
    d = ImageDraw.Draw(img)
    # six rune ticks pointing inward from each anchor
    for k in range(6):
        am = k * math.pi / 3
        for off in (-0.16, 0.0, 0.16):
            a = am + off
            line(d, [(c + math.cos(a) * 92, c + math.sin(a) * 92), (c + math.cos(a) * 104, c + math.sin(a) * 104)], 2.0, 200)
        dot_ring(d, c + math.cos(am) * 80, c + math.sin(am) * 80, 5.0, 1.8, 210)
    finish(img, "mfx_guard_shell.png", W, W)


# ------------------------------------------------------------------ Gale wind swirl
def make_swirl():
    W = 256
    img, d = canvas(W, W)
    c = W / 2
    arms = 3
    for a_i in range(arms):
        base = a_i * 2 * math.pi / arms
        for k in range(70):
            t = k / 69.0
            a = base + t * 2.35
            r = 16 + 104 * (t ** 1.15)
            w = 7.5 * (1.0 - t) + 1.3
            val = int(235 - 110 * t)
            disc(d, c + math.cos(a) * r, c + math.sin(a) * r, w, val)
            # wispy tail feathering
            if k % 6 == 2 and t > 0.25:
                aa = a + 0.07
                disc(d, c + math.cos(aa) * (r + 5), c + math.sin(aa) * (r + 5), w * 0.45, 150)
    # outer speed ticks
    for i in range(18):
        a = i * 2 * math.pi / 18 + 0.12
        r0 = 116
        r1 = 124 if i % 2 == 0 else 120
        line(d, [(c + math.cos(a) * r0, c + math.sin(a) * r0), (c + math.cos(a) * r1, c + math.sin(a) * r1)], 2.0, 190)
    ring(d, c, c, 124, 1.0, 90)
    # calm eye with a tiny spiral
    dot_ring(d, c, c, 9, 2.0, 220)
    disc(d, c, c, 2.4, 255)
    finish(img, "mfx_swirl.png", W, W, 0.3)


if __name__ == "__main__":
    make_border()
    make_runes()
    make_core()
    make_flame_ring()
    make_wave_crest()
    make_stone_plate()
    make_guard_shell()
    make_swirl()
