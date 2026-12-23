#!/usr/bin/env python3
"""Stage 24/25 texture generator: interior floors, walls and door markers.

Writes small pixel-art tiles into godot/assets/tex/ (new files only; nothing
existing is changed). Godot creates the .import files on the next import.

    python3 tools/make_stage24_tex.py
"""
from PIL import Image
import os, random

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "tex")
random.seed(2401)


def save(img, name):
    path = os.path.join(OUT, name)
    img.save(path)
    print("wrote", path, img.size)


def wood_floor():
    w = h = 32
    im = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = im.load()
    for y in range(h):
        plank = y // 8
        base = [(122, 86, 54), (132, 94, 60), (116, 80, 50), (126, 90, 57)][plank]
        for x in range(w):
            c = base
            # horizontal seam between planks
            if y % 8 == 0:
                c = (78, 52, 32)
            elif y % 8 == 1:
                c = tuple(min(255, v + 14) for v in base)
            elif y % 8 == 7:
                c = tuple(max(0, v - 14) for v in base)
            # staggered vertical joints
            jx = (12 + plank * 9) % w
            if x == jx:
                c = (88, 60, 38)
            # grain flecks
            if (x * 7 + y * 13 + plank * 5) % 29 == 0 and y % 8 not in (0, 1, 7):
                c = tuple(max(0, v - 10) for v in base)
            px[x, y] = c + (255,)
    return im


def rug():
    w = h = 32
    im = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = im.load()
    for y in range(h):
        for x in range(w):
            d = ((x - 16) ** 2 + (y - 16) ** 2) ** 0.5
            base = (140, 46, 44)
            if d > 33:
                base = (150, 110, 56)
            elif d > 30:
                base = (96, 30, 30)
            elif (x + y) % 8 == 0 and d <= 24:
                base = (170, 74, 60)
            elif (x - y) % 8 == 0 and d <= 20:
                base = (118, 36, 36)
            px[x, y] = base + (255,)
    return im


def wall_wood():
    w, h = 32, 26
    im = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = im.load()
    for y in range(h):
        for x in range(w):
            c = (84, 56, 36)
            if y < 3:
                c = (52, 34, 22)            # top beam shadow
            if y == 3:
                c = (104, 72, 46)
            if x % 8 == 0:
                c = (62, 40, 26)            # panel seams
            elif x % 8 == 1:
                c = (96, 66, 42)
            if y >= h - 3:
                c = (58, 38, 24)            # baseboard
            if y == h - 4:
                c = (100, 68, 42)
            px[x, y] = c + (255,)
    return im


def wall_stone():
    w, h = 32, 28
    im = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = im.load()
    for y in range(h):
        for x in range(w):
            row = y // 14
            c = (150, 162, 186) if row == 0 else (138, 150, 176)
            if y % 14 == 0:
                c = (92, 100, 128)
            if (x + row * 8) % 16 == 0:
                c = (104, 112, 140)
            if (x * 3 + y * 5) % 23 == 0:
                c = tuple(min(255, v + 10) for v in c)
            if y < 3:
                c = (68, 76, 104)
            if y == 3:
                c = (172, 186, 212)
            if y >= h - 3:
                c = (82, 90, 118)
            px[x, y] = c + (255,)
    return im


def temple_floor():
    w = h = 32
    im = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = im.load()
    for y in range(h):
        for x in range(w):
            tx, ty = x // 16, y // 16
            base = (128, 142, 172) if (tx + ty) % 2 == 0 else (116, 130, 162)
            c = base
            if x % 16 == 0 or y % 16 == 0:
                c = (78, 88, 118)
            elif x % 16 == 1 or y % 16 == 1:
                c = tuple(min(255, v + 16) for v in base)
            # faint spiral inlay in the upper-left of each tile
            dx, dy = x % 16 - 8, y % 16 - 8
            d = (dx * dx + dy * dy) ** 0.5
            if 3.2 < d < 4.4 and (tx + ty) % 2 == 0:
                c = (150, 190, 214)
            px[x, y] = c + (255,)
    return im


def door_wood():
    w, h = 22, 30
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    for y in range(h):
        for x in range(w):
            if x < 2 or x >= w - 2 or y < 2 or y >= h - 1:
                px[x, y] = (46, 30, 20, 255)          # dark frame
                continue
            # arched top
            if y < 9:
                d = ((x - (w - 1) / 2.0) ** 2 + (y - 10) ** 2) ** 0.5
                if d > 9.6:
                    continue
                if d > 8.4:
                    px[x, y] = (48, 32, 22, 255)
                    continue
            c = (112, 74, 44, 255)
            if x % 6 == 2:
                c = (84, 54, 32, 255)                  # planks
            if x % 6 == 3:
                c = (126, 86, 52, 255)
            if (x + y * 3) % 17 == 0 and y > 10:
                c = (96, 62, 38, 255)                  # grain
            # iron bands
            if y in (11, 12, 23, 24):
                c = (58, 56, 66, 255)
            px[x, y] = c
    # knob
    for dy in range(2):
        for dx in range(2):
            px[w - 7 + dx, 17 + dy] = (236, 198, 96, 255)
    return im


def door_arch():
    """Stone arch door for the Veil Gate entrance and the Skyward Temple."""
    w, h = 46, 38
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    cx = (w - 1) / 2.0
    for y in range(h):
        for x in range(w):
            if y < 18:
                d = ((x - cx) ** 2 + (y - 18) ** 2) ** 0.5
                if d > 21.5:
                    continue
                if d > 15.5:
                    # stone arch ring
                    c = (120, 128, 160) if d < 19.0 else (66, 70, 96)
                    if (x + y) % 9 == 0:
                        c = (86, 92, 122)
                    px[x, y] = c + (255,)
                    continue
            elif abs(x - cx) > 21.5:
                continue
            # dark inner opening with spiral rune glow
            if abs(x - cx) <= 15.5:
                if y >= 18 and abs(x - cx) > 15.5:
                    continue
                c = (22, 18, 40, 255)
                if abs(x - cx) <= 12.5 and y >= 18:
                    c = (34, 26, 62, 255)
                d = ((x - cx) ** 2 + (y - 24) ** 2) ** 0.5
                if 3.0 < d < 4.2 or 7.0 < d < 8.0:
                    c = (150, 140, 240, 255)
                elif d < 2.0:
                    c = (200, 190, 255, 255)
                if y < 18 and abs(x - cx) <= 15.5:
                    if abs(x - cx) > 12.0:
                        c = (120, 128, 160, 255)
                px[x, y] = c
            else:
                px[x, y] = (66, 70, 96, 255)
    return im


def main():
    save(wood_floor(), "floor_wood.png")
    save(rug(), "floor_rug.png")
    save(wall_wood(), "wall_wood.png")
    save(wall_stone(), "wall_stone.png")
    save(temple_floor(), "floor_temple.png")
    save(door_wood(), "door_wood.png")
    save(door_arch(), "door_arch.png")


if __name__ == "__main__":
    main()
