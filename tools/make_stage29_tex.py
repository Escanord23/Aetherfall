#!/usr/bin/env python3
"""Stage 29 texture generator: richer furniture, decoration and rugs for the three
Lumen Hollow interiors (Tobin's Trading Post, The Lantern Rest, Elder Maren's Cottage).

Writes new pixel-art PNGs into godot/assets/tex/ (new files only; existing art is
not changed). Godot creates the .import files on the next import.

    python3 tools/make_stage29_tex.py
"""
from PIL import Image, ImageDraw
import os, random, math

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "tex")
OUTLINE = (36, 26, 30, 255)

# palette
WOOD_D = (92, 58, 36, 255)
WOOD = (122, 80, 48, 255)
WOOD_M = (146, 98, 58, 255)
WOOD_L = (176, 124, 74, 255)
WOOD_HL = (208, 158, 100, 255)
STONE_D = (82, 84, 98, 255)
STONE = (116, 118, 132, 255)
STONE_M = (138, 140, 154, 255)
STONE_L = (168, 170, 184, 255)
STONE_HL = (200, 202, 212, 255)
IRON = (62, 62, 78, 255)
IRON_L = (108, 112, 132, 255)
IRON_HL = (156, 162, 180, 255)
GOLD = (236, 196, 96, 255)
GOLD_D = (170, 128, 52, 255)
GOLD_L = (255, 232, 150, 255)
CREAM = (234, 218, 184, 255)
CREAM_D = (196, 176, 138, 255)
SILVER = (196, 204, 214, 255)
SILVER_D = (126, 134, 150, 255)
TEAL = (50, 126, 130, 255)
TEAL_D = (30, 84, 94, 255)
TEAL_L = (96, 172, 170, 255)
RED = (158, 54, 52, 255)
RED_D = (104, 34, 38, 255)
RED_L = (206, 92, 74, 255)
GREEN = (70, 122, 74, 255)
GREEN_D = (42, 78, 52, 255)
GREEN_L = (122, 168, 98, 255)
BLUE = (64, 104, 166, 255)
BLUE_D = (40, 66, 112, 255)
BLUE_L = (124, 168, 222, 255)
PURPLE = (124, 78, 152, 255)
PURPLE_L = (174, 128, 198, 255)
FIRE_R = (222, 78, 40, 255)
FIRE_O = (250, 140, 54, 255)
FIRE_Y = (255, 214, 110, 255)
FIRE_W = (255, 244, 196, 255)


def lighten(c, n):
    return (min(255, c[0] + n), min(255, c[1] + n), min(255, c[2] + n), 255)


def darken(c, n):
    return (max(0, c[0] - n), max(0, c[1] - n), max(0, c[2] - n), 255)


def mix(a, b, t):
    return (int(a[0] + (b[0] - a[0]) * t), int(a[1] + (b[1] - a[1]) * t), int(a[2] + (b[2] - a[2]) * t), 255)


def im(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def rect(img, x0, y0, x1, y1, c):
    if x1 < x0 or y1 < y0:
        return
    x0 = max(0, int(x0)); y0 = max(0, int(y0)); x1 = min(img.width - 1, int(x1)); y1 = min(img.height - 1, int(y1))
    if x1 < x0 or y1 < y0:
        return
    ImageDraw.Draw(img).rectangle([x0, y0, x1, y1], fill=c)


def pset(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((int(x), int(y)), c)


def ell(img, x0, y0, x1, y1, c):
    ImageDraw.Draw(img).ellipse([x0, y0, x1, y1], fill=c)


def outlined(img):
    """Add a 1px dark outline around the opaque silhouette."""
    W, H = img.size
    px = img.load()
    out = img.copy()
    op = out.load()
    for y in range(H):
        for x in range(W):
            if px[x, y][3] > 60:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and px[nx, ny][3] > 60:
                    op[x, y] = OUTLINE
                    break
    return out


def finish(img, shadow=None, outline=True):
    """Put a ground shadow behind the sprite and add the outline."""
    W, H = img.size
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if shadow is not False:
        if shadow is None:
            rx, cy, ry = max(6, W // 2 - 3), H - 4, 4
        else:
            rx, cy, ry = shadow
        ImageDraw.Draw(sh).ellipse([W // 2 - rx, cy - ry, W // 2 + rx, cy + ry], fill=(12, 8, 16, 82))
    if outline:
        img = outlined(img)
    return Image.alpha_composite(sh, img)


def save(img, name):
    path = os.path.join(OUT, name + ".png")
    img.save(path)
    print("wrote", path, img.size)


def wood_panel(img, x0, y0, x1, y1, base=WOOD, vertical=True, seed=1):
    """A framed plank / panel with highlight and shade edges."""
    rect(img, x0, y0, x1, y1, base)
    rect(img, x0, y0, x1, y0, lighten(base, 28))
    rect(img, x0, y0, x0, y1, lighten(base, 14))
    rect(img, x0, y1, x1, y1, darken(base, 34))
    rect(img, x1, y0, x1, y1, darken(base, 18))
    rng = random.Random(seed)
    if vertical:
        for _ in range(max(1, (x1 - x0) // 6)):
            gx = rng.randint(x0 + 1, max(x0 + 1, x1 - 1))
            gy = rng.randint(y0 + 2, max(y0 + 2, y1 - 3))
            pset(img, gx, gy, darken(base, 22))
            pset(img, gx, gy + 1, darken(base, 16))
    else:
        for _ in range(max(1, (y1 - y0) // 6)):
            gy = rng.randint(y0 + 1, max(y0 + 1, y1 - 1))
            gx = rng.randint(x0 + 2, max(x0 + 2, x1 - 4))
            rect(img, gx, gy, gx + 2, gy, darken(base, 20))


def flame(img, cx, by, w, h, seed=1):
    """Layered pixel flame standing on (cx, by)."""
    rng = random.Random(seed)
    for i in range(h):
        t = i / max(1, h - 1)          # 0 top -> 1 base
        half = int(round((0.25 + 0.75 * t) * w * 0.5))
        y = by - h + 1 + i
        if half <= 0:
            continue
        jx = rng.randint(-1, 1) if t < 0.6 else 0
        rect(img, cx + jx - half, y, cx + jx + half, y, FIRE_R if half > 1 else FIRE_O)
        if half >= 2:
            rect(img, cx + (jx // 2) - half + 1, y, cx + (jx // 2) + half - 1, y, FIRE_O)
        if half >= 3 and t > 0.25:
            rect(img, cx - half + 2, y, cx + half - 2, y, FIRE_Y)
        if half >= 4 and t > 0.6:
            rect(img, cx - half + 3, y, cx + half - 3, y, FIRE_W)
    # little detached tip
    pset(img, cx + rng.randint(-1, 1), by - h - 2, FIRE_O)
    pset(img, cx + rng.randint(-2, 2), by - h - 4, FIRE_R)


def candle(img, x, y, h=8, holder=True):
    """Small candle standing on (x, y) as its base line."""
    if holder:
        rect(img, x - 3, y - 1, x + 3, y, GOLD_D)
        rect(img, x - 2, y - 2, x + 2, y - 2, GOLD)
        rect(img, x - 1, y - 4, x + 1, y - 3, GOLD_L)
        top = y - 4 - h
    else:
        top = y - h + 1
    rect(img, x - 1, top, x + 1, y - 3 if holder else y, CREAM)
    rect(img, x - 1, top, x - 1, y - 3 if holder else y, (252, 244, 222, 255))
    rect(img, x + 1, top + 1, x + 1, y - 3 if holder else y, CREAM_D)
    pset(img, x, top - 2, FIRE_O)
    pset(img, x, top - 1, FIRE_Y)
    pset(img, x, top - 3, FIRE_R)


def bottle(img, cx, base_y, w, h, col, cork=True, round_body=True):
    """Potion bottle with cork, neck, glass shine and a light label band."""
    hw = max(2, w // 2)
    body_top = base_y - h + max(2, h // 3)
    # body
    if round_body:
        ell(img, cx - hw, body_top, cx + hw, base_y, col)
    rect(img, cx - hw, body_top, cx + hw, base_y, col)
    # neck
    rect(img, cx - 1, base_y - h + 1, cx + 1, body_top, lighten(col, 18))
    # rim
    rect(img, cx - 2, base_y - h + 1, cx + 2, base_y - h + 1, lighten(col, 40))
    if cork:
        rect(img, cx - 1, base_y - h - 1, cx + 1, base_y - h, (176, 128, 82, 255))
    # shading & shine
    rect(img, cx + hw - 1, body_top + 1, cx + hw, base_y - 1, darken(col, 44))
    rect(img, cx - hw, base_y - 1, cx + hw, base_y, darken(col, 34))
    pset(img, cx - hw + 1, body_top + 2, lighten(col, 80))
    pset(img, cx - hw + 1, body_top + 3, lighten(col, 60) if h > 8 else lighten(col, 60))
    if h >= 10:
        rect(img, cx - hw + 1, base_y - 4, cx + hw - 1, base_y - 3, CREAM)
        pset(img, cx, base_y - 4, darken(col, 30))
        pset(img, cx, base_y - 3, darken(col, 30))


def mug(img, x, y, col=WOOD_M, foam=True):
    """Mug standing with base at y, top-left at x."""
    rect(img, x, y - 6, x + 5, y, col)
    rect(img, x, y - 6, x, y, lighten(col, 34))
    rect(img, x + 5, y - 6, x + 5, y, darken(col, 34))
    rect(img, x + 1, y - 7, x + 4, y - 7, IRON_L)
    if foam:
        rect(img, x + 1, y - 8, x + 4, y - 8, CREAM)
        pset(img, x + 1, y - 9, CREAM)
    # handle
    rect(img, x + 6, y - 5, x + 7, y - 5, col)
    rect(img, x + 7, y - 5, x + 7, y - 2, col)
    rect(img, x + 6, y - 2, x + 7, y - 2, col)


def plate(img, cx, cy, rx, ry, base=CREAM):
    ell(img, cx - rx, cy - ry, cx + rx, cy + ry, base)
    ell(img, cx - rx + 1, cy - ry + 1, cx + rx - 1, cy + ry - 1, lighten(base, 8))
    ImageDraw.Draw(img).ellipse([cx - rx + 3, cy - ry + 2, cx + rx - 3, cy + ry - 2], outline=CREAM_D, width=1)


def fruit_bowl(img, cx, cy):
    ell(img, cx - 8, cy - 4, cx + 8, cy + 2, WOOD_D)
    ell(img, cx - 8, cy - 5, cx + 8, cy + 1, WOOD_M)
    ell(img, cx - 6, cy - 5, cx + 6, cy - 1, (70, 42, 28, 255))
    for (dx, dy, c) in [(-4, -5, RED_L), (0, -7, (214, 160, 60, 255)), (4, -5, GREEN_L), (-1, -4, RED), (3, -3, (214, 160, 60, 255))]:
        ell(img, cx + dx - 2, cy + dy - 2, cx + dx + 2, cy + dy + 2, c)
        pset(img, cx + dx - 1, cy + dy - 1, lighten(c, 50))


# ------------------------------------------------------------------ interior furniture

def bookshelf(name, potions=False, seed=31):
    W, H = 64, 92
    img = im(W, H)
    # dark back panel
    rect(img, 6, 8, 57, 84, (40, 28, 26, 255))
    rows = [(11, 29), (33, 51), (55, 73), (76, 84)]
    for (y0, y1) in rows:
        rect(img, 8, y0, 55, y1, (54, 38, 30, 255))
        rect(img, 8, y0, 55, y0 + 1, (34, 24, 24, 255))
        # back board seams
        for bx in (22, 40):
            rect(img, bx, y0 + 1, bx, y1 - 1, (46, 32, 28, 255))
    rng = random.Random(seed)
    bookcols = [(150, 54, 48), (188, 96, 62), (64, 104, 150), (84, 140, 96), (180, 140, 62),
                (120, 80, 150), (208, 182, 132), (70, 140, 140), (160, 96, 60), (96, 60, 120)]
    if not potions:
        for r, (y0, y1) in enumerate(rows[:3]):
            x = 9
            while x < 53:
                if rng.random() < 0.09:
                    x += rng.randint(3, 5)
                    continue
                bw = rng.choice([2, 2, 3, 3, 4])
                bh = rng.randint((y1 - y0) - 11, (y1 - y0) - 3)
                if x + bw > 55:
                    break
                c = bookcols[rng.randrange(len(bookcols))]
                top = y1 - bh
                rect(img, x, top, x + bw - 1, y1, c)
                rect(img, x, top, x, top, lighten(c, 50))
                rect(img, x, top, x, y1 - 1, lighten(c, 28))
                rect(img, x + bw - 1, top, x + bw - 1, y1, darken(c, 30))
                if rng.random() < 0.55:
                    rect(img, x, top + 3, x + bw - 1, top + 3, GOLD)
                    if bw >= 3:
                        rect(img, x + 1, top + 6, x + bw - 2, top + 6, GOLD_D)
                x += bw + (1 if rng.random() < 0.22 else 0)
            # a leaning book at the end
            if r < 2:
                rect(img, 50, y1 - 11, 53, y1, bookcols[(r * 3 + 2) % len(bookcols)])
                rect(img, 51, y1 - 12, 54, y1 - 11, bookcols[(r * 3 + 2) % len(bookcols)])
        # bottom row: boxes, scrolls, jars
        y0, y1 = rows[3]
        wood_panel(img, 9, 77, 25, y1 - 1, WOOD_M, True, seed + 3)
        rect(img, 17, 77, 17, y1 - 1, WOOD_D)
        rect(img, 14, 79, 20, 80, GOLD_D)
        # rolled scrolls
        for i, c in enumerate([CREAM, (226, 204, 160, 255), CREAM_D]):
            rect(img, 28, y1 - 2 - i * 2, 33, y1 - 1 - i * 2, c)
            rect(img, 27, y1 - 2 - i * 2, 27, y1 - 1 - i * 2, darken(c, 40))
            rect(img, 34, y1 - 2 - i * 2, 34, y1 - 1 - i * 2, darken(c, 30))
        bottle(img, 41, y1, 6, 8, GREEN, False)
        bottle(img, 49, y1, 6, 7, PURPLE, False)
    else:
        # potion shop shelves: rows of colourful bottles, jars, boxes and small sacks
        cols = [RED_L, BLUE_L, GREEN_L, PURPLE_L, GOLD, TEAL_L, (226, 120, 170, 255)]
        for r, (y0, y1) in enumerate(rows):
            x = 11
            k = 0
            while x < 53:
                c = cols[(r * 3 + k) % len(cols)]
                if r == 3:
                    if k % 2 == 0:
                        wood_panel(img, x - 1, y1 - 9, min(54, x + 8), y1 - 1, WOOD_M, True, seed + k)
                        rect(img, x + 2, y1 - 6, min(53, x + 5), y1 - 6, GOLD_D)
                        x += 11
                    else:
                        bottle(img, x + 2, y1, 6, 7, c)
                        x += 8
                else:
                    tall = rng.randint(8, (y1 - y0) - 3)
                    wid = rng.choice([5, 6, 6, 7])
                    shapes = rng.random()
                    if shapes < 0.2:
                        # jar with lid
                        rect(img, x, y1 - tall, x + wid, y1, darken(c, 30))
                        rect(img, x + 1, y1 - tall + 1, x + wid - 2, y1 - 1, c)
                        rect(img, x + 1, y1 - tall, x + wid - 1, y1 - tall, GOLD_D)
                        pset(img, x + 2, y1 - tall + 3, lighten(c, 70))
                    else:
                        bottle(img, x + wid // 2, y1, wid, tall, c)
                    x += wid + rng.randint(2, 4)
                k += 1
    # shelf boards
    for (y0, y1) in rows:
        rect(img, 7, y1 + 1, 56, y1 + 2, WOOD_M)
        rect(img, 7, y1 + 1, 56, y1 + 1, WOOD_HL)
    # side posts
    rect(img, 2, 6, 7, 86, WOOD)
    rect(img, 2, 6, 3, 86, WOOD_L)
    rect(img, 6, 6, 7, 86, WOOD_D)
    rect(img, 56, 6, 61, 86, WOOD)
    rect(img, 56, 6, 57, 86, WOOD_M)
    rect(img, 60, 6, 61, 86, darken(WOOD_D, 8))
    # cornice
    rect(img, 1, 2, 62, 7, WOOD_M)
    rect(img, 1, 2, 62, 2, WOOD_HL)
    rect(img, 2, 3, 61, 4, WOOD_L)
    rect(img, 1, 6, 62, 7, WOOD_D)
    rect(img, 28, 4, 35, 5, WOOD_D)
    rect(img, 31, 4, 32, 5, GOLD_D)
    # plinth and feet
    rect(img, 1, 85, 62, 89, WOOD_D)
    rect(img, 1, 85, 62, 86, WOOD_M)
    rect(img, 2, 87, 8, 89, WOOD_D)
    rect(img, 55, 87, 61, 89, WOOD_D)
    save(finish(img, shadow=(27, 88, 4)), name)


def bed(name, quilt, quilt_l, quilt_d, accent, seed=5):
    W, H = 58, 90
    img = im(W, H)
    rng = random.Random(seed)
    # bed frame behind mattress
    wood_panel(img, 4, 22, 53, 82, WOOD, True, seed)
    # headboard
    wood_panel(img, 6, 6, 51, 26, WOOD_M, True, seed + 1)
    rect(img, 6, 6, 51, 7, WOOD_HL)
    rect(img, 8, 4, 49, 5, WOOD_L)
    rect(img, 8, 4, 49, 4, WOOD_HL)
    # carved diamond on headboard
    for i in range(6):
        rect(img, 28 - i, 12 + i, 28 + i, 12 + i, WOOD_L)
        rect(img, 28 - i, 22 - i, 28 + i, 22 - i, WOOD_D)
    rect(img, 27, 15, 29, 19, accent)
    pset(img, 28, 16, lighten(accent, 60))
    # posts with finials
    for px in (3, 51):
        rect(img, px, 2, px + 3, 20, WOOD_M)
        rect(img, px, 2, px, 20, WOOD_L)
        rect(img, px + 3, 2, px + 3, 20, WOOD_D)
        ell(img, px - 1, 0, px + 4, 5, GOLD_D)
        ell(img, px, 0, px + 3, 4, GOLD)
        pset(img, px + 1, 1, GOLD_L)
    # mattress
    rect(img, 8, 27, 49, 66, CREAM)
    rect(img, 8, 27, 49, 29, (252, 244, 224, 255))
    rect(img, 8, 27, 8, 66, CREAM_D)
    rect(img, 49, 27, 49, 66, CREAM_D)
    rect(img, 8, 64, 49, 66, (206, 188, 152, 255))
    # pillow
    ell(img, 12, 28, 30, 42, (250, 244, 230, 255))
    ell(img, 13, 29, 29, 41, (255, 252, 242, 255))
    rect(img, 12, 35, 29, 35, (222, 208, 182, 255))
    ell(img, 31, 28, 46, 41, (244, 236, 218, 255))
    rect(img, 31, 34, 45, 34, (218, 204, 176, 255))
    rect(img, 21, 30, 22, 33, (228, 214, 188, 255))
    # quilt: folded band then patchwork body with a drape
    rect(img, 6, 42, 51, 78, quilt_d)
    rect(img, 7, 42, 50, 46, quilt_l)           # folded top sheet
    rect(img, 7, 42, 50, 42, lighten(quilt_l, 26))
    rect(img, 7, 46, 50, 47, quilt_d)
    cell = 11
    for gy in range(48, 78, cell):
        for gx in range(6, 52, cell):
            col = quilt if ((gx // cell) + (gy // cell)) % 2 == 0 else quilt_l
            # diamond motif
            for dy in range(min(cell - 1, 78 - gy)):
                for dx in range(min(cell - 1, 52 - gx)):
                    qx, qy = gx + dx, gy + dy
                    if qx < 6 or qx > 51 or qy > 78:
                        continue
                    d = abs(dx - cell // 2) + abs(dy - cell // 2)
                    c = col
                    if d == 4:
                        c = accent
                    elif d == 5:
                        c = darken(col, 26) if d % 2 else darken(col, 18)
                    elif d == 1:
                        c = lighten(col, 30)
                    pset(img, qx, qy, c)
    # quilt patches / stitches
    for gy in range(46, 80, cell):
        rect(img, 6, gy, 51, gy, darken(quilt_d, 12))
    for gx in range(6, 53, cell):
        rect(img, gx, 46, gx, 78, darken(quilt_d, 8))
    # side drape folds and shadow
    rect(img, 6, 44, 7, 79, darken(quilt_d, 18))
    rect(img, 50, 44, 51, 79, darken(quilt_d, 20))
    for dx in (14, 26, 38, 46):
        rect(img, dx, 48, dx, 78, darken(quilt_d, 22) if dx % 4 == 2 else mix(quilt, quilt_d, 0.4))
    rect(img, 7, 77, 50, 79, darken(quilt_d, 26))
    # ragged bottom edge
    for x in range(7, 51):
        if rng.random() < 0.22:
            pset(img, x, 80, quilt_d)
    # footboard
    wood_panel(img, 5, 78, 52, 86, WOOD_M, True, seed + 4)
    rect(img, 5, 78, 52, 79, WOOD_HL)
    rect(img, 5, 86, 52, 87, WOOD_D)
    for px in (3, 51):
        rect(img, px, 76, px + 3, 88, WOOD_M)
        rect(img, px, 76, px, 88, WOOD_L)
        ell(img, px - 1, 74, px + 4, 78, GOLD)
        pset(img, px + 1, 75, GOLD_L)
    save(finish(img, shadow=(26, 87, 4)), name)


def fireplace(name, big=True, seed=7):
    W, H = (108, 92) if big else (86, 82)
    img = im(W, H)
    rng = random.Random(seed)
    cx = W // 2
    # chimney breast
    cw = 30 if big else 24
    for y in range(2, 36, 8):
        for x in range(cx - cw, cx + cw, 12):
            c = mix(STONE_M, STONE_L, rng.random() * 0.6)
            rect(img, x + 1, y, x + 11, y + 6, c)
            rect(img, x + 1, y, x + 11, y, lighten(c, 20))
            rect(img, x + 11, y, x + 11, y + 6, darken(c, 30))
            rect(img, x + 1, y + 6, x + 11, y + 6, darken(c, 30))
    # mantel shelf
    rect(img, 8, 26, W - 9, 35, WOOD_M)
    rect(img, 8, 26, W - 9, 27, WOOD_HL)
    rect(img, 9, 28, W - 10, 31, WOOD_L)
    rect(img, 8, 33, W - 9, 35, WOOD_D)
    # brackets
    for bx in (16, W - 26):
        rect(img, bx, 35, bx + 8, 37, WOOD_D)
        rect(img, bx + 2, 35, bx + 6, 40, WOOD)
        pset(img, bx + 3, 39, WOOD_D)
    # stone surround
    sx0, sx1 = 14, W - 15
    sy0, sy1 = 36, H - 14
    for y in range(sy0, sy1, 9):
        off = 5 if ((y - sy0) // 9) % 2 else 0
        for x in range(sx0 - off, sx1 + 1, 15):
            c = mix(STONE, STONE_M, rng.random() * 0.7)
            ax0 = max(sx0, x + 1)
            ax1 = min(sx1 - 1, x + 13)
            if ax1 <= ax0:
                continue
            rect(img, ax0, y + 1, ax1, min(sy1, y + 8), c)
            rect(img, ax0, y + 1, ax1, y + 1, lighten(c, 24))
            rect(img, ax0, min(sy1, y + 8), ax1, min(sy1, y + 8), darken(c, 28))
            rect(img, ax0, y + 1, ax0, min(sy1, y + 8), lighten(c, 10))
    # firebox arch
    fx0, fx1 = cx - (24 if big else 18), cx + (24 if big else 18)
    fy0 = 47 if big else 49
    rect(img, fx0, fy0, fx1, sy1 - 2, (26, 18, 22, 255))
    ell(img, fx0, fy0 - 8, fx1, fy0 + 8, (26, 18, 22, 255))
    # inner brick rim
    for x in range(fx0 + 2, fx1 - 1, 6):
        rect(img, x, fy0 - 1, x + 3, fy0, (86, 46, 38, 255))
    for y in range(fy0 + 4, sy1 - 2, 5):
        rect(img, fx0 + 1, y, fx0 + 3, y, (80, 44, 38, 255))
        rect(img, fx1 - 3, y, fx1 - 1, y, (80, 44, 38, 255))
    # fire: logs
    sy = sy1 - 3
    rect(img, cx - 15, sy - 5, cx + 12, sy - 2, (92, 56, 34, 255))
    rect(img, cx - 15, sy - 5, cx - 9, sy - 3, (150, 100, 58, 255))
    rect(img, cx - 9, sy - 5, cx - 8, sy - 2, (66, 40, 26, 255))
    rect(img, cx - 12, sy - 2, cx + 15, sy, (78, 46, 28, 255))
    rect(img, cx - 12, sy - 2, cx - 6, sy - 1, (136, 88, 50, 255))
    # ember bed
    rect(img, cx - 14, sy - 1, cx + 14, sy, FIRE_R)
    for i in range(9):
        pset(img, cx + rng.randint(-14, 14), sy - 1, rng.choice([FIRE_O, FIRE_Y, FIRE_R]))
    # flames
    flame(img, cx - 8, sy - 2, 10, 15, seed + 1)
    flame(img, cx + 2, sy - 2, 12, 22, seed + 2)
    flame(img, cx + 10, sy - 2, 8, 12, seed + 3)
    ell(img, cx - 16, sy - 6, cx + 16, sy, (255, 150, 60, 34))
    # hearth slab
    rect(img, 5, sy1 - 2, W - 6, H - 6, STONE_M)
    rect(img, 5, sy1 - 2, W - 6, sy1 - 1, STONE_HL)
    rect(img, 5, sy1, W - 6, sy1 + 1, STONE_L)
    rect(img, 5, H - 7, W - 6, H - 6, STONE_D)
    rect(img, 5, sy1 - 2, 5, H - 6, darken(STONE_D, 10))
    rect(img, W - 6, sy1 - 2, W - 6, H - 6, darken(STONE_D, 10))
    # mantel ornaments: candles, framed picture, urn, small lantern
    candle(img, 22, 27, 8)
    candle(img, 92, 27, 7) if big else candle(img, 74, 27, 7)
    # small framed picture on the mantel
    px0 = cx - 24 if big else cx - 20
    rect(img, px0, 18, px0 + 12, 27, GOLD_D)
    rect(img, px0 + 1, 19, px0 + 11, 26, (72, 104, 128, 255))
    rect(img, px0 + 2, 23, px0 + 10, 25, (70, 104, 66, 255))
    rect(img, px0 + 6, 20, px0 + 7, 21, GOLD_L)
    if big:
        # little mantel clock
        rect(img, cx - 5, 16, cx + 5, 27, WOOD_D)
        ell(img, cx - 4, 16, cx + 4, 24, CREAM)
        pset(img, cx, 20, IRON)
        rect(img, cx, 17, cx, 20, IRON)
        rect(img, cx, 20, cx + 2, 20, IRON)
        rect(img, cx - 6, 26, cx + 6, 27, WOOD_D)
        # urn with dried twigs
        rect(img, cx + 10, 21, cx + 16, 27, (128, 84, 60, 255))
        rect(img, cx + 11, 22, cx + 13, 25, (176, 126, 90, 255))
        rect(img, cx + 11, 22, cx + 11, 27, (164, 112, 80, 255))
        rect(img, cx + 12, 15, cx + 13, 20, (88, 120, 72, 255))
        pset(img, cx + 11, 16, (122, 168, 98, 255))
        pset(img, cx + 14, 14, (122, 168, 98, 255))
        pset(img, cx + 15, 17, (88, 120, 72, 255))
    # warm glow on the floor in front of the firebox
    ell(img, cx - 22, sy - 4, cx + 22, sy + 3, (255, 168, 80, 26))
    save(finish(img, shadow=(W // 2 - 8, H - 3, 4)), name)


def counter_shop():
    W, H = 180, 60
    img = im(W, H)
    # front body
    rect(img, 3, 20, W - 4, 52, TEAL_D)
    rect(img, 5, 22, W - 6, 50, TEAL)
    # inset panels
    for i, x0 in enumerate(range(10, W - 22, 27)):
        rect(img, x0, 25, x0 + 21, 46, TEAL_D)
        rect(img, x0 + 1, 26, x0 + 20, 45, darken(TEAL, 12))
        rect(img, x0 + 3, 28, x0 + 18, 43, TEAL)
        rect(img, x0 + 3, 28, x0 + 18, 28, TEAL_L)
        rect(img, x0 + 8, 35, x0 + 13, 39, TEAL_D)
        rect(img, x0 + 9, 36, x0 + 12, 36, GOLD_D)
        rect(img, x0 + 9, 38, x0 + 12, 38, GOLD_D)
    # gold corner trims
    rect(img, 5, 22, 6, 50, GOLD_D)
    rect(img, W - 7, 22, W - 6, 50, GOLD_D)
    # base plinth
    rect(img, 1, 51, W - 2, 56, WOOD_D)
    rect(img, 1, 51, W - 2, 52, WOOD_M)
    rect(img, 6, 56, 16, 57, WOOD_D)
    rect(img, W - 17, 56, W - 7, 57, WOOD_D)
    # counter top: thick wooden slab with overhang
    rect(img, 0, 12, W - 1, 23, WOOD)
    rect(img, 0, 12, W - 1, 13, WOOD_HL)
    rect(img, 1, 14, W - 2, 16, WOOD_L)
    rect(img, 0, 17, W - 1, 18, WOOD_M)
    rect(img, 0, 19, W - 1, 23, WOOD_D)
    rect(img, 2, 21, W - 3, 22, darken(WOOD_D, 12))
    for x in range(18, W - 6, 34):
        rect(img, x, 15, x + 12, 15, darken(WOOD_L, 30))
    # brass studs on front edge
    for x in range(12, W - 6, 27):
        pset(img, x, 17, GOLD)
        pset(img, x, 18, GOLD_D)
    # --- wares on the counter top (stand on y=12) ---
    by = 13
    # potion bottles cluster (left)
    bottle(img, 12, by, 7, 10, RED_L)
    bottle(img, 21, by, 7, 12, BLUE_L)
    bottle(img, 30, by, 6, 8, GREEN_L)
    bottle(img, 38, by, 6, 9, PURPLE_L)
    bottle(img, 46, by, 5, 7, GOLD)
    # a little boxed set
    rect(img, 52, by - 5, 62, by, WOOD_M)
    rect(img, 52, by - 5, 62, by - 5, WOOD_HL)
    rect(img, 56, by - 5, 58, by, GOLD_D)
    # brass scales (centre)
    cx = 78
    rect(img, cx - 1, by - 14, cx + 1, by, GOLD_D)
    rect(img, cx - 1, by - 14, cx, by, GOLD)
    rect(img, cx - 10, by - 13, cx + 10, by - 13, GOLD)
    pset(img, cx, by - 15, GOLD_L)
    for dx in (-9, 9):
        pset(img, cx + dx, by - 12, GOLD_D)
        pset(img, cx + dx, by - 11, GOLD_D)
        ell(img, cx + dx - 4, by - 10, cx + dx + 4, by - 8, GOLD)
        ell(img, cx + dx - 3, by - 10, cx + dx + 3, by - 9, GOLD_L)
    # coin tray
    rect(img, 94, by - 4, 110, by, WOOD_D)
    rect(img, 95, by - 3, 109, by, WOOD_M)
    for i, x in enumerate((97, 101, 105)):
        ell(img, x, by - 5, x + 3, by - 2, GOLD)
        pset(img, x + 1, by - 4, GOLD_L)
    # open ledger and quill
    rect(img, 115, by - 3, 135, by, CREAM)
    rect(img, 115, by - 3, 135, by - 3, (252, 244, 224, 255))
    rect(img, 125, by - 3, 125, by, CREAM_D)
    for y in (by - 1, by - 2):
        for x in (118, 121, 128, 131):
            pset(img, x, y, (146, 128, 112, 255))
    rect(img, 132, by - 9, 136, by - 5, CREAM)
    rect(img, 134, by - 8, 135, by - 6, (198, 176, 138, 255))
    # small candle lantern
    candle(img, 146, by, 6)
    # tiny potted sprig
    rect(img, 156, by - 3, 162, by, (146, 86, 60, 255))
    rect(img, 157, by - 4, 157, by - 7, GREEN)
    pset(img, 156, by - 6, GREEN_L)
    pset(img, 159, by - 8, GREEN_L)
    pset(img, 161, by - 6, GREEN)
    # hanging price tags on the front edge
    for tx, c in ((26, CREAM), (78, GOLD_L), (130, CREAM)):
        rect(img, tx, 24, tx + 5, 28, c)
        pset(img, tx + 2, 25, WOOD_D)
    save(finish(img, shadow=(W // 2 - 10, 55, 5)), "in_counter_shop")


def ledger_desk():
    W, H = 58, 46
    img = im(W, H)
    # legs
    rect(img, 6, 34, 10, 42, WOOD_D)
    rect(img, 47, 34, 51, 42, WOOD_D)
    rect(img, 6, 34, 7, 42, WOOD)
    # desk body / slanted top
    wood_panel(img, 3, 14, 54, 26, WOOD, True, 12)
    rect(img, 5, 26, 52, 34, WOOD_D)
    rect(img, 8, 27, 30, 33, WOOD)
    rect(img, 8, 27, 30, 28, WOOD_L)
    rect(img, 18, 30, 20, 31, GOLD)
    rect(img, 34, 27, 49, 33, WOOD)
    rect(img, 34, 27, 49, 28, WOOD_L)
    rect(img, 40, 30, 43, 31, GOLD)
    # sloped writing surface (lighter top)
    rect(img, 4, 10, 53, 15, WOOD_M)
    rect(img, 4, 10, 53, 10, WOOD_HL)
    rect(img, 5, 11, 52, 13, WOOD_L)
    rect(img, 4, 15, 53, 15, WOOD_D)
    by = 11
    # open ledger with ribbon
    rect(img, 12, by - 4, 34, by, CREAM)
    rect(img, 12, by - 4, 34, by - 4, (252, 244, 224, 255))
    rect(img, 23, by - 4, 23, by, CREAM_D)
    rect(img, 11, by - 4, 11, by, GOLD_D)
    rect(img, 35, by - 4, 35, by, GOLD_D)
    for y in (by - 2, by - 1):
        for x in (15, 18, 26, 29, 32):
            pset(img, x, y, (146, 128, 112, 255))
    rect(img, 22, by - 3, 23, by + 1, RED)
    # ink bottle + quill
    rect(img, 38, by - 4, 42, by, (28, 24, 36, 255))
    rect(img, 38, by - 4, 40, by - 3, BLUE_D)
    rect(img, 40, by - 9, 41, by - 5, CREAM)
    pset(img, 42, by - 10, CREAM)
    pset(img, 43, by - 11, (252, 244, 224, 255))
    pset(img, 39, by - 8, CREAM_D)
    # candle
    candle(img, 48, by, 6)
    # small stack of papers on the corner
    rect(img, 4, by - 2, 10, by, CREAM)
    rect(img, 5, by - 3, 11, by - 1, (226, 208, 174, 255))
    pset(img, 7, by - 2, (146, 128, 112, 255))
    save(finish(img, shadow=(22, 42, 4)), "in_ledger_desk")


def weapon_rack():
    W, H = 48, 72
    img = im(W, H)
    # stand feet
    rect(img, 4, 62, 43, 66, WOOD_D)
    rect(img, 4, 62, 43, 63, WOOD_M)
    rect(img, 8, 66, 16, 68, WOOD_D)
    rect(img, 31, 66, 39, 68, WOOD_D)
    # back board
    wood_panel(img, 8, 8, 39, 62, WOOD, True, 14)
    rect(img, 8, 8, 39, 9, WOOD_HL)
    rect(img, 20, 14, 27, 20, WOOD_D)
    rect(img, 21, 15, 26, 19, WOOD_M)
    # top rail
    rect(img, 4, 6, 43, 10, WOOD_M)
    rect(img, 4, 6, 43, 6, WOOD_HL)
    rect(img, 4, 10, 43, 10, WOOD_D)
    ell(img, 2, 4, 7, 9, GOLD_D)
    ell(img, 41, 4, 46, 9, GOLD_D)
    # sword (left)
    rect(img, 14, 14, 16, 50, SILVER)
    rect(img, 14, 14, 14, 50, (236, 240, 246, 255))
    rect(img, 16, 14, 16, 50, SILVER_D)
    rect(img, 15, 11, 15, 14, SILVER)
    pset(img, 15, 10, SILVER_D)
    rect(img, 10, 50, 20, 52, GOLD)
    rect(img, 10, 50, 20, 50, GOLD_L)
    rect(img, 14, 53, 16, 60, (110, 68, 42, 255))
    rect(img, 15, 56, 15, 58, GOLD_D)
    ell(img, 13, 59, 17, 62, GOLD_D)
    # spear (centre)
    rect(img, 23, 12, 24, 58, WOOD_M)
    rect(img, 23, 12, 23, 58, WOOD_L)
    for y in range(18, 58, 9):
        rect(img, 23, y, 24, y, RED)
    rect(img, 22, 6, 25, 12, SILVER)
    rect(img, 22, 6, 22, 12, (236, 240, 246, 255))
    rect(img, 25, 6, 25, 12, SILVER_D)
    pset(img, 23, 5, SILVER)
    pset(img, 24, 5, SILVER)
    # axe (right)
    rect(img, 34, 16, 35, 58, WOOD_M)
    rect(img, 34, 16, 34, 58, WOOD_L)
    rect(img, 30, 15, 40, 17, IRON)
    ell(img, 30, 12, 36, 24, IRON)
    rect(img, 30, 14, 36, 22, IRON)
    rect(img, 30, 14, 31, 22, IRON_L)
    ell(img, 32, 14, 35, 21, (92, 96, 114, 255))
    rect(img, 30, 15, 30, 21, IRON_HL)
    # leather straps holding weapons
    rect(img, 9, 40, 38, 42, (98, 62, 38, 255))
    rect(img, 9, 40, 38, 40, (140, 96, 58, 255))
    rect(img, 9, 36, 38, 37, (98, 62, 38, 255))
    for x in (11, 22, 34):
        pset(img, x, 40, GOLD)
    save(finish(img, shadow=(19, 68, 4)), "in_rack")


def sacks():
    W, H = 40, 38
    img = im(W, H)
    # rear sack
    ell(img, 14, 10, 37, 34, (162, 128, 84, 255))
    rect(img, 15, 22, 36, 33, (162, 128, 84, 255))
    ell(img, 17, 12, 34, 28, (188, 152, 102, 255))
    rect(img, 22, 8, 27, 12, (140, 108, 70, 255))
    rect(img, 20, 9, 29, 10, (108, 80, 52, 255))
    rect(img, 17, 29, 35, 33, (138, 108, 70, 255))
    for x in (20, 26, 31):
        pset(img, x, 19, (152, 120, 78, 255))
        pset(img, x, 24, (152, 120, 78, 255))
    # front sack, open with produce
    ell(img, 3, 18, 25, 35, (176, 140, 92, 255))
    ell(img, 5, 20, 23, 33, (202, 166, 114, 255))
    rect(img, 6, 33, 23, 35, (140, 108, 70, 255))
    ell(img, 6, 13, 22, 23, (110, 82, 54, 255))
    for (dx, dy, c) in ((9, 16, (210, 160, 64, 255)), (13, 15, (206, 150, 60, 255)), (16, 17, (190, 136, 54, 255)), (11, 18, (224, 178, 80, 255))):
        ell(img, dx - 2, dy - 2, dx + 2, dy + 2, c)
        pset(img, dx - 1, dy - 1, lighten(c, 50))
    rect(img, 3, 22, 5, 30, (146, 114, 74, 255))
    # patch
    rect(img, 14, 26, 19, 29, (150, 118, 78, 255))
    rect(img, 15, 27, 18, 28, (182, 148, 100, 255))
    save(finish(img, shadow=(17, 35, 4)), "in_sacks")


def table_round(name="in_table", cloth=(190, 154, 100, 255)):
    W, H = 60, 48
    img = im(W, H)
    # pedestal & feet
    rect(img, 27, 28, 32, 40, WOOD_D)
    rect(img, 27, 28, 28, 40, WOOD)
    rect(img, 22, 40, 37, 42, WOOD_D)
    rect(img, 22, 40, 37, 40, WOOD_M)
    rect(img, 25, 42, 28, 44, WOOD_D)
    rect(img, 32, 42, 35, 44, WOOD_D)
    # table top ellipse
    ell(img, 2, 8, 57, 34, WOOD_D)
    ell(img, 2, 6, 57, 31, WOOD)
    ell(img, 4, 8, 55, 29, WOOD_M)
    ell(img, 6, 10, 53, 27, WOOD_L)
    # plank lines
    for y in (13, 18, 23):
        rect(img, 8 + (y % 3), y, 51 - (y % 3), y, darken(WOOD_M, 24))
    ell(img, 10, 11, 30, 20, lighten(WOOD_M, 18))
    # runner cloth edge at front
    rect(img, 22, 22, 37, 30, cloth)
    rect(img, 22, 22, 37, 23, lighten(cloth, 40))
    rect(img, 22, 29, 37, 30, darken(cloth, 50))
    for x in (23, 25, 34, 36):
        rect(img, x, 25, x, 29, darken(cloth, 26))
    # items on the table (back to front)
    # jug
    ell(img, 13, 7, 22, 18, (118, 92, 66, 255))
    rect(img, 15, 5, 19, 9, (118, 92, 66, 255))
    rect(img, 14, 12, 15, 16, (158, 130, 96, 255))
    rect(img, 20, 11, 23, 15, (94, 72, 52, 255))
    rect(img, 18, 5, 19, 5, (158, 130, 96, 255))
    # plate with bread & cheese
    plate(img, 34, 20, 11, 5)
    rect(img, 27, 16, 34, 20, (206, 158, 90, 255))
    rect(img, 27, 16, 34, 16, (234, 196, 130, 255))
    rect(img, 28, 18, 33, 18, (176, 130, 72, 255))
    rect(img, 36, 17, 42, 21, (236, 190, 92, 255))
    rect(img, 36, 17, 42, 17, (252, 224, 140, 255))
    pset(img, 39, 19, (196, 146, 60, 255))
    pset(img, 37, 20, (196, 146, 60, 255))
    # mug
    mug(img, 44, 17, WOOD_M)
    # candle in a small holder
    candle(img, 20, 22, 6)
    save(finish(img, shadow=(25, 44, 4)), name)


def chair(name="in_chair", cushion=RED):
    W, H = 22, 32
    img = im(W, H)
    # back posts
    rect(img, 2, 2, 4, 24, WOOD_M)
    rect(img, 2, 2, 2, 24, WOOD_L)
    rect(img, 17, 2, 19, 24, WOOD_M)
    rect(img, 19, 2, 19, 24, WOOD_D)
    ell(img, 1, 0, 5, 4, WOOD_M)
    ell(img, 16, 0, 20, 4, WOOD_M)
    # slats
    rect(img, 3, 5, 18, 8, WOOD_M)
    rect(img, 3, 5, 18, 5, WOOD_HL)
    rect(img, 3, 10, 18, 12, WOOD)
    rect(img, 3, 10, 18, 10, WOOD_L)
    # seat cushion
    rect(img, 3, 17, 18, 22, cushion)
    rect(img, 3, 17, 18, 18, lighten(cushion, 46))
    rect(img, 3, 21, 18, 22, darken(cushion, 44))
    rect(img, 3, 17, 3, 22, darken(cushion, 20))
    rect(img, 18, 17, 18, 22, darken(cushion, 30))
    pset(img, 10, 19, GOLD_D)
    pset(img, 11, 19, GOLD)
    # seat frame
    rect(img, 2, 22, 19, 24, WOOD)
    rect(img, 2, 22, 19, 22, WOOD_HL)
    rect(img, 2, 24, 19, 24, WOOD_D)
    # legs
    rect(img, 3, 25, 5, 30, WOOD_M)
    rect(img, 3, 25, 3, 30, WOOD_L)
    rect(img, 16, 25, 18, 30, WOOD_M)
    rect(img, 18, 25, 18, 30, WOOD_D)
    rect(img, 8, 26, 13, 27, WOOD_D)
    save(finish(img, shadow=(8, 30, 3)), name)


def armchair(name="in_armchair", fabric=GREEN, fabric_d=GREEN_D, fabric_l=GREEN_L, accent=GOLD):
    W, H = 44, 42
    img = im(W, H)
    # back
    ell(img, 8, 2, 35, 28, fabric_d)
    rect(img, 9, 12, 34, 28, fabric_d)
    ell(img, 9, 3, 34, 26, fabric)
    ell(img, 11, 5, 31, 23, fabric_l)
    # wing arms
    ell(img, 2, 14, 14, 34, fabric_d)
    rect(img, 3, 22, 12, 33, fabric_d)
    ell(img, 3, 15, 13, 31, fabric)
    ell(img, 5, 17, 11, 28, fabric_l)
    ell(img, 30, 14, 42, 34, fabric_d)
    rect(img, 32, 22, 41, 33, fabric_d)
    ell(img, 31, 15, 41, 31, fabric)
    ell(img, 33, 17, 39, 28, fabric_l)
    # seat cushion
    rect(img, 10, 24, 33, 33, fabric)
    rect(img, 10, 24, 33, 25, fabric_l)
    rect(img, 10, 32, 33, 33, fabric_d)
    rect(img, 10, 24, 10, 33, fabric_l)
    rect(img, 33, 24, 33, 33, fabric_d)
    pset(img, 21, 27, fabric_d)
    pset(img, 22, 27, fabric_d)
    pset(img, 21, 30, fabric_d)
    pset(img, 22, 30, fabric_d)
    # little pillow
    ell(img, 15, 17, 29, 29, CREAM)
    ell(img, 16, 18, 28, 28, (250, 242, 224, 255))
    rect(img, 21, 20, 23, 26, accent)
    pset(img, 22, 21, lighten(accent, 60))
    rect(img, 15, 23, 29, 23, CREAM_D)
    # base & feet
    rect(img, 6, 33, 38, 37, WOOD_D)
    rect(img, 6, 33, 38, 34, WOOD_M)
    rect(img, 5, 34, 8, 39, WOOD_D)
    rect(img, 36, 34, 39, 39, WOOD_D)
    # arms rolled cushion
    ell(img, 1, 27, 12, 35, fabric)
    ell(img, 32, 27, 43, 35, fabric)
    pset(img, 4, 29, fabric_l)
    pset(img, 38, 29, fabric_l)
    save(finish(img, shadow=(18, 39, 4)), name)


def wardrobe():
    W, H = 64, 92
    img = im(W, H)
    # body
    wood_panel(img, 5, 8, 58, 84, WOOD, True, 21)
    # crown
    rect(img, 3, 4, 60, 9, WOOD_M)
    rect(img, 3, 4, 60, 4, WOOD_HL)
    rect(img, 4, 5, 59, 6, WOOD_L)
    rect(img, 3, 8, 60, 9, WOOD_D)
    ell(img, 26, 1, 38, 7, WOOD_L)
    ell(img, 28, 2, 36, 6, WOOD_M)
    rect(img, 30, 3, 33, 4, GOLD_D)
    pset(img, 31, 3, GOLD)
    # double doors
    rect(img, 8, 11, 31, 80, WOOD_M)
    rect(img, 32, 11, 55, 80, WOOD_M)
    for (x0, x1) in ((10, 29), (34, 53)):
        rect(img, x0, 13, x1, 42, WOOD)
        rect(img, x0, 13, x1, 13, WOOD_L)
        rect(img, x0, 13, x0, 42, WOOD_L)
        rect(img, x0, 42, x1, 42, WOOD_D)
        rect(img, x1, 13, x1, 42, WOOD_D)
        rect(img, x0 + 3, 17, x1 - 3, 38, WOOD_M)
        rect(img, x0 + 3, 17, x1 - 3, 17, WOOD_D)
        rect(img, x0 + 3, 38, x1 - 3, 38, WOOD_L)
        # carved diamond in top panel
        for i in range(5):
            rect(img, (x0 + x1) // 2 - i, 26 + i, (x0 + x1) // 2 + i, 26 + i, WOOD_L if i < 3 else WOOD_D)
            rect(img, (x0 + x1) // 2 - i, 36 - i, (x0 + x1) // 2 + i, 36 - i, WOOD_D)
        pset(img, (x0 + x1) // 2, 30, GOLD_D)
        # lower tall panel
        rect(img, x0, 45, x1, 78, WOOD)
        rect(img, x0, 45, x1, 45, WOOD_L)
        rect(img, x0, 45, x0, 78, WOOD_L)
        rect(img, x0, 78, x1, 78, WOOD_D)
        rect(img, x1, 45, x1, 78, WOOD_D)
        rect(img, x0 + 3, 49, x1 - 3, 74, WOOD_M)
        rect(img, x0 + 3, 49, x1 - 3, 49, WOOD_D)
        rect(img, x0 + 3, 74, x1 - 3, 74, WOOD_L)
        for i in range(6):
            pset(img, (x0 + x1) // 2 - 3 + (i % 2), 55 + i, WOOD_L if i % 2 == 0 else WOOD_D)
    # centre seam and brass handles
    rect(img, 31, 11, 32, 80, WOOD_D)
    rect(img, 31, 11, 31, 80, (70, 44, 28, 255))
    for hx in (27, 35):
        rect(img, hx, 44, hx + 1, 50, GOLD_D)
        rect(img, hx, 45, hx, 49, GOLD)
        pset(img, hx, 45, GOLD_L)
        pset(img, hx, 49, GOLD_D)
    # hinges
    for hy in (16, 70):
        rect(img, 8, hy, 10, hy + 2, GOLD_D)
        rect(img, 53, hy, 55, hy + 2, GOLD_D)
    # base & feet
    rect(img, 3, 84, 60, 88, WOOD_D)
    rect(img, 3, 84, 60, 85, WOOD_M)
    rect(img, 5, 88, 11, 90, WOOD_D)
    rect(img, 52, 88, 58, 90, WOOD_D)
    # small storage box on top
    rect(img, 40, 0, 50, 4, WOOD_D)
    rect(img, 40, 0, 50, 1, TEAL_L)
    rect(img, 44, 1, 46, 3, GOLD_D)
    save(finish(img, shadow=(27, 89, 4)), "in_wardrobe")


def dresser():
    W, H = 68, 48
    img = im(W, H)
    # legs
    rect(img, 4, 38, 8, 44, WOOD_D)
    rect(img, 59, 38, 63, 44, WOOD_D)
    # body
    wood_panel(img, 2, 16, 65, 40, WOOD, True, 23)
    # drawer row
    rect(img, 5, 18, 31, 26, WOOD_M)
    rect(img, 5, 18, 31, 18, WOOD_L)
    rect(img, 5, 26, 31, 26, WOOD_D)
    rect(img, 35, 18, 62, 26, WOOD_M)
    rect(img, 35, 18, 62, 18, WOOD_L)
    rect(img, 35, 26, 62, 26, WOOD_D)
    for hx in (16, 47):
        rect(img, hx, 21, hx + 3, 23, GOLD_D)
        rect(img, hx + 1, 21, hx + 1, 22, GOLD_L)
    # cupboard doors
    for (x0, x1) in ((5, 32), (35, 62)):
        rect(img, x0, 28, x1, 37, WOOD_M)
        rect(img, x0, 28, x1, 28, WOOD_D)
        rect(img, x0, 28, x0, 37, WOOD_L)
        rect(img, x0, 37, x1, 37, WOOD_D)
        rect(img, x0 + 3, 30, x1 - 3, 35, WOOD)
        rect(img, x0 + 3, 30, x1 - 3, 30, WOOD_L)
    pset(img, 30, 32, GOLD)
    pset(img, 37, 32, GOLD)
    # top slab
    rect(img, 0, 12, 67, 17, WOOD_M)
    rect(img, 0, 12, 67, 12, WOOD_HL)
    rect(img, 1, 13, 66, 14, WOOD_L)
    rect(img, 0, 16, 67, 17, WOOD_D)
    by = 13
    # top items: plates on a stand, jug, fruit bowl, candle
    # plate rack (left)
    rect(img, 8, by - 12, 9, by, WOOD_D)
    plate(img, 14, by - 7, 7, 7)
    plate(img, 22, by - 6, 6, 6, (226, 210, 178, 255))
    pset(img, 14, by - 7, BLUE)
    pset(img, 22, by - 6, RED_L)
    # jug
    ell(img, 30, by - 10, 38, by, (96, 118, 154, 255))
    rect(img, 31, by - 12, 35, by - 8, (96, 118, 154, 255))
    rect(img, 31, by - 9, 32, by - 4, (150, 176, 214, 255))
    rect(img, 37, by - 8, 40, by - 4, (70, 88, 120, 255))
    pset(img, 39, by - 8, (70, 88, 120, 255))
    # fruit bowl
    fruit_bowl(img, 47, by)
    # candle
    candle(img, 60, by, 7)
    save(finish(img, shadow=(30, 44, 4)), "in_dresser")


def plant_fern():
    W, H = 38, 56
    img = im(W, H)
    rng = random.Random(33)
    # fronds first (behind pot)
    cx, cy = 19, 36
    fronds = [(-1.0, -15, 9, 0), (-0.7, -18, 12, 1), (-0.35, -20, 11, 2), (0.0, -21, 13, 3), (0.4, -20, 11, 2),
              (0.75, -18, 12, 1), (1.0, -14, 10, 0), (-1.1, -8, 8, 0), (1.05, -9, 8, 0)]
    for (dirx, dy, ln, shade) in fronds:
        base = (cx + int(dirx * 3), cy)
        tip = (cx + int(dirx * 14), cy + dy)
        for t in range(ln + 1):
            k = t / ln
            x = int(base[0] + (tip[0] - base[0]) * k)
            y = int(base[1] + (tip[1] - base[1]) * k + 3 * math.sin(k * 3.0) * (1 if dirx >= 0 else -1) * 0.3)
            col = [GREEN_D, GREEN, GREEN_L][min(2, shade + (1 if t > ln // 2 else 0))]
            pset(img, x, y, col)
            pset(img, x, y + 1, GREEN_D)
            # leaflets
            if 2 < t < ln:
                side = 1 if t % 2 == 0 else -1
                for l in range(1, 3):
                    lx = x + (side * l if abs(dirx) < 0.8 else 0)
                    ly = y - l + (0 if abs(dirx) < 0.8 else side * l)
                    pset(img, lx, ly, GREEN if l == 1 else GREEN_L)
    # pot
    rect(img, 9, 37, 29, 51, (132, 86, 62, 255))
    rect(img, 9, 45, 29, 51, (112, 70, 52, 255))
    rect(img, 11, 39, 13, 49, (176, 126, 92, 255))
    rect(img, 25, 39, 27, 49, (96, 60, 44, 255))
    rect(img, 7, 34, 31, 38, (158, 108, 76, 255))
    rect(img, 7, 34, 31, 35, (196, 144, 104, 255))
    rect(img, 7, 38, 31, 38, (98, 62, 46, 255))
    # pot band with leaves motif
    rect(img, 10, 43, 28, 44, GOLD_D)
    for x in range(12, 27, 4):
        pset(img, x, 43, GOLD)
    # soil
    rect(img, 10, 35, 28, 36, (66, 44, 34, 255))
    save(finish(img, shadow=(13, 52, 4)), "in_plant_fern")


def plant_flowers():
    W, H = 28, 36
    img = im(W, H)
    # stems & leaves
    for (sx, top) in ((10, 10), (15, 6), (19, 11)):
        rect(img, sx, top, sx, 24, GREEN)
        pset(img, sx - 1, top + 4, GREEN_L)
        pset(img, sx + 1, top + 6, GREEN_L)
        pset(img, sx - 1, top + 8, GREEN)
    pset(img, 8, 20, GREEN_L)
    pset(img, 7, 19, GREEN)
    pset(img, 20, 18, GREEN_L)
    pset(img, 21, 17, GREEN)
    # blossoms
    def blossom(bx, by, c, l):
        for dx, dy in ((0, -2), (-2, 0), (2, 0), (0, 2), (-1, -1), (1, -1), (-1, 1), (1, 1)):
            pset(img, bx + dx, by + dy, c)
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            pset(img, bx + dx, by + dy, l)
        pset(img, bx, by, GOLD_L)
    blossom(15, 6, (232, 120, 140, 255), (250, 176, 186, 255))
    blossom(10, 10, (246, 208, 104, 255), (255, 236, 168, 255))
    blossom(19, 11, (150, 160, 222, 255), (196, 204, 246, 255))
    blossom(6, 17, (232, 120, 140, 255), (250, 176, 186, 255))
    # pot
    rect(img, 7, 25, 21, 34, (166, 96, 66, 255))
    rect(img, 9, 27, 11, 32, (206, 138, 100, 255))
    rect(img, 18, 27, 20, 33, (124, 68, 48, 255))
    rect(img, 5, 22, 23, 26, (190, 114, 78, 255))
    rect(img, 5, 22, 23, 23, (224, 152, 110, 255))
    rect(img, 5, 26, 23, 26, (120, 66, 46, 255))
    save(finish(img, shadow=(9, 35, 3)), "in_plant_flowers")


def herb_rack():
    W, H = 50, 58
    img = im(W, H)
    # wooden frame / ladder shelf with pots and hanging herb bundles
    rect(img, 4, 30, 45, 33, WOOD_M)
    rect(img, 4, 30, 45, 30, WOOD_HL)
    rect(img, 4, 33, 45, 33, WOOD_D)
    rect(img, 5, 33, 9, 53, WOOD)
    rect(img, 5, 33, 5, 53, WOOD_L)
    rect(img, 40, 33, 44, 53, WOOD)
    rect(img, 44, 33, 44, 53, WOOD_D)
    rect(img, 4, 52, 45, 54, WOOD_D)
    # top bar
    rect(img, 6, 6, 43, 9, WOOD_M)
    rect(img, 6, 6, 43, 6, WOOD_HL)
    rect(img, 6, 9, 43, 9, WOOD_D)
    rect(img, 8, 9, 9, 17, WOOD_D)
    rect(img, 40, 9, 41, 17, WOOD_D)
    # hanging herb bundles
    for (bx, c, c2, ln) in ((15, GREEN, GREEN_L, 15), (25, (122, 140, 100, 255), (170, 186, 138, 255), 18), (35, (148, 124, 170, 255), (194, 174, 214, 255), 14)):
        rect(img, bx, 9, bx, 13, (176, 140, 86, 255))
        rect(img, bx - 1, 12, bx + 1, 14, RED)
        for k in range(1, ln):
            y = 14 + k
            half = max(1, (ln - k) // 3 + 1)
            for dx in range(-half, half + 1):
                if abs(dx) <= half and (k + dx) % 3 != 2:
                    pset(img, bx + dx, y, c if (dx + k) % 2 == 0 else c2)
        pset(img, bx, 14 + ln, c)
    # shelf items: jars and pots
    bottle(img, 14, 30, 6, 8, (196, 160, 80, 255), True)
    rect(img, 20, 22, 28, 30, (150, 100, 72, 255))
    rect(img, 21, 23, 22, 29, (198, 146, 108, 255))
    rect(img, 20, 21, 28, 22, (186, 132, 96, 255))
    for dx, dy, c in ((22, 18, GREEN_L), (25, 17, GREEN), (27, 19, GREEN_L), (24, 16, GREEN_D)):
        ell(img, dx - 1, dy - 1, dx + 1, dy + 1, c)
    bottle(img, 34, 30, 7, 10, (86, 140, 146, 255), True)
    rect(img, 38, 26, 43, 30, (160, 120, 80, 255))
    pset(img, 41, 27, CREAM)
    # bottom shelf: stacked pots / seed boxes
    wood_panel(img, 8, 42, 22, 52, WOOD_M, True, 37)
    rect(img, 13, 45, 17, 46, GOLD_D)
    rect(img, 26, 45, 38, 52, (146, 100, 68, 255))
    rect(img, 26, 45, 38, 46, (194, 142, 100, 255))
    rect(img, 26, 49, 38, 49, (110, 72, 50, 255))
    rect(img, 40, 44, 42, 52, WOOD_D)
    # feet shadow
    save(finish(img, shadow=(19, 55, 4)), "in_herb_rack")


def window(kind):
    W, H = 66, 58
    img = im(W, H)
    gx0, gy0, gx1, gy1 = 10, 8, 55, 42
    # 1) wooden frame base
    rect(img, 6, 5, 59, 46, WOOD_D)
    rect(img, 8, 7, 57, 44, WOOD)
    rect(img, 6, 5, 59, 6, WOOD_M)
    rect(img, 6, 5, 7, 46, WOOD_L)
    rect(img, 58, 5, 59, 46, darken(WOOD_D, 8))
    rect(img, 8, 7, 8, 44, WOOD_M)
    rect(img, 10, 8, 55, 42, WOOD_D)
    # 2) the view through the glass
    if kind == "shop":
        top, bot = (112, 168, 184, 255), (210, 226, 204, 255)
        hill1, hill2 = (74, 134, 116, 255), (54, 104, 94, 255)
        cloud = (246, 246, 232, 255)
    elif kind == "inn":
        top, bot = (48, 54, 104, 255), (212, 134, 98, 255)
        hill1, hill2 = (58, 52, 94, 255), (38, 34, 66, 255)
        cloud = (246, 198, 150, 255)
    else:
        top, bot = (108, 158, 198, 255), (226, 212, 172, 255)
        hill1, hill2 = (86, 140, 96, 255), (58, 104, 74, 255)
        cloud = (250, 246, 228, 255)
    for y in range(gy0, gy1 + 1):
        t = (y - gy0) / (gy1 - gy0)
        c1, c2 = mix(top, bot, t), mix(top, bot, min(1.0, t + 0.12))
        for x in range(gx0, gx1 + 1):
            pset(img, x, y, c1 if ((x + y) % 4 < 2) else c2)
    if kind == "inn":
        ell(img, 42, 13, 49, 20, (250, 236, 196, 255))
        ell(img, 44, 12, 51, 19, mix(top, bot, 0.2))
        for (sx, sy) in ((15, 12), (20, 18), (24, 11), (31, 16), (35, 12), (18, 24), (38, 24)):
            pset(img, sx, sy, (250, 244, 214, 255))
        for (rx, ry, rw) in ((12, 33, 10), (24, 30, 12), (38, 34, 9)):
            rect(img, rx, ry, rx + rw, gy1, hill2)
            rect(img, rx, ry - 3, rx + rw // 2, ry, hill2)
            rect(img, rx + rw // 2, ry - 3, rx + rw, ry, darken(hill2, 10))
            pset(img, rx + 3, ry + 3, GOLD_L)
            pset(img, rx + 6, ry + 5, GOLD_L)
        rect(img, 50, 34, 51, gy1, hill2)
        rect(img, 49, 31, 52, 34, GOLD)
        pset(img, 50, 32, FIRE_W)
        pset(img, 50, 33, FIRE_Y)
    else:
        for (cx, cy) in ((16, 15), (22, 14), (40, 19), (46, 18), (43, 21), (19, 17), (25, 16)):
            ell(img, cx - 3, cy - 1, cx + 3, cy + 2, cloud)
        for x in range(gx0, gx1 + 1):
            h = gy1 - int(7 + 4 * math.sin((x - gx0) * 0.16 + (0 if kind == "shop" else 1.5)))
            rect(img, x, h, x, gy1, hill1)
        for x in range(gx0, gx1 + 1):
            h = gy1 - int(3 + 2 * math.sin((x - gx0) * 0.24 + 2.0))
            rect(img, x, h, x, gy1, hill2)
        if kind == "shop":
            for (ax, ay, c) in ((14, 32, RED_L), (24, 34, TEAL_L), (36, 31, GOLD), (45, 34, RED)):
                rect(img, ax, ay, ax + 6, ay + 2, c)
                rect(img, ax, ay + 2, ax + 6, ay + 2, darken(c, 40))
                rect(img, ax + 1, ay + 3, ax + 1, gy1, WOOD_D)
                rect(img, ax + 5, ay + 3, ax + 5, gy1, WOOD_D)
        else:
            ell(img, 20, 26, 32, 38, GREEN_D)
            ell(img, 21, 25, 31, 35, GREEN)
            ell(img, 23, 27, 29, 32, GREEN_L)
            rect(img, 25, 36, 27, gy1, (82, 58, 42, 255))
            rect(img, 38, 33, 50, gy1, (196, 168, 130, 255))
            rect(img, 36, 30, 52, 32, RED_D)
            rect(img, 38, 30, 50, 30, RED)
            rect(img, 42, 35, 45, 38, (92, 70, 48, 255))
            pset(img, 43, 36, GOLD_L)
    # glass glints
    for i in range(10):
        pset(img, gx0 + 6 + i, gy0 + 18 - i, (255, 255, 255, 120))
        pset(img, gx0 + 8 + i, gy0 + 20 - i, (255, 255, 255, 70))
    for i in range(7):
        pset(img, gx0 + 28 + i, gy0 + 30 - i, (255, 255, 255, 96))
    # inner shadow (top and left)
    rect(img, gx0, gy0, gx1, gy0 + 1, (0, 0, 0, 52))
    rect(img, gx0, gy0, gx0 + 1, gy1, (0, 0, 0, 40))
    # 3) muntins (glass split into four panes)
    rect(img, 32, gy0, 33, gy1, WOOD_D)
    rect(img, 32, gy0, 32, gy1, WOOD_M)
    rect(img, gx0, 24, gx1, 25, WOOD_D)
    rect(img, gx0, 24, gx1, 24, WOOD_M)
    ell(img, 31, 23, 34, 26, WOOD_M)
    pset(img, 32, 24, GOLD_D)
    # 4) curtain rod, finials and curtains
    rect(img, 2, 2, 63, 4, IRON)
    rect(img, 2, 2, 63, 2, IRON_L)
    ell(img, 0, 1, 4, 5, GOLD)
    ell(img, 61, 1, 65, 5, GOLD)
    pset(img, 1, 2, GOLD_L)
    pset(img, 63, 2, GOLD_L)
    cmain, cl = {"shop": (TEAL, TEAL_L), "inn": (RED, RED_L), "cottage": (GREEN, GREEN_L)}[kind]
    cd = darken(cmain, 38)
    for side in (0, 1):
        for i in range(11):
            x = 3 + i if side == 0 else 62 - i
            fold = i % 3
            c = cmain if fold == 0 else (cl if fold == 1 else cd)
            y1 = 43 - i // 2
            rect(img, x, 5, x, y1, c)
            if i == 10:
                rect(img, x, 5, x, 20, cd)
        if side == 0:
            rect(img, 8, 33, 13, 34, GOLD)
            rect(img, 8, 35, 13, 35, GOLD_D)
            rect(img, 10, 36, 12, 37, GOLD_D)
            for i in range(5):
                rect(img, 6 + i, 36, 6 + i, 44 - (i % 2) * 2, cd if i % 2 else cmain)
        else:
            rect(img, 52, 33, 57, 34, GOLD)
            rect(img, 52, 35, 57, 35, GOLD_D)
            rect(img, 53, 36, 55, 37, GOLD_D)
            for i in range(5):
                rect(img, 59 - i, 36, 59 - i, 44 - (i % 2) * 2, cd if i % 2 else cmain)
    # 5) sill
    rect(img, 0, 46, 65, 51, WOOD_M)
    rect(img, 0, 46, 65, 47, WOOD_HL)
    rect(img, 2, 48, 63, 49, WOOD_L)
    rect(img, 0, 51, 65, 52, WOOD_D)
    rect(img, 3, 52, 8, 54, WOOD_D)
    rect(img, 57, 52, 62, 54, WOOD_D)
    # 6) items on the sill
    if kind == "shop":
        bottle(img, 11, 47, 6, 9, BLUE_L)
        rect(img, 52, 43, 58, 47, (146, 88, 62, 255))
        rect(img, 53, 40, 53, 43, GREEN)
        pset(img, 52, 41, GREEN_L)
        pset(img, 55, 39, GREEN_L)
        pset(img, 57, 41, GREEN)
        rect(img, 54, 46, 56, 47, (110, 66, 46, 255))
    elif kind == "inn":
        candle(img, 14, 47, 7, False)
        mug(img, 50, 47, WOOD_M)
        rect(img, 13, 47, 15, 47, CREAM_D)
    else:
        plant_flowers_small(img, 54, 47)
    return img


def plant_flowers_small(img, cx, by):
    rect(img, cx - 4, by - 5, cx + 4, by, (166, 96, 66, 255))
    rect(img, cx - 5, by - 7, cx + 5, by - 5, (196, 122, 84, 255))
    rect(img, cx - 2, by - 4, cx - 1, by - 1, (210, 144, 104, 255))
    for (dx, dy, c) in ((-2, -11, (232, 120, 140, 255)), (1, -13, (246, 208, 104, 255)), (3, -10, (232, 120, 140, 255))):
        pset(img, cx + dx, by + dy, c)
        pset(img, cx + dx - 1, by + dy, c)
        pset(img, cx + dx + 1, by + dy, c)
        pset(img, cx + dx, by + dy - 1, c)
        pset(img, cx + dx, by + dy, GOLD_L)
        pset(img, cx + dx, by + dy + 1, GREEN)
    pset(img, cx - 3, by - 8, GREEN_L)
    pset(img, cx + 2, by - 8, GREEN)


def painting(name, kind):
    W, H = 44, 36
    img = im(W, H)
    # ornate frame
    rect(img, 1, 1, 42, 34, GOLD_D)
    rect(img, 2, 2, 41, 33, GOLD)
    rect(img, 2, 2, 41, 2, GOLD_L)
    rect(img, 2, 2, 2, 33, GOLD_L)
    rect(img, 41, 2, 41, 33, GOLD_D)
    rect(img, 2, 33, 41, 33, GOLD_D)
    for (cx, cy) in ((3, 3), (40, 3), (3, 32), (40, 32)):
        pset(img, cx, cy, GOLD_L)
    rect(img, 5, 5, 38, 30, darken(GOLD_D, 30))
    rect(img, 6, 6, 37, 29, CREAM_D)
    rect(img, 7, 7, 36, 28, (52, 44, 52, 255))
    gx0, gy0, gx1, gy1 = 7, 7, 36, 28
    if kind == "shop":
        # still life: potion flask, coins, scales on a table
        for y in range(gy0, gy1 + 1):
            rect(img, gx0, y, gx1, y, mix((86, 70, 66, 255), (56, 44, 54, 255), (y - gy0) / (gy1 - gy0)))
        rect(img, gx0, 23, gx1, 24, WOOD_M)
        rect(img, gx0, 25, gx1, gy1, (64, 44, 36, 255))
        bottle(img, 14, 23, 9, 13, RED_L)
        bottle(img, 24, 23, 7, 10, BLUE_L)
        bottle(img, 31, 23, 6, 8, GREEN_L)
        for (x, y) in ((12, 22), (16, 22), (20, 22)):
            ell(img, x, y, x + 3, y + 2, GOLD)
            pset(img, x + 1, y, GOLD_L)
        rect(img, 15, 8, 16, 14, GOLD)
        rect(img, 10, 11, 21, 12, GOLD)
        pset(img, 15, 7, GOLD_L)
    elif kind == "inn":
        # night landscape with a lantern on a hill
        for y in range(gy0, gy1 + 1):
            t = (y - gy0) / (gy1 - gy0)
            rect(img, gx0, y, gx1, y, mix((36, 40, 84, 255), (108, 74, 104, 255), t))
        ell(img, 27, 9, 32, 14, (250, 236, 190, 255))
        for (sx, sy) in ((11, 10), (16, 13), (21, 9), (12, 16), (33, 17)):
            pset(img, sx, sy, (250, 244, 214, 255))
        for x in range(gx0, gx1 + 1):
            h = gy1 - int(6 + 4 * math.sin((x - gx0) * 0.25 + 0.8))
            rect(img, x, h, x, gy1, (38, 48, 60, 255))
        for x in range(gx0, gx1 + 1):
            h = gy1 - int(3 + 2 * math.sin((x - gx0) * 0.4 + 2.4))
            rect(img, x, h, x, gy1, (24, 30, 38, 255))
        rect(img, 18, 19, 19, 26, IRON)
        rect(img, 16, 16, 21, 20, GOLD)
        rect(img, 17, 17, 20, 19, FIRE_Y)
        pset(img, 18, 18, FIRE_W)
        pset(img, 15, 18, FIRE_O)
        pset(img, 22, 18, FIRE_O)
    else:
        # cottage: crescent moon over herbs and a little bird
        for y in range(gy0, gy1 + 1):
            t = (y - gy0) / (gy1 - gy0)
            rect(img, gx0, y, gx1, y, mix((40, 62, 86, 255), (142, 172, 148, 255), t))
        ell(img, 27, 9, 34, 16, (250, 240, 200, 255))
        ell(img, 29, 8, 36, 15, mix((40, 62, 86, 255), (142, 172, 148, 255), 0.3))
        rect(img, gx0, 24, gx1, gy1, (54, 76, 56, 255))
        # branch with leaves and bird
        rect(img, 9, 22, 30, 23, (88, 60, 40, 255))
        rect(img, 26, 16, 27, 22, (88, 60, 40, 255))
        for (dx, dy) in ((12, 18), (15, 17), (29, 15), (32, 17), (18, 20)):
            ell(img, dx - 1, dy - 1, dx + 1, dy + 1, GREEN_L)
            pset(img, dx, dy, GREEN)
        ell(img, 20, 16, 26, 22, (230, 190, 120, 255))
        ell(img, 23, 14, 27, 18, (230, 190, 120, 255))
        pset(img, 25, 15, IRON)
        pset(img, 27, 16, GOLD_D)
        rect(img, 21, 19, 24, 20, (190, 146, 88, 255))
        pset(img, 22, 17, (250, 236, 196, 255))
    # little gold plaque at frame bottom
    rect(img, 18, 31, 25, 32, GOLD_L)
    pset(img, 21, 31, GOLD_D)
    save(img, name)


def wall_shelf(name="in_wall_shelf", seed=41):
    W, H = 62, 28
    img = im(W, H)
    rng = random.Random(seed)
    # brackets
    for bx in (8, 52):
        rect(img, bx, 13, bx + 2, 22, WOOD_D)
        rect(img, bx, 13, bx + 1, 16, WOOD_M)
        pset(img, bx + 1, 20, WOOD_D)
    # shelf board
    rect(img, 1, 10, 60, 13, WOOD_M)
    rect(img, 1, 10, 60, 10, WOOD_HL)
    rect(img, 2, 11, 59, 12, WOOD_L)
    rect(img, 1, 13, 60, 14, WOOD_D)
    # items standing on the shelf (base y=11)
    by = 11
    # plates
    plate(img, 11, by - 7, 6, 6)
    pset(img, 11, by - 7, BLUE)
    plate(img, 20, by - 6, 5, 5, (226, 210, 178, 255))
    pset(img, 20, by - 6, RED_L)
    # jars
    rect(img, 27, by - 7, 34, by, (86, 140, 146, 255))
    rect(img, 28, by - 6, 33, by - 1, (126, 178, 180, 255))
    rect(img, 27, by - 9, 34, by - 7, WOOD_D)
    pset(img, 29, by - 5, (220, 240, 234, 255))
    bottle(img, 40, by, 6, 10, (196, 160, 80, 255))
    bottle(img, 47, by, 5, 8, RED_L)
    # small pot with herbs
    rect(img, 53, by - 5, 59, by, (150, 100, 72, 255))
    for (dx, dy, c) in ((54, -8, GREEN_L), (56, -10, GREEN), (58, -8, GREEN_L), (55, -11, GREEN), (57, -12, GREEN_L)):
        pset(img, dx, by + dy, c)
    # hanging dried herbs on the sides
    for bx in (3, 60):
        rect(img, bx, 14, bx, 16, (176, 140, 86, 255))
        pset(img, bx, 17, GREEN)
        pset(img, bx, 18, GREEN_L)
        pset(img, bx, 19, GREEN)
    save(img, name)


def hanging_lantern():
    W, H = 20, 38
    img = im(W, H)
    # ceiling rose and rod
    rect(img, 8, 0, 11, 3, IRON)
    rect(img, 8, 0, 11, 0, IRON_L)
    rect(img, 9, 3, 10, 11, IRON)
    rect(img, 9, 3, 9, 11, IRON_L)
    # top cap
    rect(img, 5, 11, 14, 13, IRON)
    rect(img, 6, 11, 13, 11, IRON_L)
    rect(img, 7, 9, 12, 11, IRON)
    rect(img, 8, 9, 11, 9, IRON_L)
    # glass body with warm light
    rect(img, 4, 14, 15, 27, (150, 84, 38, 255))
    rect(img, 5, 15, 14, 26, FIRE_O)
    rect(img, 6, 16, 13, 25, FIRE_Y)
    rect(img, 8, 17, 11, 23, FIRE_W)
    ell(img, 6, 16, 13, 25, FIRE_Y)
    rect(img, 8, 18, 11, 22, (255, 248, 220, 255))
    # iron ribs
    rect(img, 4, 14, 4, 27, IRON)
    rect(img, 15, 14, 15, 27, IRON)
    rect(img, 9, 14, 10, 27, IRON)
    rect(img, 8, 14, 11, 14, IRON)
    rect(img, 4, 14, 15, 15, IRON)
    rect(img, 4, 26, 15, 27, IRON)
    rect(img, 5, 15, 7, 25, (255, 214, 130, 70))
    # bottom plate and finial
    rect(img, 5, 28, 14, 30, IRON)
    rect(img, 5, 28, 14, 28, IRON_L)
    rect(img, 8, 30, 11, 33, IRON)
    rect(img, 9, 33, 10, 35, IRON_L)
    save(img, "in_hanging_lantern")


def shield_wall():
    W, H = 36, 40
    img = im(W, H)
    # crossed blades behind the shield
    for i in range(22):
        pset(img, 6 + i, 4 + i, SILVER)
        pset(img, 7 + i, 4 + i, SILVER_D)
        pset(img, 29 - i, 4 + i, SILVER)
        pset(img, 30 - i, 4 + i, SILVER_D)
    rect(img, 3, 1, 7, 5, GOLD_D)
    rect(img, 28, 1, 32, 5, GOLD_D)
    # round shield
    ell(img, 5, 8, 30, 35, WOOD_D)
    ell(img, 6, 9, 29, 34, WOOD_M)
    ell(img, 8, 11, 27, 32, TEAL_D)
    ell(img, 9, 12, 26, 31, TEAL)
    ell(img, 11, 14, 24, 29, TEAL_L)
    ell(img, 13, 16, 22, 27, TEAL_D)
    for a in range(0, 360, 45):
        ang = math.radians(a)
        pset(img, 18 + int(6 * math.cos(ang)), 22 + int(6 * math.sin(ang)), GOLD)
    ell(img, 15, 19, 21, 25, GOLD_D)
    ell(img, 16, 20, 20, 24, GOLD)
    pset(img, 17, 21, GOLD_L)
    save(img, "in_shield_wall")


def clock():
    W, H = 28, 74
    img = im(W, H)
    # base & feet
    rect(img, 4, 66, 23, 70, WOOD_D)
    rect(img, 4, 66, 23, 67, WOOD_M)
    rect(img, 5, 70, 9, 72, WOOD_D)
    rect(img, 18, 70, 22, 72, WOOD_D)
    # body
    wood_panel(img, 6, 26, 21, 66, WOOD, True, 45)
    rect(img, 6, 26, 7, 66, WOOD_L)
    rect(img, 20, 26, 21, 66, WOOD_D)
    # hood
    wood_panel(img, 3, 10, 24, 28, WOOD_M, True, 46)
    rect(img, 3, 10, 24, 11, WOOD_HL)
    rect(img, 2, 8, 25, 11, WOOD_M)
    rect(img, 2, 8, 25, 8, WOOD_HL)
    rect(img, 9, 5, 18, 8, WOOD_L)
    rect(img, 11, 3, 16, 5, WOOD_L)
    rect(img, 12, 2, 15, 3, GOLD)
    pset(img, 13, 2, GOLD_L)
    ell(img, 4, 9, 9, 14, GOLD_D)
    ell(img, 18, 9, 23, 14, GOLD_D)
    pset(img, 6, 11, GOLD)
    pset(img, 20, 11, GOLD)
    # face
    ell(img, 7, 12, 20, 25, WOOD_D)
    ell(img, 8, 13, 19, 24, CREAM)
    ell(img, 9, 14, 18, 23, (252, 244, 222, 255))
    for a in range(0, 360, 30):
        ang = math.radians(a)
        pset(img, 13 + int(4.4 * math.cos(ang)), 18 + int(4.4 * math.sin(ang)), WOOD_D)
    rect(img, 13, 15, 13, 18, IRON)
    rect(img, 13, 18, 16, 18, IRON)
    pset(img, 13, 18, GOLD_D)
    # glass window with pendulum
    rect(img, 9, 32, 18, 58, (32, 26, 34, 255))
    rect(img, 10, 33, 17, 57, (48, 58, 74, 255))
    rect(img, 10, 33, 11, 57, (70, 84, 100, 255))
    rect(img, 13, 34, 14, 47, GOLD_D)
    ell(img, 11, 46, 16, 51, GOLD)
    ell(img, 12, 47, 15, 50, GOLD_L)
    rect(img, 9, 32, 18, 32, WOOD_D)
    rect(img, 9, 58, 18, 58, WOOD_D)
    # waist moulding
    rect(img, 5, 28, 22, 31, WOOD_M)
    rect(img, 5, 28, 22, 28, WOOD_HL)
    rect(img, 5, 31, 22, 31, WOOD_D)
    rect(img, 4, 60, 23, 62, WOOD_M)
    rect(img, 4, 60, 23, 60, WOOD_HL)
    save(finish(img, shadow=(9, 71, 3)), "in_clock")


# ------------------------------------------------------------------ rugs (kilim style)

def rug(name, w, h, field, field2, border, border_d, accent, cream, medallion=False, seed=3):
    img = im(w, h)
    rng = random.Random(seed)
    horizontal = w >= h
    f = 4 if horizontal else 4            # fringe depth
    bx0, by0, bx1, by1 = (f, 2, w - 1 - f, h - 3) if horizontal else (2, f, w - 3, h - 1 - f)
    # fringe threads
    if horizontal:
        for y in range(by0 + 1, by1, 4):
            rect(img, 0, y, f - 1, y + 1, cream)
            pset(img, f - 2, y + 1, border_d)
            rect(img, w - f, y, w - 1, y + 1, cream)
            pset(img, w - f + 1, y + 1, border_d)
    else:
        for x in range(bx0 + 1, bx1, 4):
            rect(img, x, 0, x + 1, f - 1, cream)
            pset(img, x + 1, f - 2, border_d)
            rect(img, x, h - f, x + 1, h - 1, cream)
            pset(img, x + 1, h - f + 1, border_d)
    # base field
    for y in range(by0, by1 + 1):
        for x in range(bx0, bx1 + 1):
            # subtle weave variation
            c = field if ((x // 2 + y // 2) % 2 == 0) else mix(field, field2, 0.35)
            pset(img, x, y, c)
    # border bands
    def band(d, col):
        for y in range(by0 + d, by1 - d + 1):
            for x in range(bx0 + d, bx1 - d + 1):
                if x == bx0 + d or x == bx1 - d or y == by0 + d or y == by1 - d:
                    pset(img, x, y, col)
    band(0, border_d)
    band(1, border)
    band(2, border)
    band(3, accent)
    band(4, border_d)
    # border motif: small diamonds in the border band
    inner_x0, inner_y0, inner_x1, inner_y1 = bx0 + 5, by0 + 5, bx1 - 5, by1 - 5
    for x in range(bx0 + 3, bx1 - 2, 8):
        for y in (by0 + 2,):
            pset(img, x, y, cream); pset(img, x + 1, y, accent); pset(img, x, y + 1, accent); pset(img, x + 1, y + 1, cream)
            pset(img, x, by1 - 2, cream); pset(img, x + 1, by1 - 2, accent); pset(img, x, by1 - 3, accent); pset(img, x + 1, by1 - 3, cream)
    for y in range(by0 + 3, by1 - 2, 8):
        for x in (bx0 + 2,):
            pset(img, x, y, cream); pset(img, x, y + 1, accent); pset(img, x + 1, y, accent); pset(img, x + 1, y + 1, cream)
            pset(img, bx1 - 2, y, cream); pset(img, bx1 - 2, y + 1, accent); pset(img, bx1 - 3, y, accent); pset(img, bx1 - 3, y + 1, cream)
    # field pattern: kilim diamonds
    cx, cy = w // 2, h // 2
    pw = 16 if horizontal else 14
    ph = 12 if horizontal else 14
    for y in range(inner_y0, inner_y1 + 1):
        for x in range(inner_x0, inner_x1 + 1):
            lx = (x - inner_x0) % pw
            ly = (y - inner_y0) % ph
            dx = abs(lx - (pw - 1) / 2.0)
            dy = abs(ly - (ph - 1) / 2.0)
            d = dx / (pw / 2.0) + dy / (ph / 2.0)
            if medallion:
                # overlay a central lozenge medallion
                mx, my = x - cx, y - cy
                md = abs(mx) / (inner_x1 - inner_x0) * 1.15 + abs(my) / (inner_y1 - inner_y0) * 1.15
                if md < 0.78 and md > 0.68:
                    pset(img, x, y, cream)
                elif md < 0.68 and md > 0.60:
                    pset(img, x, y, accent)
                elif md <= 0.60:
                    # inner medallion pattern
                    if md > 0.50:
                        pset(img, x, y, border)
                    elif md > 0.42:
                        pset(img, x, y, accent)
                    elif md > 0.34:
                        pset(img, x, y, cream if (mx + my) % 2 == 0 else border)
                    elif md > 0.22:
                        pset(img, x, y, border)
                    elif md > 0.12:
                        pset(img, x, y, accent)
                    else:
                        pset(img, x, y, cream)
                    continue
                elif md >= 0.78:
                    # corner motifs outside the medallion
                    cd = (abs(mx) / ((inner_x1 - inner_x0) * 0.5) - 0.55) + (abs(my) / ((inner_y1 - inner_y0) * 0.5) - 0.55)
                    if 0.0 < cd < 0.12:
                        pset(img, x, y, accent if (mx * my) > 0 else cream)
            if d < 0.30:
                pset(img, x, y, cream)
            elif d < 0.52:
                pset(img, x, y, accent)
            elif d < 0.72:
                pset(img, x, y, field2)
            elif d < 0.84:
                pset(img, x, y, border_d)
    # wear / weave noise
    for _ in range(max(4, w * h // 420)):
        x = rng.randint(inner_x0, inner_x1); y = rng.randint(inner_y0, inner_y1)
        pset(img, x, y, darken(field, 26))
    # soft edge darkening
    for y in range(by0, by1 + 1):
        pset(img, bx0, y, darken(border_d, 16))
        pset(img, bx1, y, darken(border_d, 16))
    for x in range(bx0, bx1 + 1):
        pset(img, x, by0, darken(border_d, 16))
        pset(img, x, by1, darken(border_d, 16))
    save(img, name)


def main():
    # furniture
    bookshelf("in_bookshelf", potions=False, seed=31)
    bookshelf("in_potionshelf", potions=True, seed=37)
    bed("in_bed_red", RED, RED_L, RED_D, GOLD, seed=5)
    bed("in_bed_green", GREEN, GREEN_L, GREEN_D, GOLD, seed=9)
    fireplace("in_fireplace", big=True, seed=7)
    fireplace("in_hearth_cottage", big=False, seed=11)
    counter_shop()
    ledger_desk()
    weapon_rack()
    sacks()
    table_round()
    chair("in_chair", RED)
    chair("in_chair_teal", TEAL)
    armchair("in_armchair", GREEN, GREEN_D, GREEN_L, GOLD)
    armchair("in_armchair_red", RED, RED_D, RED_L, GOLD_L)
    wardrobe()
    dresser()
    plant_fern()
    plant_flowers()
    herb_rack()
    clock()
    # wall decoration
    save(window("shop"), "in_window_shop")
    save(window("inn"), "in_window_inn")
    save(window("cottage"), "in_window_cottage")
    painting("in_painting_shop", "shop")
    painting("in_painting_inn", "inn")
    painting("in_painting_cottage", "cottage")
    wall_shelf("in_wall_shelf", seed=41)
    hanging_lantern()
    shield_wall()
    # rugs
    rug("in_rug_shop", 200, 44, (46, 122, 130, 255), (34, 96, 108, 255), (26, 62, 82, 255), (18, 40, 58, 255), GOLD, CREAM, seed=51)
    rug("in_runner_shop", 56, 96, (46, 122, 130, 255), (34, 96, 108, 255), (26, 62, 82, 255), (18, 40, 58, 255), GOLD, CREAM, seed=52)
    rug("in_rug_inn", 180, 34, (134, 42, 42, 255), (108, 32, 38, 255), (70, 22, 32, 255), (48, 14, 24, 255), GOLD, CREAM, seed=53)
    rug("in_rug_inn_tall", 104, 118, (134, 42, 42, 255), (108, 32, 38, 255), (70, 22, 32, 255), (48, 14, 24, 255), GOLD, CREAM, medallion=True, seed=54)
    rug("in_rug_cottage", 200, 44, (78, 112, 68, 255), (64, 96, 58, 255), (112, 78, 46, 255), (72, 48, 30, 255), (216, 176, 88, 255), CREAM, seed=55)
    rug("in_runner_cottage", 56, 96, (78, 112, 68, 255), (64, 96, 58, 255), (112, 78, 46, 255), (72, 48, 30, 255), (216, 176, 88, 255), CREAM, seed=56)


if __name__ == "__main__":
    main()
