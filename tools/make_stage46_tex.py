#!/usr/bin/env python3
"""Stage 46: Emberdeep texture generator.

Outputs (godot/assets/tex/):
  ed_basalt.png, ed_path.png            tiles for the Emberdeep areas
  ed_forge.png                          Ember Forge hearth and anvil
  ed_siphon.png, ed_siphon_broken.png   Veil Order / Emberheart siphon
  ed_rune_pylon.png                     element rune pylon (tinted per element)
  ed_gate_seal.png, ed_scald_vent.png   rune gates and the scald vent
  npc_gatewatch_orrin.png, npc_foreman_dalk.png, npc_rilla.png (32x40)
  gear/common/{cinder_mantle,emberglass_charm,miners_lantern}.png
  sl_{anim}_{i}.png                     Slag Warden (64x64)
  ca_{anim}_{i}.png                     Cinder Alpha (64x64)

Run from the repo root:  python3 tools/make_stage46_tex.py
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "godot", "assets", "tex")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_stage44_boss_tex as m44  # noqa: E402

Frame = m44.Frame
rgba = m44.rgba
mix = m44.mix
short_pose = m44.short_pose
BRUTE_FR = m44.BRUTE_FR


def save(im, name):
    path = os.path.join(OUT, name)
    im.save(path)
    return path


def load(name):
    return Image.open(os.path.join(OUT, name)).convert("RGBA")


# ------------------------------------------------------------------ ground tiles
def tile_basalt():
    S, SS = 64, 4
    im = Image.new("RGBA", (S * SS, S * SS), (38, 30, 30, 255))
    d = ImageDraw.Draw(im)
    P = [(46, 36, 34), (54, 42, 38), (32, 26, 28), (60, 46, 40), (42, 34, 34)]
    # basalt plates (seamless: drawn modulo the tile edge)
    cells = [(4, 6, 26, 22), (34, 2, 24, 26), (8, 34, 22, 24), (36, 34, 24, 24), (58, 16, 16, 16), (2, 40, 14, 14)]
    for i, (x, y, w, h) in enumerate(cells):
        c = P[i % len(P)]
        col = (c[0], c[1], c[2], 255)
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                d.rounded_rectangle([(x + ox) * SS, (y + oy) * SS, (x + ox + w) * SS, (y + oy + h) * SS],
                                    radius=5 * SS, fill=col, outline=(26, 20, 22, 255), width=SS)
                d.line([(x + ox + 4) * SS, (y + oy + 4) * SS, (x + ox + w - 5) * SS, (y + oy + 4) * SS],
                       fill=(78, 60, 50, 255), width=SS)
    # warm seams
    for (x, y) in ((30, 30), (30, 58), (62, 30), (2, 28), (30, 2)):
        d.line([x * SS, y * SS, (x + 8) * SS, (y + 6) * SS], fill=(150, 74, 34, 255), width=2 * SS)
        d.line([x * SS + SS, y * SS + SS, (x + 6) * SS, (y + 5) * SS], fill=(232, 132, 58, 255), width=SS)
    return im.resize((S, S), Image.LANCZOS)


def tile_path():
    S, SS = 32, 4
    im = Image.new("RGBA", (S * SS, S * SS), (86, 66, 54, 255))
    d = ImageDraw.Draw(im)
    for i in range(4):
        y = i * 8
        c = (108, 82, 64, 255) if i % 2 == 0 else (96, 72, 58, 255)
        d.rectangle([0, y * SS, S * SS, (y + 6) * SS], fill=c)
        d.line([0, (y + 6) * SS, S * SS, (y + 6) * SS], fill=(54, 40, 34, 255), width=SS)
        for x in (4 + i * 7, 16 + i * 5, 26 - i * 3):
            d.line([x * SS, y * SS, (x + 1) * SS, (y + 6) * SS], fill=(66, 48, 40, 255), width=SS)
    return im.resize((S, S), Image.LANCZOS)


# ------------------------------------------------------------------ props
def make_forge():
    F = Frame(128, 104, 2)
    d, fx = F.d, F.fd
    cx = 64.0
    F.ell(fx, cx, 98, 52, 8, rgba((12, 6, 4), 130))
    # chimney
    F.poly(d, [(cx - 20, 78), (cx - 16, 22), (cx - 2, 18), (cx + 2, 80)], (72, 52, 46), outline=(24, 14, 12), ow=2.0)
    F.poly(d, [(cx - 15, 26), (cx - 8, 24), (cx - 6, 76), (cx - 13, 76)], (98, 70, 58))
    F.poly(d, [(cx - 18, 22), (cx + 2, 18), (cx + 6, 10), (cx - 16, 12)], (58, 42, 38), outline=(24, 14, 12), ow=1.8)
    # stone hearth arch
    arch = [(cx - 46, 96), (cx - 44, 58), (cx - 30, 42), (cx - 6, 36), (cx + 26, 40), (cx + 42, 56), (cx + 46, 96)]
    F.poly(d, arch, (108, 82, 68), outline=(30, 18, 14), ow=2.4)
    F.poly(d, [(cx - 40, 94), (cx - 38, 60), (cx - 26, 48), (cx - 12, 44), (cx - 14, 94)], (132, 102, 82))
    # fire mouth
    F.ell(d, cx - 4, 76, 24, 19, (28, 14, 10), outline=(20, 10, 8), ow=1.8)
    F.ell(fx, cx - 4, 78, 34, 26, rgba((255, 130, 40), 110))
    F.poly(fx, [(cx - 20, 88), (cx - 16, 70), (cx - 10, 78), (cx - 5, 58), (cx + 2, 74), (cx + 9, 64), (cx + 14, 80), (cx + 18, 88)], (255, 138, 46, 230))
    F.poly(fx, [(cx - 12, 88), (cx - 9, 76), (cx - 5, 82), (cx - 1, 68), (cx + 4, 80), (cx + 9, 74), (cx + 12, 88)], (255, 216, 120, 240))
    F.poly(d, [(cx - 22, 90), (cx + 18, 90), (cx + 16, 97), (cx - 20, 97)], (48, 34, 30), outline=(20, 10, 8), ow=1.6)
    # coals
    for k in range(5):
        F.ell(fx, cx - 16 + k * 7, 91, 3.0, 1.8, (255, 170, 70, 220))
    # anvil on a stone block
    F.poly(d, [(cx + 22, 96), (cx + 24, 78), (cx + 44, 78), (cx + 46, 96)], (94, 76, 66), outline=(26, 16, 12), ow=1.8)
    F.poly(d, [(cx + 20, 72), (cx + 46, 72), (cx + 44, 78), (cx + 22, 78)], (62, 66, 76), outline=(22, 22, 28), ow=1.8)
    F.poly(d, [(cx + 28, 76), (cx + 36, 76), (cx + 38, 82), (cx + 26, 82)], (48, 52, 62), outline=(22, 22, 28), ow=1.4)
    F.poly(d, [(cx + 16, 68), (cx + 40, 68), (cx + 46, 70), (cx + 40, 73), (cx + 18, 73), (cx + 12, 71)], (86, 90, 102), outline=(22, 22, 28), ow=1.6)
    F.line(d, [(cx + 22, 69), (cx + 38, 69)], (150, 156, 170), 1.2)
    # hammer leaning on the hearth
    F.line(d, [(cx - 48, 96), (cx - 38, 66)], (92, 62, 40), 3.2, outline=(24, 14, 10), ow=1.0)
    F.poly(d, [(cx - 46, 60), (cx - 32, 64), (cx - 31, 70), (cx - 45, 66)], (84, 88, 100), outline=(22, 22, 28), ow=1.4)
    # banners
    for bx in (cx - 56, cx + 52):
        F.poly(d, [(bx - 5, 24), (bx + 5, 24), (bx + 5, 50), (bx, 46), (bx - 5, 50)], (150, 54, 38), outline=(52, 18, 14), ow=1.4)
        F.ell(d, bx, 34, 2.2, 2.2, (240, 170, 80))
    F.flash(0.0)
    return F.finish("ed_forge.png", line=(22, 12, 10), ow=2.0)


def make_siphon():
    for broken in (False, True):
        F = Frame(48, 68, 3)
        d, fx = F.d, F.fd
        cx = 24.0
        F.ell(fx, cx, 62, 17, 5, rgba((10, 6, 20), 130))
        if broken:
            F.poly(d, [(cx - 14, 62), (cx - 10, 54), (cx - 4, 58), (cx, 50), (cx + 5, 58), (cx + 11, 53), (cx + 15, 62)], (64, 56, 88), outline=(18, 12, 30), ow=1.6)
            F.poly(d, [(cx - 9, 56), (cx - 6, 50), (cx + 2, 55)], (96, 84, 122), outline=(18, 12, 30), ow=1.0)
            F.poly(d, [(cx + 8, 56), (cx + 11, 48), (cx + 14, 57)], (84, 78, 110), outline=(18, 12, 30), ow=1.0)
            F.line(d, [(cx - 6, 46), (cx - 2, 40)], rgba((140, 200, 255), 150), 1.6)
        else:
            F.glow(cx, 30, 20, (140, 190, 255), 60)
            # dark iron base
            F.poly(d, [(cx - 14, 62), (cx - 10, 54), (cx + 10, 54), (cx + 14, 62)], (52, 48, 70), outline=(16, 10, 26), ow=1.6)
            F.poly(d, [(cx - 8, 56), (cx - 6, 40), (cx - 3, 22), (cx + 3, 14), (cx + 6, 24), (cx + 8, 42), (cx + 8, 56)], (88, 70, 150), outline=(20, 12, 34), ow=1.8)
            F.poly(d, [(cx - 6, 54), (cx - 4, 40), (cx - 2, 24), (cx + 1, 18), (cx + 1, 54)], (132, 104, 208))
            F.poly(d, [(cx + 3, 20), (cx + 6, 30), (cx + 7, 46), (cx + 5, 53), (cx + 4, 34)], (188, 168, 244))
            # blue ward rune on the face
            F.arc(fx, cx, 36, 8, rgba((130, 210, 255), 210), 1.8, 0.4, 5.4)
            F.arc(fx, cx, 36, 4.2, rgba((200, 236, 255), 230), 1.4, 2.2, 6.6)
            F.ell(fx, cx, 36, 2.0, 2.0, rgba((230, 246, 255), 240))
            # spiral eye at the crown
            F.ell(d, cx, 20, 4.4, 4.4, (36, 24, 58), outline=(18, 10, 32), ow=1.2)
            F.ell(d, cx, 20, 2.4, 2.4, (176, 124, 250))
            F.ell(d, cx - 0.6, 19.4, 0.8, 0.8, (240, 220, 255))
            # chains
            for side in (-1, 1):
                F.line(d, [(cx + side * 12, 56), (cx + side * 20, 60)], (70, 66, 86), 2.0, outline=(16, 12, 26), ow=0.8)
                F.ell(d, cx + side * 20, 60, 1.8, 1.8, (110, 104, 130), outline=(16, 12, 26), ow=0.6)
        F.flash(0.0)
        nm = "ed_siphon_broken.png" if broken else "ed_siphon.png"
        F.finish(nm, line=(16, 10, 30), ow=1.4)


def make_pylon():
    F = Frame(40, 70, 3)
    d, fx = F.d, F.fd
    cx = 20.0
    F.ell(fx, cx, 64, 15, 4, rgba((10, 6, 4), 130))
    # stepped base
    F.poly(d, [(cx - 14, 66), (cx - 11, 56), (cx + 11, 56), (cx + 14, 66)], (92, 74, 62), outline=(26, 16, 12), ow=1.8)
    F.poly(d, [(cx - 9, 58), (cx - 7, 40), (cx - 5, 18), (cx + 5, 18), (cx + 7, 40), (cx + 9, 58)], (116, 94, 78), outline=(26, 16, 12), ow=2.0)
    F.poly(d, [(cx - 7, 56), (cx - 5, 40), (cx - 4, 20), (cx, 20), (cx, 56)], (146, 120, 98))
    F.line(d, [(cx + 4, 22), (cx + 6, 40), (cx + 7, 56)], (78, 60, 48), 1.4, cap=False)
    # carved bands
    for y in (30, 44):
        F.line(d, [(cx - 7, y), (cx + 7, y)], (64, 48, 38), 1.6, cap=False)
    # gem socket (white-hot neutral: tinted per element at runtime)
    F.ell(d, cx, 24, 6.4, 6.4, (40, 26, 20), outline=(20, 12, 10), ow=1.4)
    F.ell(fx, cx, 24, 11, 11, rgba((255, 240, 210), 120))
    F.ell(d, cx, 24, 4.2, 4.2, (255, 250, 240), outline=(60, 40, 30), ow=1.0)
    F.poly(d, [(cx - 3, 10), (cx, 4), (cx + 3, 10), (cx, 14)], (150, 126, 102), outline=(26, 16, 12), ow=1.2)
    F.flash(0.0)
    F.finish("ed_rune_pylon.png", line=(22, 14, 10), ow=1.4)


def make_seal():
    F = Frame(64, 96, 2)
    d, fx = F.d, F.fd
    cx = 32.0
    F.glow(cx, 48, 26, (255, 150, 70), 60)
    # rune lattice
    pts = [(cx, 6), (cx + 26, 24), (cx + 26, 72), (cx, 90), (cx - 26, 72), (cx - 26, 24)]
    F.poly(d, pts, rgba((60, 26, 20), 210), outline=(24, 12, 10), ow=2.0)
    F.line(fx, [(cx - 24, 26), (cx - 24, 70), (cx, 88), (cx + 24, 70), (cx + 24, 26)], rgba((255, 160, 80), 200), 2.4)
    for k in range(4):
        y = 26 + k * 15
        F.line(fx, [(cx - 18, y), (cx + 18, y + 7)], rgba((255, 190, 110), 150), 1.6)
        F.line(fx, [(cx + 18, y), (cx - 18, y + 7)], rgba((255, 120, 60), 130), 1.4)
    F.ell(d, cx, 48, 11, 11, (34, 16, 14), outline=(22, 10, 8), ow=1.6)
    F.ell(fx, cx, 48, 8, 8, rgba((255, 190, 100), 230))
    F.arc(fx, cx, 48, 5.4, rgba((255, 244, 214), 240), 1.8, 0.5, 5.6)
    F.flash(0.0)
    F.finish("ed_gate_seal.png", line=(22, 10, 8), ow=1.6)


def make_scald_vent():
    F = Frame(80, 68, 2)
    d, fx = F.d, F.fd
    cx = 40.0
    F.ell(fx, cx, 62, 30, 6, rgba((10, 6, 4), 130))
    F.glow(cx, 40, 26, (255, 110, 50), 70)
    # cracked basalt mound
    F.poly(d, [(cx - 34, 64), (cx - 30, 46), (cx - 16, 30), (cx - 2, 22), (cx + 14, 30), (cx + 28, 44), (cx + 34, 64)], (66, 48, 42), outline=(24, 14, 12), ow=2.2)
    F.poly(d, [(cx - 28, 62), (cx - 24, 48), (cx - 12, 34), (cx - 4, 28), (cx - 6, 62)], (90, 66, 54))
    F.poly(d, [(cx + 6, 28), (cx + 16, 34), (cx + 24, 48), (cx + 28, 62), (cx + 14, 62)], (52, 38, 34))
    # vent throat
    F.ell(d, cx - 2, 44, 14, 10, (24, 12, 10), outline=(16, 8, 6), ow=1.8)
    F.ell(fx, cx - 2, 46, 11, 6, rgba((255, 130, 44), 210))
    F.ell(fx, cx - 2, 47, 6, 3, rgba((255, 220, 130), 230))
    # cracks
    for pts in ([(cx - 20, 34), (cx - 12, 40), (cx - 16, 48)], [(cx + 12, 30), (cx + 8, 40), (cx + 14, 48)],
                [(cx - 26, 52), (cx - 18, 56)], [(cx + 18, 54), (cx + 26, 50)]):
        F.line(d, pts, (24, 12, 10), 1.8)
        F.line(fx, pts, rgba((255, 150, 60), 190), 1.2)
    # steam wisps
    for k in range(3):
        F.arc(fx, cx - 12 + k * 11, 22 - k * 2, 5 + k * 1.5, rgba((255, 236, 210), 80), 1.4, 3.4, 5.2)
    F.flash(0.0)
    F.finish("ed_scald_vent.png", line=(22, 12, 10), ow=1.6)


# ------------------------------------------------------------------ NPC sprites (32x40)
def npc_base(coat, coat2, trim, skin, skin2, hair, hair2):
    SS = 4
    im = Image.new("RGBA", (32 * SS, 40 * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def R(x, y, w, h, c):
        d.rectangle([x * SS, y * SS, (x + w) * SS, (y + h) * SS], fill=tuple(c) + (255,))

    def E(x, y, rx, ry, c):
        d.ellipse([(x - rx) * SS, (y - ry) * SS, (x + rx) * SS, (y + ry) * SS], fill=tuple(c) + (255,))

    # shadow
    E(16, 37, 9, 2, (20, 16, 16))
    # legs and boots
    R(11, 31, 4, 6, coat2)
    R(17, 31, 4, 6, coat2)
    R(10, 35, 5, 3, (52, 36, 26))
    R(17, 35, 5, 3, (52, 36, 26))
    # coat body
    R(8, 19, 16, 13, coat)
    R(8, 19, 4, 13, coat2)
    R(20, 19, 4, 13, coat2)
    R(13, 20, 6, 12, coat2)
    R(9, 28, 14, 2, trim)
    # arms
    R(5, 20, 4, 10, coat)
    R(23, 20, 4, 10, coat)
    E(7, 30, 2.4, 2.2, skin)
    E(25, 30, 2.4, 2.2, skin)
    # head
    E(16, 11, 7.5, 7.5, skin)
    R(11, 12, 10, 4, skin)
    E(13, 13, 1.6, 1.2, skin2)
    E(19, 13, 1.6, 1.2, skin2)
    return im, d, R, E, SS


def finish_npc(im, SS, name, eyes=(28, 22, 20), eye_y=11.5, eye_sep=2.6):
    # eyes on the 32x40 grid
    d = ImageDraw.Draw(im)
    for sx in (-eye_sep, eye_sep):
        d.rectangle([(16 + sx - 0.7) * SS, (eye_y - 0.9) * SS, (16 + sx + 0.7) * SS, (eye_y + 0.9) * SS], fill=tuple(eyes) + (255,))
    out = im.resize((32, 40), Image.NEAREST)
    # soften nothing: 32x40 sprites in the game are crisp pixel art
    out.save(os.path.join(OUT, name))


def make_npcs():
    # Gatewatch Orrin: soot-grey hooded watch cloak, ember scarf, lantern staff, wary look
    im, d, R, E, SS = npc_base((74, 66, 70), (52, 46, 52), (208, 96, 48), (196, 160, 128), (166, 130, 100), (60, 52, 54), (40, 34, 36))
    # hood
    E(16, 10, 9.0, 8.6, (58, 50, 56))
    E(16, 11.5, 6.8, 6.6, (196, 160, 128))
    R(8, 4, 16, 3, (58, 50, 56))
    R(7, 8, 3, 7, (58, 50, 56))
    R(22, 8, 3, 7, (58, 50, 56))
    # scarf
    R(11, 17, 10, 3, (208, 96, 48))
    R(19, 18, 3, 7, (176, 78, 38))
    # staff with lantern in the left hand
    R(3, 8, 2, 27, (84, 60, 40))
    R(2, 6, 4, 4, (60, 44, 30))
    E(4, 9, 2.2, 2.6, (255, 190, 90))
    E(4, 9, 1.2, 1.4, (255, 240, 190))
    # brows: wary, lowered
    R(11, 9, 4, 1, (60, 52, 54))
    R(17, 9, 4, 1, (60, 52, 54))
    finish_npc(im, SS, "npc_gatewatch_orrin.png", eyes=(238, 196, 120), eye_y=11.6)


def make_dalk():
    # Foreman Dalk: broad miner, ochre helmet with lamp, leather apron, grey beard
    im, d, R, E, SS = npc_base((92, 70, 52), (68, 50, 38), (196, 150, 70), (204, 164, 128), (176, 134, 100), (108, 98, 92), (72, 64, 60))
    # shoulders wider
    R(4, 19, 24, 6, (92, 70, 52))
    R(4, 19, 4, 10, (68, 50, 38))
    R(24, 19, 4, 10, (68, 50, 38))
    # leather apron
    R(11, 21, 10, 12, (128, 84, 48))
    R(13, 24, 6, 2, (76, 48, 28))
    # helmet
    E(16, 8, 8.6, 5.6, (196, 150, 70))
    R(7, 8, 18, 2, (150, 112, 50))
    R(14, 3, 4, 3, (130, 96, 44))
    E(16, 5, 2.2, 2.0, (255, 236, 170))
    # beard
    E(16, 16, 5.4, 3.4, (150, 144, 138))
    R(11, 14, 10, 2, (170, 162, 152))
    finish_npc(im, SS, "npc_foreman_dalk.png", eyes=(48, 38, 30), eye_y=11.4)


def make_rilla():
    # Rilla: young apprentice, tied-back red hair, small leather apron, bright eyes
    im, d, R, E, SS = npc_base((142, 74, 52), (104, 52, 38), (230, 176, 86), (224, 182, 146), (196, 152, 116), (176, 74, 42), (128, 48, 28))
    # hair bob behind and over the head
    E(16, 10, 8.6, 8.2, (128, 48, 28))
    E(16, 11.5, 6.6, 6.4, (224, 182, 146))
    R(8, 5, 16, 3, (176, 74, 42))
    R(7, 9, 2, 6, (128, 48, 28))
    R(23, 9, 2, 6, (128, 48, 28))
    # ponytail
    R(24, 10, 3, 8, (176, 74, 42))
    R(26, 15, 2, 5, (128, 48, 28))
    # apron
    R(12, 21, 8, 11, (128, 84, 48))
    R(15, 21, 2, 11, (160, 108, 62))
    finish_npc(im, SS, "npc_rilla.png", eyes=(44, 84, 78), eye_y=11.8)


# ------------------------------------------------------------------ gear atlases
def gear_atlas(name, draw_item):
    FW, FH, PAD, COLS, ROWS, SS = 33, 50, 2, 14, 12, 4
    cell = Image.new("RGBA", (FW * SS, FH * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(cell)
    draw_item(d, FW * SS, FH * SS, SS)
    cell = cell.resize((FW, FH), Image.LANCZOS)
    atlas = Image.new("RGBA", (COLS * (FW + PAD), ROWS * (FH + PAD)), (0, 0, 0, 0))
    for r in range(ROWS):
        for c in range(COLS):
            atlas.paste(cell, (c * (FW + PAD), r * (FH + PAD)))
    save(atlas, "gear/common/" + name + ".png")


def _gpoly(d, pts, fill, outline=None, ow=1.0, SS=4):
    sp = [(x * SS, y * SS) for x, y in pts]
    d.polygon(sp, fill=fill)
    if outline:
        d.line(sp + [sp[0]], fill=outline, width=max(1, int(ow * SS)))


def item_cinder_mantle(d, W, H, SS):
    # ember-red mantle with a gold clasp and a charred hem
    CX = 16.5
    _gpoly(d, [(CX, 6), (CX - 9, 10), (CX - 13, 30), (CX - 10, 42), (CX - 4, 38), (CX, 44), (CX + 4, 38), (CX + 10, 42), (CX + 13, 30), (CX + 9, 10)],
           (166, 62, 40, 255), (58, 20, 14, 255), 1.4, SS)
    _gpoly(d, [(CX, 8), (CX - 8, 12), (CX - 9, 30), (CX - 4, 36), (CX, 40), (CX, 12)], (206, 92, 52, 255), None, 1, SS)
    _gpoly(d, [(CX - 11, 26), (CX - 4, 30), (CX, 26), (CX + 4, 30), (CX + 11, 26), (CX + 10, 34), (CX + 4, 34), (CX, 30), (CX - 4, 34), (CX - 10, 34)],
           (244, 172, 74, 255), None, 1, SS)
    d.ellipse([(CX - 3) * SS, 8 * SS, (CX + 3) * SS, 14 * SS], fill=(244, 188, 90, 255), outline=(88, 48, 20, 255), width=SS)
    d.ellipse([(CX - 1.2) * SS, 9.6 * SS, (CX + 1.2) * SS, 12 * SS], fill=(255, 224, 150, 255))


def item_emberglass_charm(d, W, H, SS):
    # a faceted amber-orange glass drop in an iron frame
    CX = 16.5
    d.line([(CX * SS, 4 * SS), (CX * SS, 12 * SS)], fill=(120, 110, 120, 255), width=int(1.4 * SS))
    d.ellipse([(CX - 2.2) * SS, 2.4 * SS, (CX + 2.2) * SS, 6.8 * SS], outline=(176, 178, 190, 255), width=SS)
    _gpoly(d, [(CX, 10), (CX - 9, 20), (CX - 7, 34), (CX, 46), (CX + 7, 34), (CX + 9, 20)], (208, 96, 46, 255), (62, 26, 14, 255), 1.4, SS)
    _gpoly(d, [(CX, 12), (CX - 5, 21), (CX - 3, 32), (CX, 40), (CX, 14)], (250, 168, 84, 255), None, 1, SS)
    _gpoly(d, [(CX + 2, 14), (CX + 6, 22), (CX + 4, 32), (CX + 1, 36)], (255, 216, 150, 255), None, 1, SS)
    d.line([(CX * SS, 11 * SS), (CX * SS, 45 * SS)], fill=(120, 48, 24, 160), width=SS)


def item_miners_lantern(d, W, H, SS):
    # a small brass miner's lantern with a warm flame
    CX = 16.5
    d.arc([(CX - 6) * SS, 3 * SS, (CX + 6) * SS, 13 * SS], 180, 360, fill=(176, 140, 70, 255), width=int(1.6 * SS))
    _gpoly(d, [(CX - 8, 12), (CX + 8, 12), (CX + 9, 16), (CX - 9, 16)], (150, 118, 56, 255), (54, 40, 18, 255), 1.2, SS)
    _gpoly(d, [(CX - 7, 16), (CX + 7, 16), (CX + 8, 36), (CX - 8, 36)], (255, 198, 104, 255), (54, 40, 18, 255), 1.4, SS)
    _gpoly(d, [(CX - 4, 18), (CX + 4, 18), (CX + 5, 34), (CX - 5, 34)], (255, 232, 168, 255), None, 1, SS)
    _gpoly(d, [(CX, 21), (CX - 3, 28), (CX, 34), (CX + 3, 28)], (255, 138, 46, 255), None, 1, SS)
    d.line([(CX - 9) * SS, 20 * SS, (CX - 9) * SS, 34 * SS], fill=(150, 118, 56, 255), width=int(1.4 * SS))
    d.line([(CX + 9) * SS, 20 * SS, (CX + 9) * SS, 34 * SS], fill=(150, 118, 56, 255), width=int(1.4 * SS))
    _gpoly(d, [(CX - 9, 36), (CX + 9, 36), (CX + 7, 42), (CX - 7, 42)], (132, 102, 48, 255), (54, 40, 18, 255), 1.2, SS)
    d.line([(CX - 6) * SS, 47 * SS, (CX + 6) * SS, 47 * SS], fill=(76, 56, 26, 255), width=int(2.0 * SS))


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.join(OUT, "gear", "common"), exist_ok=True)
    save(tile_basalt(), "ed_basalt.png")
    save(tile_path(), "ed_path.png")
    make_forge()
    make_siphon()
    make_pylon()
    make_seal()
    make_scald_vent()
    make_npcs()
    make_dalk()
    make_rilla()
    gear_atlas("cinder_mantle", item_cinder_mantle)
    gear_atlas("emberglass_charm", item_emberglass_charm)
    gear_atlas("miners_lantern", item_miners_lantern)
    print("core Emberdeep textures written to", OUT)
    if "--miniboss" in sys.argv:
        make_miniboss_frames()


# ------------------------------------------------------------------ mini-boss frames
SL_PAL = dict(iron=(78, 82, 92), iron2=(112, 118, 130), light=(170, 176, 190), dark=(26, 24, 30),
              hot=(214, 88, 40), hot2=(255, 168, 74), glow=(255, 140, 56), slag=(96, 60, 44),
              brass=(168, 130, 70), crack=(255, 196, 100))


def draw_slagwarden(name, anim, i, n, p):
    F = Frame(64, 64, 3)
    C = SL_PAL
    d = F.d
    cx = 32.0
    sway = p["arm"]
    F.ell(F.fx, cx, 60, 18, 4, rgba((10, 6, 4), 130))
    F.glow(cx, 36, 16 + p["glow"] * 8, C["glow"], int(30 + 44 * p["glow"]))
    # stubby iron legs
    for side in (-1, 1):
        F.poly(d, [(cx + side * 6, 46), (cx + side * 15, 47), (cx + side * 18, 59), (cx + side * 9, 60), (cx + side * 8, 53)], C["iron"], outline=C["dark"], ow=1.4)
        F.line(d, [(cx + side * 9, 57), (cx + side * 17, 58)], C["iron2"], 1.8)
        F.line(d, [(cx + side * 10, 52), (cx + side * 15, 52)], C["hot"], 1.4)
    # back exhaust pipes (the siphon feed) with glowing rims
    for side, h in ((-1, 10.0), (1, 7.0)):
        px = cx + side * 14
        F.line(d, [(px, 34), (px + side * 5, 20 - h * 0.4), (px + side * 7, 12 - h * 0.3)], C["iron2"], 4.0, outline=C["dark"], ow=1.3)
        F.ell(d, px + side * 7, 11 - h * 0.3, 3.4, 2.2, C["dark"], outline=C["dark"], ow=1.0)
        F.ell(F.fd, px + side * 7, 10 - h * 0.3, 2.4, 1.4, rgba(C["glow"], 180))
    # heavy furnace body
    body = [(cx, 14), (cx - 12, 18), (cx - 16, 30), (cx - 15, 46), (cx - 9, 52), (cx + 9, 52), (cx + 15, 46), (cx + 16, 30), (cx + 12, 18)]
    F.poly(d, body, C["iron"], outline=C["dark"], ow=2.2)
    F.poly(d, [(cx, 14), (cx - 12, 18), (cx - 16, 30), (cx - 15, 46), (cx - 7, 51), (cx - 8, 30)], C["iron2"])
    F.poly(d, [(cx + 5, 16), (cx + 11, 20), (cx + 14, 30), (cx + 12, 42), (cx + 8, 36), (cx + 7, 24)], C["light"], outline=None)
    # hot seams across the furnace chest
    F.line(d, [(cx - 13, 32), (cx + 13, 32)], C["dark"], 1.8, cap=False)
    F.line(F.fd, [(cx - 11, 32), (cx + 11, 32)], rgba(C["crack"], 190), 1.2, cap=False)
    F.line(d, [(cx - 12, 44), (cx + 12, 44)], C["dark"], 1.6, cap=False)
    F.line(F.fd, [(cx - 9, 44), (cx + 9, 44)], rgba(C["glow"], 170), 1.0, cap=False)
    # rivets
    for rx in (-10, -4, 4, 10):
        F.ell(d, cx + rx, 38, 1.3, 1.3, C["brass"], outline=C["dark"], ow=0.5)
    # furnace core window
    core_r = 5.0 + p["glow"] * 2.2
    F.ell(d, cx, 25, core_r + 3.0, core_r + 3.0, C["dark"], outline=C["dark"], ow=1.4)
    F.ell(d, cx, 25, core_r + 1.6, core_r + 1.6, C["brass"], outline=C["dark"], ow=0.8)
    F.ell(F.fd, cx, 25, core_r + 5, core_r + 5, rgba(C["glow"], 110))
    F.ell(d, cx, 25, core_r, core_r, C["hot2"], outline=C["dark"], ow=1.2)
    F.ell(d, cx - core_r * 0.25, 25 - core_r * 0.25, core_r * 0.45, core_r * 0.45, (255, 240, 200))
    # grille bars over the core
    for gx in (-3, 0, 3):
        F.line(d, [(cx + gx, 25 - core_r), (cx + gx, 25 + core_r)], C["dark"], 1.0, cap=False)
    # metal shield arm on the left, hammer arm on the right (swing during atk)
    up = p["arm"] * (-1.0 if anim == "prep" else (1.0 if anim == "atk" else 0.2))
    # shield plate
    sh_x = cx - 23
    sh_y = 36 + sway * 1.5 - up * 3.0
    F.poly(d, [(sh_x - 6, sh_y - 12), (sh_x + 5, sh_y - 14), (sh_x + 8, sh_y - 2), (sh_x + 5, sh_y + 12), (sh_x - 5, sh_y + 14), (sh_x - 9, sh_y + 2)], C["iron2"], outline=C["dark"], ow=1.8)
    F.poly(d, [(sh_x - 4, sh_y - 9), (sh_x + 2, sh_y - 10), (sh_x - 1, sh_y + 2)], C["light"], outline=None)
    F.ell(d, sh_x - 1, sh_y, 2.6, 2.6, C["brass"], outline=C["dark"], ow=0.8)
    for k in (-6, 4):
        F.ell(d, sh_x - 1, sh_y + k, 1.0, 1.0, C["dark"])
    # hammer
    hx = cx + 21
    hy = 38 - sway * 2.0 - up * 10.0
    F.line(d, [(cx + 14, 32), (hx, hy)], C["slag"], 3.6, outline=C["dark"], ow=1.2)
    F.poly(d, [(hx - 5, hy - 5), (hx + 6, hy - 7), (hx + 8, hy + 2), (hx - 3, hy + 4)], C["iron"], outline=C["dark"], ow=1.4)
    F.line(d, [(hx - 3, hy - 4), (hx + 5, hy - 5)], C["light"], 1.4)
    # eyes: two narrow orange slits
    for side in (-1, 1):
        F.ell(d, cx + side * 4.2, 18.5, 2.4, 1.6, C["dark"])
        F.ell(d, cx + side * 4.2, 18.5, 1.6, 1.0, C["hot2"])
    F.transform(cx, 56, 0.0, p["bob"], p["sx"], p["sy"], p["lean"])
    F.shrink(0.84, 32.0, 34.0)
    if p["ring_a"] > 0.0:
        rr = 9.0 + p["ring"] * 17.0
        F.arc(F.fx, cx, 36, rr, rgba(C["glow"], int(200 * p["ring_a"])), 1.8, math.pi * 0.08, math.pi * 0.92)
    if anim == "move":
        for k in range(2):
            F.ell(F.fx, cx - 16 - k * 4, 58 - k * 2, 2.0, 1.3, rgba(C["hot2"], 140))
    F.flash(p["flash"])
    F.fade(p["alpha"])
    return F.finish(name, line=(14, 10, 8), ow=1.2)


CA_PAL = dict(fur=(96, 46, 30), fur2=(134, 66, 38), light=(184, 104, 56), dark=(34, 14, 10),
              ember=(255, 148, 56), hot=(255, 220, 130), soot=(52, 34, 28), eye=(255, 236, 150))


def draw_cinder_alpha(name, anim, i, n, p):
    F = Frame(64, 64, 3)
    C = CA_PAL
    d = F.d
    cx = 30.0
    sway = p["arm"]
    F.ell(F.fx, cx, 60, 20, 4, rgba((10, 6, 4), 130))
    F.glow(cx, 38, 17 + p["glow"] * 9, C["ember"], int(28 + 46 * p["glow"]))
    run = p["speed"] if anim == "move" else 0.0
    lean = p["lean"] * 0.5
    # tail of flame
    tail_y = 36.0 + sway * 2.0
    F.line(F.fd, [(cx + 14, tail_y), (cx + 22, tail_y - 6 - run * 2), (cx + 28, tail_y - 2 + math.sin(i * 1.7) * 2)], rgba(C["ember"], 190), 3.0)
    F.line(d, [(cx + 14, tail_y), (cx + 21, tail_y - 5 - run * 2)], C["fur2"], 2.6, outline=C["dark"], ow=0.9)
    F.ell(F.fd, cx + 27, tail_y - 3, 2.4, 2.4, rgba(C["hot"], 210))
    # hind and front legs (pounce extends the front pair)
    fl = 4.0 + run * 2.0 + (4.0 if anim == "atk" else 0.0)
    for side, lx in ((-1, cx - 4), (1, cx + 3)):
        F.poly(d, [(lx + side * 2, 46), (lx + side * 7, 48), (lx + side * 9, 59), (lx + side * 3, 59), (lx + side * 2, 52)], C["fur"], outline=C["dark"], ow=1.3)
        F.ell(d, lx + side * 6, 58, 2.2, 1.4, C["soot"])
    for side, lx in ((-1, cx - 17 - fl), (1, cx - 14 - fl)):
        F.poly(d, [(lx + 4, 44), (lx + 9, 46), (lx + 10, 59), (lx + 4, 59), (lx + 3, 52)], C["fur2"], outline=C["dark"], ow=1.3)
        F.ell(d, lx + 7, 58, 2.4, 1.4, C["soot"])
    # barrel body
    body = [(cx - 14, 30), (cx - 6, 24), (cx + 8, 24), (cx + 16, 32), (cx + 12, 46), (cx - 4, 48), (cx - 15, 42)]
    F.poly(d, body, C["fur"], outline=C["dark"], ow=2.0)
    F.poly(d, [(cx - 12, 32), (cx - 4, 26), (cx + 6, 26), (cx + 2, 34), (cx - 8, 40), (cx - 13, 38)], C["fur2"], outline=None)
    F.poly(d, [(cx - 10, 40), (cx - 2, 36), (cx + 8, 38), (cx + 10, 44), (cx - 2, 46)], C["light"], outline=None)
    # glowing flank cracks
    for pts in ([(cx - 2, 30), (cx + 2, 34), (cx - 1, 40)], [(cx + 6, 28), (cx + 9, 34)], [(cx - 8, 34), (cx - 6, 39)]):
        F.line(d, pts, C["dark"], 1.1)
        F.line(F.fd, pts, rgba(C["ember"], 190), 1.0)
    # shaggy mane of embers around the neck
    for k in range(5):
        a = -0.5 + k * 0.38
        ex = cx - 12 + math.cos(a) * 6
        ey = 30 + math.sin(a) * 10
        F.poly(d, [(ex, ey), (ex - 4, ey - 3), (ex - 2, ey + 4)], C["fur2"] if k % 2 else C["soot"], outline=C["dark"], ow=0.8)
        F.line(F.fd, [(ex - 1, ey), (ex - 5, ey - 2)], rgba(C["ember"], 170), 1.2)
    # head (low, forward)
    head_x = cx - 22 - fl * 0.4
    head_y = 32.0 + sway * 1.2 + p["bob"] * 0.3
    head = [(head_x + 10, head_y - 8), (head_x - 2, head_y - 6), (head_x - 10, head_y + 1), (head_x - 9, head_y + 8), (head_x, head_y + 9), (head_x + 10, head_y + 5)]
    F.poly(d, head, C["fur2"], outline=C["dark"], ow=1.8)
    F.poly(d, [(head_x + 8, head_y - 6), (head_x, head_y - 4), (head_x - 4, head_y + 1), (head_x + 4, head_y + 1)], C["light"], outline=None)
    # ears
    F.poly(d, [(head_x + 4, head_y - 8), (head_x + 6, head_y - 14), (head_x + 10, head_y - 8)], C["fur"], outline=C["dark"], ow=1.0)
    F.poly(d, [(head_x + 9, head_y - 7), (head_x + 13, head_y - 12), (head_x + 13, head_y - 5)], C["soot"], outline=C["dark"], ow=1.0)
    # jaw and fangs
    F.poly(d, [(head_x - 9, head_y + 5), (head_x - 1, head_y + 8), (head_x - 2, head_y + 11)], C["soot"], outline=C["dark"], ow=1.0)
    F.poly(d, [(head_x - 8, head_y + 6), (head_x - 7, head_y + 10), (head_x - 5, head_y + 7)], (244, 236, 220), outline=C["dark"], ow=0.6)
    # glowing eye and nostril ember
    F.ell(d, head_x - 1, head_y, 2.4, 1.8, C["dark"])
    F.ell(F.fd, head_x - 1, head_y, 3.4, 2.8, rgba(C["ember"], 160))
    F.ell(d, head_x - 1, head_y, 1.5, 1.2, C["eye"])
    F.ell(F.fd, head_x - 8, head_y + 2, 1.4, 1.2, rgba(C["ember"], 200))
    F.transform(cx, 56, 0.0, p["bob"], p["sx"], p["sy"], p["lean"])
    F.shrink(0.84, 32.0, 34.0)
    if p["ring_a"] > 0.0:
        rr = 9.0 + p["ring"] * 17.0
        F.arc(F.fx, cx, 36, rr, rgba(C["ember"], int(200 * p["ring_a"])), 1.8, math.pi * 0.08, math.pi * 0.92)
    if anim in ("move", "atk"):
        for k in range(3):
            F.ell(F.fx, cx + 16 + k * 5, 56 - k * 2, 2.2, 1.4, rgba(C["ember"], 130 - k * 30))
    F.flash(p["flash"])
    F.fade(p["alpha"])
    return F.finish(name, line=(20, 10, 6), ow=1.2)


def make_miniboss_frames():
    o = os.path.join(OUT, "gear", "common")
    os.makedirs(o, exist_ok=True)
    count = 0
    for anim, n in BRUTE_FR.items():
        for i in range(n):
            p = short_pose(anim, i, n)
            count += 1
            draw_slagwarden("sl_%s_%d.png" % (anim, i), anim, i, n, p)
            draw_cinder_alpha("ca_%s_%d.png" % (anim, i), anim, i, n, p)
    print("wrote %d Emberdeep mini-boss frames to %s" % (count, OUT))


if __name__ == "__main__":
    main()
