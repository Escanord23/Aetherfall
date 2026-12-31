#!/usr/bin/env python3
"""Stage 44: generate unique boss animation frames for the Godot version.

Outputs (godot/assets/tex/):
  db_m{1,2,3}_{anim}_{i}.png   Drowned Bell      (128x128, wd_fr anim table)
  vw_m{1,2,3}_{anim}_{i}.png   Veil Magister     (128x128, wd_fr anim table)
  bs_{anim}_{i}.png            Bramble Sentinel  (64x64,  brute anim table)
  ts_{anim}_{i}.png            Tidebound Sentinel(64x64,  brute anim table)

Every boss gets its own silhouette, palette, body structure and animation poses
instead of re-using another boss atlas with a tint. Run from the repo root:

    python3 tools/make_stage44_boss_tex.py
"""
import json
import math
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "godot", "assets", "tex")
ENEMIES = json.load(open(os.path.join(ROOT, "godot", "data", "enemies.json")))

WD_FR = {"idle": 6, "move": 8, "prep_slam": 4, "prep_fan": 4, "prep_rain": 4, "prep_rush": 4,
         "prep_cataclysm": 5, "slam": 5, "fan": 4, "rain": 4, "rush": 6, "cataclysm": 6,
         "rec": 4, "rec_open": 4, "stagger": 4, "hurt": 2, "phase": 6, "def": 6}
BRUTE_FR = ENEMIES["EN_FR"]["brute"]


# ------------------------------------------------------------------ tiny paint kit
def rgba(c, a=255):
    if len(c) == 4:
        return (c[0], c[1], c[2], int(c[3] * a / 255))
    return (c[0], c[1], c[2], a)


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


class Frame:
    def __init__(self, w, h, ss):
        self.w, self.h, self.ss = w, h, ss
        self.body = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
        self.fx = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.body)
        self.fd = ImageDraw.Draw(self.fx)

    def s(self, v):
        return v * self.ss

    def _dd(self, d):
        return ImageDraw.Draw(d) if isinstance(d, Image.Image) else d

    def poly(self, d, pts, fill, outline=None, ow=1.5):
        d = self._dd(d)
        sp = [(x * self.ss, y * self.ss) for x, y in pts]
        d.polygon(sp, fill=rgba(fill))
        if outline is not None:
            d.line(sp + [sp[0]], fill=rgba(outline), width=max(1, int(round(ow * self.ss))), joint="curve")

    def ell(self, d, cx, cy, rx, ry, fill, outline=None, ow=1.5):
        d = self._dd(d)
        ss = self.ss
        box = [(cx - rx) * ss, (cy - ry) * ss, (cx + rx) * ss, (cy + ry) * ss]
        d.ellipse(box, fill=rgba(fill), outline=rgba(outline) if outline is not None else None,
                  width=max(1, int(round(ow * ss))) if outline is not None else 0)

    def line(self, d, pts, fill, w, cap=True, outline=None, ow=1.4):
        d = self._dd(d)
        ss = self.ss
        sp = [(x * ss, y * ss) for x, y in pts]
        ww = max(1, int(round(w * ss)))
        if outline is not None:
            d.line(sp, fill=rgba(outline), width=ww + max(2, int(round(ow * 2 * ss))), joint="curve")
            if cap:
                r = (ww + max(2, int(round(ow * 2 * ss)))) * 0.5
                for x, y in (sp[0], sp[-1]):
                    d.ellipse([x - r, y - r, x + r, y + r], fill=rgba(outline))
        d.line(sp, fill=rgba(fill), width=ww, joint="curve")
        if cap:
            r = ww * 0.5
            for x, y in (sp[0], sp[-1]):
                d.ellipse([x - r, y - r, x + r, y + r], fill=rgba(fill))

    def arc(self, d, cx, cy, r, fill, w=2.0, a0=0.0, a1=math.tau):
        ss = self.ss
        pts = []
        steps = max(8, int(r * 0.6))
        for k in range(steps + 1):
            a = a0 + (a1 - a0) * k / steps
            pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
        self.line(d, pts, fill, w, cap=True)

    def glow(self, cx, cy, r, col, a=70):
        cols = [80, 160, 255, 380]
        for i, cc in enumerate(cols):
            rr = r * cc / 255.0
            self.fd.ellipse([(cx - rr) * self.ss, (cy - rr) * self.ss, (cx + rr) * self.ss, (cy + rr) * self.ss],
                            fill=rgba(col, a // (i + 1)))

    def transform(self, px, py, dx, dy, sx, sy, deg):
        ss = self.ss
        if dx == 0 and dy == 0 and sx == 1 and sy == 1 and deg == 0:
            return
        a = math.radians(deg)
        c, s = math.cos(a), math.sin(a)
        A, B, C, D = c * sx, -s * sy, s * sx, c * sy
        det = A * D - B * C
        if abs(det) < 1e-6:
            return
        ia, ib, ic, id_ = D / det, -B / det, -C / det, A / det
        PX, PY, DX, DY = px * ss, py * ss, dx * ss, dy * ss
        ox = PX - ia * (PX + DX) - ib * (PY + DY)
        oy = PY - ic * (PX + DX) - id_ * (PY + DY)
        self.body = self.body.transform((self.w * ss, self.h * ss), Image.AFFINE,
                                        (ia, ib, ox, ic, id_, oy), resample=Image.BICUBIC)
        self.d = ImageDraw.Draw(self.body)

    def shrink(self, s, cx, cy):
        # Stage 45: scale the drawn body and its ground shadow about a pivot so
        # idle sway, attack lean and collapse never push the sprite out of the frame.
        ss = self.ss
        a = 1.0 / s
        ox = cx * ss - a * cx * ss
        oy = cy * ss - a * cy * ss
        self.body = self.body.transform(self.body.size, Image.AFFINE, (a, 0, ox, 0, a, oy), resample=Image.BICUBIC)
        self.fx = self.fx.transform(self.fx.size, Image.AFFINE, (a, 0, ox, 0, a, oy), resample=Image.BICUBIC)
        self.d = ImageDraw.Draw(self.body)
        self.fd = ImageDraw.Draw(self.fx)

    def flash(self, strength):
        if strength <= 0:
            return
        white = Image.new("RGBA", self.body.size, (255, 255, 255, int(255 * min(1.0, strength))))
        self.body = Image.alpha_composite(self.body, Image.composite(white, Image.new("RGBA", self.body.size, (0, 0, 0, 0)), self.body.split()[3]))
        self.d = ImageDraw.Draw(self.body)

    def fade(self, alpha):
        if alpha >= 1.0:
            return
        a = self.body.split()[3].point(lambda v: int(v * alpha))
        self.body.putalpha(a)

    def finish(self, name, line=None, ow=0.0):
        # Stage 45: a crisp dark contour around the whole sprite so every boss
        # reads like the hand-painted legacy atlases (Gloomroot / Ashen Warden).
        body = self.body.resize((self.w, self.h), Image.LANCZOS)
        fx = self.fx.resize((self.w, self.h), Image.LANCZOS)
        full = Image.alpha_composite(body, fx)
        if line is not None and ow > 0.0:
            # keep only the solid sprite silhouette, then grow it by `ow` pixels
            mask = body.split()[3].point(lambda v: 255 if v > 40 else 0)
            k = int(round(ow)) * 2 + 1
            grown = mask.filter(ImageFilter.MaxFilter(k))
            # soften the stair steps a little so the contour stays round
            grown = grown.filter(ImageFilter.GaussianBlur(0.45)).point(lambda v: 255 if v > 110 else 0)
            contour = Image.new("RGBA", (self.w, self.h), rgba(line, 255))
            contour.putalpha(grown)
            full = Image.alpha_composite(contour, body)
            full = Image.alpha_composite(full, fx)
        path = os.path.join(OUT, name)
        full.save(path)
        return path


# ------------------------------------------------------------------ pose tables
def wd_pose(anim, i, n):
    t = i / max(1, n - 1) if n > 1 else 0.0
    p = dict(bob=0.0, lean=0.0, sx=1.0, sy=1.0, swing=0.0, glow=0.25, core=0.0, ring=0.0,
             ring_a=0.0, drops=0.0, flash=0.0, alpha=1.0, shake=0.0, aura=0.0, speed=0.0,
             arm=0.0, open=0.0)
    if anim == "idle":
        ph = t * math.tau
        p["bob"] = math.sin(ph) * 2.0
        p["arm"] = math.sin(ph) * 0.7
        p["glow"] = 0.35 + 0.22 * math.sin(ph + 1.0)
    elif anim == "move":
        ph = t * math.tau
        p["bob"] = -abs(math.sin(ph * 2.0)) * 3.0 + 1.0
        p["swing"] = math.sin(ph) * 3.0
        p["arm"] = math.sin(ph + 0.5)
    elif anim == "prep_slam":
        p["sy"] = 1.0 + 0.05 * t
        p["sx"] = 1.0 - 0.03 * t
        p["glow"] = 0.45 + 0.5 * t
        p["ring"] = 0.35 + 0.65 * t
        p["ring_a"] = 0.25 + 0.45 * t
        p["bob"] = -2.0 * t
    elif anim == "prep_fan":
        p["lean"] = 14.0 * t * (1 if i % 2 == 0 else -0.5)
        p["glow"] = 0.35 + 0.5 * t
        p["arm"] = 0.9 * t
        p["ring"] = 0.6 * t
        p["ring_a"] = 0.4 * t
    elif anim == "prep_rain":
        p["bob"] = -5.0 * t
        p["glow"] = 0.35 + 0.6 * t
        p["drops"] = 0.5 + 0.5 * t
        p["open"] = 0.6 * t
    elif anim == "prep_rush":
        p["lean"] = -12.0 * t
        p["bob"] = 2.0 * t
        p["sx"] = 1.0 + 0.06 * t
        p["speed"] = 0.5 * t
        p["glow"] = 0.35 + 0.5 * t
    elif anim == "prep_cataclysm":
        p["sx"] = 1.0 + 0.06 * t
        p["sy"] = 1.0 + 0.06 * t
        p["glow"] = 0.5 + 0.5 * t
        p["aura"] = 0.4 + 0.6 * t
        p["ring"] = 0.4 + 0.6 * t
        p["ring_a"] = 0.3 + 0.45 * t
    elif anim == "slam":
        k = math.sin(t * math.pi)
        p["sy"] = 1.0 - 0.08 * k
        p["sx"] = 1.0 + 0.08 * k
        p["bob"] = 6.0 * k
        p["ring"] = 0.45 + 0.55 * t
        p["ring_a"] = 0.85 * (1.0 - t * 0.55)
        p["flash"] = 0.35 * max(0.0, 1.0 - t * 2.5)
        p["glow"] = 0.6
    elif anim == "fan":
        k = math.sin(t * math.pi)
        p["swing"] = k * 11.0
        p["lean"] = k * 9.0 * (1 if i % 2 == 0 else -1)
        p["glow"] = 0.55
        p["ring"] = 0.55 * t
        p["ring_a"] = 0.45 * (1.0 - t * 0.4)
        p["arm"] = k
    elif anim == "rain":
        k = math.sin(t * math.pi)
        p["bob"] = -6.0 * k
        p["drops"] = 1.0
        p["glow"] = 0.65
        p["open"] = 0.8
    elif anim == "rush":
        k = math.sin(t * math.pi)
        p["speed"] = 1.0
        p["lean"] = -15.0 * k
        p["sx"] = 1.0 + 0.08 * k
        p["bob"] = 2.0
        p["glow"] = 0.55
    elif anim == "cataclysm":
        k = math.sin(t * math.pi)
        p["aura"] = k
        p["ring"] = t
        p["ring_a"] = 0.75 * (1.0 - t * 0.5)
        p["glow"] = 0.95
        p["flash"] = 0.3 * max(0.0, 1.0 - t * 3.0)
        p["sx"] = 1.0 + 0.05 * k
        p["sy"] = 1.0 + 0.05 * k
    elif anim == "rec":
        # Stage 45: a real settle-back motion instead of four identical frames
        p["bob"] = 2.0 * (1.0 - t)
        p["lean"] = -5.0 * (1.0 - t)
        p["glow"] = 0.2 + 0.15 * t
    elif anim == "rec_open":
        k = math.sin(t * math.pi)
        p["open"] = 1.0
        p["glow"] = 0.7 + 0.3 * k
        p["bob"] = -1.0 * k
        p["ring"] = 0.4 + 0.3 * t
        p["ring_a"] = 0.4
    elif anim == "stagger":
        p["lean"] = math.sin(t * math.pi * 2.0) * 12.0
        p["bob"] = 2.0
        p["flash"] = 0.3 * math.sin(t * math.pi)
        p["glow"] = 0.15
    elif anim == "hurt":
        p["flash"] = 0.58 if i == 0 else 0.24
        p["shake"] = 3.0 if i == 0 else -2.0
        p["lean"] = -7.0 if i == 0 else 5.0
    elif anim == "phase":
        ph = t * math.tau
        p["aura"] = 0.45 + 0.55 * (0.5 - 0.5 * math.cos(ph))
        p["ring"] = 0.45 + 0.55 * math.sin(t * math.pi)
        p["ring_a"] = 0.85
        p["glow"] = 0.9
        p["sx"] = 1.0 + 0.05 * math.sin(ph)
        p["sy"] = 1.0 + 0.04 * math.sin(ph)
        p["open"] = 0.55
        p["bob"] = -3.0 * math.sin(t * math.pi)
    elif anim == "def":
        # Stage 45: one steady collapse direction (no left/right wobble between frames)
        p["alpha"] = 1.0 - 0.72 * t
        p["lean"] = 16.0 * t
        p["sx"] = 1.0 - 0.24 * t
        p["sy"] = 1.0 - 0.20 * t
        p["bob"] = 9.0 * t
        p["glow"] = 0.3 * (1.0 - t)
        p["open"] = 0.2 * (1.0 - t)
        # Stage 45: the core's last pulse rings outward as the body collapses
        p["ring"] = 0.25 + 0.75 * t
        p["ring_a"] = 0.6 * (1.0 - t * 0.65)
    return p


def short_pose(anim, i, n):
    t = i / max(1, n - 1) if n > 1 else 0.0
    p = dict(bob=0.0, lean=0.0, sx=1.0, sy=1.0, glow=0.3, ring=0.0, ring_a=0.0,
             flash=0.0, alpha=1.0, arm=0.0, speed=0.0)
    if anim == "idle":
        ph = t * math.tau
        p["bob"] = math.sin(ph) * 1.4
        p["arm"] = math.sin(ph) * 0.6
        p["glow"] = 0.35 + 0.2 * math.sin(ph + 0.8)
    elif anim == "move":
        ph = t * math.tau
        p["bob"] = -abs(math.sin(ph * 2)) * 2.0
        p["lean"] = math.sin(ph) * 4.0
        p["arm"] = math.sin(ph + 0.4)
    elif anim == "prep":
        p["sy"] = 1.0 - 0.08 * t
        p["sx"] = 1.0 + 0.06 * t
        p["glow"] = 0.5 + 0.5 * t
        p["arm"] = -0.8 * t
        p["ring"] = 0.4 + 0.6 * t
        p["ring_a"] = 0.35 + 0.3 * t
    elif anim == "atk":
        k = math.sin(t * math.pi)
        p["lean"] = 10.0 * k
        p["bob"] = 2.0 * k
        p["glow"] = 0.85
        p["arm"] = 0.9 * k
        p["ring"] = 0.4 + 0.6 * t
        p["ring_a"] = 0.75 * (1.0 - t * 0.5)
        p["flash"] = 0.25 * max(0.0, 1.0 - t * 2.5)
    elif anim == "rec":
        # Stage 45: a real settle-back motion instead of identical frames
        p["bob"] = 1.6 * (1.0 - t)
        p["lean"] = -4.0 * (1.0 - t)
        p["glow"] = 0.25 + 0.15 * t
    elif anim == "hurt":
        p["flash"] = 0.58 if i == 0 else 0.24
        p["lean"] = -6.0 if i == 0 else 4.0
    elif anim == "def":
        # Stage 45: one steady collapse direction (no left/right wobble between frames)
        p["alpha"] = 1.0 - 0.74 * t
        p["lean"] = 14.0 * t
        p["sx"] = 1.0 - 0.22 * t
        p["sy"] = 1.0 - 0.20 * t
        p["bob"] = 4.0 * t
        p["glow"] = 0.25 * (1.0 - t)
        p["ring"] = 0.25 + 0.75 * t
        p["ring_a"] = 0.55 * (1.0 - t * 0.65)
    return p


# ------------------------------------------------------------------ Drowned Bell
DB_PAL = {
    "m1": dict(base=(66, 118, 122), mid=(86, 150, 146), light=(150, 212, 196), dark=(28, 62, 78),
               deep=(16, 38, 56), glow=(118, 214, 255), rim=(170, 143, 78), kelp=(62, 104, 70),
               coral=(170, 120, 110)),
    "m2": dict(base=(72, 132, 138), mid=(98, 168, 162), light=(176, 228, 210), dark=(30, 70, 90),
               deep=(16, 42, 64), glow=(150, 232, 255), rim=(196, 166, 94), kelp=(72, 122, 80),
               coral=(196, 138, 124)),
    "m3": dict(base=(84, 146, 156), mid=(120, 188, 188), light=(212, 242, 238), dark=(34, 74, 102),
               deep=(18, 44, 72), glow=(224, 250, 255), rim=(224, 190, 112), kelp=(88, 142, 96),
               coral=(214, 156, 176)),
}


def draw_drowned_bell(name, mood, anim, i, n, p):
    F = Frame(128, 128, 2)
    C = DB_PAL[mood]
    d = F.d
    cx = 64.0
    sway = p["arm"]
    swing = p["swing"]

    # skull-shadow / water pad under the bell
    F.ell(F.fx, cx, 114, 34, 7, rgba((8, 20, 30), 110))
    if anim in ("move", "rush", "prep_rush"):
        for k in range(3):
            F.arc(F.fx, cx, 114, 24 + k * 8, rgba(C["glow"], 80 - k * 20), 1.2, 0.2, 2.6)
    # deep aura for phases / big attacks
    if p["aura"] > 0.0 or p["glow"] > 0.45:
        F.glow(cx, 80, 44 + p["glow"] * 14 + p["aura"] * 10, C["glow"], int(46 + 44 * p["glow"], ))

    # ---------- body layer
    # hanging crown loop and spikes
    F.ell(d, cx, 43, 8, 9, C["dark"], outline=C["deep"], ow=2.0)
    F.ell(d, cx, 43, 4.2, 5.0, rgba(C["deep"], 0), outline=C["deep"], ow=1.6)
    F.ell(d, cx, 43, 8, 9, (0, 0, 0, 0), outline=C["rim"], ow=1.4)
    F.poly(d, [(cx, 28), (cx - 5, 36), (cx + 5, 36)], C["rim"], outline=C["deep"], ow=1.4)
    if mood == "m3":
        F.poly(d, [(cx - 9, 34), (cx - 17, 30), (cx - 10, 40)], C["rim"], outline=C["deep"], ow=1.2)
        F.poly(d, [(cx + 9, 34), (cx + 17, 30), (cx + 10, 40)], C["rim"], outline=C["deep"], ow=1.2)

    # side root arms (behind bell)
    la = 6.0 + sway * 4.0 + swing * 0.6
    ra = -6.0 - sway * 4.0 + swing * 0.6
    for side, ang in ((-1, la), (1, ra)):
        sx0 = cx + side * 20
        sy0 = 72.0
        hx = cx + side * (42 + abs(swing) * 0.5)
        hy = 88.0 + ang
        F.line(d, [(sx0, sy0), (cx + side * 34, 74 + ang * 0.6), (hx, hy)], C["dark"], 8.0,
               outline=C["deep"], ow=1.6)
        F.line(d, [(sx0 + side * 2, sy0 - 2), (cx + side * 33, 72 + ang * 0.6)], C["base"], 3.2)
        # claw fingers
        for fj in (-1, 0, 1):
            F.line(d, [(hx, hy), (hx + side * (7 + (1 if fj == 0 else 0)), hy + fj * 6 - 2)], C["mid"], 2.6,
                   outline=C["deep"], ow=1.0)
        # kelp strand on the arm
        F.line(d, [(cx + side * 30, 72 + ang * 0.5), (cx + side * 33, 82 + ang * 0.5)], C["kelp"], 2.2)

    # bell dome
    dome = [(cx, 48), (cx - 14, 52), (cx - 24, 62), (cx - 31, 78), (cx - 37, 94), (cx - 46, 102),
            (cx - 47, 108), (cx + 47, 108), (cx + 46, 102), (cx + 37, 94), (cx + 31, 78),
            (cx + 24, 62), (cx + 14, 52)]
    F.poly(d, dome, C["mid"], outline=C["deep"], ow=2.2)
    # shaded left flank and lit right flank
    F.poly(d, [(cx, 48), (cx - 14, 52), (cx - 24, 62), (cx - 31, 78), (cx - 37, 94), (cx - 46, 102),
               (cx - 47, 108), (cx - 20, 108), (cx - 22, 92), (cx - 18, 72), (cx - 8, 56)], C["base"])
    F.poly(d, [(cx + 6, 50), (cx + 16, 54), (cx + 22, 64), (cx + 26, 78), (cx + 30, 92), (cx + 34, 104),
               (cx + 20, 104), (cx + 18, 86), (cx + 12, 66)], C["light"], outline=None)
    F.poly(d, [(cx - 14, 63), (cx - 18, 76), (cx - 21, 90), (cx - 14, 94), (cx - 12, 76)], C["light"],
           outline=None)
    # Stage 45: glossy bell highlights (specular sweep on the upper left of the dome)
    F.arc(d, cx - 2, 71, 27, C["light"], 3.4, math.pi * 1.06, math.pi * 1.60)
    F.arc(d, cx - 2, 71, 24.2, (240, 252, 248), 1.2, math.pi * 1.16, math.pi * 1.40)
    F.ell(d, cx - 23, 64, 2.0, 3.2, (240, 252, 248))
    # rim band
    F.poly(d, [(cx - 49, 100), (cx + 49, 100), (cx + 47, 109), (cx - 47, 109)], C["rim"], outline=C["deep"], ow=1.8)
    F.poly(d, [(cx - 46, 101), (cx + 46, 101), (cx + 45, 104), (cx - 45, 104)], C["light"], outline=None)
    for k in range(7):
        rx = cx - 36 + k * 12
        F.ell(d, rx, 106, 1.8, 1.8, C["deep"])
        F.ell(d, rx - 0.5, 105.4, 0.7, 0.7, C["light"])
    # horizontal bell seams
    F.arc(d, cx, 74, 31, C["deep"], 1.6, 0.12, math.pi - 0.12)
    F.arc(d, cx, 74, 31, C["light"], 0.9, 0.2, math.pi - 0.5)
    F.arc(d, cx, 86, 37, C["deep"], 1.4, 0.16, math.pi - 0.16)

    # glowing crack down the bell face
    crack = [(cx + 7, 54), (cx + 1, 63), (cx + 8, 70), (cx + 2, 78), (cx + 9, 88), (cx + 4, 98)]
    F.line(F.fd, crack, rgba(C["glow"], 150), 4.0)
    F.line(d, crack, C["deep"], 2.2)
    F.line(F.fd, crack, rgba((255, 255, 255), 200), 1.2)

    # barnacles + coral bits
    for bx, by, br in ((cx - 26, 70, 2.6), (cx - 32, 82, 2.0), (cx + 28, 68, 2.3), (cx + 35, 84, 2.6),
                       (cx + 20, 92, 1.8), (cx - 16, 96, 1.8)):
        F.ell(d, bx, by, br, br, (216, 208, 186), outline=C["deep"], ow=0.8)
    if mood == "m3":
        for bx, by in ((cx - 20, 58), (cx + 22, 58)):
            F.ell(d, bx, by, 2.4, 2.4, C["coral"], outline=C["deep"], ow=0.8)

    # seaweed hanging from the rim
    for k, kv in enumerate((-34, -26, 27, 35)):
        base_x = cx + kv
        F.line(d, [(base_x, 106), (base_x + (2 if k % 2 else -2), 116 - abs(sway) * 2)], C["kelp"], 2.4)
        F.ell(d, base_x + (3 if k % 2 else -3), 113, 1.8, 1.0, C["kelp"])

    # glowing eye/core socket
    core_r = 9.0 + p["open"] * 5.0 + p["glow"] * 1.5
    F.ell(d, cx, 80, core_r + 5.0, core_r + 5.0, C["deep"], outline=C["deep"], ow=1.6)
    F.ell(d, cx, 80, core_r + 2.6, core_r + 2.6, C["rim"], outline=C["deep"], ow=1.0)
    F.ell(F.fd, cx, 80, core_r + 7, core_r + 7, rgba(C["glow"], 90))
    F.ell(F.fd, cx, 80, core_r + 2, core_r + 2, rgba(C["glow"], 190))
    F.ell(d, cx, 80, core_r, core_r, C["glow"], outline=C["deep"], ow=1.4)
    F.ell(d, cx - core_r * 0.22, 80 - core_r * 0.22, core_r * 0.5, core_r * 0.5, (236, 250, 255))
    F.ell(d, cx, 80, max(2.0, core_r * 0.2), core_r * 0.5, C["deep"])
    if p["open"] > 0.2 or mood == "m3":
        # rays from the open core
        for k in range(8):
            a = k * math.tau / 8 + (0.2 if mood == "m3" else 0.0)
            r0 = core_r + 6
            r1 = core_r + 12 + p["open"] * 8
            F.line(F.fd, [(cx + math.cos(a) * r0, 80 + math.sin(a) * r0),
                          (cx + math.cos(a) * r1, 80 + math.sin(a) * r1)], rgba(C["glow"], 190), 2.0)

    # phase-2 / phase-3 chorus marks around the bell
    if mood in ("m2", "m3") and anim not in ("def",):
        orbit = 3 if mood == "m3" else 2
        for k in range(orbit):
            a = k * math.tau / orbit + (i / max(1, n)) * math.tau * 0.12
            ox = cx + math.cos(a) * 54
            oy = 66 + math.sin(a) * 20
            F.ell(F.fd, ox, oy, 9, 9, rgba(C["glow"], 70))
            F.ell(d, ox, oy, 4.2, 5.4, C["rim"], outline=C["deep"], ow=1.2)
            F.ell(d, ox, oy + 4.2, 1.6, 1.6, C["glow"], outline=C["deep"], ow=0.6)

    # ---------- transforms for pose
    F.transform(cx, 104, p["shake"], p["bob"], p["sx"], p["sy"], p["lean"])
    # Stage 45: keep every pose and every effect inside the 128 px frame
    F.shrink(0.84, cx, 66.0)

    # ---------- fx layer (not transformed)
    if p["ring_a"] > 0.0:
        rr = 15.0 + p["ring"] * 18.0
        F.arc(F.fx, cx, 90, rr, rgba(C["glow"], int(210 * p["ring_a"])), 2.6, math.pi * 0.08, math.pi * 0.92)
        F.arc(F.fx, cx, 90, rr * 0.72, rgba((255, 255, 255), int(150 * p["ring_a"])), 1.6,
              math.pi * 0.12, math.pi * 0.88)
    if p["drops"] > 0.0:
        for k in range(4):
            for j in range(2):
                dx2 = cx - 30 + k * 20 + (i * 5 + j * 11) % 7
                dy2 = 38 - ((i * 9 + j * 13 + k * 7) % 22)
                F.line(F.fx, [(dx2, dy2), (dx2, dy2 - 7)], rgba(C["glow"], int(190 * p["drops"])), 2.0, cap=False)
    if p["speed"] > 0.0:
        for k in range(4):
            yy = 62 + k * 12
            F.line(F.fx, [(cx + 24 + k * 4, yy), (cx + 24 + k * 4 - 28 * p["speed"], yy)], rgba(C["glow"], 110), 1.6, cap=False)
    if anim == "phase" or (p["aura"] > 0.55 and anim == "prep_cataclysm"):
        F.arc(F.fx, cx, 76, 40 + p["aura"] * 6, rgba(C["glow"], int(150 * p["aura"])), 2.4)
        F.arc(F.fx, cx, 76, 44 + p["aura"] * 2, rgba((255, 255, 255), int(90 * p["aura"])), 1.6)

    F.flash(p["flash"])
    F.fade(p["alpha"])
    return F.finish(name, line=(8, 16, 28), ow=2.0)


# ------------------------------------------------------------------ Veil Magister
VW_PAL = {
    "m1": dict(robe=(48, 42, 82), robe2=(70, 58, 118), light=(124, 106, 182), dark=(24, 20, 44),
               trim=(214, 204, 242), glow=(170, 120, 250), mag=(228, 122, 250), skin=(216, 206, 232),
               eye=(226, 158, 255)),
    "m2": dict(robe=(54, 44, 100), robe2=(84, 62, 142), light=(146, 120, 212), dark=(26, 20, 52),
               trim=(232, 220, 250), glow=(190, 132, 255), mag=(246, 138, 255), skin=(226, 214, 240),
               eye=(244, 180, 255)),
    "m3": dict(robe=(66, 46, 120), robe2=(104, 66, 168), light=(176, 138, 232), dark=(30, 20, 60),
               trim=(246, 236, 255), glow=(222, 160, 255), mag=(255, 164, 232), skin=(238, 224, 250),
               eye=(255, 206, 255)),
}


def draw_veil_magister(name, mood, anim, i, n, p):
    F = Frame(128, 128, 2)
    C = VW_PAL[mood]
    d = F.d
    cx = 64.0
    sway = p["arm"]
    open_k = p["open"]

    F.ell(F.fx, cx, 116, 30, 6, rgba((10, 8, 26), 120))
    F.glow(cx, 72, 34 + p["glow"] * 16 + p["aura"] * 12, C["glow"], int(40 + 50 * p["glow"]))
    if p["aura"] > 0.0:
        F.glow(cx, 64, 44 + p["aura"] * 18, C["mag"], int(30 + 40 * p["aura"]))

    # spectral back aura / cloak tails (behind the body)
    for side in (-1, 1):
        pts = [(cx + side * 16, 42), (cx + side * 38, 56), (cx + side * 46, 84),
               (cx + side * 48, 106), (cx + side * 36, 100), (cx + side * 30, 112),
               (cx + side * 22, 100), (cx + side * 14, 108), (cx + side * 10, 86)]
        F.poly(d, pts, C["dark"], outline=C["dark"], ow=1.6)

    # robe body: flared tattered hem
    hem = []
    for k in range(9):
        x = cx - 36 + k * 9
        y = 116 - (6 if k % 2 else 0)
        hem.append((x, y))
    robe = [(cx, 34), (cx - 16, 38), (cx - 26, 50), (cx - 30, 70), (cx - 38, 98)] + hem + \
           [(cx + 38, 98), (cx + 30, 70), (cx + 26, 50), (cx + 16, 38)]
    F.poly(d, robe, C["robe"], outline=C["dark"], ow=2.2)
    # lighter front panel
    F.poly(d, [(cx, 46), (cx - 12, 56), (cx - 20, 84), (cx - 26, 112), (cx + 26, 112), (cx + 20, 84),
               (cx + 12, 56)], C["robe2"], outline=None)
    F.poly(d, [(cx - 6, 56), (cx - 12, 86), (cx - 14, 112), (cx + 14, 112), (cx + 12, 86), (cx + 6, 56)],
           C["light"], outline=None)
    # Stage 45: cloth fold shadows and rim light so the robe reads as fabric
    F.line(d, [(cx - 20, 76), (cx - 25, 96), (cx - 23, 109)], C["dark"], 1.3, cap=False)
    F.line(d, [(cx + 20, 76), (cx + 25, 96), (cx + 24, 109)], C["dark"], 1.3, cap=False)
    F.line(d, [(cx + 13, 62), (cx + 18, 86), (cx + 20, 102)], C["light"], 1.5, cap=False)
    F.line(d, [(cx - 13, 62), (cx - 17, 84), (cx - 18, 100)], C["light"], 1.1, cap=False)
    # trim: centre line and hem band
    F.line(d, [(cx, 58), (cx, 110)], C["trim"], 2.0, cap=False)
    F.line(d, [(cx - 32, 104), (cx + 32, 104)], C["trim"], 1.6, cap=False)
    for k in range(3):
        F.ell(d, cx, 70 + k * 14, 2.0, 2.0, C["glow"])

    # wide sleeves and spectral hands
    hand_l = (cx - 34, 74 + sway * 5.0 - (1.0 - p["arm"]) * 4.0)
    hand_r = (cx + 34, 74 - sway * 5.0 - (1.0 - p["arm"]) * 4.0)
    F.poly(d, [(cx - 16, 52), (cx - 34, 58), (hand_l[0] - 6, hand_l[1] + 6), (hand_l[0] + 2, hand_l[1] + 10),
               (cx - 20, 76), (cx - 14, 66)], C["robe"], outline=C["dark"], ow=1.8)
    F.poly(d, [(cx + 16, 52), (cx + 34, 58), (hand_r[0] + 6, hand_r[1] + 6), (hand_r[0] - 2, hand_r[1] + 10),
               (cx + 20, 76), (cx + 14, 66)], C["robe"], outline=C["dark"], ow=1.8)
    F.poly(d, [(cx - 34, 58), (hand_l[0] - 4, hand_l[1] + 4), (cx - 28, 70)], C["light"], outline=None)
    F.poly(d, [(cx + 34, 58), (hand_r[0] + 4, hand_r[1] + 4), (cx + 28, 70)], C["light"], outline=None)
    F.ell(d, hand_l[0], hand_l[1] + 1, 4.2, 4.2, C["skin"], outline=C["dark"], ow=1.2)
    F.ell(d, hand_r[0], hand_r[1] + 1, 4.2, 4.2, C["skin"], outline=C["dark"], ow=1.2)

    # staff held in the right hand, topped with a spiral eye crystal
    st_top_y = 22.0 - (1.0 - p["arm"]) * 4.0 + sway * 1.5
    st_x = hand_r[0] + 2.0
    F.line(d, [(st_x, 108), (st_x, st_top_y + 8)], C["dark"], 3.2, outline=C["dark"], ow=1.2)
    F.line(d, [(st_x - 0.6, 106), (st_x - 0.6, st_top_y + 10)], C["light"], 1.2)
    orb_r = 6.0 + p["glow"] * 2.5 + open_k * 2.5
    F.glow(st_x, st_top_y, 14 + orb_r, C["mag"], 120)
    F.ell(d, st_x, st_top_y, orb_r + 2.0, orb_r + 2.0, C["dark"], outline=C["dark"], ow=1.4)
    F.ell(d, st_x, st_top_y, orb_r, orb_r, C["glow"], outline=C["dark"], ow=1.2)
    F.ell(d, st_x - orb_r * 0.28, st_top_y - orb_r * 0.28, orb_r * 0.36, orb_r * 0.36, C["trim"])
    F.arc(F.fd, st_x, st_top_y, orb_r + 4.0, rgba(C["mag"], 190), 1.8, 0.4, 3.4)
    # staff fork
    F.line(d, [(st_x, st_top_y + 6), (st_x - 6, st_top_y + 1)], C["trim"], 2.0, outline=C["dark"], ow=1.0)
    F.line(d, [(st_x, st_top_y + 6), (st_x + 6, st_top_y + 1)], C["trim"], 2.0, outline=C["dark"], ow=1.0)

    # hood
    hood = [(cx, 12), (cx - 16, 20), (cx - 24, 36), (cx - 22, 50), (cx - 12, 58), (cx + 12, 58),
            (cx + 22, 50), (cx + 24, 36), (cx + 16, 20)]
    F.poly(d, hood, C["robe"], outline=C["dark"], ow=2.2)
    F.poly(d, [(cx, 12), (cx - 12, 22), (cx - 18, 38), (cx - 12, 50), (cx - 4, 34), (cx, 22)], C["robe2"])
    # face void
    F.ell(d, cx, 41, 14.5, 17.5, C["dark"], outline=C["dark"], ow=1.6)
    # pale mask
    F.ell(d, cx, 43, 10.5, 12.5, C["skin"], outline=C["dark"], ow=1.0)
    F.poly(d, [(cx - 10, 40), (cx - 2, 38), (cx - 4, 46), (cx - 10, 47)], (0, 0, 0, 0), outline=None)
    # spiral eye on the mask (grows during phase / open)
    eye_r = 4.2 + open_k * 3.0
    for k in range(3):
        F.arc(d, cx, 41, max(1.2, eye_r - k * 1.1), C["eye"] if k % 2 == 0 else C["mag"], 1.6,
               k * 0.9, k * 0.9 + 4.6)
    F.ell(d, cx, 41, 1.8 + open_k, 1.8 + open_k, C["trim"])
    # mouth line
    F.line(d, [(cx - 4, 51), (cx + 4, 51)], C["dark"], 1.4, cap=False)
    # hood rim highlight and a cool specular sweep over the crown of the hood
    F.arc(d, cx, 36, 23, C["trim"], 1.6, math.pi * 1.05, math.pi * 1.95)
    F.arc(d, cx - 0.5, 35, 19.5, (232, 220, 255), 2.2, math.pi * 1.12, math.pi * 1.44)

    # floating veil shards / extra eyes in later phases
    if mood in ("m2", "m3"):
        cnt = 3 if mood == "m3" else 2
        for k in range(cnt):
            a = k * math.tau / cnt + i / max(1, n) * 0.5
            ox = cx + math.cos(a) * 46
            oy = 58 + math.sin(a) * 16
            F.ell(F.fd, ox, oy, 8, 8, rgba(C["glow"], 80))
            F.poly(d, [(ox, oy - 6), (ox + 4, oy), (ox, oy + 6), (ox - 4, oy)], C["mag"], outline=C["dark"], ow=1.0)
            F.ell(d, ox, oy, 1.6, 1.6, C["trim"])
    if mood == "m3":
        # crown of rune sparks
        for k in range(5):
            a = -math.pi * 0.5 + (k - 2) * 0.38
            F.line(F.fd, [(cx + math.cos(a) * 28, 30 + math.sin(a) * 20),
                          (cx + math.cos(a) * 34, 30 + math.sin(a) * 26)], rgba(C["mag"], 170), 1.8)

    F.transform(cx, 108, p["shake"], p["bob"], p["sx"], p["sy"], p["lean"])
    # Stage 45: keep every pose and every effect inside the 128 px frame
    F.shrink(0.84, cx, 66.0)

    if p["ring_a"] > 0.0:
        rr = 16.0 + p["ring"] * 18.0
        F.arc(F.fx, cx, 88, rr, rgba(C["glow"], int(200 * p["ring_a"])), 2.4, math.pi * 0.08, math.pi * 0.92)
        F.arc(F.fx, cx, 88, rr * 0.74, rgba((255, 255, 255), int(130 * p["ring_a"])), 1.4,
              math.pi * 0.12, math.pi * 0.88)
    if anim == "phase" or (p["aura"] > 0.5 and anim == "prep_cataclysm"):
        F.arc(F.fx, cx, 72, 38 + p["aura"] * 6, rgba(C["mag"], int(150 * p["aura"])), 2.4)
        F.arc(F.fx, cx, 72, 44 + p["aura"] * 2, rgba((255, 255, 255), int(90 * p["aura"])), 1.6)
    for k in range(3 if anim == "rec_open" else 0):
        a = k * math.tau / 3 + i * 0.8
        F.ell(F.fx, cx + math.cos(a) * 22, 44 + math.sin(a) * 14, 3.0, 3.0, rgba(C["trim"], 200))

    F.flash(p["flash"])
    F.fade(p["alpha"])
    return F.finish(name, line=(12, 8, 30), ow=2.0)


# ------------------------------------------------------------------ Bramble Sentinel
BS_PAL = dict(bark=(86, 60, 34), bark2=(118, 86, 46), light=(158, 122, 66), moss=(96, 132, 58),
              moss2=(134, 168, 74), dark=(36, 26, 16), glow=(168, 232, 108), thorn=(208, 236, 140),
              leaf=(72, 118, 52))


def draw_bramble(name, anim, i, n, p):
    F = Frame(64, 64, 3)
    C = BS_PAL
    d = F.d
    cx = 32.0
    sway = p["arm"]
    F.ell(F.fx, cx, 60, 16, 4, rgba((10, 16, 8), 120))
    F.glow(cx, 34, 16 + p["glow"] * 8, C["glow"], int(30 + 40 * p["glow"]))

    # root legs
    for side in (-1, 1):
        F.poly(d, [(cx + side * 4, 46), (cx + side * 12, 48), (cx + side * 17, 60), (cx + side * 10, 60),
                   (cx + side * 8, 54)], C["bark"], outline=C["dark"], ow=1.4)
        F.line(d, [(cx + side * 9, 58), (cx + side * 15, 61)], C["bark2"], 2.0)
        F.line(d, [(cx + side * 11, 56), (cx + side * 17, 57)], C["dark"], 1.2, cap=False)

    # thorn arms
    for side in (-1, 1):
        up = p["arm"] if anim == "prep" else 0.0
        hx = cx + side * (24 + abs(up) * 2)
        hy = 36.0 + sway * 2.0 - up * 8.0 + side * 0
        F.line(d, [(cx + side * 10, 28), (cx + side * 18, 30 - up * 4), (hx, hy)], C["bark"], 5.0,
               outline=C["dark"], ow=1.4)
        F.line(d, [(cx + side * 10, 27), (cx + side * 17, 29 - up * 4)], C["bark2"], 1.8)
        # claw thorns
        for fj in (-1, 0, 1):
            F.poly(d, [(hx, hy), (hx + side * (5 + (2 if fj == 0 else 0)), hy + fj * 5), (hx + side * 2, hy + fj * 3)],
                   C["thorn"], outline=C["dark"], ow=0.9)
        F.ell(d, hx, hy, 2.4, 2.4, C["moss"], outline=C["dark"], ow=0.8)

    # trunk body
    body = [(cx, 14), (cx - 9, 18), (cx - 12, 30), (cx - 11, 46), (cx - 7, 52), (cx + 7, 52),
            (cx + 11, 46), (cx + 12, 30), (cx + 9, 18)]
    F.poly(d, body, C["bark"], outline=C["dark"], ow=2.0)
    F.poly(d, [(cx, 14), (cx - 9, 18), (cx - 12, 30), (cx - 11, 46), (cx - 5, 50), (cx - 4, 32), (cx - 2, 20)],
           C["bark2"])
    F.poly(d, [(cx + 2, 16), (cx + 8, 20), (cx + 10, 30), (cx + 8, 42), (cx + 4, 36), (cx + 3, 24)],
           C["light"], outline=None)
    # moss patches
    F.poly(d, [(cx - 10, 22), (cx - 2, 18), (cx + 4, 20), (cx - 4, 26), (cx - 11, 30)], C["moss"], outline=None)
    F.poly(d, [(cx + 2, 44), (cx + 9, 42), (cx + 10, 48), (cx + 3, 51)], C["moss"], outline=None)
    F.ell(d, cx - 7, 33, 2.0, 2.6, C["moss2"])
    F.ell(d, cx + 8, 30, 1.8, 2.2, C["moss2"])
    # bark grain lines
    for k in range(3):
        F.line(d, [(cx - 4 + k * 3, 28), (cx - 5 + k * 3, 44)], C["dark"], 0.9, cap=False)
    # Stage 45: bright lit edge and deep underside shade on the trunk
    F.line(d, [(cx + 9, 24), (cx + 10.5, 34), (cx + 8.5, 44)], (212, 176, 108), 1.5, cap=False)
    F.poly(d, [(cx - 11, 44), (cx + 11, 44), (cx + 7, 52), (cx - 7, 52)], rgba(C["dark"], 120), outline=None)

    # glowing chest knot
    F.ell(d, cx, 35, 4.4, 5.0, C["dark"])
    F.ell(F.fd, cx, 35, 6.5, 6.5, rgba(C["glow"], 130))
    F.ell(d, cx, 35, 3.0, 3.4, C["glow"], outline=C["dark"], ow=0.8)
    F.ell(d, cx - 0.8, 34.2, 1.2, 1.2, (240, 255, 200))

    # face: amber-green eyes and a cracked mouth
    for side in (-1, 1):
        F.ell(d, cx + side * 4.2, 24, 2.6, 1.9, C["dark"])
        F.ell(d, cx + side * 4.2, 24, 1.7, 1.3, C["glow"])
        F.ell(d, cx + side * 4.2 + 0.5, 23.5, 0.6, 0.6, (250, 255, 220))
    F.line(d, [(cx - 4, 29), (cx - 1, 30.5), (cx + 2, 29.5), (cx + 4, 31)], C["dark"], 1.1, cap=False)

    # branch antlers with thorns
    for side in (-1, 1):
        tilt = 2.0 * sway
        F.line(d, [(cx + side * 6, 16), (cx + side * 12, 8 + tilt * 0.3), (cx + side * 18, 5 + tilt)],
               C["bark"], 3.0, outline=C["dark"], ow=1.2)
        F.line(d, [(cx + side * 11, 10 + tilt * 0.3), (cx + side * 7, 4 + tilt * 0.5)], C["bark2"], 1.8,
               outline=C["dark"], ow=0.8)
        F.ell(d, cx + side * 18, 5 + tilt, 2.2, 2.2, C["leaf"], outline=C["dark"], ow=0.8)
        F.poly(d, [(cx + side * 15, 8 + tilt * 0.6), (cx + side * 20, 9 + tilt * 0.6), (cx + side * 16, 11 + tilt * 0.6)],
               C["moss2"], outline=C["dark"], ow=0.7)
    # thorn crown dots
    for k in range(3):
        F.poly(d, [(cx - 4 + k * 4, 14), (cx - 2 + k * 4, 9), (cx + k * 4, 14)], C["thorn"], outline=C["dark"], ow=0.7)

    F.transform(cx, 56, 0.0, p["bob"], p["sx"], p["sy"], p["lean"])
    # Stage 45: fit inside the 64 px frame on every pose (no clipped claws or roots)
    F.shrink(0.84, 32.0, 34.0)

    if p["ring_a"] > 0.0:
        rr = 9.0 + p["ring"] * 17.0
        F.arc(F.fx, cx, 36, rr, rgba(C["glow"], int(200 * p["ring_a"])), 1.8, math.pi * 0.08, math.pi * 0.92)
    if anim == "move":
        for k in range(2):
            F.ell(F.fx, cx - 16 - k * 4, 56 - k * 2, 2.0, 1.4, rgba(C["moss2"], 130))

    F.flash(p["flash"])
    F.fade(p["alpha"])
    return F.finish(name, line=(22, 14, 6), ow=1.0)


# ------------------------------------------------------------------ Tidebound Sentinel
TS_PAL = dict(shell=(56, 112, 116), shell2=(80, 146, 144), light=(146, 206, 196), rim=(176, 146, 82),
              dark=(18, 46, 62), deep=(10, 28, 42), glow=(140, 226, 255), barn=(214, 208, 190),
              kelp=(56, 104, 76), bronze=(130, 112, 70))


def draw_tidebound(name, anim, i, n, p):
    F = Frame(64, 64, 3)
    C = TS_PAL
    d = F.d
    cx = 32.0
    sway = p["arm"]
    F.ell(F.fx, cx, 60, 17, 4, rgba((6, 18, 28), 120))
    F.arc(F.fx, cx, 59, 14 + (2.0 if anim == "move" else 0.0), rgba(C["glow"], 90), 1.2, 0.2, 2.6)
    F.glow(cx, 34, 16 + p["glow"] * 8, C["glow"], int(30 + 44 * p["glow"]))

    # stubby clawed legs
    for side in (-1, 1):
        F.poly(d, [(cx + side * 7, 48), (cx + side * 15, 50), (cx + side * 18, 58), (cx + side * 11, 59),
                   (cx + side * 9, 54)], C["shell"], outline=C["deep"], ow=1.4)
        for fj in (-1, 0):
            F.line(d, [(cx + side * 16, 57), (cx + side * (18 + fj), 61)], C["rim"], 1.4, outline=C["deep"], ow=0.6)

    # heavy claw arms
    for side in (-1, 1):
        up = p["arm"] * (1.0 if anim == "prep" else (-1.0 if anim == "atk" else 0.4))
        hx = cx + side * 25
        hy = 40.0 + sway * 2.0 - up * 7.0
        F.line(d, [(cx + side * 12, 32), (cx + side * 20, 34 - up * 3), (hx, hy)], C["shell"], 5.2,
               outline=C["deep"], ow=1.4)
        F.line(d, [(cx + side * 12, 31), (cx + side * 19, 33 - up * 3)], C["light"], 1.8)
        # pincer: two curved claws
        F.poly(d, [(hx, hy - 2), (hx + side * 7, hy - 6), (hx + side * 8, hy - 1), (hx + side * 3, hy + 1)],
               C["bronze"], outline=C["deep"], ow=1.2)
        F.poly(d, [(hx, hy + 2), (hx + side * 6, hy + 6), (hx + side * 2, hy + 5)], C["rim"], outline=C["deep"], ow=1.2)
        F.ell(d, hx, hy, 2.6, 2.6, C["shell2"], outline=C["deep"], ow=0.8)

    # big cracked shell dome
    shell = [(cx, 12), (cx - 10, 15), (cx - 18, 23), (cx - 21, 34), (cx - 18, 44), (cx - 10, 50),
             (cx + 10, 50), (cx + 18, 44), (cx + 21, 34), (cx + 18, 23), (cx + 10, 15)]
    F.poly(d, shell, C["shell2"], outline=C["deep"], ow=2.2)
    F.poly(d, [(cx, 12), (cx - 10, 15), (cx - 18, 23), (cx - 21, 34), (cx - 18, 44), (cx - 8, 49), (cx - 9, 34),
               (cx - 6, 22)], C["shell"])
    F.poly(d, [(cx + 5, 14), (cx + 12, 18), (cx + 16, 26), (cx + 17, 36), (cx + 12, 42), (cx + 9, 32),
               (cx + 8, 22)], C["light"], outline=None)
    # Stage 45: wet shell specular sweep and deep underside shade
    F.arc(d, cx, 36, 15.5, (228, 248, 242), 2.0, math.pi * 1.12, math.pi * 1.50)
    F.ell(d, cx - 11, 24, 1.9, 3.0, (228, 248, 242))
    F.poly(d, [(cx - 16, 40), (cx + 16, 40), (cx + 19, 43), (cx - 19, 43)], rgba(C["deep"], 105), outline=None)
    # shell plates and rim
    F.arc(d, cx, 36, 18, C["deep"], 1.4, 0.2, math.pi - 0.2)
    F.arc(d, cx, 36, 18, C["light"], 0.8, 0.3, math.pi - 0.8)
    F.poly(d, [(cx - 21, 42), (cx + 21, 42), (cx + 18, 49), (cx - 18, 49)], C["rim"], outline=C["deep"], ow=1.6)
    for k in range(5):
        rx = cx - 14 + k * 7
        F.ell(d, rx, 46, 1.3, 1.3, C["deep"])
        F.ell(d, rx - 0.3, 45.5, 0.5, 0.5, C["light"])
    # barnacles and kelp
    for bx, by, br in ((cx - 14, 26, 2.2), (cx + 13, 32, 2.0), (cx - 8, 38, 1.6), (cx + 6, 22, 1.8)):
        F.ell(d, bx, by, br, br, C["barn"], outline=C["deep"], ow=0.7)
    for k, kv in enumerate((-13, -6, 8, 14)):
        F.line(d, [(cx + kv, 47), (cx + kv + (1 if k % 2 else -1), 55 - abs(sway) * 1.5)], C["kelp"], 1.8)

    # front face: glowing visor slit and core
    F.ell(d, cx, 33, 9.5, 6.5, C["deep"], outline=C["deep"], ow=1.2)
    F.ell(F.fd, cx, 33, 10.5, 7.5, rgba(C["glow"], 130))
    F.poly(d, [(cx - 7, 32), (cx + 7, 32), (cx + 5, 36), (cx - 5, 36)], C["glow"], outline=C["deep"], ow=1.0)
    F.ell(d, cx, 34, 2.0 + p["glow"] * 1.2, 2.0 + p["glow"] * 1.2, (238, 252, 255))
    # shell crack lit by the core
    crack = [(cx - 2, 18), (cx - 5, 24), (cx - 1, 27)]
    F.line(d, crack, C["deep"], 1.4)
    F.line(F.fd, crack, rgba(C["glow"], 170), 1.0)
    # crest ridges
    for k in range(3):
        F.line(d, [(cx - 6 + k * 6, 14), (cx - 9 + k * 6, 8)], C["rim"], 2.4, outline=C["deep"], ow=0.9)

    F.transform(cx, 56, 0.0, p["bob"], p["sx"], p["sy"], p["lean"])
    # Stage 45: fit inside the 64 px frame on every pose (no clipped claws)
    F.shrink(0.84, 32.0, 34.0)

    if p["ring_a"] > 0.0:
        rr = 9.0 + p["ring"] * 17.0
        F.arc(F.fx, cx, 36, rr, rgba(C["glow"], int(200 * p["ring_a"])), 1.8, math.pi * 0.08, math.pi * 0.92)
    if anim == "move":
        for k in range(2):
            F.arc(F.fx, cx - 16 - k * 4, 56, 3 + k, rgba(C["glow"], 110), 1.0, 0.4, 2.4)

    F.flash(p["flash"])
    F.fade(p["alpha"])
    return F.finish(name, line=(6, 16, 28), ow=1.0)


# ------------------------------------------------------------------ run
def main():
    os.makedirs(OUT, exist_ok=True)
    count = 0
    # Drowned Bell and Veil Magister: 3 phases x the wd animation table
    for anim, n in WD_FR.items():
        for i in range(n):
            p = wd_pose(anim, i, n)
            for mood in ("m1", "m2", "m3"):
                count += 1
                draw_drowned_bell("db_%s_%s_%d.png" % (mood, anim, i), mood, anim, i, n, p)
                draw_veil_magister("vw_%s_%s_%d.png" % (mood, anim, i), mood, anim, i, n, p)
    # Sentinels: the brute animation table
    for anim, n in BRUTE_FR.items():
        for i in range(n):
            p = short_pose(anim, i, n)
            count += 1
            draw_bramble("bs_%s_%d.png" % (anim, i), anim, i, n, p)
            draw_tidebound("ts_%s_%d.png" % (anim, i), anim, i, n, p)
    print("wrote %d boss frames to %s" % (count, OUT))


if __name__ == "__main__":
    main()
