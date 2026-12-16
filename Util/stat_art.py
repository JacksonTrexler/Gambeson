#!/usr/bin/env python3
"""Stat, buff and debuff icons (w66): the AI-drawn set at 32, 16 and 8 px, written by `icon.py stats`.

Each glyph is drawn at each size, not scaled down from one picture: 32 and 16 rasterise the glyph's shapes (given in a
32-unit space) on their own grid and are shaded per material (light on the top surfaces, shadow on the lower and outer
edges, no outline: docs/sprite-components.md section 2); 8 is hand-placed pixels (ASCII) drawn to read alone. A
modifier is drawn on the full canvas in its corner, so composing is a paste (icon.py compose(), StatIcons.gd):
its pixels over the base, its 4-neighbours cleared to a 1 px gap.

Real art replaces a file at the same path; this module only writes the set it was asked to.
"""
import colorsys, json, math, os

from PIL import Image, ImageDraw

SIZES = (32, 16, 8)
DIR = "Icons/Stats"
JSON = DIR + "/stat-icons.json"
TONES = ("deep", "shadow", "base", "light")


def ramp(h, s, v, step=0.08, sat_step=0.0):
    """Four tones dark to light around base value v (tone 2): shadows lean cool, lights warm (spec section 4)."""
    out = []
    for i in range(4):
        d = i - 2
        to = (240 if d < 0 else 50) / 360.0  # shadows lean toward blue, lights toward warm yellow
        diff = (to - h + 0.5) % 1.0 - 0.5
        hh = (h + math.copysign(min(abs(diff), (4 if d < 0 else 3) * abs(d) / 360.0), diff)) % 1.0
        r, g, b = colorsys.hsv_to_rgb(hh, max(0.0, min(1.0, s - sat_step * d)), max(0.0, min(1.0, v + step * d)))
        out.append("#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255)))
    return out


# Material ramps, dark to light (deep, shadow, base, light). V steps .08, a ramp spans .24.
RAMPS = {
    "blood": ramp(0.985, 0.74, 0.56),       # the health heart: deep red
    "bone": ramp(0.10, 0.10, 0.78),         # a neutral plus, pages, sclera
    "mana": ramp(0.635, 0.74, 0.58),        # deep blue
    "leather": ramp(0.075, 0.55, 0.50),
    "skin": ramp(0.07, 0.38, 0.70),
    "indigo": ramp(0.70, 0.45, 0.50),       # a book's cover
    "frost": ramp(0.60, 0.16, 0.86, step=0.06),  # white with a blue tint
    "violet": ramp(0.78, 0.50, 0.62),
    "amber": ramp(0.08, 0.72, 0.84, step=0.06),
    "owl": ramp(0.08, 0.30, 0.54),
    "iris": ramp(0.53, 0.60, 0.62),
    "ink": ["#000000", "#16161c", "#24242c", "#34343e"],  # pupils and slits (black only there)
    "flesh": ramp(0.98, 0.52, 0.66),        # the anatomical heart: paler, pinker than blood
    "vein": ramp(0.62, 0.45, 0.58),
    "apple": ramp(0.01, 0.70, 0.72),
    "stem": ramp(0.08, 0.50, 0.38),
    "moss": ramp(0.24, 0.50, 0.52),
    "sun": ramp(0.13, 0.66, 0.86, step=0.06),
    "rose": ramp(0.93, 0.38, 0.70),
    "plum": ramp(0.86, 0.36, 0.46),
    "teal": ramp(0.47, 0.40, 0.66),
    "up": ramp(0.33, 0.72, 0.80, step=0.07),    # a raise: green
    "down": ramp(0.00, 0.74, 0.84, step=0.07),  # a lowering: red
}


class Glyph:
    """One icon at one size: layers of (material, tone or None for auto-shading, mask), later on top."""

    def __init__(self, n):
        self.n, self.k, self.layers = n, n / 32.0, []

    def _mask(self):
        m = Image.new("L", (self.n, self.n), 0)
        return m, ImageDraw.Draw(m)

    def _add(self, mat, tone, m):
        self.layers.append((mat, tone, m))
        return self

    def _s(self, pts):
        return [(x * self.k, y * self.k) for x, y in pts]

    def poly(self, mat, pts, tone=None):
        m, d = self._mask()
        d.polygon(self._s(pts), fill=255)
        return self._add(mat, tone, m)

    def ellipse(self, mat, box, tone=None):
        m, d = self._mask()
        x0, y0, x1, y1 = box
        d.ellipse([x0 * self.k, y0 * self.k, x1 * self.k - 1, y1 * self.k - 1], fill=255)
        return self._add(mat, tone, m)

    def rect(self, mat, box, tone=None):
        """box in 32-units, end-exclusive: rect('x', (24, 20, 28, 32)) is 4 x 12 at 32 and 2 x 6 at 16."""
        m, d = self._mask()
        x0, y0, x1, y1 = (round(v * self.k) for v in box)
        if x1 > x0 and y1 > y0:
            d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=255)
        return self._add(mat, tone, m)

    def line(self, mat, pts, width, tone=None):
        m, d = self._mask()
        w = max(1, round(width * self.k))
        sp = self._s(pts)
        d.line(sp, fill=255, width=w, joint="curve")
        if w > 2:
            for x, y in sp:
                d.ellipse([x - w / 2, y - w / 2, x + w / 2 - 1, y + w / 2 - 1], fill=255)
        return self._add(mat, tone, m)

    def arc(self, mat, box, start, end, width, tone=None):
        m, d = self._mask()
        x0, y0, x1, y1 = box
        d.arc([x0 * self.k, y0 * self.k, x1 * self.k - 1, y1 * self.k - 1], start, end, fill=255, width=max(1, round(width * self.k)))
        return self._add(mat, tone, m)

    def erase(self, shape, *a):
        """Clears what a shape covers (shape: 'poly', 'ellipse', 'rect', 'line')."""
        getattr(self, shape)(None, *a)
        return self

    def ascii(self, rows, key):
        """Hand-placed pixels: key maps a character to (material, tone); '.' is clear, ' ' leaves what is under it."""
        for ch, (mat, tone) in key.items():
            m, d = self._mask()
            hit = False
            for y, row in enumerate(rows):
                for x, c in enumerate(row):
                    if c == ch:
                        d.point((x, y), fill=255)
                        hit = True
            if hit:
                self._add(mat, tone, m)
        m, d = self._mask()
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c == ".":
                    d.point((x, y), fill=255)
        return self._add(None, None, m)

    def render(self):
        """An RGBA image: each pixel the top layer's material, its tone given or worked out from the material's shape."""
        n = self.n
        cell = [[None] * n for _ in range(n)]  # (mat, tone) or None
        for mat, tone, m in self.layers:
            px = m.load()
            for y in range(n):
                for x in range(n):
                    if px[x, y]:
                        cell[y][x] = None if mat is None else (mat, tone)
        out = lambda x, y: not (0 <= x < n and 0 <= y < n) or cell[y][x] is None
        band = 2 if n >= 32 else 1  # how deep the lower shadow and top light reach
        img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        p = img.load()
        for y in range(n):
            for x in range(n):
                c = cell[y][x]
                if c is None:
                    continue
                mat, tone = c
                if tone is None:
                    below = any(out(x, y + i) for i in range(1, band + 1))
                    side = out(x - 1, y) or out(x + 1, y)
                    above = any(out(x, y - i) for i in range(1, band + 1))
                    if n >= 32 and out(x, y + 1) and side:
                        tone = "deep"
                    elif below or side:
                        tone = "shadow"
                    elif above:
                        tone = "light"
                    else:
                        tone = "base"
                h = RAMPS[mat][TONES.index(tone)].lstrip("#")
                p[x, y] = tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
        return img


def star_pts(cx, cy, outer, inner, points=5, rot=-90.0):
    pts = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = math.radians(rot + 180.0 * i / points)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def lozenge(cx, cy, rx, ry, p=0.85, steps=48):
    """A curved-edge diamond: |x/rx|^p + |y/ry|^p = 1; p < 1 bows its sides in, between a card suit's diamond and a sparkle."""
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        c, s = math.cos(t), math.sin(t)
        pts.append((cx + rx * math.copysign(abs(c) ** (2 / p), c), cy + ry * math.copysign(abs(s) ** (2 / p), s)))
    return pts


# --- 8 px: hand-placed. Lower case is the material's base tone, upper case its light, a digit its shadow (see K8).

def k8(**mats):
    """A key for the 8 px drawings: k8(r='blood') makes r base, R light, and '1' shadow of the first named, '2' of the second..."""
    key = {}
    for i, (ch, mat) in enumerate(mats.items()):
        key[ch] = (mat, "base")
        key[ch.upper()] = (mat, "light")
        key[str(i + 1)] = (mat, "shadow")
        key["*0"[i] if i < 2 else "@"] = (mat, "deep")
    return key


EIGHT = {
    "health": (["        ",
                " rr rr  ",
                "rrrWrrr ",
                "rrWWW11 ",
                " 1rW11  ",
                "  111   ",
                "   1    ",
                "        "], k8(r="blood", w="bone")),
    "mana": (["   b    ",
              "  bBb   ",
              "bbbBbbb ",
              " bbbbb  ",
              "  bbb   ",
              " 1b b1  ",
              " 1   1  ",
              "        "], k8(b="mana")),
    "speed": (["  lll   ",
               "  LLL   ",
               "  lll   ",
               "  ll1   ",
               "  llll  ",
               "  1llll ",
               "  ***** ",
               "        "], k8(l="leather")),
    "strength": (["    ss  ",
                  "    sS  ",
                  " SS  s  ",
                  "sSSs s  ",
                  "ssss1s  ",
                  "111111  ",
                  "        ",
                  "        "], k8(s="skin")),
    "intelligence": (["        ",
                      "ww   ww ",
                      "WWWiWWW ",
                      "w1wiw1w ",
                      "wwwiwww ",
                      "iii1iii ",
                      "        ",
                      "        "], k8(w="bone", i="indigo")),
    "intelligence-star": (["     f  ",
                           "    fFf ",
                           "  f  f  ",
                           "  f     ",
                           "ffFff   ",
                           "  f     ",
                           "  1     ",
                           "        "], k8(f="frost")),
    "intelligence-diamonds": (["     a  ",
                               "  v aAa ",
                               "  v  a  ",
                               " vVv    ",
                               "vvVvv   ",
                               " v1v    ",
                               "  1     ",
                               "  1     "], k8(v="violet", a="amber")),
    "wisdom": (["o    o  ",
                "oo  oo  ",
                "oAoAoo  ",
                "o*o*oo  ",
                "OoyoOo  ",
                "1oooo1  ",
                " 1111   ",
                "        "], {**k8(o="owl", a="amber"), "y": ("amber", "shadow"), "*": ("ink", "deep")}),
    "wisdom-eye": (["        ",
                    "  www   ",
                    " wiiiw  ",
                    "wwi*iww ",
                    " 1iii1  ",
                    "  111   ",
                    "        ",
                    "        "], {**k8(w="bone", i="iris"), "*": ("ink", "deep")}),
    "constitution": ([" v  2   ",
                      " v 22   ",
                      " ffff2  ",
                      "fFFfff  ",
                      "fFfff1  ",
                      "ffff1   ",
                      " 111    ",
                      "  1     "], k8(f="flesh", v="vein")),
    "constitution-apple": (["   s    ",
                            "   sgg  ",
                            " aa aa  ",
                            "aAaaaaa ",
                            "aAaaaa1 ",
                            "aaaaa11 ",
                            " 11111  ",
                            "        "], {**k8(a="apple", s="stem"), "g": ("moss", "base")}),
    "charisma": ([" pp     ",
                  " ppp    ",
                  " pp  rr ",
                  "pppp rrr",
                  "ppp  rr ",
                  "pp rrrr ",
                  "p rrrrrr",
                  "  rrrrrr"], k8(p="plum", r="rose")),
    "charisma-smiley": ([" yyyyy  ",
                         "yYYYYyy ",
                         "yY*y*yy ",
                         "yyyyyyy ",
                         "y*yyy*y ",
                         "1y***y1 ",
                         " 11111  ",
                         "        "], {**k8(y="sun"), "*": ("ink", "shadow")}),
    "dexterity": (["      t ",
                   "     tT ",
                   "    tTt ",
                   "   tTt  ",
                   "  tTt   ",
                   " t11    ",
                   " *      ",
                   "*       "], {**k8(t="teal"), "*": ("stem", "shadow")}),
}

# 16 px drawings that rasterising the shapes doesn't make read (the owl's eyes, the small marks).
SIXTEEN = {
    "wisdom": (["  o          o  ",
                "  oo        oo  ",
                "  oooOOOOOOooo  ",
                "  oOOOOooOOOOo  ",
                "  OaaaOooOaaaO  ",
                "  Oa*aOooOa*aO  ",
                "  OaaaO11OaaaO  ",
                "  oOOOOyyOOOOo  ",
                "  1ooooyyoooo1  ",
                "  1oooooooooo1  ",
                "  1o1o1o1o1oo1  ",
                "  1oooooooooo1  ",
                "   1o1o1o1o11   ",
                "   1oooooooo1   ",
                "    11111111    ",
                "                "], {**k8(o="owl", a="amber"), "y": ("amber", "shadow"), "*": ("ink", "deep")}),
}
SIXTEEN_MODS = {
    "regen": (["                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "           ggg  ",
               "          g   g ",
               "         g  g  g",
               "         g ggg g",
               "         g  g  g",
               "          g   g ",
               "           ggg  "], {"g": ("up", "light")}),
    "decay": (["                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "                ",
               "           rrr  ",
               "          r   r ",
               "         r     r",
               "         r rrr r",
               "         r     r",
               "          r   r ",
               "           rrr  "], {"r": ("down", "base")}),
    "down": (["            rr  ",
              "            rr  ",
              "            rr  ",
              "          rrrrrr",
              "           rrrr ",
              "            rr  "] + [" " * 16] * 10, {"r": ("down", "base")}),
    "up": (["            gg  ",
            "           gggg ",
            "          gggggg",
            "            gg  ",
            "            gg  ",
            "            gg  "] + [" " * 16] * 10, {"g": ("up", "light")}),
}

# Modifiers at 8: a 3 x 3 or 4 x 4 mark in its corner.
EIGHT_MODS = {
    "plus": (["        ",
              "        ",
              "        ",
              "        ",
              "        ",
              "      g ",
              "     ggg",
              "      g "], {"g": ("up", "light")}),
    "regen": (["        ",
               "        ",
               "        ",
               "        ",
               "     ggg",
               "    g  g",
               "    g  g",
               "     gg "], {"g": ("up", "light")}),
    "minus": (["        ",
               "        ",
               "        ",
               "        ",
               "        ",
               "        ",
               "     rrr",
               "        "], {"r": ("down", "base")}),
    "decay": (["        ",
               "        ",
               "        ",
               "        ",
               "     rrr",
               "    r  r",
               "    r  r",
               "     rr "], {"r": ("down", "base")}),
    "down": (["     rrr",
              "      r ",
              "        ",
              "        ",
              "        ",
              "        ",
              "        ",
              "        "], {"r": ("down", "base")}),
    "up": (["      g ",
            "     ggg",
            "        ",
            "        ",
            "        ",
            "        ",
            "        ",
            "        "], {"g": ("up", "light")}),
}


# --- 32 and 16: shapes in 32-units, shaded per material.

def heart(g, mat, cx=16, top=5, w=13, tip=28):
    """A Valentine heart: two lobes and a point."""
    r = w / 2
    g.ellipse(mat, (cx - w, top, cx, top + w))
    g.ellipse(mat, (cx, top, cx + w, top + w))
    g.poly(mat, [(cx - w + 0.4, top + r + 1.5), (cx + w - 0.4, top + r + 1.5), (cx, tip)])


def draw_health(g):
    heart(g, "blood")
    g.rect("bone", (14, 9, 18, 21))
    g.rect("bone", (10, 13, 22, 17))
    g.rect("bone", (14, 9, 18, 11), "light")
    g.rect("bone", (10, 13, 14, 14), "light")
    g.rect("bone", (18, 13, 22, 14), "light")


def draw_mana(g):
    g.poly("mana", star_pts(16, 17.5, 15, 6.2))
    g.poly("mana", star_pts(16, 17.5, 5, 2.5), "light")


def draw_speed(g):
    g.rect("leather", (9, 3, 20, 22))
    g.poly("leather", [(9, 17), (19, 15), (25, 18), (29, 22), (29, 26), (9, 26)])
    g.rect("leather", (8, 3, 21, 6), "light")
    g.rect("leather", (8, 6, 21, 7), "shadow")
    g.line("leather", [(19, 15), (16, 19)], 1, "shadow")
    g.rect("stem", (8, 26, 30, 29), "shadow")
    g.rect("stem", (8, 28, 30, 29), "deep")


def draw_strength(g):
    g.ellipse("skin", (1, 17, 10, 31))  # the shoulder
    g.line("skin", [(5, 24), (21, 24)], 8)  # upper arm
    g.ellipse("skin", (6, 13, 19, 24))  # the biceps
    g.line("skin", [(22, 25), (22, 12)], 6)  # forearm
    g.ellipse("skin", (16, 2, 29, 13))  # fist
    g.line("skin", [(18, 9), (27, 9)], 1, "shadow")  # knuckles
    g.line("skin", [(19, 15), (17, 22)], 1, "deep")  # the crook of the elbow
    g.ellipse("skin", (9, 15, 15, 18), "light")


def draw_intelligence(g):
    g.poly("indigo", [(1, 10), (16, 13), (31, 10), (31, 27), (16, 30), (1, 27)])
    g.poly("bone", [(3, 7), (15, 10), (15, 26), (3, 23)])
    g.poly("bone", [(17, 10), (29, 7), (29, 23), (17, 26)])
    for y in (13, 16, 19):
        g.line("bone", [(5, y - 1), (13, y + 1)], 1, "shadow")
        g.line("bone", [(19, y + 1), (27, y - 1)], 1, "shadow")
    g.rect("indigo", (15, 10, 17, 27), "deep")


def draw_intelligence_star(g):
    g.poly("frost", star_pts(13, 19, 13, 2.6, 4))
    g.poly("frost", star_pts(25, 7, 6, 1.6, 4))
    g.poly("frost", star_pts(13, 19, 4, 1.5, 4), "light")


def draw_intelligence_diamonds(g):
    g.poly("violet", lozenge(12, 19, 9.5, 12.5))
    g.poly("violet", lozenge(12, 16, 3, 4), "light")
    g.poly("amber", lozenge(24, 9, 6, 8))
    g.poly("amber", lozenge(24, 7, 2, 2.5), "light")


def draw_wisdom(g):
    g.ellipse("owl", (5, 7, 27, 31))
    g.poly("owl", [(5, 2), (12, 9), (5, 13)])
    g.poly("owl", [(27, 2), (20, 9), (27, 13)])
    g.ellipse("owl", (6, 8, 16, 18), "light")
    g.ellipse("owl", (16, 8, 26, 18), "light")
    g.ellipse("amber", (8, 10, 15, 17))
    g.ellipse("amber", (17, 10, 24, 17))
    g.ellipse("ink", (10, 12, 13, 15), "deep")
    g.ellipse("ink", (19, 12, 22, 15), "deep")
    g.poly("amber", [(14.5, 17), (17.5, 17), (16, 21)], "shadow")
    for y in (22, 25):
        g.line("owl", [(11, y), (13, y + 1), (15, y), (17, y + 1), (19, y), (21, y + 1)], 1, "shadow")


def draw_wisdom_eye(g):
    g.poly("bone", [(1, 16)] + [(16 + 15 * math.cos(math.radians(a)), 16 - 9 * math.sin(math.radians(a))) for a in range(170, 9, -10)]
           + [(31, 16)] + [(16 + 15 * math.cos(math.radians(a)), 16 + 9 * math.sin(math.radians(a))) for a in range(10, 171, 10)])
    g.ellipse("iris", (9, 9, 23, 23))
    g.ellipse("ink", (13, 13, 19, 19), "deep")
    g.ellipse("bone", (18, 11, 21, 14), "light")
    g.line("ink", [(1, 16)] + [(16 + 15 * math.cos(math.radians(a)), 16 - 9 * math.sin(math.radians(a))) for a in range(170, 9, -10)] + [(31, 16)], 1, "light")


def draw_constitution(g):
    g.line("vein", [(9, 12), (8, 2)], 4)
    g.line("flesh", [(14, 13), (14, 4), (19, 2), (23, 5)], 5)
    g.line("vein", [(21, 14), (29, 9)], 4)
    g.ellipse("flesh", (4, 9, 22, 27))
    g.ellipse("flesh", (13, 10, 27, 24))
    g.poly("flesh", [(6, 22), (24, 18), (18, 31)])
    g.line("flesh", [(17, 12), (13, 20), (15, 28)], 1, "deep")
    g.ellipse("flesh", (7, 12, 12, 17), "light")


def draw_constitution_apple(g):
    g.ellipse("apple", (3, 9, 19, 29))
    g.ellipse("apple", (13, 9, 29, 29))
    g.ellipse("apple", (6, 13, 26, 31))
    g.erase("ellipse", (13, 8, 19, 12))
    g.ellipse("apple", (6, 13, 11, 19), "light")
    g.line("stem", [(16, 13), (17, 3)], 2, "base")
    g.ellipse("moss", (19, 3, 28, 8))


def draw_charisma(g):
    g.ellipse("plum", (5, 2, 16, 13))
    g.poly("plum", [(15, 7), (18, 9), (15, 10)])
    g.line("plum", [(9, 12), (9, 16)], 4)
    g.ellipse("plum", (1, 15, 19, 33))
    g.ellipse("rose", (14, 8, 25, 19))
    g.poly("rose", [(24, 13), (27, 15), (24, 16)])
    g.line("rose", [(18, 18), (18, 22)], 4)
    g.ellipse("rose", (9, 21, 29, 39))
    g.rect("rose", (9, 30, 29, 32))


def draw_charisma_smiley(g):
    g.ellipse("sun", (3, 3, 29, 29))
    g.rect("ink", (10, 10, 12, 14), "shadow")
    g.rect("ink", (20, 10, 22, 14), "shadow")
    g.arc("ink", (8, 9, 24, 24), 20, 160, 2, "shadow")


def draw_dexterity(g):
    g.poly("teal", [(28, 3), (21, 6), (11, 15), (6, 24), (9, 25), (18, 20), (26, 11)])
    g.erase("poly", [(12, 21), (16, 21), (12, 24)])
    g.erase("poly", [(22, 15), (26, 14), (22, 18)])
    g.line("teal", [(27, 4), (14, 17), (8, 23)], 1, "light")
    g.line("stem", [(8, 23), (3, 29)], 1.5, "shadow")


DRAW = {
    "health": draw_health, "mana": draw_mana, "speed": draw_speed, "strength": draw_strength,
    "intelligence": draw_intelligence, "intelligence-star": draw_intelligence_star,
    "intelligence-diamonds": draw_intelligence_diamonds, "wisdom": draw_wisdom, "wisdom-eye": draw_wisdom_eye,
    "constitution": draw_constitution, "constitution-apple": draw_constitution_apple, "charisma": draw_charisma,
    "charisma-smiley": draw_charisma_smiley, "dexterity": draw_dexterity,
}


def mod_plus(g, mat="up"):
    g.rect(mat, (24, 20, 28, 32))
    g.rect(mat, (20, 24, 32, 28))


def mod_minus(g):
    g.rect("down", (20, 24, 32, 28))


def mod_ring(g, mat, inner):
    """A circling arrow (clockwise, its head at the upper left) around a mark."""
    g.arc(mat, (18, 18, 32, 32), 300, 235, 2)
    a = math.radians(235)
    cx, cy = 25 + 6.5 * math.cos(a), 25 + 6.5 * math.sin(a)
    t, nx, ny = (-math.sin(a), math.cos(a)), math.cos(a), math.sin(a)
    g.poly(mat, [(cx + 4 * t[0], cy + 4 * t[1]), (cx + 3 * nx, cy + 3 * ny), (cx - 3 * nx, cy - 3 * ny)])
    inner(g)


def mod_regen(g):
    mod_ring(g, "up", lambda g: (g.rect("up", (24, 22, 26, 28)), g.rect("up", (22, 24, 28, 26))))


def mod_decay(g):
    mod_ring(g, "down", lambda g: g.rect("down", (22, 24, 28, 26)))


def mod_down(g):
    g.rect("down", (24, 0, 28, 6))
    g.poly("down", [(19.5, 5.5), (32.5, 5.5), (26, 12)])


def mod_up(g):
    g.rect("up", (24, 6, 28, 12))
    g.poly("up", [(19.5, 6.5), (32.5, 6.5), (26, 0)])


MODS = {"plus": mod_plus, "regen": mod_regen, "minus": mod_minus, "decay": mod_decay, "down": mod_down, "up": mod_up}

# What the JSON says: each stat's default glyph and its alternates, what each glyph and modifier is called on screen
# (" ??" on an AI-made one), the modifiers' corners, the materials each uses, and other names a stat goes by in the rules.
STATS = {
    "health": [], "mana": [], "speed": [], "strength": [], "dexterity": [],
    "intelligence": ["intelligence-star", "intelligence-diamonds"], "wisdom": ["wisdom-eye"],
    "constitution": ["constitution-apple"], "charisma": ["charisma-smiley"],
}
NAMES = {
    "health": "Heart", "mana": "Mana star", "speed": "Boot", "strength": "Flexing arm", "dexterity": "Feather ??",
    "intelligence": "Book", "intelligence-star": "Cross stars", "intelligence-diamonds": "Curved diamonds",
    "wisdom": "Owl", "wisdom-eye": "Eye", "constitution": "Human heart", "constitution-apple": "Apple",
    "charisma": "Silhouettes", "charisma-smiley": "Smiley",
    "plus": "Plus", "regen": "Regen", "minus": "Minus", "down": "Down arrow", "up": "Up arrow ??", "decay": "Decay ??",
}
MEANS = {"plus": "max or raised", "regen": "regenerates", "minus": "lowered", "down": "lowered",
         "up": "raised for now", "decay": "drains each turn"}
CORNER = {"plus": "br", "regen": "br", "minus": "br", "decay": "br", "down": "tr", "up": "tr"}
ALIASES = {"hp": "health", "max_hp": "health", "movement": "speed", "str": "strength", "dex": "dexterity",
           "con": "constitution", "int": "intelligence", "wis": "wisdom", "cha": "charisma"}


def draw(name, size, mod=False):
    g = Glyph(size)
    hand = {8: EIGHT_MODS if mod else EIGHT, 16: SIXTEEN_MODS if mod else SIXTEEN}.get(size, {})
    if name in hand:
        rows, key = hand[name]
        g.ascii([r.replace(" ", ".") for r in rows], key)
    else:
        (MODS if mod else DRAW)[name](g)
    return g.render()


def path(name, size, mod=False):
    return "%s/%s%s-%d-ai.png" % (DIR, "mod-" if mod else "", name, size)


def materials(img):
    """The ramps an image's colours come from."""
    tones = {c: m for m, r in RAMPS.items() for c in r}
    seen = set()
    for r, g, b, a in img.getdata():
        if a:
            seen.add(tones.get("#%02x%02x%02x" % (r, g, b), "?"))
    return sorted(seen)


def write(root, dry=False):
    meta = {"ai": True, "note": "written by `python3 Util/icon.py stats` from Util/stat_art.py; files are <glyph>-<size>-ai.png and mod-<name>-<size>-ai.png",
            "sizes": list(SIZES), "stats": {}, "glyphs": {}, "mods": {}, "aliases": ALIASES, "ramps": RAMPS}
    for stat, alts in STATS.items():
        meta["stats"][stat] = {"default": stat, "alternates": alts}
    for name in DRAW:
        mats = set()
        for n in SIZES:
            img = draw(name, n)
            mats.update(materials(img))
            if not dry:
                img.save(os.path.join(root, path(name, n)))
        meta["glyphs"][name] = {"shown": NAMES[name], "materials": sorted(mats)}
    for name in MODS:
        mats = set()
        for n in SIZES:
            img = draw(name, n, True)
            mats.update(materials(img))
            if not dry:
                img.save(os.path.join(root, path(name, n, True)))
        meta["mods"][name] = {"shown": NAMES[name], "means": MEANS[name], "corner": CORNER[name], "materials": sorted(mats)}
    if not dry:
        with open(os.path.join(root, JSON), "w") as f:
            json.dump(meta, f, indent=1)
            f.write("\n")
    print(("would write" if dry else "wrote"), "%d glyphs and %d modifiers at %s px, %s" % (len(DRAW), len(MODS), "/".join(map(str, SIZES)), JSON))


SHEET = "docs/sprite-ref/stat-icons.png"
EXAMPLES = [("max HP+", "health", ["plus"]), ("HP regen", "health", ["regen"]), ("STR down", "strength", ["down"]),
            ("mana+", "mana", ["plus"]), ("speed down", "speed", ["minus"]), ("HP decay ??", "health", ["decay"]),
            ("WIS up ??", "wisdom", ["up"])]


def sheet(root, compose):
    """docs/sprite-ref/stat-icons.png: every glyph and modifier at 1x and 4x per size, then composed examples, on the HUD's
    dark panel (left) and a light ground (right). compose(name, mods, size) -> RGBA image (icon.py stat_compose)."""
    from PIL import ImageFont
    font = ImageFont.load_default()
    rows = [(NAMES[n], lambda s, n=n: Image.open(os.path.join(root, path(n, s))).convert("RGBA")) for n in DRAW]
    rows += [("mod: " + NAMES[m], lambda s, m=m: Image.open(os.path.join(root, path(m, s, True))).convert("RGBA")) for m in MODS]
    rows += [(label, lambda s, n=n, ms=ms: compose(n, ms, s)) for label, n, ms in EXAMPLES]
    label_w, pad = 120, 6
    col = [label_w]
    for s in SIZES:
        col += [s, s * 4]
    row_h = 32 * 4 + pad
    half = sum(col) + pad * (len(col) + 1)
    out = Image.new("RGBA", (half * 2, row_h * len(rows) + pad), (0, 0, 0, 255))
    d = ImageDraw.Draw(out)
    for side, (bg, ink) in enumerate((((19, 21, 27, 255), (200, 204, 214, 255)), ((216, 208, 188, 255), (40, 36, 30, 255)))):
        x0 = side * half
        d.rectangle([x0, 0, x0 + half - 1, out.height - 1], fill=bg)
        for r, (label, get) in enumerate(rows):
            y = pad + r * row_h
            d.text((x0 + pad, y + row_h // 2 - 6), label, fill=ink, font=font)
            x = x0 + pad + label_w + pad
            for s in SIZES:
                img = get(s)
                out.alpha_composite(img, (x, y + (row_h - pad - s) // 2))
                x += s + pad
                big = img.resize((s * 4, s * 4), Image.NEAREST)
                out.alpha_composite(big, (x, y + (row_h - pad - s * 4) // 2))
                x += s * 4 + pad
    out.save(os.path.join(root, SHEET))
    print("wrote", SHEET)
