#!/usr/bin/env python3
"""Stage 47: Sunken Ruins (MYRAVEL Region 2 expansion) texture generator.

Outputs (godot/assets/tex/):
  sr_stone.png, sr_path.png                ground tiles for Nerathis and the region
  sr_house_a/b/c, sr_palace, sr_library,   buildings and landmarks
  sr_forge, sr_arch, sr_column, sr_bridge, sr_dock, sr_boat, sr_stall
  sr_coral_a/b/c, sr_kelp, sr_anemone      aquatic plants and coral
  sr_basin, sr_runestone, sr_tidegate,     puzzle and dungeon props
  sr_crack, sr_well_water/earth/wind       hidden wall and the boss tide wells
  npc_<id>.png (32x40)                     fifteen Sunken Ruins characters
  gear/common/{pearl_brooch,sovereign_crown}.png
  cw_{anim}_{i}.png                        Coral Warden mini-boss (64x64)
  ag_{anim}_{i}.png                        Abyssal Gatekeeper mini-boss (64x64)
  tk_{mood}_{anim}_{i}.png                 Drowned Sovereign boss frames (tide palette)

Run from the repo root:  python3 tools/make_stage47_tex.py
"""
import math
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "godot", "assets", "tex")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_stage44_boss_tex as m44  # noqa: E402
import make_stage46_tex as m46  # noqa: E402

Frame = m44.Frame
rgba = m44.rgba
short_pose = m44.short_pose
BRUTE_FR = m44.BRUTE_FR

DARK = (10, 24, 34, 255)


def save(im, name):
    path = os.path.join(OUT, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)
    return path


class Art:
    """Small supersampled vector helper for crisp 2D sprites."""

    def __init__(self, w, h, ss=4):
        self.w, self.h, self.ss = w, h, ss
        self.im = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def _p(self, pts):
        return [(x * self.ss, y * self.ss) for x, y in pts]

    def poly(self, pts, fill, outline=None, ow=1.2):
        self.d.polygon(self._p(pts), fill=fill)
        if outline:
            self.d.line(self._p(pts + [pts[0]]), fill=outline, width=max(1, int(ow * self.ss)), joint="curve")

    def rect(self, x0, y0, x1, y1, fill, outline=None, ow=1.2, r=0):
        box = [x0 * self.ss, y0 * self.ss, x1 * self.ss, y1 * self.ss]
        if r > 0:
            self.d.rounded_rectangle(box, radius=r * self.ss, fill=fill, outline=outline, width=max(1, int(ow * self.ss)) if outline else 0)
        else:
            self.d.rectangle(box, fill=fill, outline=outline, width=max(1, int(ow * self.ss)) if outline else 0)

    def ell(self, cx, cy, rx, ry, fill, outline=None, ow=1.2):
        box = [(cx - rx) * self.ss, (cy - ry) * self.ss, (cx + rx) * self.ss, (cy + ry) * self.ss]
        self.d.ellipse(box, fill=fill, outline=outline, width=max(1, int(ow * self.ss)) if outline else 0)

    def line(self, pts, fill, w=1.2):
        self.d.line(self._p(pts), fill=fill, width=max(1, int(w * self.ss)), joint="curve")

    def arc(self, cx, cy, rx, ry, a0, a1, fill, w=1.4):
        box = [(cx - rx) * self.ss, (cy - ry) * self.ss, (cx + rx) * self.ss, (cy + ry) * self.ss]
        self.d.arc(box, a0, a1, fill=fill, width=max(1, int(w * self.ss)))

    def finish(self, name):
        out = self.im.resize((self.w, self.h), Image.LANCZOS)
        save(out, name)
        return out


# ------------------------------------------------------------------ ground tiles
def tile_stone():
    A = Art(64, 64, 4)
    A.rect(0, 0, 64, 64, (38, 68, 78, 255))
    # submerged blue-grey flagstones with turquoise seams (drawn modulo the tile)
    cells = [(2, 3, 28, 26), (34, 1, 28, 24), (4, 33, 24, 28), (34, 30, 28, 30)]
    tones = [(52, 92, 104, 255), (46, 84, 96, 255), (58, 98, 108, 255), (44, 80, 94, 255)]
    for i, (x, y, w, h) in enumerate(cells):
        for ox in (-64, 0, 64):
            for oy in (-64, 0, 64):
                A.rect(x + ox, y + oy, x + ox + w, y + oy + h, tones[i], outline=(26, 52, 64, 255), ow=1.0, r=3)
                A.line([(x + ox + 4, y + oy + 3), (x + ox + w - 5, y + oy + 3)], (104, 156, 166, 120), 0.8)
    for (x, y) in ((31, 31), (31, 61), (63, 31), (0, 31), (31, 0)):
        A.line([(x, y), (x + 6, y + 5)], (74, 196, 196, 200), 1.2)
        A.line([(x + 2, y + 2), (x + 5, y + 4)], (168, 240, 232, 190), 0.8)
    return A.finish("sr_stone.png")


def tile_path():
    A = Art(32, 32, 4)
    A.rect(0, 0, 32, 32, (74, 122, 128, 255))
    for i in range(4):
        y = i * 8
        c = (96, 150, 152, 255) if i % 2 == 0 else (84, 136, 140, 255)
        A.rect(0, y, 32, y + 6, c)
        A.line([(0, y + 6), (32, y + 6)], (40, 74, 84, 255), 1.0)
        for x in (5 + i * 7, 17 + i * 5, 27 - i * 3):
            A.line([(x, y), (x + 1, y + 6)], (58, 96, 102, 255), 0.9)
    # glints of shallow water
    A.line([(4, 12), (10, 12)], (196, 244, 244, 160), 1.0)
    A.line([(20, 28), (27, 28)], (196, 244, 244, 140), 1.0)
    return A.finish("sr_path.png")


# ------------------------------------------------------------------ buildings and landmarks
def _coral_roof(A, cx, y, w, h, c1, c2, c3):
    # rounded, stepped sea-stone roof with coral ridge
    A.poly([(cx - w, y), (cx - w * 0.72, y - h * 0.55), (cx, y - h), (cx + w * 0.72, y - h * 0.55), (cx + w, y)], c1, outline=DARK, ow=1.4)
    A.poly([(cx - w * 0.72, y - h * 0.55), (cx, y - h), (cx + w * 0.72, y - h * 0.55), (cx + w * 0.35, y - h * 0.52), (cx, y - h * 0.62)], c2)
    A.line([(cx - w * 0.9, y - 3), (cx + w * 0.9, y - 3)], c3, 2.0)
    for k in (-0.5, 0.0, 0.5):
        A.ell(cx + k * w * 0.9, y - h * 0.62, 3.0, 3.0, c3, outline=DARK, ow=0.8)


def make_house(name, roof1, roof2, ridge, wall1, wall2, door_side=0):
    A = Art(96, 86, 4)
    cx = 48
    A.ell(cx, 80, 42, 6, (8, 20, 30, 150))
    # main wall
    A.poly([(cx - 34, 44), (cx - 30, 78), (cx + 30, 78), (cx + 34, 44)], wall1, outline=DARK, ow=1.6)
    A.poly([(cx - 34, 44), (cx - 30, 78), (cx - 14, 78), (cx - 16, 44)], wall2)
    A.line([(cx - 30, 62), (cx + 30, 62)], wall2, 1.4)
    # door and windows (glowing teal / warm)
    dx = cx + (-14 if door_side < 0 else (14 if door_side > 0 else 0))
    A.poly([(dx - 7, 78), (dx - 7, 62), (dx, 56), (dx + 7, 62), (dx + 7, 78)], (30, 56, 60, 255), outline=DARK, ow=1.2)
    A.line([(dx, 58), (dx, 78)], (76, 128, 128, 255), 1.0)
    for wx in (-22, 22):
        if abs(wx - (dx - cx)) < 12:
            continue
        A.ell(cx + wx, 52, 6.5, 7.0, (28, 58, 66, 255), outline=DARK, ow=1.2)
        A.ell(cx + wx, 52, 4.6, 5.0, (128, 226, 216, 255))
        A.ell(cx + wx - 1.4, 50.6, 1.6, 1.8, (226, 252, 244, 240))
    # roof
    _coral_roof(A, cx, 46, 42, 34, roof1, roof2, ridge)
    # coral growth at the base
    for bx, r in ((cx - 36, 5), (cx + 38, 4)):
        A.ell(bx, 76, r, r * 0.8, (214, 104, 118, 255), outline=DARK, ow=1.0)
        A.ell(bx - 1, 75, r * 0.45, r * 0.35, (244, 164, 170, 255))
    return A.finish(name)


def make_palace():
    A = Art(184, 150, 4)
    cx = 92.0
    A.ell(cx, 140, 86, 8, (8, 20, 30, 160))
    # side wings
    for s in (-1, 1):
        A.poly([(cx + s * 30, 70), (cx + s * 34, 134), (cx + s * 80, 134), (cx + s * 78, 70)], (62, 104, 122, 255), outline=DARK, ow=1.6)
        A.poly([(cx + s * 30, 70), (cx + s * 34, 134), (cx + s * 46, 134), (cx + s * 42, 70)], (48, 86, 104, 255))
        for wx in (0.5, 0.72):
            A.rect(cx + s * 80 * wx - 5, 88, cx + s * 80 * wx + 5, 104, (26, 54, 62, 255), outline=DARK, ow=1.0, r=2)
            A.rect(cx + s * 80 * wx - 3, 90, cx + s * 80 * wx + 3, 102, (124, 222, 212, 255))
    # central keep
    A.poly([(cx - 34, 52), (cx - 38, 134), (cx + 38, 134), (cx + 34, 52)], (78, 124, 140, 255), outline=DARK, ow=1.8)
    A.poly([(cx - 34, 52), (cx - 38, 134), (cx - 22, 134), (cx - 20, 52)], (58, 98, 116, 255))
    # columns
    for k in (-26, -12, 12, 26):
        A.rect(cx + k - 3, 66, cx + k + 3, 132, (104, 152, 166, 255), outline=(22, 46, 56, 255), ow=1.0)
        A.rect(cx + k - 4.5, 62, cx + k + 4.5, 68, (128, 180, 190, 255), outline=(22, 46, 56, 255), ow=1.0)
        A.rect(cx + k - 4.5, 130, cx + k + 4.5, 136, (128, 180, 190, 255), outline=(22, 46, 56, 255), ow=1.0)
    # great door with glowing tide rune
    A.poly([(cx - 14, 134), (cx - 14, 92), (cx, 78), (cx + 14, 92), (cx + 14, 134)], (24, 50, 62, 255), outline=DARK, ow=1.6)
    A.arc(cx, 108, 7, 7, 0.4, 5.4, (150, 244, 230, 255), 1.8)
    A.ell(cx, 108, 2.2, 2.2, (226, 252, 244, 255))
    # tiered roof and dome
    A.poly([(cx - 46, 54), (cx - 34, 34), (cx + 34, 34), (cx + 46, 54)], (46, 128, 138, 255), outline=DARK, ow=1.6)
    A.ell(cx, 34, 26, 20, (58, 156, 164, 255), outline=DARK, ow=1.6)
    A.ell(cx - 8, 28, 9, 5, (132, 212, 212, 255))
    A.rect(cx - 3, 4, cx + 3, 16, (206, 176, 92, 255), outline=DARK, ow=1.0)
    A.ell(cx, 5, 5.5, 5.5, (246, 214, 124, 255), outline=DARK, ow=1.0)
    A.ell(cx, 5, 2.4, 2.4, (150, 244, 230, 255))
    # banners
    for s in (-1, 1):
        A.poly([(cx + s * 56 - 5, 74), (cx + s * 56 + 5, 74), (cx + s * 56 + 5, 100), (cx + s * 56, 95), (cx + s * 56 - 5, 100)], (36, 132, 146, 255), outline=DARK, ow=1.1)
        A.ell(cx + s * 56, 84, 2.6, 2.6, (246, 214, 124, 255))
    # coral base
    for bx, r in ((cx - 78, 6), (cx + 78, 6), (cx - 40, 4), (cx + 40, 4)):
        A.ell(bx, 134, r, r * 0.8, (210, 104, 120, 255), outline=DARK, ow=1.0)
    return A.finish("sr_palace.png")


def make_library():
    A = Art(136, 122, 4)
    cx = 68.0
    A.ell(cx, 114, 62, 6, (8, 20, 30, 160))
    A.rect(cx - 46, 58, cx + 46, 110, (74, 118, 136, 255), outline=DARK, ow=1.6, r=2)
    A.rect(cx - 46, 58, cx - 30, 110, (56, 96, 114, 255))
    for k in (-34, -20, 20, 34):
        A.rect(cx + k - 3.5, 70, cx + k + 3.5, 108, (108, 158, 170, 255), outline=(22, 46, 56, 255), ow=1.0)
        A.rect(cx + k - 5, 66, cx + k + 5, 72, (136, 188, 196, 255), outline=(22, 46, 56, 255), ow=1.0)
    A.poly([(cx - 12, 110), (cx - 12, 80), (cx, 70), (cx + 12, 80), (cx + 12, 110)], (24, 50, 62, 255), outline=DARK, ow=1.5)
    A.rect(cx - 3, 86, cx + 3, 104, (128, 226, 216, 255))
    # dome
    A.ell(cx, 52, 50, 30, (54, 140, 154, 255), outline=DARK, ow=1.8)
    A.ell(cx - 14, 42, 18, 10, (126, 200, 206, 255))
    for ang in (-0.6, 0.0, 0.6):
        A.line([(cx + math.sin(ang) * 36, 28), (cx + math.sin(ang) * 44, 54)], (34, 96, 112, 255), 1.2)
    # open book sign above the door
    A.poly([(cx - 15, 76), (cx, 71), (cx + 15, 76), (cx + 15, 84), (cx, 79), (cx - 15, 84)], (238, 228, 200, 255), outline=DARK, ow=1.2)
    A.line([(cx, 72), (cx, 80)], (120, 100, 72, 255), 1.2)
    # banner poles
    for s in (-1, 1):
        A.poly([(cx + s * 56 - 4, 60), (cx + s * 56 + 4, 60), (cx + s * 56 + 4, 86), (cx + s * 56, 82), (cx + s * 56 - 4, 86)], (46, 140, 156, 255), outline=DARK, ow=1.0)
    return A.finish("sr_library.png")


def make_forge():
    A = Art(116, 104, 4)
    cx = 58.0
    A.ell(cx, 96, 50, 6, (8, 20, 30, 160))
    # chimney
    A.poly([(cx - 30, 74), (cx - 26, 22), (cx - 10, 18), (cx - 8, 76)], (70, 92, 104, 255), outline=DARK, ow=1.6)
    A.poly([(cx - 25, 26), (cx - 16, 24), (cx - 14, 72), (cx - 22, 72)], (96, 122, 134, 255))
    A.rect(cx - 30, 14, cx - 6, 22, (54, 76, 90, 255), outline=DARK, ow=1.4)
    # glow smoke
    A.ell(cx - 18, 8, 8, 4, (150, 230, 236, 110))
    A.ell(cx - 12, 2, 6, 3, (150, 230, 236, 80))
    # main hall
    A.poly([(cx - 44, 60), (cx - 40, 94), (cx + 46, 94), (cx + 40, 60)], (64, 104, 120, 255), outline=DARK, ow=1.8)
    A.poly([(cx - 44, 60), (cx - 40, 94), (cx - 26, 94), (cx - 28, 60)], (48, 84, 100, 255))
    _coral_roof(A, cx + 6, 62, 44, 26, (52, 130, 144, 255), (84, 172, 180, 255), (228, 190, 110, 255))
    # forge mouth (aqua-white fire)
    A.poly([(cx + 4, 92), (cx + 6, 68), (cx + 22, 60), (cx + 38, 68), (cx + 40, 92)], (30, 52, 60, 255), outline=DARK, ow=1.6)
    A.ell(cx + 22, 80, 12, 10, (255, 150, 70, 255))
    A.ell(cx + 22, 82, 8, 7, (255, 214, 130, 255))
    A.poly([(cx + 14, 88), (cx + 18, 74), (cx + 22, 80), (cx + 26, 70), (cx + 30, 88)], (255, 236, 180, 255))
    # anvil and hammer
    A.poly([(cx - 34, 90), (cx - 32, 78), (cx - 16, 78), (cx - 14, 90)], (56, 70, 84, 255), outline=DARK, ow=1.4)
    A.poly([(cx - 38, 74), (cx - 12, 74), (cx - 16, 78), (cx - 34, 78)], (92, 108, 122, 255), outline=DARK, ow=1.2)
    A.line([(cx - 40, 82), (cx - 32, 62)], (104, 74, 46, 255), 2.6)
    A.poly([(cx - 38, 58), (cx - 26, 60), (cx - 26, 66), (cx - 38, 64)], (110, 128, 142, 255), outline=DARK, ow=1.2)
    return A.finish("sr_forge.png")


def make_arch():
    A = Art(100, 124, 4)
    cx = 50.0
    A.ell(cx, 116, 44, 6, (8, 20, 30, 160))
    # pillars
    for s in (-1, 1):
        px = cx + s * 30
        A.rect(px - 9, 46, px + 9, 112, (82, 122, 136, 255), outline=DARK, ow=1.6)
        A.rect(px - 9, 46, px - 3, 112, (106, 152, 162, 255))
        A.rect(px - 12, 42, px + 12, 50, (116, 164, 172, 255), outline=DARK, ow=1.4)
        A.rect(px - 12, 108, px + 12, 116, (98, 140, 150, 255), outline=DARK, ow=1.4)
        for y in (62, 78, 94):
            A.line([(px - 6, y), (px + 6, y)], (48, 92, 106, 255), 1.2)
            A.arc(px, y - 6, 4, 4, 0.5, 5.2, (150, 240, 230, 255), 1.4)
    # arch
    A.arc(cx, 50, 34, 38, math.pi, 2 * math.pi, (70, 110, 126, 255), 11.0)
    A.arc(cx, 50, 34, 38, math.pi + 0.25, 2 * math.pi - 0.25, (156, 240, 230, 210), 2.4)
    A.ell(cx, 12, 9, 8, (226, 196, 112, 255), outline=DARK, ow=1.4)
    A.ell(cx, 12, 4, 4, (150, 244, 230, 255), outline=DARK, ow=0.8)
    # coral on the base
    for s in (-1, 1):
        A.ell(cx + s * 36, 108, 7, 6, (212, 104, 120, 255), outline=DARK, ow=1.0)
        A.ell(cx + s * 36 - 2, 106, 3, 2.4, (246, 168, 172, 255))
    return A.finish("sr_arch.png")


def make_column():
    A = Art(32, 96, 4)
    cx = 16.0
    A.ell(cx, 90, 13, 4, (8, 20, 30, 150))
    A.rect(cx - 11, 84, cx + 11, 92, (96, 132, 144, 255), outline=DARK, ow=1.4, r=2)
    A.poly([(cx - 8, 84), (cx - 7, 22), (cx + 7, 22), (cx + 8, 84)], (82, 124, 138, 255), outline=DARK, ow=1.6)
    A.poly([(cx - 7, 84), (cx - 6, 24), (cx - 1, 24), (cx - 2, 84)], (116, 162, 172, 255))
    for y in (34, 50, 66):
        A.line([(cx - 6, y), (cx + 6, y)], (48, 92, 106, 255), 1.4)
        A.arc(cx, y + 6, 4.4, 4.4, 0.4, 5.2, (150, 240, 230, 230), 1.4)
    A.rect(cx - 10, 16, cx + 10, 24, (112, 156, 166, 255), outline=DARK, ow=1.4, r=1)
    A.ell(cx, 14, 7, 5, (58, 148, 156, 255), outline=DARK, ow=1.2)
    A.line([(cx - 5, 18), (cx - 4, 24)], (226, 252, 244, 150), 1.0)
    return A.finish("sr_column.png")


def make_bridge():
    A = Art(124, 52, 4)
    # low arched stone bridge segment (walkable deco)
    A.poly([(0, 24), (14, 20), (44, 12), (80, 12), (110, 20), (124, 24), (124, 44), (0, 44)], (78, 118, 130, 255), outline=DARK, ow=1.6)
    A.rect(0, 22, 124, 28, (116, 160, 168, 255))
    for x in range(10, 120, 18):
        A.line([(x, 13), (x, 44)], (46, 86, 100, 255), 1.4)
    A.line([(0, 44), (124, 44)], (40, 76, 90, 255), 2.0)
    A.arc(62, 44, 34, 16, 0.0, math.pi, (30, 60, 74, 255), 3.0)
    # rail posts
    for x in (10, 62, 114):
        A.rect(x - 3, 8, x + 3, 24, (108, 150, 160, 255), outline=DARK, ow=1.2)
        A.ell(x, 8, 4, 4, (206, 178, 100, 255), outline=DARK, ow=1.0)
    return A.finish("sr_bridge.png")


def make_dock():
    A = Art(84, 44, 4)
    for i, y in enumerate((8, 18, 28, 38)):
        A.rect(4 + (i % 2) * 3, y - 3, 80 - (i % 2) * 2, y + 3, (126, 98, 68, 255) if i % 2 == 0 else (112, 86, 60, 255), outline=(48, 34, 24, 255), ow=1.2, r=1)
        A.line([(8, y - 1), (76, y - 1)], (162, 130, 92, 200), 1.0)
    for x in (10, 74, 42):
        A.rect(x - 2.5, 2, x + 2.5, 42, (84, 64, 44, 255), outline=(40, 28, 20, 255), ow=1.0)
    return A.finish("sr_dock.png")


def make_boat():
    A = Art(80, 40, 4)
    A.ell(40, 33, 34, 4, (8, 20, 30, 150))
    A.poly([(4, 16), (14, 30), (64, 30), (76, 14), (66, 18), (20, 20)], (98, 74, 52, 255), outline=DARK, ow=1.6)
    A.poly([(16, 21), (24, 28), (60, 28), (68, 18)], (128, 98, 68, 255))
    A.line([(40, 16), (40, 4)], (80, 60, 42, 255), 2.0)
    A.poly([(41, 5), (64, 15), (41, 17)], (226, 238, 236, 255), outline=DARK, ow=1.2)
    A.poly([(39, 8), (24, 15), (39, 16)], (150, 226, 228, 255), outline=DARK, ow=1.2)
    A.arc(40, 30, 28, 5, 0.1, 2.9, (150, 236, 236, 180), 1.4)
    return A.finish("sr_boat.png")


def make_stall():
    A = Art(100, 82, 4)
    cx = 50.0
    A.ell(cx, 76, 42, 5, (8, 20, 30, 150))
    for x in (12, 88):
        A.rect(x - 3, 26, x + 3, 76, (110, 82, 54, 255), outline=DARK, ow=1.3)
    A.rect(10, 52, 90, 76, (110, 82, 54, 255), outline=DARK, ow=1.6, r=2)
    A.rect(14, 56, 86, 62, (146, 112, 76, 255))
    # awning: striped teal and cream
    for i in range(6):
        x0 = 8 + i * 14
        A.poly([(x0, 26), (x0 + 14, 26), (x0 + 17, 40), (x0 + 3, 40)], (46, 152, 162, 255) if i % 2 == 0 else (238, 232, 212, 255), outline=DARK, ow=1.0)
    A.poly([(6, 18), (50, 8), (94, 18), (92, 28), (50, 18), (8, 28)], (54, 168, 176, 255), outline=DARK, ow=1.4)
    # wares: pearls, fish, waterglass
    for i, col in enumerate([(240, 238, 230), (156, 238, 228), (240, 190, 110), (220, 120, 130), (156, 238, 228), (240, 238, 230)]):
        A.ell(22 + i * 11, 49, 4.2, 4.2, col, outline=DARK, ow=0.9)
        A.ell(21 + i * 11, 47.8, 1.4, 1.2, (255, 255, 255, 220))
    A.poly([(18, 66), (58, 63), (66, 68), (26, 72)], (168, 206, 216, 255), outline=DARK, ow=1.1)
    A.ell(22, 68, 2.2, 1.6, DARK)
    return A.finish("sr_stall.png")


# ------------------------------------------------------------------ aquatic plants
def make_coral():
    # A: branching pink coral
    A = Art(52, 44, 4)
    A.ell(26, 40, 18, 4, (8, 20, 30, 140))
    c1, c2 = (208, 96, 118, 255), (246, 162, 170, 255)
    for pts, w in (([(26, 40), (26, 20), (20, 8)], 5.0), ([(26, 26), (38, 16), (42, 8)], 4.0), ([(26, 30), (14, 22), (10, 14)], 4.0), ([(34, 20), (36, 12)], 3.0)):
        A.line(pts, c1, w)
        A.line(pts, c2, w * 0.36)
    for (x, y) in ((20, 8), (42, 8), (10, 14)):
        A.ell(x, y, 3.4, 3.4, c2, outline=DARK, ow=1.0)
    A.finish("sr_coral_a.png")
    # B: turquoise fan coral
    A = Art(46, 52, 4)
    A.ell(23, 48, 15, 4, (8, 20, 30, 140))
    A.poly([(23, 46), (10, 22), (14, 8), (23, 14), (32, 8), (36, 22)], (64, 172, 172, 255), outline=DARK, ow=1.4)
    for k in range(5):
        a = -0.9 + k * 0.45
        A.line([(23, 44), (23 + math.sin(a) * 18, 44 - math.cos(a) * 32)], (150, 232, 224, 220), 1.2)
    A.ell(23, 44, 4, 3, (206, 160, 100, 255), outline=DARK, ow=1.0)
    A.finish("sr_coral_b.png")
    # C: small anemone cluster
    A = Art(34, 30, 4)
    A.ell(17, 26, 12, 3, (8, 20, 30, 130))
    A.ell(17, 22, 9, 6, (52, 136, 148, 255), outline=DARK, ow=1.2)
    for k in range(7):
        a = -1.1 + k * 0.37
        A.line([(17 + math.sin(a) * 4, 20), (17 + math.sin(a) * 12, 20 - math.cos(a) * 14)], (128, 224, 214, 255), 1.8)
        A.ell(17 + math.sin(a) * 12, 20 - math.cos(a) * 14, 2.2, 2.2, (244, 208, 150, 255), outline=DARK, ow=0.7)
    A.finish("sr_coral_c.png")
    # kelp
    A = Art(36, 62, 4)
    A.ell(18, 58, 12, 3, (8, 20, 30, 120))
    for k, x in enumerate((12, 19, 26)):
        pts = [(x, 58), (x + 4, 44), (x - 2, 30), (x + 3, 16), (x, 6)]
        A.line(pts, (40, 112, 86, 255), 4.0)
        A.line(pts, (88, 188, 126, 255), 1.6)
        for j in range(1, 5):
            yy = 58 - j * 11
            A.ell(x + (2 if j % 2 else -2), yy, 5, 2.6, (68, 164, 108, 255) if j % 2 else (52, 140, 94, 255), outline=(20, 58, 44, 255), ow=0.8)
    A.finish("sr_kelp.png")
    # anemone deco alias
    A = Art(30, 28, 4)
    A.ell(15, 24, 10, 3, (8, 20, 30, 130))
    A.ell(15, 20, 8, 5, (150, 88, 160, 255), outline=DARK, ow=1.2)
    for k in range(6):
        a = -1.0 + k * 0.4
        A.line([(15 + math.sin(a) * 3, 18), (15 + math.sin(a) * 10, 18 - math.cos(a) * 12)], (232, 170, 220, 255), 1.6)
        A.ell(15 + math.sin(a) * 10, 18 - math.cos(a) * 12, 2.0, 2.0, (252, 222, 170, 255))
    A.finish("sr_anemone.png")


# ------------------------------------------------------------------ puzzle props
def make_basin():
    A = Art(46, 52, 4)
    cx = 23.0
    A.ell(cx, 48, 18, 4, (8, 20, 30, 150))
    A.poly([(cx - 16, 46), (cx - 19, 24), (cx - 10, 18), (cx + 10, 18), (cx + 19, 24), (cx + 16, 46)], (78, 120, 134, 255), outline=DARK, ow=1.6)
    A.poly([(cx - 16, 46), (cx - 18, 26), (cx - 8, 20), (cx - 8, 44)], (110, 156, 166, 255))
    A.ell(cx, 20, 14, 5.5, (36, 70, 84, 255), outline=DARK, ow=1.4)
    # rune gem (pale: tinted per element at runtime)
    A.ell(cx, 20, 8.4, 3.6, (246, 250, 240, 255))
    A.ell(cx - 2, 19, 2.6, 1.2, (255, 255, 255, 255))
    A.line([(cx - 12, 34), (cx + 12, 34)], (50, 92, 106, 255), 1.6)
    A.arc(cx, 34, 5, 5, 0.4, 5.4, (150, 240, 230, 230), 1.4)
    A.rect(cx - 17, 44, cx + 17, 49, (96, 136, 148, 255), outline=DARK, ow=1.2, r=1)
    return A.finish("sr_basin.png")


def make_runestone():
    A = Art(44, 66, 4)
    cx = 22.0
    A.ell(cx, 62, 17, 4, (8, 20, 30, 150))
    A.poly([(cx - 13, 62), (cx - 15, 26), (cx - 7, 10), (cx + 7, 10), (cx + 15, 26), (cx + 13, 62)], (74, 114, 130, 255), outline=DARK, ow=1.8)
    A.poly([(cx - 13, 62), (cx - 15, 26), (cx - 7, 10), (cx - 4, 14), (cx - 8, 28), (cx - 7, 62)], (104, 150, 162, 255))
    A.rect(cx - 12, 58, cx + 12, 64, (98, 138, 150, 255), outline=DARK, ow=1.2, r=1)
    A.ell(cx, 32, 8.2, 8.2, (36, 68, 84, 255), outline=DARK, ow=1.4)
    A.ell(cx, 32, 5.4, 5.4, (246, 250, 240, 255))
    A.ell(cx - 1.6, 30.4, 1.8, 1.8, (255, 255, 255, 255))
    for y in (48, 52):
        A.line([(cx - 8, y), (cx + 8, y)], (48, 88, 104, 255), 1.2)
    return A.finish("sr_runestone.png")


def make_tidegate():
    A = Art(68, 100, 4)
    cx = 34.0
    A.ell(cx, 96, 26, 4, (8, 20, 30, 160))
    A.poly([(cx, 4), (cx + 24, 20), (cx + 24, 78), (cx, 96), (cx - 24, 78), (cx - 24, 20)], (28, 72, 88, 230), outline=DARK, ow=2.0)
    A.poly([(cx, 10), (cx + 19, 24), (cx + 19, 76), (cx, 90), (cx - 19, 76), (cx - 19, 24)], (40, 104, 122, 150))
    for k in range(4):
        y = 24 + k * 16
        A.line([(cx - 18, y), (cx + 18, y + 8)], (150, 240, 232, 220), 2.0)
        A.line([(cx + 18, y), (cx - 18, y + 8)], (96, 200, 204, 190), 1.8)
    A.ell(cx, 50, 11, 11, (20, 44, 58, 255), outline=DARK, ow=1.6)
    A.arc(cx, 50, 7, 7, 0.4, 5.6, (186, 250, 240, 255), 2.4)
    A.ell(cx, 50, 2.6, 2.6, (240, 252, 248, 255))
    return A.finish("sr_tidegate.png")


def make_crack():
    A = Art(52, 66, 4)
    cx = 26.0
    A.ell(cx, 62, 20, 4, (8, 20, 30, 150))
    A.poly([(cx - 18, 62), (cx - 20, 22), (cx - 10, 8), (cx + 12, 8), (cx + 20, 24), (cx + 18, 62)], (72, 108, 124, 255), outline=DARK, ow=1.8)
    A.poly([(cx - 18, 62), (cx - 20, 22), (cx - 10, 8), (cx - 5, 14), (cx - 10, 26), (cx - 9, 62)], (102, 142, 154, 255))
    # dark crack with a teal glimmer behind it
    A.poly([(cx - 3, 12), (cx + 5, 26), (cx - 1, 36), (cx + 6, 48), (cx + 2, 60), (cx - 4, 46), (cx - 8, 34), (cx - 2, 24)], (12, 28, 40, 255))
    A.line([(cx, 18), (cx + 1, 36), (cx + 4, 52)], (128, 232, 224, 200), 1.4)
    A.line([(cx - 12, 30), (cx - 18, 34)], (30, 54, 66, 255), 1.6)
    A.line([(cx + 12, 44), (cx + 19, 50)], (30, 54, 66, 255), 1.6)
    return A.finish("sr_crack.png")


def make_well(name, el):
    cols = {"water": ((86, 168, 244), (176, 232, 255), (240, 250, 255)),
            "earth": ((104, 164, 96), (170, 226, 144), (232, 246, 208)),
            "wind": ((168, 214, 226), (222, 246, 250), (255, 255, 255))}
    c1, c2, c3 = cols[el]
    A = Art(48, 64, 4)
    cx = 24.0
    A.ell(cx, 60, 20, 5, (8, 20, 30, 160))
    # stepped stone basin
    A.poly([(cx - 20, 62), (cx - 16, 40), (cx + 16, 40), (cx + 20, 62)], (70, 108, 122, 255), outline=DARK, ow=1.8)
    A.poly([(cx - 20, 62), (cx - 16, 40), (cx - 8, 40), (cx - 9, 62)], (100, 142, 154, 255))
    A.ell(cx, 40, 17, 6, (30, 60, 74, 255), outline=DARK, ow=1.4)
    A.ell(cx, 40, 13, 4.2, (c1[0], c1[1], c1[2], 255))
    A.ell(cx - 4, 39, 5, 1.6, (c3[0], c3[1], c3[2], 230))
    # crystal stack rising from the well
    A.poly([(cx, 6), (cx + 8, 20), (cx + 10, 38), (cx, 42), (cx - 10, 38), (cx - 8, 20)], (c1[0], c1[1], c1[2], 255), outline=DARK, ow=1.6)
    A.poly([(cx, 8), (cx + 3, 22), (cx + 4, 36), (cx, 40), (cx - 3, 32), (cx - 2, 20)], (c2[0], c2[1], c2[2], 255))
    A.poly([(cx - 14, 26), (cx - 8, 30), (cx - 8, 40), (cx - 14, 38)], (c1[0], c1[1], c1[2], 210), outline=DARK, ow=1.2)
    A.poly([(cx + 14, 30), (cx + 8, 32), (cx + 8, 40), (cx + 14, 38)], (c1[0], c1[1], c1[2], 210), outline=DARK, ow=1.2)
    for y in (48, 53):
        A.line([(cx - 12, y), (cx + 12, y - 2)], (46, 84, 98, 255), 1.4)
    A.line([(cx - 2, 14), (cx - 3, 34)], (c3[0], c3[1], c3[2], 220), 1.2)
    return A.finish(name)


# ------------------------------------------------------------------ NPC sprites (32x40)
def _npc(name, coat, coat2, trim, skin, skin2, hair, hair2, extra=None, eyes=(30, 24, 22), eye_y=11.5, eye_sep=2.6):
    im, d, R, E, SS = m46.npc_base(coat, coat2, trim, skin, skin2, hair, hair2)
    if extra:
        extra(im, d, R, E, SS)
    m46.finish_npc(im, SS, name, eyes=eyes, eye_y=eye_y, eye_sep=eye_sep)


def make_npcs():
    T = (255, 255, 255)
    # 1 Captain Orla - harbour captain, teal coat, white cravat, tricorn hat, gold epaulettes
    def orla(im, d, R, E, SS):
        R(11, 17, 10, 3, (232, 230, 218))
        R(5, 19, 5, 3, (226, 190, 98))
        R(22, 19, 5, 3, (226, 190, 98))
        R(20, 22, 3, 9, (40, 100, 110))
        E(16, 9, 10.5, 4.6, (48, 74, 92))
        R(4, 8, 24, 2.4, (30, 52, 68))
        E(16, 5, 5.6, 3.6, (48, 74, 92))
        R(15, 4, 2, 3, (226, 190, 98))
    _npc("npc_captain_orla.png", (36, 108, 118), (24, 78, 88), (228, 192, 100), (232, 192, 158), (204, 162, 128), (176, 70, 52), (124, 44, 30), orla, eyes=(26, 46, 52))

    # 2 Mira Vell - market trader, orange headscarf, coin pouch and apron
    def mira(im, d, R, E, SS):
        E(16, 9.5, 9.0, 8.0, (208, 112, 54))
        E(16, 11.5, 6.6, 6.2, (238, 198, 164))
        R(7, 8, 4, 9, (176, 88, 40))
        R(21, 8, 4, 9, (176, 88, 40))
        R(11, 21, 10, 4, (244, 226, 186))
        R(12, 25, 8, 7, (244, 226, 186))
        E(24, 30, 3.6, 3.8, (226, 190, 98))
        R(23, 26, 2, 2, (150, 112, 50))
    _npc("npc_mira_vell.png", (170, 66, 44), (126, 44, 30), (246, 214, 150), (238, 198, 164), (210, 168, 134), (90, 52, 30), (60, 34, 20), mira, eyes=(70, 44, 24))

    # 3 Brannoch the Smith - broad, bald, dark beard, leather apron, big hammer
    def brannoch(im, d, R, E, SS):
        R(4, 19, 24, 7, (98, 84, 78))
        R(4, 19, 4, 11, (70, 58, 54))
        R(24, 19, 4, 11, (70, 58, 54))
        R(11, 21, 10, 12, (132, 88, 52))
        R(13, 24, 6, 2, (72, 46, 28))
        E(16, 15.5, 5.6, 3.6, (58, 48, 44))
        R(11, 14, 10, 2, (78, 64, 58))
        E(16, 8.6, 7.2, 6.4, (210, 168, 132))
        E(16, 9, 3.4, 2.0, (240, 210, 180))
        R(2, 10, 2.4, 24, (92, 66, 44))
        R(0.6, 7, 7, 5, (96, 106, 118))
    _npc("npc_brannoch.png", (98, 84, 78), (70, 58, 54), (198, 150, 72), (210, 168, 132), (180, 138, 104), (60, 50, 46), (36, 30, 28), brannoch, eyes=(40, 30, 24))

    # 4 Archivist Thal - round blue cap, spectacles, long indigo robe with scroll
    def thal(im, d, R, E, SS):
        E(16, 8, 9.4, 6.4, (44, 68, 124))
        R(7, 8, 18, 2, (30, 48, 94))
        R(14, 2, 4, 4, (226, 190, 98))
        R(10.4, 10.6, 5, 2, (226, 200, 120))
        R(16.6, 10.6, 5, 2, (226, 200, 120))
        R(15.4, 11, 1.4, 1, (226, 200, 120))
        R(9, 21, 14, 12, (58, 78, 136))
        R(9, 21, 3, 12, (40, 56, 108))
        R(20, 21, 3, 12, (40, 56, 108))
        R(18, 20, 5, 9, (236, 228, 200))
        R(19.4, 22, 2.2, 1.2, (130, 110, 80))
        R(19.4, 25, 2.2, 1.2, (130, 110, 80))
    _npc("npc_archivist_thal.png", (58, 78, 136), (40, 56, 108), (226, 190, 98), (224, 190, 158), (196, 162, 130), (176, 176, 184), (126, 128, 140), thal, eyes=(40, 60, 96))

    # 5 Chancellor Vessa - tall white collar, silver hair crown, aqua stole
    def vessa(im, d, R, E, SS):
        E(16, 9, 9.6, 8.4, (214, 220, 228))
        E(16, 11.6, 6.4, 6.2, (240, 206, 176))
        R(8, 5, 16, 3, (198, 206, 216))
        R(4, 15, 5, 5, (236, 236, 228))
        R(23, 15, 5, 5, (236, 236, 228))
        R(10, 18, 12, 2, (238, 238, 226))
        R(15, 18, 2, 15, (66, 160, 170))
        E(16, 6, 3.2, 2.8, (232, 200, 110))
        E(16, 6, 1.4, 1.2, (150, 244, 230))
    _npc("npc_chancellor_vessa.png", (232, 234, 228), (190, 200, 208), (230, 196, 108), (240, 206, 176), (212, 176, 148), (214, 220, 228), (164, 172, 186), vessa, eyes=(60, 82, 104))

    # 6 Little Pell - small kid, patched teal hood, shorts, satchel
    def pell(im, d, R, E, SS):
        E(16, 10, 9.4, 8.6, (40, 124, 132))
        E(16, 12.6, 6.2, 5.8, (246, 210, 178))
        R(8, 5, 16, 3, (32, 100, 108))
        R(9, 22, 14, 7, (214, 160, 76))
        R(15, 23, 2, 6, (120, 84, 40))
        R(11, 32, 4, 3, (238, 214, 160))
        R(17, 32, 4, 3, (238, 214, 160))
        E(25, 28, 3.4, 3.6, (120, 168, 172))
        R(11, 8, 4, 1, (40, 124, 132))
        R(17, 8, 4, 1, (40, 124, 132))
    _npc("npc_little_pell.png", (214, 160, 76), (160, 112, 48), (40, 124, 132), (246, 210, 178), (220, 178, 146), (110, 66, 36), (70, 40, 22), pell, eyes=(34, 58, 70), eye_y=12.6, eye_sep=2.4)

    # 7 Farmer Odo - straw hat, green-brown coat, hoe over the shoulder
    def odo(im, d, R, E, SS):
        E(16, 8.6, 12.4, 3.4, (216, 182, 104))
        E(16, 7, 7.6, 4.8, (232, 200, 122))
        R(7, 7.6, 18, 1.6, (150, 112, 52))
        R(10, 15, 12, 2.4, (228, 224, 214))
        R(24, 4, 1.8, 32, (128, 94, 56))
        R(22, 4, 6, 2.4, (120, 130, 142))
    _npc("npc_farmer_odo.png", (82, 120, 72), (56, 88, 50), (224, 194, 118), (226, 184, 146), (198, 154, 118), (96, 84, 72), (62, 52, 44), odo, eyes=(46, 50, 30))

    # 8 Netmender Sila - sunhat, freckles, netting coil, blue shawl
    def sila(im, d, R, E, SS):
        E(16, 9.4, 9.8, 7.4, (58, 132, 162))
        R(6, 6.6, 20, 2, (36, 92, 120))
        R(22, 10, 3, 8, (36, 92, 120))
        R(12, 17, 8, 2, (232, 224, 200))
        for fx in (13, 15.4, 18, 20):
            R(fx, 13.4, 1, 1, (196, 130, 96))
        for k in range(3):
            E(26, 26 + k * 2.4, 3.6, 2.4, (206, 184, 128))
        E(24, 30, 2.4, 2.0, (160, 128, 72))
    _npc("npc_netmender_sila.png", (64, 128, 150), (40, 92, 118), (240, 232, 206), (240, 204, 170), (212, 172, 138), (74, 52, 36), (46, 30, 20), sila, eyes=(34, 76, 92))

    # 9 Broker Jessa - Pearlhaven pearl broker, purple wraps, pearl strings, tall ledger
    def jessa(im, d, R, E, SS):
        E(16, 9.4, 9.6, 8.0, (96, 66, 128))
        E(16, 11.6, 6.4, 6.2, (212, 166, 126))
        R(7, 8, 4, 9, (70, 46, 100))
        R(22, 30, 6, 8, (92, 62, 40))
        R(23.4, 31.4, 3.2, 5, (232, 224, 196))
        R(13, 18, 8, 2, (236, 224, 170))
        for k in range(5):
            E(10 + k * 3, 20 + (k % 2), 1.5, 1.5, (246, 242, 232))
        E(24, 27, 2.4, 2.6, (240, 238, 232))
        E(24, 27, 1.0, 1.2, (255, 255, 255))
    _npc("npc_broker_jessa.png", (110, 76, 146), (76, 50, 104), (236, 208, 128), (212, 166, 126), (184, 138, 100), (52, 34, 44), (30, 20, 28), jessa, eyes=(80, 52, 110))

    # 10 Treasure hunter Rook - wide-brim hat, red scarf, rope and lantern
    def rook(im, d, R, E, SS):
        E(16, 7.6, 12.6, 3.2, (86, 66, 48))
        E(16, 6, 7.6, 4.6, (110, 84, 60))
        R(7, 6.8, 18, 1.6, (206, 172, 96))
        R(10, 16, 12, 3, (188, 64, 50))
        R(20, 18, 3, 8, (152, 48, 38))
        R(23, 24, 3, 5, (70, 58, 50))
        E(24.5, 28.5, 2.0, 2.6, (255, 198, 104))
        R(9, 21, 4, 3, (150, 120, 78))
        R(12, 19, 2, 14, (150, 120, 78))
    _npc("npc_hunter_rook.png", (120, 104, 84), (86, 72, 56), (222, 188, 110), (220, 178, 140), (192, 148, 112), (64, 44, 30), (38, 26, 18), rook, eyes=(60, 44, 28))

    # 11 Keeper Maelin - Oldwater elder, long white beard, sea-green robe, tide staff
    def maelin(im, d, R, E, SS):
        E(16, 9, 9.0, 8.2, (52, 92, 92))
        E(16, 11.6, 6.2, 6.0, (232, 196, 162))
        R(7, 8, 3, 8, (52, 92, 92))
        R(22, 8, 3, 8, (52, 92, 92))
        E(16, 16.6, 5.4, 4.6, (234, 234, 226))
        R(11, 15, 10, 2, (246, 246, 240))
        R(10, 18, 12, 3, (238, 230, 190))
        R(3, 6, 2, 30, (112, 88, 58))
        E(4, 6, 3.2, 3.2, (150, 244, 230))
        E(4, 6, 1.2, 1.2, (244, 255, 250))
    _npc("npc_keeper_maelin.png", (64, 118, 110), (42, 86, 80), (236, 216, 150), (232, 196, 162), (204, 166, 132), (236, 236, 228), (188, 190, 186), maelin, eyes=(50, 74, 70))

    # 12 Weaver Ysra - head wrap, patterned shawl, spindle in hand
    def ysra(im, d, R, E, SS):
        E(16, 9, 9.2, 8.0, (156, 88, 120))
        E(16, 11.6, 6.4, 6.2, (228, 184, 146))
        R(7, 7, 18, 3, (196, 132, 156))
        R(21, 8, 4, 9, (124, 66, 98))
        R(9, 18, 14, 4, (156, 88, 120))
        for k in range(5):
            R(9.6 + k * 3, 19, 1.6, 2, (238, 210, 140))
        R(12, 20, 8, 3, (238, 224, 190))
        R(24, 22, 2, 12, (212, 180, 130))
        R(22.6, 26, 4.4, 2.4, (150, 110, 66))
    _npc("npc_weaver_ysra.png", (150, 86, 116), (112, 58, 88), (238, 210, 140), (228, 184, 146), (200, 158, 122), (118, 110, 118), (78, 70, 80), ysra, eyes=(72, 46, 50))

    # 13 Drummer Halden - drummer, bright headband, bare arms, drum at hip
    def halden(im, d, R, E, SS):
        R(7, 7.4, 18, 2.4, (226, 96, 64))
        R(21, 8, 3, 6, (188, 72, 46))
        R(5, 19, 4, 8, (232, 190, 152))
        R(23, 19, 4, 8, (232, 190, 152))
        R(8, 19, 16, 6, (242, 226, 190))
        R(8, 19, 4, 6, (206, 182, 130))
        R(20, 19, 4, 6, (206, 182, 130))
        E(27, 27, 4.6, 5.2, (150, 96, 58))
        E(27, 27, 3.6, 4.2, (238, 222, 184))
        E(27, 27, 1.8, 2.0, (40, 34, 30))
        R(2, 12, 1.6, 12, (128, 92, 58))
        R(0.6, 10.6, 4, 2.2, (232, 226, 206))
    _npc("npc_drummer_halden.png", (158, 86, 58), (118, 58, 38), (242, 226, 190), (232, 190, 152), (204, 160, 122), (50, 38, 30), (30, 22, 18), halden, eyes=(46, 34, 24))

    # 14 Elder Nyx - Hidden Quarter elder, deep hood with glowing aqua eyes, mantle of keys
    def nyx(im, d, R, E, SS):
        E(16, 9.6, 9.8, 9.4, (36, 42, 66))
        E(16, 12.4, 6.0, 5.6, (104, 96, 110))
        R(6, 6, 20, 3, (28, 32, 52))
        R(6, 10, 3, 12, (28, 32, 52))
        R(23, 10, 3, 12, (28, 32, 52))
        R(9, 19, 14, 3, (56, 70, 104))
        for k in range(4):
            R(10 + k * 3.4, 21, 1.6, 3.4, (232, 200, 112))
            E(10.8 + k * 3.4, 25, 1.2, 1.2, (150, 244, 230))
        R(9, 25, 14, 1.6, (40, 52, 82))
    _npc("npc_elder_nyx.png", (44, 50, 76), (28, 32, 52), (166, 220, 214), (104, 96, 110), (78, 72, 88), (30, 34, 52), (16, 18, 30), nyx, eyes=(150, 244, 230), eye_y=12.2)

    # 15 Wren - Hidden Quarter kid, mismatched bright scarf, goggles pushed up on brow
    def wren(im, d, R, E, SS):
        E(16, 10, 8.6, 7.6, (190, 110, 50))
        E(16, 12.4, 6.2, 5.8, (238, 198, 162))
        R(8, 5, 16, 2.6, (90, 60, 38))
        R(8, 8.6, 16, 2.4, (130, 130, 136))
        E(12, 9.8, 2.6, 2.4, (150, 244, 230))
        E(20, 9.8, 2.6, 2.4, (150, 244, 230))
        R(10, 17, 12, 3, (64, 170, 172))
        R(19, 18, 3, 7, (46, 136, 142))
        R(21, 26, 4, 6, (128, 86, 52))
        R(22.4, 27, 2.2, 3, (236, 226, 190))
        R(11, 32, 4, 3, (220, 120, 70))
        R(17, 32, 4, 3, (150, 220, 200))
    _npc("npc_wren.png", (214, 152, 66), (166, 108, 44), (64, 170, 172), (238, 198, 162), (210, 168, 134), (96, 60, 36), (60, 36, 22), wren, eyes=(122, 72, 36), eye_y=12.6, eye_sep=2.5)


# ------------------------------------------------------------------ gear atlases
def _gpoly(d, pts, fill, outline=None, ow=1.0, SS=4):
    sp = [(x * SS, y * SS) for x, y in pts]
    d.polygon(sp, fill=fill)
    if outline:
        d.line(sp + [sp[0]], fill=outline, width=max(1, int(ow * SS)))


def item_pearl_brooch(d, W, H, SS=4):
    CX = 16.5
    # pearl in a silver-gold sea-leaf setting
    _gpoly(d, [(CX, 8), (CX - 10, 14), (CX - 11, 26), (CX, 40), (CX + 11, 26), (CX + 10, 14)], (206, 178, 96, 255), (60, 44, 18, 255), 1.4)
    _gpoly(d, [(CX, 11), (CX - 7, 16), (CX - 8, 25), (CX, 36), (CX + 8, 25), (CX + 7, 16)], (90, 168, 176, 255), None, 1)
    _gpoly(d, [(CX - 12, 18), (CX - 18, 14), (CX - 16, 22)], (206, 178, 96, 255), (60, 44, 18, 255), 1.0)
    _gpoly(d, [(CX + 12, 18), (CX + 18, 14), (CX + 16, 22)], (206, 178, 96, 255), (60, 44, 18, 255), 1.0)
    d.ellipse([(CX - 8) * SS, 17 * SS, (CX + 8) * SS, 33 * SS], fill=(238, 244, 242, 255), outline=(92, 108, 116, 255), width=SS)
    d.ellipse([(CX - 3.4) * SS, 19 * SS, (CX + 4) * SS, 26 * SS], fill=(255, 255, 255, 255))
    d.ellipse([(CX - 5.6) * SS, 28 * SS, (CX + 1) * SS, 32 * SS], fill=(186, 224, 236, 255))
    d.ellipse([(CX - 6) * SS, 2.4 * SS, (CX + 6) * SS, 8 * SS], outline=(206, 178, 96, 255), width=int(1.4 * SS))


def item_sovereign_crown(d, W, H, SS=4):
    CX = 16.5
    # the Drowned Sovereign's crown: sea-gold band with aqua crystals
    _gpoly(d, [(CX - 12, 38), (CX - 13, 22), (CX - 8, 28), (CX - 7, 14), (CX - 2, 24), (CX, 8), (CX + 2, 24), (CX + 7, 14), (CX + 8, 28), (CX + 13, 22), (CX + 12, 38)],
           (224, 190, 100, 255), (70, 50, 18, 255), 1.4)
    _gpoly(d, [(CX - 10, 37), (CX - 10.4, 28), (CX - 6, 32), (CX - 5, 22), (CX, 28), (CX + 5, 22), (CX + 6, 32), (CX + 10.4, 28), (CX + 10, 37)],
           (250, 222, 136, 255), None, 1)
    for x, y, r in ((0, 11, 3.0), (-7, 17, 2.4), (7, 17, 2.4)):
        d.ellipse([(CX + x - r) * SS, (y - r) * SS, (CX + x + r) * SS, (y + r) * SS], fill=(150, 240, 232, 255), outline=(40, 96, 104, 255), width=SS)
        d.ellipse([(CX + x - r * 0.4) * SS, (y - r * 0.6) * SS, (CX + x + r * 0.3) * SS, (y) * SS], fill=(240, 255, 250, 255))
    _gpoly(d, [(CX - 13, 38), (CX + 13, 38), (CX + 12, 44), (CX - 12, 44)], (166, 132, 66, 255), (70, 50, 18, 255), 1.2)
    for x in (-8, -3, 3, 8):
        d.ellipse([(CX + x - 1.4) * SS, 39.4 * SS, (CX + x + 1.4) * SS, 42.6 * SS], fill=(170, 244, 238, 255))


# ------------------------------------------------------------------ mini-boss frames (64x64)
CW_PAL = dict(coral=(214, 96, 112), coral2=(244, 156, 160), shell=(84, 150, 156), shell2=(132, 204, 200),
              dark=(12, 30, 40), glow=(160, 244, 232), sand=(196, 178, 132), eye=(255, 240, 200))
AG_PAL = dict(stone=(70, 100, 116), stone2=(104, 140, 154), light=(156, 190, 198), dark=(10, 24, 34),
              mist=(186, 230, 238), glow=(150, 240, 226), brass=(198, 168, 96), eye=(190, 250, 244))


def draw_coral_warden(name, anim, i, n, p):
    F = Frame(64, 64, 3)
    C = CW_PAL
    d, fx = F.d, F.fd
    cx = 32.0
    sway = p["arm"]
    F.ell(fx, cx, 60, 19, 4, rgba((8, 20, 30), 140))
    F.glow(cx, 34, 18 + p["glow"] * 9, C["glow"], int(26 + 46 * p["glow"]))
    # stubby leg roots
    for side in (-1, 1):
        F.poly(d, [(cx + side * 6, 46), (cx + side * 15, 48), (cx + side * 18, 59), (cx + side * 8, 60), (cx + side * 7, 52)], C["shell"], outline=C["dark"], ow=1.4)
        F.line(d, [(cx + side * 9, 57), (cx + side * 17, 58)], C["shell2"], 1.6)
    # barnacle shell body
    body = [(cx, 13), (cx - 13, 18), (cx - 17, 31), (cx - 15, 46), (cx - 8, 52), (cx + 8, 52), (cx + 15, 46), (cx + 17, 31), (cx + 13, 18)]
    F.poly(d, body, C["shell"], outline=C["dark"], ow=2.2)
    F.poly(d, [(cx, 13), (cx - 13, 18), (cx - 17, 31), (cx - 15, 46), (cx - 7, 51), (cx - 8, 30)], C["shell2"])
    F.poly(d, [(cx + 5, 15), (cx + 12, 20), (cx + 15, 31), (cx + 13, 42), (cx + 8, 36), (cx + 7, 24)], C["light"], outline=None) if "light" in C else None
    # coral crust across the shoulders and crown
    for k, (bx, by, r) in enumerate(((cx - 13, 20, 5.0), (cx - 5, 15, 4.2), (cx + 4, 14, 4.6), (cx + 12, 19, 5.0), (cx - 17, 34, 4.2), (cx + 17, 34, 4.2))):
        F.ell(d, bx, by, r, r * 0.9, C["coral"], outline=C["dark"], ow=1.2)
        F.ell(d, bx - r * 0.25, by - r * 0.25, r * 0.45, r * 0.4, C["coral2"])
    # branching antler coral on top
    up = p["arm"] * (-1.0 if anim == "prep" else (1.0 if anim == "atk" else 0.2))
    for side in (-1, 1):
        bx = cx + side * 9
        F.line(d, [(bx, 14), (bx + side * 5, 6 - up * 1.5), (bx + side * 10, 2 - up * 2.0)], C["coral"], 3.0, outline=C["dark"], ow=1.0)
        F.line(d, [(bx + side * 5, 7 - up), (bx + side * 2, 3 - up * 1.5)], C["coral"], 2.2, outline=C["dark"], ow=0.8)
        F.ell(d, bx + side * 10, 2 - up * 2.0, 2.4, 2.4, C["coral2"], outline=C["dark"], ow=0.8)
    # aqua heart-core window in the chest
    core_r = 4.6 + p["glow"] * 2.0
    F.ell(d, cx, 33, core_r + 3.2, core_r + 3.2, C["dark"], outline=C["dark"], ow=1.4)
    F.ell(d, cx, 33, core_r + 1.4, core_r + 1.4, C["shell2"], outline=C["dark"], ow=0.8)
    F.ell(fx, cx, 33, core_r + 5, core_r + 5, rgba(C["glow"], 110))
    F.ell(d, cx, 33, core_r, core_r, C["glow"], outline=C["dark"], ow=1.2)
    F.ell(d, cx - core_r * 0.25, 33 - core_r * 0.25, core_r * 0.46, core_r * 0.46, (240, 255, 252))
    # shell ridges
    for y in (24, 44):
        F.line(d, [(cx - 14, y), (cx + 14, y)], C["dark"], 1.6, cap=False)
    # armoured coral shield on the left, clawed fist on the right
    sh_x = cx - 22
    sh_y = 36 + sway * 1.5 - up * 2.6
    F.poly(d, [(sh_x - 7, sh_y - 12), (sh_x + 5, sh_y - 14), (sh_x + 9, sh_y - 2), (sh_x + 5, sh_y + 12), (sh_x - 5, sh_y + 14), (sh_x - 9, sh_y + 2)], C["coral"], outline=C["dark"], ow=1.8)
    F.poly(d, [(sh_x - 4, sh_y - 9), (sh_x + 2, sh_y - 10), (sh_x - 1, sh_y + 2)], C["coral2"], outline=None)
    for k in (-6, 0, 6):
        F.ell(d, sh_x, sh_y + k, 1.6, 1.6, C["sand"], outline=C["dark"], ow=0.5)
    hx = cx + 21
    hy = 38 - sway * 2.0 - up * 9.0
    for k in (-4, 0, 4):
        F.line(d, [(cx + 14, 32), (hx + k * 0.6, hy + k - 3)], C["shell2"], 3.0, outline=C["dark"], ow=1.0)
        F.ell(d, hx + k * 0.6, hy + k - 4, 2.2, 2.6, C["coral2"], outline=C["dark"], ow=0.8)
    # eyes: two bright aqua slits under heavy coral brows
    for side in (-1, 1):
        F.poly(d, [(cx + side * 3, 23), (cx + side * 9, 21.4), (cx + side * 9, 25.4), (cx + side * 4, 26.2)], C["dark"], outline=C["dark"], ow=0.6)
        F.ell(d, cx + side * 6, 23.8, 1.8, 1.2, C["eye"])
    F.transform(cx, 56, 0.0, p["bob"], p["sx"], p["sy"], p["lean"])
    F.shrink(0.84, 32.0, 34.0)
    if p["ring_a"] > 0.0:
        rr = 9.0 + p["ring"] * 17.0
        F.arc(fx, cx, 36, rr, rgba(C["coral2"], int(200 * p["ring_a"])), 1.8, math.pi * 0.08, math.pi * 0.92)
    if anim == "move":
        for k in range(2):
            F.ell(fx, cx - 16 - k * 4, 58 - k * 2, 2.0, 1.3, rgba(C["glow"], 140))
    F.flash(p["flash"])
    F.fade(p["alpha"])
    return F.finish(name, line=(10, 22, 30), ow=1.2)


def draw_abyssal_gatekeeper(name, anim, i, n, p):
    F = Frame(64, 64, 3)
    C = AG_PAL
    d, fx = F.d, F.fd
    cx = 32.0
    sway = p["arm"]
    F.ell(fx, cx, 61, 20, 4, rgba((8, 20, 30), 140))
    # drifting mist under the floating upper body
    for k in range(3):
        F.ell(fx, cx - 14 + k * 13 + math.sin(i * 1.3 + k) * 3, 58, 9, 3.0, rgba(C["mist"], 80))
    F.glow(cx, 34, 18 + p["glow"] * 9, C["glow"], int(26 + 44 * p["glow"]))
    # heavy carved stone plinth (legs)
    for side in (-1, 1):
        F.poly(d, [(cx + side * 5, 44), (cx + side * 16, 46), (cx + side * 19, 59), (cx + side * 8, 60), (cx + side * 6, 52)], C["stone"], outline=C["dark"], ow=1.5)
        F.line(d, [(cx + side * 9, 57), (cx + side * 18, 58)], C["stone2"], 1.8)
        F.line(d, [(cx + side * 10, 50), (cx + side * 15, 51)], C["glow"], 1.2)
    # faceless monolith torso
    body = [(cx, 12), (cx - 14, 17), (cx - 18, 32), (cx - 15, 47), (cx - 8, 52), (cx + 8, 52), (cx + 15, 47), (cx + 18, 32), (cx + 14, 17)]
    F.poly(d, body, C["stone"], outline=C["dark"], ow=2.2)
    F.poly(d, [(cx, 12), (cx - 14, 17), (cx - 18, 32), (cx - 15, 47), (cx - 7, 51), (cx - 8, 30)], C["stone2"])
    F.poly(d, [(cx + 5, 14), (cx + 13, 19), (cx + 16, 32), (cx + 13, 43), (cx + 8, 36), (cx + 7, 24)], C["light"], outline=None)
    # brass binding rings
    for y in (26, 40):
        F.line(d, [(cx - 15, y), (cx + 15, y)], C["dark"], 2.0, cap=False)
        F.line(d, [(cx - 13, y), (cx + 13, y)], rgba(C["brass"], 200), 1.0, cap=False)
    # rune sockets in place of eyes: two glowing teal seals
    for side in (-1, 1):
        F.ell(d, cx + side * 6, 20, 4.2, 3.6, C["dark"], outline=C["dark"], ow=1.2)
        F.ell(fx, cx + side * 6, 20, 5.4, 4.6, rgba(C["glow"], 120))
        F.ell(d, cx + side * 6, 20, 2.6, 2.2, C["eye"])
        F.arc(fx, cx + side * 6, 20, 3.0, rgba(C["glow"], 230), 1.0, 0.5, 5.4)
    # central tide lock core
    core_r = 5.0 + p["glow"] * 2.0
    F.ell(d, cx, 34, core_r + 3.4, core_r + 3.4, C["dark"], outline=C["dark"], ow=1.4)
    F.ell(d, cx, 34, core_r + 1.6, core_r + 1.6, C["brass"], outline=C["dark"], ow=0.8)
    F.ell(fx, cx, 34, core_r + 5, core_r + 5, rgba(C["glow"], 110))
    F.ell(d, cx, 34, core_r, core_r, C["glow"], outline=C["dark"], ow=1.2)
    F.ell(d, cx - core_r * 0.25, 34 - core_r * 0.25, core_r * 0.46, core_r * 0.46, (240, 255, 252))
    F.arc(fx, cx, 34, core_r + 0.4, rgba(C["dark"], 220), 1.6, 0.6, 2.2)
    F.arc(fx, cx, 34, core_r + 0.4, rgba(C["dark"], 220), 1.6, 3.6, 5.2)
    # mist veil sigil on the forehead
    F.arc(fx, cx, 14.5, 6.4, rgba(C["mist"], 210), 1.6, 3.6, 5.4)
    F.arc(fx, cx, 14.5, 3.8, rgba(C["mist"], 180), 1.2, 3.8, 5.2)
    # great gate-hammer arm (right) and braced shield-plate arm (left)
    up = p["arm"] * (-1.0 if anim == "prep" else (1.0 if anim == "atk" else 0.2))
    sh_x = cx - 22
    sh_y = 36 + sway * 1.4 - up * 2.4
    F.poly(d, [(sh_x - 7, sh_y - 12), (sh_x + 5, sh_y - 14), (sh_x + 9, sh_y - 2), (sh_x + 5, sh_y + 12), (sh_x - 5, sh_y + 14), (sh_x - 9, sh_y + 2)], C["stone2"], outline=C["dark"], ow=1.8)
    F.poly(d, [(sh_x - 4, sh_y - 9), (sh_x + 2, sh_y - 10), (sh_x - 1, sh_y + 2)], C["light"], outline=None)
    F.ell(d, sh_x - 1, sh_y, 3.0, 3.0, C["brass"], outline=C["dark"], ow=0.8)
    F.ell(fx, sh_x - 1, sh_y, 1.8, 1.8, rgba(C["glow"], 230))
    hx = cx + 20
    hy = 39 - sway * 2.0 - up * 10.0
    F.line(d, [(cx + 14, 32), (hx, hy)], C["stone"], 3.6, outline=C["dark"], ow=1.2)
    F.poly(d, [(hx - 7, hy - 7), (hx + 7, hy - 8), (hx + 8, hy + 4), (hx - 6, hy + 5)], C["stone2"], outline=C["dark"], ow=1.5)
    F.line(d, [(hx - 4, hy - 4), (hx + 4, hy - 5)], C["light"], 1.4)
    F.arc(fx, hx + 1, hy - 1, 3.4, rgba(C["glow"], 220), 1.2, 0.6, 5.4)
    # floating mist wisps
    for k in range(2):
        F.arc(fx, cx + (12 if k == 0 else -12), 30, 8 + k * 3, rgba(C["mist"], 120), 1.4, 3.4 + p["ring"] * 0.6, 5.0 + p["ring"] * 0.6)
    F.transform(cx, 56, 0.0, p["bob"] * 0.7, p["sx"], p["sy"], p["lean"])
    F.shrink(0.84, 32.0, 34.0)
    if p["ring_a"] > 0.0:
        rr = 9.0 + p["ring"] * 17.0
        F.arc(fx, cx, 36, rr, rgba(C["mist"], int(200 * p["ring_a"])), 1.8, math.pi * 0.08, math.pi * 0.92)
    F.flash(p["flash"])
    F.fade(p["alpha"])
    return F.finish(name, line=(8, 20, 28), ow=1.2)


def make_miniboss_frames():
    count = 0
    for anim, n in BRUTE_FR.items():
        for i in range(n):
            p = short_pose(anim, i, n)
            count += 1
            draw_coral_warden("cw_%s_%d.png" % (anim, i), anim, i, n, p)
            draw_abyssal_gatekeeper("ag_%s_%d.png" % (anim, i), anim, i, n, p)
    print("  wrote %d Sunken Ruins mini-boss frames" % count)


# ------------------------------------------------------------------ boss frames (tide palette)
def make_tideking_frames():
    """The Drowned Sovereign uses the Veil Magister atlas (258 frames, 128x128)
    recoloured into a deep aqua tide palette and saved under tk_."""
    n = 0
    for f in sorted(os.listdir(OUT)):
        if not (f.startswith("vw_m") and f.endswith(".png")):
            continue
        im = Image.open(os.path.join(OUT, f)).convert("RGBA")
        px = im.load()
        w, h = im.size
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                nr = int(min(255, r * 0.52))
                ng = int(min(255, g * 0.98 + 22 + (b - r) * 0.10))
                nb = int(min(255, b * 1.02 + 14))
                px[x, y] = (nr, ng, nb, a)
        im.save(os.path.join(OUT, "tk_" + f[3:]))
        n += 1
    print("  wrote %d Drowned Sovereign frames (tide palette)" % n)


def main():
    os.makedirs(OUT, exist_ok=True)
    save(tile_stone(), "sr_stone.png")
    save(tile_path(), "sr_path.png")
    make_house("sr_house_a.png", (46, 132, 142, 255), (86, 178, 182, 255), (238, 200, 116, 255), (206, 212, 204, 255), (170, 180, 176, 255), -1)
    make_house("sr_house_b.png", (60, 108, 156, 255), (100, 152, 194, 255), (238, 200, 116, 255), (198, 208, 206, 255), (160, 174, 174, 255), 1)
    make_house("sr_house_c.png", (72, 110, 138, 255), (118, 164, 182, 255), (228, 150, 148, 255), (214, 212, 198, 255), (176, 176, 164, 255), 0)
    make_palace()
    make_library()
    make_forge()
    make_arch()
    make_column()
    make_bridge()
    make_dock()
    make_boat()
    make_stall()
    make_coral()
    make_basin()
    make_runestone()
    make_tidegate()
    make_crack()
    make_well("sr_well_water.png", "water")
    make_well("sr_well_earth.png", "earth")
    make_well("sr_well_wind.png", "wind")
    make_npcs()
    m46.gear_atlas("pearl_brooch", item_pearl_brooch)
    m46.gear_atlas("sovereign_crown", item_sovereign_crown)
    print("core Sunken Ruins textures written to", OUT)
    if "--miniboss" in sys.argv:
        make_miniboss_frames()
    if "--boss" in sys.argv:
        make_tideking_frames()


if __name__ == "__main__":
    main()
