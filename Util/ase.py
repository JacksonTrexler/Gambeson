#!/usr/bin/env python3
"""Read Aseprite (.aseprite/.ase) files without Aseprite: layers, tags, palette, cels, flattened frames. See docs/imports.md.

  python3 Util/ase.py info <file>                    # size, frames + durations, layer tree, tags, palette
  python3 Util/ase.py export <file> [--out DIR]      # a PNG per layer per frame + flat-<frame>.png (what Aseprite shows)
  python3 Util/ase.py sheet <file> <out.png>         # contact sheet: rows = layers, cols = frames, 4x, checkerboard
  python3 Util/ase.py import [--src DIR]             # every arrival -> Assets/imports/<File>/ (PNGs + manifest.json)
  python3 Util/ase.py slots                          # layer -> component slot table (docs/sprite-components.md section 3)
  python3 Util/ase.py check                          # manifests parse, PNGs exist, match the source if it is present

Spec: github.com/aseprite/aseprite/blob/main/docs/ase-file-specs.md. Handled: colour depth 32/16/8 (indexed, transparent
index), layer groups, visibility (through parents), opacity (layer x cel), blend normal (other blends are applied for the
simple modes and reported), raw/linked/compressed cels, tags, palettes (new and both old chunks), user data, slices;
unknown chunks are skipped. A corrupt cel, a bad magic or a truncated file raises AseError (a clear message, never garbage).
"""
import argparse, glob, hashlib, json, os, re, struct, sys, zlib

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARRIVALS = "/Users/jtrex/projects/Gambeson/Assets/arrivals"
IMPORTS = os.path.join(ROOT, "Assets", "imports")
BLENDS = ["normal", "multiply", "screen", "overlay", "darken", "lighten", "color_dodge", "color_burn", "hard_light",
          "soft_light", "difference", "exclusion", "hue", "saturation", "color", "luminosity", "addition", "subtract", "divide"]


class AseError(Exception):
    pass


class Reader:
    def __init__(self, data, what="file"):
        self.d, self.p, self.what = data, 0, what

    def take(self, n):
        if self.p + n > len(self.d):
            raise AseError(f"{self.what}: truncated ({n} bytes wanted at {self.p}, {len(self.d)} in all)")
        b = self.d[self.p:self.p + n]
        self.p += n
        return b

    def u8(self): return self.take(1)[0]
    def u16(self): return struct.unpack("<H", self.take(2))[0]
    def i16(self): return struct.unpack("<h", self.take(2))[0]
    def u32(self): return struct.unpack("<I", self.take(4))[0]
    def i32(self): return struct.unpack("<i", self.take(4))[0]

    def string(self):
        return self.take(self.u16()).decode("utf-8", "replace")


class Layer:
    def __init__(self, index):
        self.index, self.name, self.flags, self.kind, self.level, self.blend, self.opacity = index, "", 0, 0, 0, 0, 255
        self.parent = None  # index of the group layer holding it
        self.user = None

    visible_own = property(lambda s: bool(s.flags & 1))
    is_group = property(lambda s: s.kind == 1)


class Cel:
    def __init__(self):
        self.layer = self.frame = self.x = self.y = self.opacity = self.z = 0
        self.kind, self.link, self.w, self.h, self.rgba = 0, None, 0, 0, None  # rgba: PIL RGBA image


class Ase:
    """A parsed file: .w .h .depth .frames [duration] .layers [Layer] .cels {(layer, frame): Cel} .tags .palette .slices"""

    def __init__(self, path):
        self.path = path
        with open(path, "rb") as f:
            raw = f.read()
        self.sha1 = hashlib.sha1(raw).hexdigest()
        self.notes = []
        r = Reader(raw, os.path.basename(path))
        size = r.u32()
        if size != len(raw):
            self.notes.append(f"header size {size} != file size {len(raw)}")
        if r.u16() != 0xA5E0:
            raise AseError(f"{r.what}: not an Aseprite file (bad magic)")
        nframes, self.w, self.h, self.depth = r.u16(), r.u16(), r.u16(), r.u16()
        self.hflags = r.u32()
        r.take(2 + 8)  # speed (old), two zero dwords
        self.transparent = r.u8()
        r.take(3)
        self.ncolors = r.u16() or 256
        r.take(2 + 2 + 4)  # pixel w, h; grid x, y
        r.take(2 + 2)  # grid w, h
        if self.depth not in (32, 16, 8):
            raise AseError(f"{r.what}: colour depth {self.depth} is not 32, 16 or 8")
        r.p = 128
        self.frames, self.layers, self.cels, self.tags, self.slices = [], [], {}, [], []
        self.palette = [(0, 0, 0, 255)] * 256
        self.palette_set = False
        self._stack = []  # open groups by child level
        for fi in range(nframes):
            self._frame(r, fi)

    def _frame(self, r, fi):
        start = r.p
        nbytes = r.u32()
        if r.u16() != 0xF1FA:
            raise AseError(f"{r.what}: frame {fi}: bad frame magic at byte {start}")
        old, dur = r.u16(), r.u16()
        r.take(2)
        new = r.u32()
        n = new if new else old
        self.frames.append(dur)
        end = start + nbytes
        if end > len(r.d):
            raise AseError(f"{r.what}: frame {fi} runs past the end of the file")
        last = None  # what a user-data chunk attaches to
        for _ in range(n):
            cstart = r.p
            csize, ctype = r.u32(), r.u16()
            cend = cstart + csize
            if csize < 6 or cend > end:
                raise AseError(f"{r.what}: frame {fi}: chunk 0x{ctype:04x} has a bad size {csize}")
            body = Reader(r.d[r.p:cend], f"{r.what} frame {fi} chunk 0x{ctype:04x}")
            r.p = cend
            if ctype == 0x2004:
                last = self._layer(body)
            elif ctype == 0x2005:
                last = self._cel(body, fi)
            elif ctype == 0x2018:
                last = self._tags(body)
            elif ctype == 0x2019:
                self._palette(body)
            elif ctype in (0x0004, 0x0011):
                self._old_palette(body, ctype == 0x0011)
            elif ctype == 0x2020:
                self._user(body, last)
            elif ctype == 0x2022:
                last = self._slice(body)
            # 0x2007 colour profile, 0x2008 external files, 0x2016 mask, 0x2017 path, 0x2023 tilesets, 0x0018 old cel: skipped
        r.p = end

    def _layer(self, b):
        ly = Layer(len(self.layers))
        ly.flags, ly.kind, ly.level = b.u16(), b.u16(), b.u16()
        b.take(4)
        ly.blend, ly.opacity = b.u16(), b.u8()
        b.take(3)
        ly.name = b.string()
        if ly.kind == 2:
            self.notes.append(f"layer {ly.name!r} is a tilemap: not rendered")
        self._stack = self._stack[:ly.level]
        ly.parent = self._stack[-1] if ly.level and self._stack else None
        if ly.kind == 1:
            self._stack.append(ly.index)
        self.layers.append(ly)
        return ly

    def _cel(self, b, fi):
        c = Cel()
        c.frame = fi
        c.layer, c.x, c.y, c.opacity, c.kind, c.z = b.u16(), b.i16(), b.i16(), b.u8(), b.u16(), b.i16()
        b.take(5)
        if c.layer >= len(self.layers):
            raise AseError(f"{b.what}: cel on layer {c.layer}, only {len(self.layers)} layers")
        ly = self.layers[c.layer]
        if c.kind == 1:
            c.link = b.u16()
        elif c.kind in (0, 2):
            c.w, c.h = b.u16(), b.u16()
            bpp = {32: 4, 16: 2, 8: 1}[self.depth]
            if c.kind == 0:
                px = b.take(c.w * c.h * bpp)
            else:
                z = b.d[b.p:]
                try:
                    d = zlib.decompressobj()
                    px = d.decompress(z)
                    if not d.eof:
                        raise zlib.error("stream not finished")
                except zlib.error as e:
                    raise AseError(f"{b.what}: layer {ly.name!r} frame {fi}: cel data is corrupt ({e})")
                if len(px) != c.w * c.h * bpp:
                    raise AseError(f"{b.what}: layer {ly.name!r} frame {fi}: cel is {len(px)} bytes, "
                                   f"{c.w}x{c.h}x{bpp} = {c.w * c.h * bpp} expected")
            c.rgba = self._rgba(px, c.w, c.h, ly)
        else:
            self.notes.append(f"layer {ly.name!r} frame {fi}: tilemap cel skipped")
            return c
        self.cels[(c.layer, fi)] = c
        return c

    def _rgba(self, px, w, h, ly):
        img = Image.new("RGBA", (w, h))
        if self.depth == 32:
            img = Image.frombytes("RGBA", (w, h), px)
        elif self.depth == 16:
            img = Image.merge("RGBA", [Image.frombytes("L", (w, h), px[0::2])] * 3 + [Image.frombytes("L", (w, h), px[1::2])])
        else:
            bg = bool(ly.flags & 8)
            pal = self.palette
            lut = [tuple(pal[i]) if i < len(pal) and (bg or i != self.transparent) else (0, 0, 0, 0) for i in range(256)]
            off = sorted({i for i in set(px) if i >= len(pal)})
            if off:  # Aseprite reads an index past the palette as transparent
                n = f"layer {ly.name!r}: palette indices {off} are past the {len(pal)}-entry palette: drawn transparent"
                if n not in self.notes:
                    self.notes.append(n)
            img.putdata([lut[i] for i in px])
        return img

    def _tags(self, b):
        n = b.u16()
        b.take(8)
        for _ in range(n):
            lo, hi, direction, rep = b.u16(), b.u16(), b.u8(), b.u16()
            b.take(6 + 3 + 1)
            self.tags.append({"name": b.string(), "from": lo, "to": hi, "dir": ["forward", "reverse", "pingpong", "pingpong_reverse"][min(direction, 3)], "repeat": rep})
        return self.tags

    def _palette(self, b):
        size, lo, hi = b.u32(), b.u32(), b.u32()
        b.take(8)
        if size > len(self.palette):
            self.palette += [(0, 0, 0, 255)] * (size - len(self.palette))
        for i in range(lo, hi + 1):
            fl = b.u16()
            self.palette[i] = tuple(b.take(4))
            if fl & 1:
                b.string()
        self.palette = self.palette[:max(size, 1)]
        self.palette_set = True

    def _old_palette(self, b, six):
        if self.palette_set:
            return  # the new chunk wins
        i = 0
        for _ in range(b.u16()):
            i += b.u8()
            for _ in range(b.u8() or 256):
                r, g, bl = b.take(3)
                if six:
                    r, g, bl = [(v << 2) | (v >> 4) for v in (r, g, bl)]
                self.palette[i] = (r, g, bl, 255)
                i += 1

    def _user(self, b, last):
        fl = b.u32()
        text = b.string() if fl & 1 else ""
        color = tuple(b.take(4)) if fl & 2 else None
        if isinstance(last, Layer):
            last.user = {"text": text, "color": color}
        elif isinstance(last, dict):
            last["user"] = {"text": text, "color": color}

    def _slice(self, b):
        nkeys, fl = b.u32(), b.u32()
        b.take(4)
        s = {"name": b.string(), "keys": []}
        for _ in range(nkeys):
            k = {"frame": b.u32(), "x": b.i32(), "y": b.i32(), "w": b.u32(), "h": b.u32()}
            if fl & 1:
                k["center"] = [b.i32(), b.i32(), b.u32(), b.u32()]
            if fl & 2:
                k["pivot"] = [b.i32(), b.i32()]
            s["keys"].append(k)
        self.slices.append(s)
        return s

    # --- queries ---
    def visible(self, ly):
        while ly is not None:
            if not ly.visible_own:
                return False
            ly = self.layers[ly.parent] if ly.parent is not None else None
        return True

    def group_path(self, ly):
        out = []
        while ly.parent is not None:
            ly = self.layers[ly.parent]
            out.append(ly.name)
        return list(reversed(out))

    def cel(self, li, fi):
        """The cel with its image resolved (a linked cel is its source's), or None."""
        c = self.cels.get((li, fi))
        seen = 0
        while c is not None and c.kind == 1:
            src = self.cels.get((li, c.link))
            if src is None:
                raise AseError(f"{os.path.basename(self.path)}: layer {self.layers[li].name!r} frame {fi}: linked cel points at "
                               f"frame {c.link}, which has no cel")
            c, seen = src, seen + 1
            if seen > len(self.frames):
                raise AseError("linked cels loop")
        return c

    def layer_image(self, li, fi):
        """The layer's cel on a full-canvas RGBA image (cropped to the canvas), cel opacity applied; None if no cel."""
        c = self.cel(li, fi)
        if c is None or c.rgba is None:
            return None
        out = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        out.paste(c.rgba, (c.x, c.y))  # paste clips to the canvas
        # clipped to the canvas without blending: the pixels are copied as they are
        if c.opacity != 255:
            a = out.getchannel("A").point(lambda v: mul(v, c.opacity))
            out.putalpha(a)
        return out

    def flatten(self, fi):
        """What Aseprite shows: visible layers bottom to top (a cel's z-index reorders), normal blend, layer x cel opacity."""
        items = []
        for ly in self.layers:
            if ly.is_group or ly.kind == 2 or not self.visible(ly):
                continue
            c = self.cel(ly.index, fi)
            if c is None or c.rgba is None:
                continue
            items.append((ly.index + self.cels[(ly.index, fi)].z, self.cels[(ly.index, fi)].z, ly))
        items.sort(key=lambda t: (t[0], t[1]))
        out = [[0, 0, 0, 0]] * (self.w * self.h)
        for _, _, ly in items:
            img = self.layer_image(ly.index, fi)
            op = ly.opacity if self.hflags & 1 else 255
            mode = BLENDS[ly.blend] if ly.blend < len(BLENDS) else str(ly.blend)
            if mode not in SIMPLE_BLENDS:
                n = f"layer {ly.name!r}: blend {mode} drawn as normal"
                if n not in self.notes:
                    self.notes.append(n)
                mode = "normal"
            src = img.getdata()
            for i, s in enumerate(src):
                if s[3]:
                    out[i] = blend(out[i], s, op, mode)
        img = Image.new("RGBA", (self.w, self.h))
        img.putdata([tuple(p) for p in out])
        return img


def mul(a, b):
    t = a * b + 128
    return (t + (t >> 8)) >> 8


SIMPLE_BLENDS = {
    "normal": None,
    "multiply": lambda b, s: mul(b, s),
    "screen": lambda b, s: b + s - mul(b, s),
    "darken": min,
    "lighten": max,
    "addition": lambda b, s: min(255, b + s),
    "subtract": lambda b, s: max(0, b - s),
    "difference": lambda b, s: abs(b - s),
    "exclusion": lambda b, s: b + s - 2 * mul(b, s),
    "overlay": lambda b, s: SIMPLE_BLENDS["hard_light"](s, b),
    "hard_light": lambda b, s: SIMPLE_BLENDS["screen"](b, 2 * s - 255) if s >= 128 else mul(b, 2 * s),
}


def blend(bk, s, layer_op, mode="normal"):
    """Aseprite's rgba blender: src over backdrop, straight alpha, src alpha x layer opacity."""
    sa = mul(s[3], layer_op) if layer_op != 255 else s[3]
    if sa == 0:
        return bk
    ba = bk[3]
    if ba == 0:
        return [s[0], s[1], s[2], sa]
    fn = SIMPLE_BLENDS[mode]
    # a blend function mixes the source with the backdrop where the backdrop is opaque (Aseprite's rgba blender)
    sc = s[:3] if fn is None else [(c * (255 - ba) + fn(b, c) * ba + 127) // 255 for b, c in zip(bk, s)]
    ra = sa + ba - mul(ba, sa)
    out = [bk[i] + int((sc[i] - bk[i]) * sa / ra) for i in range(3)]  # int() truncates toward zero, as C does (the user's PNGs show it)
    return out + [ra]


# ---------- names and slots ----------

def slug(s):
    s = re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")
    return s or "layer"


def layer_slugs(a):
    seen, out = {}, {}
    for ly in a.layers:
        s = slug(ly.name)
        seen[s] = seen.get(s, 0) + 1
        out[ly.index] = s if seen[s] == 1 else f"{s}-{seen[s]}"
    return out


def frame_stems(a):
    """Per frame: (tag or 'f', n) -> 'tag-n': n is the place in its first tag, or the absolute frame index when untagged."""
    out = []
    for fi in range(len(a.frames)):
        stem = f"f-{fi}"
        for t in a.tags:
            if t["from"] <= fi <= t["to"]:
                stem = f"{slug(t['name'])}-{fi - t['from']}"
                break
        out.append(stem)
    return out


# ---------- commands ----------

def load(path):
    try:
        return Ase(path)
    except AseError as e:
        sys.exit(f"ase: {e}")
    except OSError as e:
        sys.exit(f"ase: {e}")


def tree_lines(a):
    slugs = layer_slugs(a)
    out = []
    for ly in reversed(a.layers):  # top of the stack first, as Aseprite lists them
        eye = "o" if a.visible(ly) else "-"
        kind = "group" if ly.is_group else "tilemap" if ly.kind == 2 else "layer"
        cels = sorted(f for (li, f) in a.cels if li == ly.index)
        extra = "" if BLENDS[min(ly.blend, 18)] == "normal" else f" blend={BLENDS[min(ly.blend, 18)]}"
        extra += "" if ly.opacity == 255 else f" opacity={ly.opacity}"
        out.append(f"  {'  ' * ly.level}[{eye}] {ly.name!r} ({kind}, slug {slugs[ly.index]}){extra} cels on frames {cels}")
    return out


def cmd_info(args):
    a = load(args.file)
    print(f"{os.path.basename(a.path)}: {a.w}x{a.h}, {a.depth}-bit{' indexed' if a.depth == 8 else ''}, {len(a.frames)} frames, "
          f"sha1 {a.sha1[:10]}")
    print("frames (ms):", ", ".join(f"{i}:{d}" for i, d in enumerate(a.frames)))
    print("layers (top first):")
    print("\n".join(tree_lines(a)))
    print("tags:", "; ".join(f"{t['name']} {t['from']}-{t['to']} {t['dir']}" for t in a.tags) or "none")
    print(f"palette: {len(a.palette)} entries" + (f", transparent index {a.transparent}" if a.depth == 8 else ""))
    if a.slices:
        print("slices:", "; ".join(f"{s['name']} x{len(s['keys'])}" for s in a.slices))
    for n in a.notes:
        print("note:", n)


def export(a, out, quiet=False):
    """Write a PNG per layer per frame and a flat one per frame; returns {relative file: image}."""
    slugs, stems = layer_slugs(a), frame_stems(a)
    made = {}
    for ly in a.layers:
        if ly.is_group or ly.kind == 2:
            continue
        for fi in range(len(a.frames)):
            img = a.layer_image(ly.index, fi)
            if img is not None:
                made[f"{slugs[ly.index]}-{stems[fi]}.png"] = img
    for fi in range(len(a.frames)):
        made[f"_flat-{stems[fi]}.png"] = a.flatten(fi)
    if out:
        os.makedirs(out, exist_ok=True)
        for name, img in made.items():
            img.save(os.path.join(out, name))
    return made


def cmd_export(args):
    a = load(args.file)
    out = args.out or os.path.join(os.getcwd(), os.path.splitext(os.path.basename(args.file))[0])
    made = export(a, out)
    print(f"{len(made)} PNGs -> {out}")


def checker(w, h, s=8):
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(0, h, s):
        for x in range(0, w, s):
            c = (200, 200, 200, 255) if (x // s + y // s) % 2 else (150, 150, 150, 255)
            d.rectangle([x, y, x + s - 1, y + s - 1], fill=c)
    return img


def sheet(a, scale=4):
    from PIL import ImageFont
    font = ImageFont.load_default()
    stems = frame_stems(a)
    rows = [("[flat]", None)] + [(ly.name + ("  [hidden]" if not a.visible(ly) else ""), ly.index) for ly in a.layers if not ly.is_group and ly.kind != 2]
    lw, cw, ch, gap, head = 190, a.w * scale, a.h * scale, 4, 28
    W, H = lw + len(a.frames) * (cw + gap), head + len(rows) * (ch + gap)
    out = Image.new("RGBA", (W, H), (40, 40, 48, 255))
    d = ImageDraw.Draw(out)
    d.text((4, 4), f"{os.path.basename(a.path)} {a.w}x{a.h}", fill=(255, 255, 255, 255), font=font)
    for fi in range(len(a.frames)):
        d.text((lw + fi * (cw + gap) + 2, 14), f"{fi} {stems[fi]} {a.frames[fi]}ms", fill=(255, 220, 120, 255), font=font)
    bg = checker(cw, ch)
    for r, (label, li) in enumerate(rows):
        y = head + r * (ch + gap)
        d.text((4, y + 2), label[:30], fill=(255, 255, 255, 255), font=font)
        for fi in range(len(a.frames)):
            img = a.flatten(fi) if li is None else a.layer_image(li, fi)
            x = lw + fi * (cw + gap)
            cell = bg.copy()
            if img is not None:
                cell.alpha_composite(img.resize((cw, ch), Image.NEAREST))
            else:
                ImageDraw.Draw(cell).line([0, 0, cw, ch], fill=(120, 40, 40, 255))
            out.paste(cell, (x, y))
    return out


def cmd_sheet(args):
    a = load(args.file)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    sheet(a).convert("RGB").save(args.out)
    print(args.out)


# ---- slots: layer name -> component slot (docs/sprite-components.md section 3). No slot is invented: no match -> None. ----

SLOTS = ["head", "hair", "helmet", "torso", "arms", "legs", "boots", "gloves", "back", "weapon", "offhand", "fx"]  # section 3 (arms = arm_l + arm_r)
# first matching rule wins; rules are (regex on the lower-cased layer name, slot). Words are from section 3 and the arrivals' own names.
SLOT_RULES = [
    (r"\b(fx|slash|spark|glow|effect)\b", "fx"),
    (r"\b(hair|fringe|bangs|mane|hood)\b", "hair"),
    (r"\b(helm|helmet|hat|crown|circlet|visor|mask)\b", "helmet"),
    (r"\b(head|face|skull|eyes?)\b", "head"),
    (r"\b(glove|gauntlet|hand|hands|fist)\b", "gloves"),
    (r"\b(boot|boots|shoe|shoes|foot|feet)\b", "boots"),
    (r"\b(leg|legs|pants|trousers|skirt)\b", "legs"),
    (r"\b(arm|arms|sleeve|sleeves|shoulder)\b", "arms"),
    (r"\b(torso|chest|armou?r|shirt|robe|tunic|coat|vest|belt|bodice)\b", "torso"),
    (r"\b(cape|cloak|quiver|wings?|tail|pack|backpack|scarf)\b", "back"),
    (r"\b(shield|buckler|tome|book|lantern|offhand)\b", "offhand"),
    (r"\b(weapon|sword|blade|axe|bow|staff|wand|spear|lance|dagger|hammer|mace|club|rifle|gun|knife|katana|rod|pole)\b", "weapon"),
]
# Overrides, read off the contact sheets (ase-sheets, docs/imports.md): the user's layers are named "Layer N" and often hold
# several slots at once. {file: {layer name: slot | (slot, [covers]) }}. slot None with covers = a merged layer (split by hand to
# use); slot None without = unknown. Beats the rules. A layer holding other slots too lists them in "covers".
FIG = ["head", "torso", "legs"]
SLOT_OVERRIDES = {
    "Wander2HanderBase": {"Layer 1": (None, ["head", "legs"]), "Layer 5": ("torso", ["legs"]), "Layer 2": ("arms", []),
                          "Layer 3": (None, []), "Layer 4": ("weapon", [])},
    "Wander2HanderGuard": {"Layer 1": (None, FIG), "Layer 3": ("arms", []), "Layer 4": ("weapon", [])},
    "Wander2HanderShaded": {"Layer 1": (None, ["head", "legs"]), "Layer 5": ("torso", ["legs"]), "Layer 3": ("arms", []),
                            "Layer 4": ("weapon", [])},
    "Wander2HanderSwing": {"body": (None, FIG), "Layer 5": ("fx", [])},
    "Wander2HanderTriumph": {"Layer 1": (None, FIG), "Layer 3": ("arms", []), "Layer 4": ("weapon", ["arms"]), "Layer 5": (None, [])},
    "WanderLightRanger": {"Layer 2": (None, ["head", "helmet", "torso", "legs"]), "Layer 1": ("weapon", ["gloves"]),
                          "Weapon Arm": ("arms", ["boots"])},
    "FeralMartialJester": {"Layer 1": ("legs", []), "top": (None, ["head", "hair", "torso", "gloves"]), "weapon": ("weapon", ["boots"])},
    "Jestar": {"Layer 2": (None, ["head", "hair", "torso", "arms", "legs", "weapon", "fx"])},
    "WanderWarlock": {"Layer 1": (None, ["head", "helmet", "torso", "back", "legs"])},
    "ClayRogue": {"Flattened": (None, ["head", "helmet", "torso", "arms", "legs", "boots", "weapon"])},
    "hotpot": {"Layer 1": (None, ["head", "torso"]), "Layer 2": ("legs", [])},
}
# what a file is, where it is not a figure (default "figure"); sprite tags a file carries, from Assets/parts/sprite_tags.json only.
FILE_KIND = {"mapCraggyBend": "tile", "Jesssence": "glyph"}
FILE_TAGS = {"hotpot": ["monster"]}


def slot_for(file, name):
    """(slot or None, covers): the override table first, then the name rules."""
    ov = SLOT_OVERRIDES.get(file, {})
    if name in ov:
        return ov[name]
    low = name.lower()
    for rx, slot in SLOT_RULES:
        if re.search(rx, low):
            return slot, []
    return None, []


def source_files(src):
    return sorted(glob.glob(os.path.join(src, "*.aseprite")) + glob.glob(os.path.join(src, "*.ase")))


def manifest_for(a, file):
    slugs, stems = layer_slugs(a), frame_stems(a)
    layers = []
    for ly in a.layers:
        cels = sorted(f for (li, f) in a.cels if li == ly.index)
        slot, covers = (None, []) if ly.is_group else slot_for(file, ly.name)
        layers.append({
            "index": ly.index, "name": ly.name, "slug": slugs[ly.index], "group": a.group_path(ly),
            "kind": "group" if ly.is_group else "tilemap" if ly.kind == 2 else "layer",
            "visible": a.visible(ly), "blend": BLENDS[min(ly.blend, 18)], "opacity": ly.opacity,
            "slot": slot, "covers": covers, "tags": list(FILE_TAGS.get(file, [])), "frames": cels,
        })
    return {
        "file": file, "kind": FILE_KIND.get(file, "figure"), "source_sha1": a.sha1, "aliases": [], "size": [a.w, a.h], "depth": a.depth,
        "frames": [{"index": i, "duration": d, "stem": stems[i]} for i, d in enumerate(a.frames)],
        "layers": layers,
        "animations": {t["name"]: {"frames": list(range(t["from"], t["to"] + 1)), "durations": a.frames[t["from"]:t["to"] + 1],
                                   "direction": t["dir"]} for t in a.tags},
        "palette": ["#%02x%02x%02x" % p[:3] if p[3] == 255 else "#%02x%02x%02x%02x" % p for p in a.palette],
        "slices": a.slices, "notes": a.notes,
    }


def unique_sources(files):
    """[(path, [alias names])]: byte-identical files (a -Recovered copy, a renamed save) are imported once."""
    by = {}
    for path in files:
        with open(path, "rb") as f:
            by.setdefault(hashlib.sha1(f.read()).hexdigest(), []).append(path)
    out = []
    for paths in by.values():
        paths.sort(key=lambda p: ("Recovered" in p, len(os.path.basename(p)), p))
        out.append((paths[0], [os.path.splitext(os.path.basename(p))[0] for p in paths[1:]]))
    return sorted(out)


def cmd_import(args):
    files = source_files(args.src)
    if not files:
        sys.exit(f"ase: no .aseprite files in {args.src}")
    for path, aliases in unique_sources(files):
        name = os.path.splitext(os.path.basename(path))[0]
        a = load(path)
        out = os.path.join(IMPORTS, name)
        if os.path.isdir(out):
            for f in os.listdir(out):
                if f.endswith(".png") or f == "manifest.json":
                    os.remove(os.path.join(out, f))
        made = export(a, out)
        m = manifest_for(a, name)
        m["aliases"] = aliases
        with open(os.path.join(out, "manifest.json"), "w") as f:
            json.dump(m, f, indent=1)
            f.write("\n")
        print(f"{name}: {a.w}x{a.h}, {len(a.frames)} frames, {len(a.layers)} layers, {len(made)} PNGs" + (f" (same bytes: {', '.join(aliases)})" if aliases else ""))


def cmd_slots(args):
    rows = []
    for mp in sorted(glob.glob(os.path.join(IMPORTS, "*", "manifest.json"))):
        m = json.load(open(mp))
        for ly in m["layers"]:
            if ly["kind"] != "group":
                rows.append((m["file"], ly["name"], ly["slot"] or ("merged " + "+".join(ly["covers"]) if ly["covers"] else None)))
    for f, n, s in rows:
        print(f"{f:28} {n!r:34} {s}")
    nulls = sum(1 for r in rows if r[2] is None)
    merged = sum(1 for r in rows if r[2] and r[2].startswith("merged"))
    print(f"{len(rows)} layers: {len(rows) - nulls - merged} slotted, {merged} merged (slot null, covers listed), {nulls} unknown")


def cmd_check(args):
    bad, n = [], 0
    for mp in sorted(glob.glob(os.path.join(IMPORTS, "*", "manifest.json"))):
        d = os.path.dirname(mp)
        try:
            m = json.load(open(mp))
        except ValueError as e:
            bad.append(f"{mp}: does not parse ({e})")
            continue
        n += 1
        name = m.get("file", "?")
        for k in ("file", "size", "layers", "animations", "palette", "frames"):
            if k not in m:
                bad.append(f"{name}: manifest lacks {k}")
        for ly in m.get("layers", []):
            for sl in [ly.get("slot")] + ly.get("covers", []):
                if sl is not None and sl not in SLOTS:
                    bad.append(f"{name}: layer {ly['name']!r} has slot {sl!r}, not one of section 3's")
            for fi in ly.get("frames", []):
                p = os.path.join(d, f"{ly['slug']}-{m['frames'][fi]['stem']}.png")
                if not os.path.exists(p):
                    bad.append(f"{name}: missing {os.path.relpath(p, ROOT)}")
        for fr in m.get("frames", []):
            if not os.path.exists(os.path.join(d, f"_flat-{fr['stem']}.png")):
                bad.append(f"{name}: missing _flat-{fr['stem']}.png")
        for al in m.get("aliases", []):
            ap_ = os.path.join(args.src, al + ".aseprite")
            if os.path.exists(ap_) and hashlib.sha1(open(ap_, "rb").read()).hexdigest() != m.get("source_sha1"):
                bad.append(f"{name}: alias {al} no longer has the same bytes (re-run `ase.py import`)")
        src = os.path.join(args.src, name + ".aseprite")
        if not os.path.exists(src):
            continue
        try:
            a = Ase(src)
        except AseError as e:
            bad.append(f"{name}: source does not read: {e}")
            continue
        fresh = manifest_for(a, name)
        for k in ("source_sha1", "size", "frames", "animations", "palette"):
            if fresh[k] != m.get(k):
                bad.append(f"{name}: {k} differs from the source (re-run `ase.py import`)")
        if [(l["name"], l["visible"], l["group"], l["frames"]) for l in fresh["layers"]] != \
                [(l["name"], l["visible"], l["group"], l["frames"]) for l in m["layers"]]:
            bad.append(f"{name}: layers differ from the source")
        for fname, img in export(a, None).items():
            p = os.path.join(d, fname)
            if os.path.exists(p) and list(Image.open(p).convert("RGBA").getdata()) != list(img.getdata()):
                bad.append(f"{name}: {fname} differs from the source's pixels")
    for b in bad:
        print("ase check:", b)
    print(f"ase check: {n} manifests, {len(bad)} problems" + ("" if os.path.isdir(args.src) else " (arrivals absent: sources not compared)"))
    return 1 if bad else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("info"); p.add_argument("file"); p.set_defaults(fn=cmd_info)
    p = sub.add_parser("export"); p.add_argument("file"); p.add_argument("--out"); p.set_defaults(fn=cmd_export)
    p = sub.add_parser("sheet"); p.add_argument("file"); p.add_argument("out"); p.set_defaults(fn=cmd_sheet)
    for n, fn in (("import", cmd_import), ("check", cmd_check), ("slots", cmd_slots)):
        p = sub.add_parser(n); p.add_argument("--src", default=ARRIVALS); p.set_defaults(fn=fn)
    args = ap.parse_args()
    sys.exit(args.fn(args) or 0)


if __name__ == "__main__":
    main()
