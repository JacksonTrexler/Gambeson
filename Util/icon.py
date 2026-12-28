#!/usr/bin/env python3
"""Gambeson placeholder art: plain PNGs standing in until real art replaces the file (same path, any size).

  python3 Util/icon.py skill kick [--text Kk]      # Icons/Skills/kick.png: its mark (Skill.mark()) in pixel letters
  python3 Util/icon.py auto [id ...]               # a coloured glyph (id words, then tags) for each skill still a white initials placeholder
  python3 Util/icon.py skills                      # every skill still missing one
  python3 Util/icon.py activity hold --shape shield --color "#4a7fe0"  # Icons/Skills/<id>.png: a coloured activity (basic command) shape
  python3 Util/icon.py star starpower --color "#26b89a" [--behind "#f2c93b"]  # Icons/Skills/<id>.png: a coloured five-point star, a disc behind it
  python3 Util/icon.py tile sand --color "#d8c48a" [--text Sa]   # Tiles/sand.png: 32x32 ground, flat colour (#rrggbbaa: translucent, no label)
  python3 Util/icon.py unit Blinthe --color "#b07acc" [--text B]  # Units/Blinthe.png: a 20x25 figure
  python3 Util/icon.py item dagger                # Icons/Items/dagger.png: 32x32 drawn off Items/dagger.tres (slot, weapon's damage tag, trim)
  python3 Util/icon.py items                       # every item still missing one
  python3 Util/icon.py scenario [id]               # Icons/Scenarios/<id>.png (a coloured square, its initials), wired onto Scenarios/<id>.tres icon
  python3 Util/icon.py check                       # fails an item without an icon (skill.py check runs it too)
  python3 Util/icon.py glyph study --shape magnifier  # Icons/UI/study.png: a small drawn mark the HUD shows by the cursor
  python3 Util/icon.py effect suspicion --shape eye [--text Su]  # Icons/Effects/suspicion.png: a status's icon on a unit card
  python3 Util/icon.py font                        # (re)writes Scripts/Builders/PixelFont.gd, this FONT for the icon editor's placeholder (check fails when it is stale)
  python3 Util/icon.py stats                       # (re)draws Icons/Stats/ (stat glyphs, modifiers at 32/16/8: Util/stat_art.py) and docs/sprite-ref/stat-icons.png
  python3 Util/icon.py stat health --mod plus --size 16 [--out f.png]  # a composed stat icon (max HP+), as StatIcons.icon() makes it

Skill and effect icons are white on clear, so the skills screen tints them by state (learned, open, a stub); draw real
ones the same way, or in colour where tinting doesn't matter. Godot imports a new PNG on the next
`godot --headless --path . --import` (the tools run it); commit the .png.import beside it. Plain python3.
"""
import argparse, json, os, re, struct, sys, zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKILL_ICONS = "Icons/Skills"

# 5x7 pixel letters, one string of rows each ('#' set)
FONT = {
    "A": ".###. #...# #...# ##### #...# #...# #...#", "B": "####. #...# #...# ####. #...# #...# ####.",
    "C": ".###. #...# #.... #.... #.... #...# .###.", "D": "####. #...# #...# #...# #...# #...# ####.",
    "E": "##### #.... #.... ####. #.... #.... #####", "F": "##### #.... #.... ####. #.... #.... #....",
    "G": ".###. #...# #.... #.### #...# #...# .####", "H": "#...# #...# #...# ##### #...# #...# #...#",
    "I": ".###. ..#.. ..#.. ..#.. ..#.. ..#.. .###.", "J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
    "K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#", "L": "#.... #.... #.... #.... #.... #.... #####",
    "M": "#...# ##.## #.#.# #.#.# #...# #...# #...#", "N": "#...# #...# ##..# #.#.# #..## #...# #...#",
    "O": ".###. #...# #...# #...# #...# #...# .###.", "P": "####. #...# #...# ####. #.... #.... #....",
    "Q": ".###. #...# #...# #...# #.#.# #..#. .##.#", "R": "####. #...# #...# ####. #.#.. #..#. #...#",
    "S": ".#### #.... #.... .###. ....# ....# ####.", "T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
    "U": "#...# #...# #...# #...# #...# #...# .###.", "V": "#...# #...# #...# #...# #...# .#.#. ..#..",
    "W": "#...# #...# #...# #.#.# #.#.# #.#.# .#.#.", "X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
    "Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..", "Z": "##### ....# ...#. ..#.. .#... #.... #####",
    "a": "..... ..... .###. ....# .#### #...# .####", "b": "#.... #.... #.##. ##..# #...# #...# ####.",
    "c": "..... ..... .###. #.... #.... #...# .###.", "d": "....# ....# .##.# #..## #...# #...# .####",
    "e": "..... ..... .###. #...# ##### #.... .###.", "f": "..##. .#..# .#... ###.. .#... .#... .#...",
    "g": "..... .#### #...# #...# .#### ....# .###.", "h": "#.... #.... #.##. ##..# #...# #...# #...#",
    "i": "..#.. ..... .##.. ..#.. ..#.. ..#.. .###.", "j": "...#. ..... ..##. ...#. ...#. #..#. .##..",
    "k": "#.... #.... #..#. #.#.. ##... #.#.. #..#.", "l": ".##.. ..#.. ..#.. ..#.. ..#.. ..#.. .###.",
    "m": "..... ..... ##.#. #.#.# #.#.# #...# #...#", "n": "..... ..... #.##. ##..# #...# #...# #...#",
    "o": "..... ..... .###. #...# #...# #...# .###.", "p": "..... ..... ####. #...# ####. #.... #....",
    "q": "..... ..... .##.# #..## .#### ....# ....#", "r": "..... ..... #.##. ##..# #.... #.... #....",
    "s": "..... ..... .###. #.... .###. ....# ####.", "t": ".#... .#... ###.. .#... .#... .#..# ..##.",
    "u": "..... ..... #...# #...# #...# #..## .##.#", "v": "..... ..... #...# #...# #...# .#.#. ..#..",
    "w": "..... ..... #...# #...# #.#.# #.#.# .#.#.", "x": "..... ..... #...# .#.#. ..#.. .#.#. #...#",
    "y": "..... ..... #...# #...# .#### ....# .###.", "z": "..... ..... ##### ...#. ..#.. .#... #####",
    "0": ".###. #...# #..## #.#.# ##..# #...# .###.", "1": "..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.",
    "2": ".###. #...# ....# ...#. ..#.. .#... #####", "3": "##### ...#. ..#.. ...#. ....# #...# .###.",
    "4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.", "5": "##### #.... ####. ....# ....# #...# .###.",
    "6": "..##. .#... #.... ####. #...# #...# .###.", "7": "##### ....# ...#. ..#.. .#... .#... .#...",
    "8": ".###. #...# #...# .###. #...# #...# .###.", "9": ".###. #...# #...# .#### ....# ...#. .##..",
    "+": "..... ..#.. ..#.. ##### ..#.. ..#.. .....", "!": "..#.. ..#.. ..#.. ..#.. ..#.. ..... ..#..",
    "?": ".###. #...# ....# ...#. ..#.. ..... ..#..", "-": "..... ..... ..... ##### ..... ..... .....",
    ".": "..... ..... ..... ..... ..... .##.. .##..", "'": "..#.. ..#.. .#... ..... ..... ..... .....",
    "&": ".##.. #..#. #.#.. .#... #.#.# #..#. .##.#", "/": "....# ....# ...#. ..#.. .#... #.... #....",
    " ": ". . . . . . .",
    "ρ": "..... .###. #...# #...# #...# ####. #....", "σ": "..... ..... .#### #..#. #...# #...# .###.",
    "λ": "#.... .#... ..#.. .#.#. #...# #...# #...#", "↑": "..#.. .###. #.#.# ..#.. ..#.. ..#.. ..#..",
    "↓": "..#.. ..#.. ..#.. ..#.. #.#.# .###. ..#..",
}


def die(msg):
    sys.exit("icon.py: " + msg)


def png(w, h, px):  # px: rows of (r, g, b, a) tuples
    raw = b"".join(b"\0" + bytes(c for p in row for c in p) for row in px)
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")


def colour(hexs):
    m = re.fullmatch(r"#?([0-9a-fA-F]{6})([0-9a-fA-F]{2})?", hexs or "") or die('a colour is "#rrggbb" (or "#rrggbbaa" for a translucent one), not %r' % hexs)
    v = m.group(1)
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (int(m.group(2), 16) if m.group(2) else 255,)


def letters(px, text, scale, ink, outline=None, cy=None):
    """Draws text centred on px (a grid of pixels), scale pixels a font dot, with a 1px outline."""
    h, w = len(px), len(px[0])
    glyphs = [FONT.get(ch, FONT["?"]).split(" ") for ch in text]
    tw = sum(5 * scale for _ in glyphs) + scale * (len(glyphs) - 1)
    x0, y0 = (w - tw) // 2, (h - 7 * scale) // 2 if cy is None else cy - 7 * scale // 2
    dots = set()
    for k, g in enumerate(glyphs):
        gx = x0 + k * 6 * scale
        for r, row in enumerate(g):
            for c, ch in enumerate(row):
                if ch == "#":
                    dots.update((gx + c * scale + i, y0 + r * scale + j) for i in range(scale) for j in range(scale))
    if outline:
        for x, y in dots:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in dots and 0 <= x + dx < w and 0 <= y + dy < h:
                    px[y + dy][x + dx] = outline
    for x, y in dots:
        if 0 <= x < w and 0 <= y < h:
            px[y][x] = ink


def blank(w, h, fill=(0, 0, 0, 0)):
    return [[fill] * w for _ in range(h)]


def save(path, w, h, px, dry=False):
    if dry:
        print("would write", path)
        return
    os.makedirs(os.path.dirname(os.path.join(ROOT, path)), exist_ok=True)
    with open(os.path.join(ROOT, path), "wb") as f:
        f.write(png(w, h, px))
    print("wrote", path)


# --- skills

def skill_mark(sid):
    """Skill.mark() read off the .tres: its glyph, else the initials of its first two words, else its first two letters."""
    p = os.path.join(ROOT, "Skills/%s.tres" % sid)
    os.path.exists(p) or die("no Skills/%s.tres" % sid)
    text = open(p, encoding="utf-8").read()
    text = text[text.find("\n[resource]"):]  # the skill's own glyph and name, not an effect's (Dazzled)
    g = re.search(r'^glyph = "(.*)"$', text, re.M)
    if g and g.group(1):
        return g.group(1)
    n = re.search(r'^name = "(.*)"$', text, re.M)
    name = n.group(1) if n else sid
    words = name.split()
    return words[0][:1] + words[1][:1] if len(words) > 1 else name[:2]


def skill_icon(sid, text=None, dry=False):
    text = text or skill_mark(sid)
    px = blank(32, 32)
    letters(px, text[:2], 3 if len(text) == 1 else 2, (255, 255, 255, 255), (0, 0, 0, 150))
    save("%s/%s.png" % (SKILL_ICONS, sid), 32, 32, px, dry)


def star_icon(sid, color, behind=None, dry=False):
    """A coloured star (a skill icon in colour, so the skills screen's tint reads weakly), with a disc behind it."""
    import math
    star = [(15.5 + (14 if i % 2 == 0 else 6) * math.sin(i * math.pi / 5), 16.5 - (14 if i % 2 == 0 else 6) * math.cos(i * math.pi / 5)) for i in range(10)]

    def inside(x, y):  # even-odd fill of the star's ten corners
        hit = False
        for (x0, y0), (x1, y1) in zip(star, star[1:] + star[:1]):
            if (y0 > y) != (y1 > y) and x < x0 + (y - y0) * (x1 - x0) / (y1 - y0):
                hit = not hit
        return hit
    px = blank(32, 32)
    ink, back = colour(color), colour(behind) if behind else None
    for y in range(32):
        for x in range(32):
            if back and (x - 15.5) ** 2 + (y - 15.5) ** 2 <= 15.5 ** 2:
                px[y][x] = back
            if inside(x + 0.5, y + 0.5):
                px[y][x] = ink
    # a dark edge round the star keeps it apart from its disc
    out = [row[:] for row in px]
    for y in range(32):
        for x in range(32):
            if px[y][x] != ink and any(0 <= x + dx < 32 and 0 <= y + dy < 32 and px[y + dy][x + dx] == ink for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = (24, 28, 44, 255)
    save("%s/%s.png" % (SKILL_ICONS, sid), 32, 32, out, dry)


def missing_skill_icons():
    return sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "Skills")) if f.endswith(".tres")
                  and not os.path.exists(os.path.join(ROOT, SKILL_ICONS, f[:-5] + ".png")))


# --- items: 32x32 in colour (not tinted): the shape by slot and kind, the accent its trim (Item.trim())

ITEM_ICONS = "Icons/Items"
OUTLINE = (24, 20, 16, 255)
STEEL, CLOTH, LEATHER, GOLD = (150, 158, 172, 255), (190, 170, 130, 255), (130, 94, 62, 255), (232, 196, 90, 255)
WEIGHT_BODY = {"light": CLOTH, "medium": (146, 156, 176, 255), "heavy": (104, 110, 124, 255)}
RESTORE = {"hp": (216, 80, 90, 255), "energy": (224, 192, 80, 255), "mana": (96, 128, 224, 255)}
SYMBOLS = {"rho_up": "ρ↑", "rho_down": "ρ↓", "sigma_up": "σ↑", "sigma_down": "σ↓",
           "lambda_up": "λ↑", "lambda_down": "λ↓"}  # Modifiers.SYMBOLS


def tag_table():
    """Scripts/Tags.gd's COLOR, PARENT and PLAIN, read the way Tags.color() and Tags.mark() do."""
    t = open(os.path.join(ROOT, "Scripts/Tags.gd"), encoding="utf-8").read()
    body = t[t.index("const COLOR"):t.index("const NEUTRAL")]
    colours = {k: colour(v) for k, v in re.findall(r'&"(\w+)":\s*Color\("(#[0-9a-fA-F]{6})"\)', body)}
    parent = dict(re.findall(r'&"(\w+)": &"(\w+)"', re.search(r"const PARENT := \{(.*?)\}", t).group(1)))
    plain = set(re.findall(r'&"(\w+)"', t[t.index("const PLAIN"):t.index("const BROAD")]))
    return colours, parent, plain


def read_item(iid):
    p = os.path.join(ROOT, "Items/%s.tres" % iid)
    os.path.exists(p) or die("no Items/%s.tres" % iid)
    text = open(p, encoding="utf-8").read()
    text = text[text.find("\n[resource]"):]
    d = {k: v.strip().lstrip("&").strip('"') for k, v in re.findall(r"^(\w+) = (.+)$", text, re.M)}
    tags = re.search(r"^tags = Array\[StringName\]\(\[(.*)\]\)", text, re.M)
    d["tags"] = re.findall(r'&"(\w+)"', tags.group(1)) if tags else []
    d.setdefault("slot", "armor")
    return d


def item_trim(it):
    """Item.trim_tag() and its colour: the emblem first, then the tags, skipping plain words and weights (Tags.mark())."""
    colours, parent, plain = tag_table()
    weights = ("light", "medium", "heavy")
    for t in ([it["emblem"]] if it.get("emblem") else []) + it["tags"]:
        if (t in colours or parent.get(t) in colours) and t not in plain and t not in weights and parent.get(t) not in weights:
            return t, colours.get(t) or colours[parent[t]]
    return "", None


class Canvas:
    def __init__(self):
        self.px = blank(32, 32)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if 0 <= x < 32 and 0 <= y < 32:
                    self.px[y][x] = c

    def disc(self, cx, cy, r, c):
        for y in range(32):
            for x in range(32):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    self.px[y][x] = c

    def line(self, x0, y0, x1, y1, c, w=1):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            x, y = round(x0 + (x1 - x0) * i / n) - w // 2, round(y0 + (y1 - y0) * i / n) - w // 2
            self.rect(x, y, x + w - 1, y + w - 1, c)

    def outline(self):
        out = [r[:] for r in self.px]
        for y in range(32):
            for x in range(32):
                if not self.px[y][x][3] and any(0 <= x + dx < 32 and 0 <= y + dy < 32 and self.px[y + dy][x + dx][3]
                                                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    out[y][x] = OUTLINE
        self.px = out


def shade(c, f):
    return tuple(min(255, int(v * f)) for v in c[:3]) + (255,)


def item_icon(iid, dry=False):
    it = read_item(iid)
    tags, slot = it["tags"], it["slot"]
    _, trim = item_trim(it)
    cv = Canvas()
    if it.get("emblem"):  # a plaque by its kind, in its trim, bearing its symbol or its tag's initial
        c = trim or GOLD
        scope = it.get("scope", "")
        dark = shade(c, 0.28)
        if scope == "sigil":
            for y in range(32):
                for x in range(32):
                    if abs(x - 15.5) + abs(y - 15.5) <= 15:
                        cv.px[y][x] = dark
        elif scope == "insignia":
            cv.disc(15.5, 15.5, 14, dark)
        elif scope == "crest":
            cv.rect(4, 3, 27, 18, dark)
            for y in range(19, 30):
                cv.rect(4 + (y - 18), y, 27 - (y - 18), y, dark)
        else:
            cv.rect(4, 4, 27, 27, dark)
        cv.outline()
        sym = SYMBOLS.get(it["emblem"])
        letters(cv.px, sym or it["emblem"][:1].upper(), 2 if sym else 3, c, shade(c, 0.2))
    elif slot == "armor":
        body = next((WEIGHT_BODY[w] for w in WEIGHT_BODY if w in tags), CLOTH)
        cv.rect(3, 5, 28, 12, body)  # shoulders
        cv.rect(7, 12, 24, 28, body)
        cv.rect(13, 5, 18, 8, (0, 0, 0, 0))  # the neck
        cv.rect(7, 22, 24, 23, trim or shade(body, 0.7))  # a band of trim
        cv.rect(3, 5, 28, 6, shade(body, 1.15))
        cv.outline()
    elif slot == "weapon":
        dt = it.get("damage_tag", "")
        if dt == "pierce":  # a dagger or a spear
            cv.line(9, 23, 22, 10, STEEL, 3)
            cv.line(22, 10, 26, 6, STEEL, 1)
            cv.line(7, 25, 10, 22, LEATHER, 3)
            cv.line(11, 19, 15, 23, trim or GOLD, 2)
        elif dt == "blunt":  # a mace or a staff
            cv.line(7, 25, 22, 10, LEATHER, 3)
            cv.disc(23, 9, 5, trim or STEEL)
            cv.disc(23, 9, 2, shade(trim or STEEL, 1.3))
        else:  # slash: a sword
            cv.line(11, 21, 25, 7, STEEL, 4)
            cv.line(9, 23, 12, 20, LEATHER, 3)
            cv.line(9, 17, 16, 24, trim or GOLD, 2)
        cv.outline()
    elif "ring" in tags:
        cv.disc(15.5, 18, 9, GOLD)
        cv.disc(15.5, 18, 5, (0, 0, 0, 0))
        cv.disc(15.5, 8, 4, trim or (200, 90, 110, 255))
        cv.outline()
    elif "book" in tags:
        cv.rect(6, 4, 25, 27, shade(trim, 0.6) if trim else LEATHER)
        cv.rect(6, 4, 9, 27, shade(trim or LEATHER, 0.4))
        cv.rect(13, 9, 21, 12, trim or GOLD)
        cv.outline()
    elif "shackles" in tags:
        for cx in (10, 22):
            cv.disc(cx, 17, 6, STEEL)
            cv.disc(cx, 17, 3, (0, 0, 0, 0))
        cv.rect(14, 16, 18, 18, STEEL)
        cv.outline()
    elif int(it.get("hearts", "0") or 0) > 0:  # a heart
        red = (210, 60, 80, 255)
        cv.disc(10.5, 11, 6, red)
        cv.disc(21.5, 11, 6, red)
        for y in range(12, 28):
            k = int((y - 12) * 0.65)
            cv.rect(5 + k, y, 27 - k, y, red)
        if slot == "trinket" and trim:
            cv.rect(13, 12, 18, 13, trim)
        cv.outline()
    elif slot == "key":  # a key in its trim: a ring bow, a shaft, two teeth
        c = trim or GOLD
        cv.disc(9.5, 9.5, 6, c)
        cv.disc(9.5, 9.5, 2.5, (0, 0, 0, 0))
        cv.rect(13, 12, 28, 15, c)
        cv.rect(22, 16, 25, 21, c)
        cv.rect(27, 16, 29, 19, c)
        cv.outline()
    elif "potion" in tags or it.get("restores"):  # a flask of what it gives back
        liquid = RESTORE.get(it.get("restores", ""), trim or RESTORE["mana"])
        cv.disc(15.5, 20, 9, (200, 220, 230, 255))
        cv.rect(13, 5, 18, 12, (200, 220, 230, 255))
        cv.disc(15.5, 21, 7, liquid)
        cv.rect(12, 3, 19, 5, LEATHER)
        cv.outline()
    else:  # a pouch (a consumable or any other trinket), tied in its trim
        cv.disc(15.5, 20, 9, LEATHER)
        cv.rect(12, 7, 19, 12, LEATHER)
        cv.rect(11, 10, 20, 11, trim or GOLD)
        cv.outline()
    save("%s/%s.png" % (ITEM_ICONS, iid), 32, 32, cv.px, dry)


def item_ids():
    return sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "Items")) if f.endswith(".tres"))


def missing_item_icons():
    return [i for i in item_ids() if not os.path.exists(os.path.join(ROOT, ITEM_ICONS, i + ".png"))]


PIXEL_FONT = "Scripts/Builders/PixelFont.gd"


def font_gd():
    """FONT as Scripts/Builders/PixelFont.gd: the icon editor (PixelCanvas) draws the same placeholder letters in GDScript."""
    rows = ",\n".join('\t"%s": "%s"' % (k, v) for k, v in FONT.items())
    return ('class_name PixelFont\nextends RefCounted\n\n'
            '# Generated by `python3 Util/icon.py font` from FONT there (icon.py check fails when this is stale): the 5x7 pixel letters of a placeholder\n'
            '# icon, one string of seven rows each (set dots "#"), so the icon editor can draw the mark of an icon that has none.\n\n'
            'const GLYPHS := {\n%s,\n}\n') % rows


def check_font():
    p = os.path.join(ROOT, PIXEL_FONT)
    have = open(p, encoding="utf-8").read() if os.path.exists(p) else ""
    return [] if have == font_gd() else ["%s is stale (python3 Util/icon.py font)" % PIXEL_FONT]


def check_items():
    problems = ["Items/%s.tres: no %s/%s.png (python3 Util/icon.py item %s)" % (i, ITEM_ICONS, i, i) for i in missing_item_icons()]
    d = os.path.join(ROOT, ITEM_ICONS)
    for f in os.listdir(d) if os.path.isdir(d) else []:
        if f.endswith(".png") and not os.path.exists(os.path.join(ROOT, "Items", f[:-4] + ".tres")):
            problems.append("%s/%s: an icon for no item (renamed? move it with the item)" % (ITEM_ICONS, f))
    return problems


# --- effects: an icon on a unit card's row of what's on it, about a chip's height, white on clear (tinted there)

SHAPES = {  # pixel art by rows, '#' set
    "eye": "...#####... .##.....##. #...###...# #..#####..# #...###...# .##.....##. ...#####...",
    "skull": "..#####.. .#######. ######### ##..#..## ##..#..## ######### .###.###. ..#####.. ..#.#.#..",  # Certain Death (CertainDeath.gd)
    "magnifier": ".#####..... #.....#.... #.....#.... #.....#.... #.....#.... #.....#.... .#####.#... .......##.. ........##. .........## ..........#",
    # activities (16x16, drawn x2 by activity()): what a basic command does, by kind
    "sword": "..............## .............### ............###. ...........###.. ..........###... .........###.... ........###..... .......###...... ..#...###....... ..##.###........ ...####......... ....##.......... ...####......... ..##..##........ .##.....#....... ##..............",
    "shield": "################ ################ ################ ################ ################ ################ .##############. .##############. ..############.. ..############.. ...##########... ....########.... .....######..... ......####...... .......##....... ................",
    "cross": ".....######..... .....######..... .....######..... .....######..... .....######..... ################ ################ ################ ################ ################ .....######..... .....######..... .....######..... .....######..... .....######..... ................",
    "retreat": "................ ......#......... .....##......... ....###......... ...############. ..#############. .##############. ###############. .##############. ..#############. ...############. ....###......... .....##......... ......#......... ................ ................",
    # skill verbs (16x16, drawn x2 by activity(); auto picks by id and tags): one glyph a skill's verb hints
    "flame": "................ .......#........ ......##........ ......###....#... .....####...##.. ....#####..###.. ....######.####.. ...#########.##.. ...###########... ...###########... ...###########... ....#########.... ....#########.... .....#######..... ......#####...... ................",
    "drop": ".......#........ .......#........ ......###....... ......###....... .....#####...... .....#####...... ....#######..... ...#########.... ..###########... ..###########... ..###########... ..###########... ...#########.... ....#######..... .....#####...... ................",
    "bolt": ".........#####.. ........#####... .......#####.... ......#####..... .....#####...... ....##########.. ...##########... .........####... ........####.... .......####..... ......###....... ......##........ .....##......... .....#.......... ................ ................",
    "leaf": "............#### ..........###### ........######## ......########## .....######### ....########.#. ...########.#.. ..########.#... ..#######.#.... ..######.#..... .######.#...... ##.####.#...... #...###.#...... ......#........ ................ ................",
    "moon": "......####...... ....#######..... ...#####......... ..#####.......... ..####........... .#####.......... .#####.......... .#####.......... .#####.......... ..#####.......## ..######....#### ...##############. ....############.. ......########.... ................ ................",
    "sun": ".......##....... ..#....##....#. ..##........##.. ...#...##...#... ......####...... ....########.... ##..########..## ##..########..## ....########.... ......####...... ...#...##...#... ..##........##.. ..#....##....#. .......##....... ................ ................",
    "heart": "................ ..####....####.. .######..######. ################ ################ ################ ################ .##############. ..############.. ...##########... ....########.... .....######..... ......####...... .......##....... ................ ................",
    "arrow": "................ ................ ................ ................ ................ .........##..... .........###.... ##.......####... ####......###... ###############. ###############. ####......###... ##.......####... .........###.... .........##..... ................",
    "ring": "....########.... ..############.. .####......####. .###........###. ####........#### ###..........### ###..........### ###..........### ###..........### ####........#### .###........###. .####......####. ..############.. ....########.... ................ ................",
    "mask": "..############.. .##############. ################ ##...###..###..# ##..####..####.# ################ ################ ################ .######..######. ..####....####.. ...###....###... ....##....##.... ................ ................ ................",
    "wave": "................ ................ ..###.....###.... .#####...#####... ###.###.###.###.. ##...#####...##.. #.....###.....#.. ................ ..###.....###.... .#####...#####... ###.###.###.###.. ##...#####...##.. #.....###.....#.. ................ ................",
    "mountain": "................ ................ .......##....... ......####...... .....######..... ....##.###.#... ...##...##.##.. ..##.....#..##.. .##...........## ##............### ################ ################ ................ ................ ................",
    "star": ".......##....... .......##....... ......####...... ......####...... ###############. .#############.. ..###########... ...#########.... ....#######..... ....#######..... ...####.####.... ..####...####... ..###.....###... .##.........##.. ................ ................",
    "rune": ".......##....... ......####...... .....######..... ....########.... ...####..####... ..####....####.. .####..##..####. ####..####..#### .####..##..####. ..####....####.. ...####..####... ....########.... .....######..... ......####...... .......##....... ................",
    "fist": "................ ...##.##.##..... ..####.###.#.... ..###########... ..############.. ..############.. ..############.. ...###########.. ...###########.. ....##########.. ....##########.. .....########... .....########... ................ ................ ................",
    "fang": "................ .##############. .##############. ..####....####.. ..####....####.. ..####....####.. ...###....###... ...###....###... ...###....###... ....##....##.... ....##....##.... ....##....##.... .....#....#..... .....#....#..... ................ ................",
    "chevrons": "................ .......##....... ......####...... .....######..... ....##.##.##.... ...##..##..##... ..##...##...##.. ................ .......##....... ......####...... .....######..... ....##.##.##.... ...##..##..##... ..##...##...##.. ................ ................",
    "boot": "................ ....#####....... ....#####....... ....#####....... ....#####....... ....######...... ....#######..... ....########.... ....#########... ...###########.. ..############.. ..############.. ................ ................ ................ ................",
    "scroll": "..############.. .##############. .#.##########.#. ...#........#... ...#.######.#... ...#........#... ...#.######.#... ...#........#... ...#.####...#... ...#........#... .#.##########.#. .##############. ..############.. ................ ................ ................",
    "hand": "..##.##.##.##... ..##.##.##.##... ..##.##.##.##... ..##.##.##.##... ..############.. ..############.. .#############.. ##############.. .#############.. ..############.. ...##########... ....########.... .....######..... ................ ................ ................",
}
GLYPHS = "Icons/UI"  # small marks the HUD draws itself (the study cursor), white on clear (tinted there)
EFFECT_ICONS = "Icons/Effects"


def effect(eid, shape=None, text=None, dry=False):
    if shape:
        shape in SHAPES or die("--shape: one of %s" % ", ".join(SHAPES))
        rows = SHAPES[shape].split(" ")
        w, h = len(rows[0]), len(rows)
        px = [[(255, 255, 255, 255) if ch == "#" else (0, 0, 0, 0) for ch in row] for row in rows]
    else:
        w, h = 13, 9
        px = blank(w, h)
        letters(px, (text or eid[:2])[:2], 1, (255, 255, 255, 255))
    save("%s/%s.png" % (EFFECT_ICONS, eid), w, h, px, dry)


def fit16(shape):
    """A shape's rows as 16 rows of 16 (short rows padded, long ones cut), so a hand-typed glyph can't skew the grid."""
    rows = shape.split(" ")[:16]
    rows = [r[:16].center(16, ".") if len(r) < 16 else r[:16] for r in rows]
    top = (16 - len(rows)) // 2 if len(rows) < 12 else 0  # a small glyph (the eye) sits in the middle; a full one keeps its rows
    return ["." * 16] * top + rows + ["." * 16] * (16 - len(rows) - top)


# auto(): which glyph and colour a skill without art gets, from its id then its tags (first match wins; a passive's falls to
# chevrons, a spell's to a rune). Verb words in the id beat tags: a skill that sees is an eye whatever its element.
AUTO_IDS = [
    ("eye", ("sight", "vision", "eyes", "perceptive", "scout", "spy", "surveyor", "trained_eye", "detective", "evaluator", "dread", "identify", "inquisitor", "special_eyes", "glare")),
    ("skull", ("doom", "undead", "skeleton", "grave_aura", "hollow_bones", "torment", "dark_form")),
    ("boot", ("sprint", "move", "hop", "tumble", "heel", "lurch", "trailblazer", "umbral_step", "blink", "endurance_runner", "chaser")),
    ("heart", ("heal", "renew", "rejuvinate", "second_wind", "megaheal", "harmony", "favour", "invigorating", "love", "sweet_nothings")),
    ("mask", ("disguise", "persona", "glamour", "mirage", "phantasm", "illusion", "vanishing", "hide", "blur", "bluff", "stage_presence", "pratfall", "jape", "prestidigitation", "tonefoolery")),
    ("arrow", ("volley", "fusillade", "radiant_lance", "shadow_bolt", "sting", "spike", "poach", "sic", "snatch")),
    ("shield", ("armor", "rampart", "sanctum", "plating", "stoneskin", "bracing", "bedrock", "interject", "intervention", "hardy", "turtle", "wary", "tenacity")),
    ("scroll", ("lore", "knowledge", "thesis", "mastery", "field_", "journeyman", "specialist", "trade_skills", "working_knowledge", "analysis", "generalist", "cram", "self_")),
    ("hand", ("pet", "request", "relay", "transmit", "send_off", "release", "compel", "command", "order", "marshal", "muster", "coordinate", "warcry", "marching", "leader", "inspire")),
    ("fist", ("kick", "slam", "bludgeon", "crushing", "brutal", "heavy", "savage", "frenzy", "fury", "grind", "gank", "rake", "peel", "heckle")),
    ("fang", ("pack_hunt", "snapping", "brood", "wildcaller", "quarry", "venomous", "wake_and_rake")),
]
AUTO_TAGS = [  # (tag, shape, colour): the element or kind a skill is of
    ("fire", "flame", "#ee6a2c"), ("water", "drop", "#4aa3e8"), ("wind", "wave", "#9ad7d0"), ("earth", "mountain", "#a8875a"),
    ("light", "sun", "#f2d24a"), ("dark", "moon", "#8a6ad0"), ("nature", "leaf", "#5cc260"), ("love", "heart", "#e8689a"),
    ("curse", "mask", "#a64fc4"), ("illusion", "mask", "#c78ae0"), ("concealment", "mask", "#9aa3b8"), ("blurry", "mask", "#9aa3b8"),
    ("astral", "star", "#8aa6f0"), ("divine", "cross", "#f2e08a"), ("summon", "ring", "#d070a0"), ("demon", "ring", "#d05050"),
    ("reaction", "bolt", "#f2c93b"), ("energy", "bolt", "#f2c93b"), ("cc", "ring", "#7aa0d8"),
    ("defensive", "shield", "#5a86e0"), ("evade", "boot", "#7ac0a0"), ("supportive", "cross", "#e8e8f0"),
    ("blunt", "fist", "#d89a4a"), ("pierce", "arrow", "#d8d8e0"), ("slash", "sword", "#e05a5a"), ("physical", "sword", "#e05a5a"),
    ("offensive", "sword", "#e05a5a"), ("martial", "sword", "#d86a4a"), ("magical", "rune", "#7a8ae8"), ("specialist", "scroll", "#d8b86a"),
]


def auto_pick(sid):
    """(shape, colour) for a skill off its id words and .tres tags/passive flag."""
    text = open(os.path.join(ROOT, "Skills/%s.tres" % sid), encoding="utf-8").read()
    text = text[text.find("\n[resource]"):]
    m = re.search(r"^tags = Array\[StringName\]\(\[(.*)\]\)", text, re.M)
    tags = re.findall(r'&"(\w+)"', m.group(1) if m else "")
    colour_by = {t: c for t, _, c in AUTO_TAGS}
    tint = next((colour_by[t] for t, _, _ in AUTO_TAGS if t in tags), "#d8d8e8")
    for shape, words in AUTO_IDS:
        if any(w in sid for w in words):
            return shape, tint
    for t, shape, c in AUTO_TAGS:
        if t in tags:
            return shape, c
    return ("chevrons" if re.search(r"^passive = true", text, re.M) else "rune"), tint


def auto(only=None, dry=False):
    """Draws every skill whose icon is still a white placeholder (initials in the square bar) as a coloured glyph."""
    from PIL import Image
    wrote = []
    for f in sorted(os.listdir(os.path.join(ROOT, SKILL_ICONS))):
        sid = f[:-4]
        if not f.endswith(".png") or not os.path.exists(os.path.join(ROOT, "Skills", sid + ".tres")) or (only and sid not in only):
            continue
        im = Image.open(os.path.join(ROOT, SKILL_ICONS, f)).convert("RGBA")
        if not only and any(p[3] >= 200 and min(p[:3]) < 200 for p in im.getdata()):
            continue  # coloured art already
        shape, c = auto_pick(sid)
        activity(sid, shape, c, dry)
        wrote.append(sid)
    return wrote


def activity(sid, shape, color, dry=False):
    """Icons/Skills/<id>.png: a 16x16 shape at x2 in colour with a dark edge - an activity's icon (a basic command: a red sword
    attacks, a blue shield holds, a white cross supports), coloured where the skills screen's tint doesn't matter."""
    shape in SHAPES or die("--shape: one of %s" % ", ".join(SHAPES))
    rows = fit16(SHAPES[shape])
    ink = colour(color)
    px = blank(32, 32)
    for y in range(32):
        for x in range(32):
            if rows[y // 2][x // 2] == "#" if y // 2 < len(rows) and x // 2 < len(rows[0]) else False:
                px[y][x] = ink
    out = [row[:] for row in px]
    for y in range(32):
        for x in range(32):
            if px[y][x] != ink and any(0 <= x + dx < 32 and 0 <= y + dy < 32 and px[y + dy][x + dx] == ink for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = (24, 28, 44, 255)
    save("%s/%s.png" % (SKILL_ICONS, sid), 32, 32, out, dry)


def glyph(gid, shape, dry=False):
    shape in SHAPES or die("--shape: one of %s" % ", ".join(SHAPES))
    rows = SHAPES[shape].split(" ")
    px = [[(255, 255, 255, 255) if ch == "#" else (0, 0, 0, 0) for ch in row] for row in rows]
    save("%s/%s.png" % (GLYPHS, gid), len(rows[0]), len(rows), px, dry)


# --- tiles and units

def tile(tid, rgb, text=None, dry=False):
    dark = tuple(int(c * 0.7) for c in rgb[:3]) + (rgb[3],)
    px = blank(32, 32, rgb)
    for i in range(32):
        px[0][i] = px[31][i] = px[i][0] = px[i][31] = dark
    if text and rgb[3] == 255:  # a translucent layer (fog, dust) draws no label: it'd show on every tile under the tint
        letters(px, text[:2], 1, dark)
    save("Tiles/%s.png" % tid, 32, 32, px, dry)


def unit(name, rgb, text=None, dry=False):
    w, h = 20, 25
    dark = tuple(int(c * 0.45) for c in rgb[:3]) + (255,)
    px = blank(w, h)
    for y in range(h):
        for x in range(w):
            head = (x - 9.5) ** 2 + (y - 5.5) ** 2 <= 16
            body = 11 <= y <= 23 and abs(x - 9.5) <= 3 + (y - 11) * 0.35
            if head or body:
                px[y][x] = rgb
    for y in range(h):  # a dark edge round the figure
        for x in range(w):
            if px[y][x][3] and any(not (0 <= x + dx < w and 0 <= y + dy < h) or not px[y + dy][x + dx][3]
                                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[y][x] = dark
    if text:
        letters(px, text[:1], 1, dark, cy=17)
    save("Units/%s.png" % name, w, h, px, dry)


# --- scenarios: Icons/Scenarios/<id>.png, a coloured square with the name's initials, wired onto Scenarios/<id>.tres `icon`

SCENARIO_ICONS = "Icons/Scenarios"


def scenario_ids():
    return sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "Scenarios")) if f.endswith(".tres"))


def scenario_icon(sid, dry=False):
    p = os.path.join(ROOT, "Scenarios/%s.tres" % sid)
    os.path.exists(p) or die("no Scenarios/%s.tres" % sid)
    text = open(p, encoding="utf-8").read()
    n = re.search(r'^name = "(.*)"$', text, re.M)
    words = (n.group(1) if n else sid).replace("??", "").split()
    mark = words[0][:1] + words[1][:1] if len(words) > 1 else words[0][:2]
    h = sum(ord(c) * (i + 3) for i, c in enumerate(sid))
    rgb = tuple(60 + (h >> s_) % 120 for s_ in (0, 3, 6)) + (255,)
    dark = tuple(int(c * 0.6) for c in rgb[:3]) + (255,)
    px = blank(32, 32, rgb)
    for i in range(32):
        px[0][i] = px[31][i] = px[i][0] = px[i][31] = dark
    letters(px, mark, 2, (255, 255, 255, 255), (0, 0, 0, 150))
    save("%s/%s.png" % (SCENARIO_ICONS, sid), 32, 32, px, dry)
    if dry or "icon = ExtResource" in text:
        return
    text = re.sub(r"(\[ext_resource [^\n]*\n)(?!\[ext_resource)", r'\1[ext_resource type="Texture2D" path="res://%s/%s.png" id="icon_%s"]\n' % (SCENARIO_ICONS, sid, sid), text, count=1)
    text = re.sub(r'^(name = .*)$', r'\1\nicon = ExtResource("icon_%s")' % sid, text, count=1, flags=re.M)
    open(p, "w", encoding="utf-8").write(text)


def check_scenarios():
    problems = []
    for sid in scenario_ids():
        t = open(os.path.join(ROOT, "Scenarios/%s.tres" % sid), encoding="utf-8").read()
        m = re.search(r'path="res://(%s/[^"]+\.png)"' % SCENARIO_ICONS, t)
        if "icon = ExtResource" not in t or not m or not os.path.exists(os.path.join(ROOT, m.group(1))):
            problems.append("Scenarios/%s.tres: no icon (python3 Util/icon.py scenario %s)" % (sid, sid))
    return problems


# --- stat icons (w66): Icons/Stats/<glyph>-<size>-ai.png, mod-<name>-<size>-ai.png, listed in stat-icons.json

STAT_JSON = "Icons/Stats/stat-icons.json"


def stat_meta():
    with open(os.path.join(ROOT, STAT_JSON)) as f:
        return json.load(f)


def stat_glyph(name, meta=None):
    """A stat's default glyph (strength -> strength), an alias's (hp -> health), or a glyph by its own name (wisdom-eye)."""
    meta = meta or stat_meta()
    name = meta["aliases"].get(name, name)
    if name in meta["stats"]:
        return meta["stats"][name]["default"]
    if name in meta["glyphs"]:
        return name
    die("no stat icon %r (stats: %s)" % (name, ", ".join(meta["stats"])))


def stat_path(name, size, mod=False):
    return "Icons/Stats/%s%s-%d-ai.png" % ("mod-" if mod else "", name, size)


def stat_compose(name, mods=(), size=16):
    """The icon StatIcons.icon() makes: the glyph, then each modifier in turn, its pixels over what is there and its
    4-neighbours cleared (a 1 px gap, so it reads without an outline). Clear pixels are (0, 0, 0, 0)."""
    from PIL import Image
    meta = stat_meta()
    img = Image.open(os.path.join(ROOT, stat_path(stat_glyph(name, meta), size))).convert("RGBA")
    px = img.load()
    for m in mods:
        if m not in meta["mods"]:
            die("no modifier %r (%s)" % (m, ", ".join(meta["mods"])))
        mp = Image.open(os.path.join(ROOT, stat_path(m, size, True))).convert("RGBA").load()
        on = {(x, y) for y in range(size) for x in range(size) if mp[x, y][3] > 0}
        for x, y in on:
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q not in on and 0 <= q[0] < size and 0 <= q[1] < size:
                    px[q] = (0, 0, 0, 0)
        for q in on:
            px[q] = mp[q]
    for y in range(size):
        for x in range(size):
            if px[x, y][3] == 0:
                px[x, y] = (0, 0, 0, 0)
    return img


def check_stats():
    """Every listed stat glyph and modifier at every size: there, its size, binary alpha, colours from its declared ramps (4 tones at most each)."""
    from PIL import Image
    problems = []
    meta = stat_meta()
    ramps = meta["ramps"]
    for stat, s in meta["stats"].items():
        for g in [s["default"]] + s["alternates"]:
            if g not in meta["glyphs"]:
                problems.append("%s: stat %s names glyph %s, which isn't listed" % (STAT_JSON, stat, g))
    listed = set()
    for mod, table in ((False, meta["glyphs"]), (True, meta["mods"])):
        for name, g in table.items():
            for n in meta["sizes"]:
                rel = stat_path(name, n, mod)
                listed.add(os.path.basename(rel))
                if not os.path.exists(os.path.join(ROOT, rel)):
                    problems.append("%s: missing" % rel)
                    continue
                img = Image.open(os.path.join(ROOT, rel)).convert("RGBA")
                if img.size != (n, n):
                    problems.append("%s: %dx%d, not %dx%d" % (rel, img.width, img.height, n, n))
                tones = {}
                for r, gr, b, a in img.getdata():
                    if a not in (0, 255):
                        problems.append("%s: alpha %d (0 or 255 only)" % (rel, a))
                        break
                    if a:
                        hx = "#%02x%02x%02x" % (r, gr, b)
                        mat = next((m for m in g["materials"] if hx in ramps.get(m, [])), None)
                        if mat is None:
                            problems.append("%s: colour %s is in none of its ramps (%s)" % (rel, hx, ", ".join(g["materials"])))
                            break
                        tones.setdefault(mat, set()).add(hx)
                for mat, t in tones.items():
                    if len(t) > 4:
                        problems.append("%s: %d tones of %s (4 at most)" % (rel, len(t), mat))
    for f in sorted(os.listdir(os.path.join(ROOT, "Icons/Stats"))):
        if f.endswith(".png") and f not in listed:
            problems.append("Icons/Stats/%s: not in %s" % (f, STAT_JSON))
    return problems


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("skill", help="Icons/Skills/<id>.png")
    s.add_argument("id")
    s.add_argument("--text", help="up to 2 characters (default: its mark)")
    sub.add_parser("skills", help="every skill missing an icon")
    au = sub.add_parser("auto", help="a coloured glyph (by id words, then tags) for every skill still on a white initials placeholder")
    au.add_argument("ids", nargs="*", help="only these (redrawn even if coloured)")
    st = sub.add_parser("star", help="Icons/Skills/<id>.png: a coloured star")
    st.add_argument("id")
    st.add_argument("--color", required=True, help='the star: "#rrggbb"')
    st.add_argument("--behind", help='a disc behind it: "#rrggbb"')
    ac = sub.add_parser("activity", help="Icons/Skills/<id>.png: a coloured activity shape (a basic command)")
    ac.add_argument("id")
    ac.add_argument("--shape", required=True, help="drawn: sword, shield, cross, retreat")
    ac.add_argument("--color", required=True, help='"#rrggbb"')
    for kind in ("tile", "unit"):
        k = sub.add_parser(kind, help="Tiles/<id>.png" if kind == "tile" else "Units/<Name>.png")
        k.add_argument("id")
        k.add_argument("--color", required=True, help='"#rrggbb"')
        k.add_argument("--text")
    i = sub.add_parser("item", help="Icons/Items/<id>.png")
    i.add_argument("id")
    sub.add_parser("items", help="every item missing an icon")
    sc = sub.add_parser("scenario", help="Icons/Scenarios/<id>.png, wired onto Scenarios/<id>.tres (no id: every one)")
    sc.add_argument("id", nargs="?")
    sub.add_parser("check", help="fail an item or scenario without an icon")
    sub.add_parser("font", help="write Scripts/Builders/PixelFont.gd from FONT")
    e = sub.add_parser("effect", help="Icons/Effects/<id>.png")
    e.add_argument("id")
    e.add_argument("--shape", help="drawn: %s" % ", ".join(SHAPES))
    e.add_argument("--text", help="or up to 2 letters (default: the id's first two)")
    g = sub.add_parser("glyph", help="Icons/UI/<id>.png")
    g.add_argument("id")
    g.add_argument("--shape", required=True, help="drawn: %s" % ", ".join(SHAPES))
    sub.add_parser("stats", help="(re)draw Icons/Stats/ from Util/stat_art.py")
    so = sub.add_parser("stat", help="a composed stat icon: glyph and modifiers")
    so.add_argument("id", help="a stat (strength), alias (hp) or glyph (wisdom-eye)")
    so.add_argument("--mod", action="append", default=[], help="a modifier, in order (repeatable): plus, regen, minus, decay, down, up")
    so.add_argument("--size", type=int, default=16, choices=(32, 16, 8))
    so.add_argument("--out", help="where to write it (default stat-<id>[-<mods>]-<size>.png here)")
    for k in sub.choices.values():
        k.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    if a.cmd == "skill":
        skill_icon(a.id, a.text, a.dry_run)
    elif a.cmd == "activity":
        activity(a.id, a.shape, a.color, a.dry_run)
    elif a.cmd == "star":
        star_icon(a.id, a.color, a.behind, a.dry_run)
    elif a.cmd == "auto":
        print(len(auto(a.ids, a.dry_run)), "skill icons drawn")
    elif a.cmd == "skills":
        for sid in missing_skill_icons():
            skill_icon(sid, None, a.dry_run)
    elif a.cmd == "glyph":
        glyph(a.id, a.shape, a.dry_run)
    elif a.cmd == "item":
        item_icon(a.id, a.dry_run)
    elif a.cmd == "scenario":
        for sid in [a.id] if a.id else scenario_ids():
            scenario_icon(sid, a.dry_run)
    elif a.cmd == "items":
        for iid in missing_item_icons():
            item_icon(iid, a.dry_run)
    elif a.cmd == "stats":
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import stat_art
        stat_art.write(ROOT, a.dry_run)
        if not a.dry_run:
            stat_art.sheet(ROOT, stat_compose)
    elif a.cmd == "stat":
        out = a.out or "stat-%s-%d.png" % ("-".join([a.id] + a.mod), a.size)
        img = stat_compose(a.id, a.mod, a.size)
        if a.dry_run:
            print("would write", out)
        else:
            img.save(out)
            print("wrote", out)
    elif a.cmd == "font":
        if a.dry_run:
            print("would write", PIXEL_FONT)
        else:
            open(os.path.join(ROOT, PIXEL_FONT), "w", encoding="utf-8").write(font_gd())
            print("wrote", PIXEL_FONT)
    elif a.cmd == "check":
        problems = check_items() + check_scenarios() + check_stats() + check_font()
        print("\n".join(problems) or "icon.py: ok")
        sys.exit(1 if problems else 0)
    elif a.cmd == "effect":
        effect(a.id, a.shape, a.text, a.dry_run)
    elif a.cmd == "tile":
        tile(a.id, colour(a.color), a.text, a.dry_run)
    else:
        unit(a.id, colour(a.color), a.text, a.dry_run)


if __name__ == "__main__":
    main()
