#!/usr/bin/env python3
"""Gambeson sprite sheet cutter: one PNG per sprite, named by its average colour so a folder sorts by hue.

  python3 Util/sprites.py cut sortme/sheet-*.png [--out Assets/sorted] [--min-size 4] [--dry-run]
  python3 Util/sprites.py split <part.png...> [--out <dir>] [--min-size 8] [--replace]   # cut at one-pixel bridges
  python3 Util/sprites.py heads <folder|png...> [--out Assets/heads] [--match "unit-*,monster-*"] [--skip "*-head-*"] [--fraction 0.4] [--neck 0.75] [--all-parts]
  python3 Util/sprites.py contact <folder> [--csv names.csv --only low] [--cols 6] [--zoom 8] [--out <dir>]
  python3 Util/sprites.py name <folder> --csv names.csv [--to <dest>] [--source <cut folder>] [--dry-run]
  python3 Util/sprites.py review <folder>          # review.md + review.html + corrections.csv for a person to check names
  python3 Util/sprites.py name <folder> --corrections corrections.csv [--dry-run]   # apply the filled rows
  python3 Util/sprites.py check                    # synthetic sheet through both decoders; Assets/sorted names and imports

A sprite is an 8-connected island (diagonals attach) of pixels with alpha > 0, clipped to its bounding box.
Each lands in <out>/<sheet-stem>/<hex>-<colour>.png: hex is the alpha-weighted average RGB of its pixels,
colour the nearest of a small named palette (red orange yellow green cyan blue purple pink brown gray black
white), e.g. 7a3f2c-brown.png. A clash (same hex) gets -2, -3 in reading order (top to bottom, left to right).
The sheet is only read (decoded to RGBA in memory, never edited); re-running overwrites by name and leaves
stale files. Pillow decodes if importable (any mode); else a plain zlib reader (8-bit PNG only). Output is
always written with zlib. Godot imports the new PNGs on the next `godot --headless --path . --import`; commit
the .png.import beside each.

`contact` writes labelled, nearest-neighbour upscaled contact sheets (scratch, default a temp dir, never Assets/)
and an index.txt, for an agent to read and name sprites from; needs Pillow for the text labels. `name` applies a
names.csv (original,new[,confidence]) by copying (--to) or renaming in place; names must be lowercase kebab-case
(category-kind-descriptor.png), unique, every original present; re-running is a no-op. See .claude/skills/name-sprites.
"""
import argparse, csv, os, re, shutil, struct, sys, tempfile, zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = "Assets/sorted"
HEX_NAME = re.compile(r"^[0-9a-f]{6}-(red|orange|yellow|green|cyan|blue|purple|pink|brown|gray|black|white)(-\d+)?\.png$")
KEBAB_NAME = re.compile(r"^[a-z]+(-[A-Za-z0-9]+)+\.png$")  # category-kind-descriptor.png
PALETTE = {  # name: a typical RGB; nearest (redmean distance) wins
    "red": (200, 40, 40), "orange": (230, 140, 30), "yellow": (230, 210, 50), "green": (50, 160, 60),
    "cyan": (60, 200, 210), "blue": (50, 80, 200), "purple": (140, 60, 170), "pink": (240, 150, 190),
    "brown": (120, 75, 40), "gray": (128, 128, 128), "black": (15, 15, 15), "white": (240, 240, 240),
}


def die(msg):
    sys.exit("sprites.py: " + msg)


# ---- PNG in and out -------------------------------------------------------------------------------

def decode_plain(data):
    """(w, h, RGBA bytes) from a non-interlaced 8-bit PNG (gray, RGB, palette, gray+alpha, RGBA)."""
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        die("not a PNG")
    pos, idat, plte, trns, head = 8, [], b"", b"", None
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        pos += 12 + n
        if kind == b"IHDR":
            head = struct.unpack(">IIBBBBB", body)
        elif kind == b"PLTE":
            plte = body
        elif kind == b"tRNS":
            trns = body
        elif kind == b"IDAT":
            idat.append(body)
    w, h, depth, ctype, _, _, inter = head
    if depth != 8 or inter or ctype not in (0, 2, 3, 4, 6):
        die("this PNG needs Pillow (pip install pillow): only 8-bit, non-interlaced is read without it")
    ch = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    stride, raw = w * ch, zlib.decompress(b"".join(idat))
    rows, prev = [], bytearray(stride)
    for y in range(h):
        f, cur = raw[y * (stride + 1)], bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = cur[i - ch] if i >= ch else 0
            b, c = prev[i], (prev[i - ch] if i >= ch else 0)
            if f == 1: cur[i] = (cur[i] + a) & 255
            elif f == 2: cur[i] = (cur[i] + b) & 255
            elif f == 3: cur[i] = (cur[i] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                cur[i] = (cur[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(cur)
        prev = cur
    out = bytearray()
    for cur in rows:
        for x in range(w):
            px = cur[x * ch:(x + 1) * ch]
            if ctype == 6: out += px
            elif ctype == 4: out += bytes((px[0], px[0], px[0], px[1]))
            elif ctype == 2: out += bytes(px) + b"\xff"
            elif ctype == 0: out += bytes((px[0], px[0], px[0], 255))
            else: out += plte[px[0] * 3:px[0] * 3 + 3] + bytes((trns[px[0]] if px[0] < len(trns) else 255,))
    return w, h, bytes(out)


def load(path, plain=False):
    """(w, h, RGBA bytes) of the sheet, as a copy converted in memory."""
    if not plain:
        try:
            from PIL import Image
            im = Image.open(path).convert("RGBA")
            return im.width, im.height, im.tobytes()
        except ImportError:
            pass
    with open(path, "rb") as f:
        return decode_plain(f.read())


def encode(w, h, rgba):
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    raw = b"".join(b"\x00" + rgba[y * w * 4:(y + 1) * w * 4] for y in range(h))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")


# ---- finding and naming sprites ---------------------------------------------------------------------

def islands(w, h, rgba, keep=None, edges_only=False):
    """Lists of pixel indices, one per island of opaque pixels (pixels in `keep`, if given), in reading order.
    Islands are 8-connected (corner touches join), or 4-connected with edges_only."""
    seen = bytearray(w * h)
    out = []
    for start in range(w * h):
        if seen[start] or rgba[start * 4 + 3] == 0 or (keep is not None and start not in keep):
            continue
        seen[start] = 1
        stack, px = [start], []
        while stack:
            i = stack.pop()
            px.append(i)
            x, y = i % w, i // w
            for ny in (y - 1, y, y + 1):
                if 0 <= ny < h:
                    for nx in (x - 1, x, x + 1):
                        j = ny * w + nx
                        if edges_only and nx != x and ny != y:
                            continue
                        if 0 <= nx < w and not seen[j] and rgba[j * 4 + 3] and (keep is None or j in keep):
                            seen[j] = 1
                            stack.append(j)
        out.append(px)
    return out


def sprite_of(px, w, rgba):
    """One sprite dict (box, count, avg RGB, size, RGBA crop) for a list of pixel indices."""
    xs, ys = [i % w for i in px], [i // w for i in px]
    x0, y0, x1, y1 = min(xs), min(ys), max(xs), max(ys)
    crop = bytearray((x1 - x0 + 1) * (y1 - y0 + 1) * 4)
    wsum = [0, 0, 0]
    weight = 0
    for i in px:
        a = rgba[i * 4 + 3]
        o = ((i // w - y0) * (x1 - x0 + 1) + i % w - x0) * 4
        crop[o:o + 4] = rgba[i * 4:i * 4 + 4]
        weight += a
        for c in range(3):
            wsum[c] += rgba[i * 4 + c] * a
    avg = tuple(int(round(s / weight)) for s in wsum)
    return {"box": (x0, y0, x1, y1), "count": len(px), "avg": avg, "size": (x1 - x0 + 1, y1 - y0 + 1), "crop": bytes(crop)}


def find(w, h, rgba):
    """Sprites as dicts (box, count, avg RGB, RGBA crop), in reading order of their first pixel."""
    return [sprite_of(px, w, rgba) for px in islands(w, h, rgba)]


def split_islands(w, h, rgba, min_size=8):
    """Pieces of each island cut at its bridges: a pixel whose removal leaves two or more parts of at least
    min_size pixels each (two units touching by one pixel). The bridge pixel joins the part it touches most.
    Pieces are re-checked, so a chain of bridges splits fully. Returns lists of pixel indices."""
    def neighbours(i):
        x, y = i % w, i // w
        for ny in (y - 1, y, y + 1):
            for nx in (x - 1, x, x + 1):
                if (nx != x or ny != y) and 0 <= nx < w and 0 <= ny < h and rgba[(ny * w + nx) * 4 + 3]:
                    yield ny * w + nx

    def parts_without(px, cut):  # edge-connected: a corner touch is already a cut
        return islands(w, h, rgba, set(px) - {cut}, edges_only=True)

    todo, done = [list(p) for p in islands(w, h, rgba, edges_only=True)], []
    while todo:
        px = todo.pop()
        found = None
        if len(px) >= 2 * min_size:
            for cut in px:
                parts = parts_without(px, cut)
                if len(parts) >= 2 and sum(len(p) >= min_size for p in parts) >= 2:
                    found = (cut, [p for p in parts if len(p) >= min_size] + [p for p in parts if len(p) < min_size])
                    break
        if found is None:
            done.append(px)
            continue
        cut, parts = found
        touch = [len(set(neighbours(cut)) & set(p)) for p in parts]  # the bridge joins the part it touches most
        parts[max(range(len(parts)), key=lambda k: (touch[k], len(parts[k])))].append(cut)
        todo.extend(parts)
    # a fragment under min_size (a stray pixel, a thin edge) joins the piece it touches most, not a piece of its own
    for piece in [p for p in done if len(p) < min_size]:
        others = [q for q in done if q is not piece and len(q) >= min_size]
        if not others:
            continue
        rim = [n for i in piece for n in neighbours(i)]  # with repeats: a pixel touched twice counts twice
        sets = [set(q) for q in others]
        k = max(range(len(others)), key=lambda j: sum(1 for n in rim if n in sets[j]))
        best = others[k]
        if any(n in sets[k] for n in rim):
            best.extend(piece)
            done = [q for q in done if q is not piece]
    return sorted(done, key=lambda p: min(p))


def colour_name(rgb):
    def dist(p):
        r = (rgb[0] + p[0]) / 2
        return (2 + r / 256) * (rgb[0] - p[0]) ** 2 + 4 * (rgb[1] - p[1]) ** 2 + (2 + (255 - r) / 256) * (rgb[2] - p[2]) ** 2
    return min(PALETTE, key=lambda n: dist(PALETTE[n]))


def names(sprites):
    """Unique file names, in order: <hex>-<colour>.png, then -2, -3 on a clash."""
    used, out = {}, []
    for s in sprites:
        stem = "%02x%02x%02x-%s" % (*s["avg"], colour_name(s["avg"]))
        used[stem] = used.get(stem, 0) + 1
        out.append(stem + ("" if used[stem] == 1 else "-%d" % used[stem]) + ".png")
    return out


def cut_sheet(path, out_root, min_size=4, dry=False, plain=False, quiet=False):
    w, h, rgba = load(path, plain)
    sprites = [s for s in find(w, h, rgba) if s["count"] >= min_size]
    stem = os.path.splitext(os.path.basename(path))[0]
    folder = os.path.join(out_root, stem)
    files = names(sprites)
    if not dry:
        os.makedirs(folder, exist_ok=True)
        for s, f in zip(sprites, files):
            with open(os.path.join(folder, f), "wb") as fh:
                fh.write(encode(*s["size"], s["crop"]))
    quiet or print("%s: %dx%d, %d sprite(s) -> %s%s" % (path, w, h, len(sprites), folder, " (dry run)" if dry else ""))
    return files


def cut(a):
    for p in a.sheets:
        os.path.isfile(p) or die("no sheet " + p)
    for p in a.sheets:
        cut_sheet(p, a.out, a.min_size, a.dry_run)
    if not a.dry_run:
        print("next: godot --headless --path . --import, then commit the PNGs and their .import files")
    return 0


def split(a):
    """Cut each PNG at its one-pixel bridges (split_islands), writing the pieces as <hex>-<colour>.png beside it (or --out)."""
    for p in a.pngs:
        os.path.isfile(p) or die("no PNG " + p)
        w, h, rgba = load(p)
        pieces = [sprite_of(px, w, rgba) for px in split_islands(w, h, rgba, a.min_size)]
        out = a.out or os.path.dirname(os.path.abspath(p))
        files = names(pieces)
        print("%s: %d piece(s) -> %s%s" % (p, len(pieces), out, " (dry run)" if a.dry_run else ""))
        for s, f in zip(pieces, files):
            print("  %s %dx%d" % (f, *s["size"]))
            if not a.dry_run:
                os.makedirs(out, exist_ok=True)
                with open(os.path.join(out, f), "wb") as fh:
                    fh.write(encode(*s["size"], s["crop"]))
        if a.replace and not a.dry_run and pieces:
            os.remove(p)
            if os.path.exists(p + ".import"):
                os.remove(p + ".import")  # orphan: Godot writes new ones on import
            print("  removed %s" % p)
    if not a.dry_run:
        print("next: name the pieces (contact, names.csv, name), then godot --headless --path . --import")
    return 0


# ---- heads ------------------------------------------------------------------------------------------

def head_rows(w, h, rgba, fraction=0.4, neck=0.75):
    """(top, bottom, how) rows of the opaque bbox holding the head: down to the neck, the narrowest row below the head's
    widest row (in the top 60%) when it is under `neck` x that width; else `fraction` of the height (how = "fraction")."""
    cnt = [sum(1 for x in range(w) if rgba[(y * w + x) * 4 + 3] > 0) for y in range(h)]
    rows = [y for y in range(h) if cnt[y]]
    if not rows:
        return None
    top, bot = rows[0], rows[-1]
    H = bot - top + 1
    widest = max(range(top, top + max(1, int(H * 0.45))), key=lambda y: (cnt[y], -y))
    lim = top + max(widest - top + 2, int(H * 0.6))
    window = range(widest + 1, min(lim, bot))
    if window:
        n = min(window, key=lambda y: (cnt[y], y))
        if 0 < cnt[n] <= cnt[widest] * neck and n - top >= max(2, H * 0.15):
            return top, n - 1, "neck"
    return top, top + max(1, round(H * fraction)) - 1, "fraction"


def head_files(inputs, match, skip="*-head-*"):
    pats = [m.strip() for m in match.split(",") if m.strip()]
    out = []
    for i in inputs:
        if os.path.isdir(i):
            out += [os.path.join(i, f) for f in pngs(i)]
        else:
            os.path.isfile(i) or die("no PNG or folder " + i)
            out.append(i)
    import fnmatch
    nots = [m.strip() for m in skip.split(",") if m.strip()]
    return [f for f in out if (not pats or any(fnmatch.fnmatch(os.path.basename(f), q) for q in pats))
            and not any(fnmatch.fnmatch(os.path.basename(f), q) for q in nots)]


def heads(a):
    """Crop each unit sprite's head (top rows down to the neck) into <out>/<source-sheet>/<name>-head.png."""
    files = head_files(a.inputs, a.match, a.skip)
    files or die("no sprites match --match " + a.match)
    n = 0
    for f in files:
        w, h, rgba = load(f)
        r = head_rows(w, h, rgba, a.fraction, a.neck)
        if not r:
            continue
        y0, y1, how = r
        sub = rgba[y0 * w * 4:(y1 + 1) * w * 4]
        isl = islands(w, y1 - y0 + 1, sub)
        sp = sprite_of(max(isl, key=len) if a.main_only else [i for p in isl for i in p], w, sub)
        out = os.path.join(a.out, os.path.basename(os.path.dirname(os.path.abspath(f))))
        name = os.path.basename(f)[:-4] + "-head.png"
        print("%s: rows %d-%d of %d (%s) -> %s %dx%d" % (os.path.basename(f), y0, y1, h, how, name, *sp["size"]))
        if not a.dry_run:
            os.makedirs(out, exist_ok=True)
            with open(os.path.join(out, name), "wb") as fh:
                fh.write(encode(*sp["size"], sp["crop"]))
        n += 1
    print("%d head(s)%s; check with: contact <out>/<sheet> and reject bad crops" % (n, " (dry run)" if a.dry_run else ""))
    return 0


# ---- naming: contact sheets and names.csv ------------------------------------------------------------

def pngs(folder):
    os.path.isdir(folder) or die("no folder " + folder)
    return sorted(f for f in os.listdir(folder) if f.endswith(".png"))


def read_csv(path):
    os.path.isfile(path) or die("no csv " + path)
    with open(path, newline="") as f:
        rows = list(csv.DictReader(f))
    if not rows or not {"original", "new"} <= set(rows[0]):
        die("%s needs a header with original,new[,confidence]" % path)
    return rows


def contact(a):
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        die("contact needs Pillow for the labels (pip install pillow)")
    files = pngs(a.folder)
    info = {}
    if a.csv:
        info = {r["original"]: r for r in read_csv(a.csv)}
        if a.only:
            files = [f for f in files if f in info and (info[f].get("confidence") or "").strip().lower() == a.only]
    if not files:
        die("no sprites to show")
    ims = {f: Image.open(os.path.join(a.folder, f)).convert("RGBA") for f in files}
    cap = 224  # largest sprite edge in a cell, after zoom
    cell = min(cap, max(max(im.size) for im in ims.values()) * a.zoom)
    lab, pad = 40, 6
    cw, ch = cell + pad * 2, cell + lab + pad * 2
    per = a.cols * a.rows
    out = a.out or tempfile.mkdtemp(prefix="contact-")
    os.makedirs(out, exist_ok=True)
    index, paths = [], []
    for n in range(0, len(files), per):
        page = files[n:n + per]
        rows = (len(page) + a.cols - 1) // a.cols
        sheet = Image.new("RGBA", (cw * a.cols, ch * rows), (128, 128, 128, 255))
        d = ImageDraw.Draw(sheet)
        for k, f in enumerate(page):
            x0, y0 = (k % a.cols) * cw, (k // a.cols) * ch
            for cy in range(0, cell, 8):  # checker so dark and light sprites both show
                for cx in range(0, cell, 8):
                    if (cx // 8 + cy // 8) % 2:
                        d.rectangle([x0 + pad + cx, y0 + pad + cy, x0 + pad + cx + 7, y0 + pad + cy + 7], fill=(150, 150, 150, 255))
            im = ims[f]
            z = max(1, min(a.zoom, cell // max(im.size)))
            big = im.resize((im.width * z, im.height * z), Image.NEAREST)
            sheet.alpha_composite(big, (x0 + pad + (cell - big.width) // 2, y0 + pad + (cell - big.height) // 2))
            r = info.get(f, {})
            text = [f[:-4][:cw // 6], "%dx%d x%d" % (im.width, im.height, z)]
            if r.get("new"):
                text = [f[:-4][:cw // 6], "%s [%s]" % (r["new"][:-4][:cw // 6 - 6], r.get("confidence", ""))]
            d.text((x0 + pad, y0 + pad + cell + 4), "\n".join(text), fill=(0, 0, 0, 255))
            index.append("%s\tsheet-%02d.png\tr%dc%d\t%dx%d" % (f, n // per + 1, k // a.cols + 1, k % a.cols + 1, im.width, im.height))
        path = os.path.join(out, "sheet-%02d.png" % (n // per + 1))
        sheet.convert("RGB").save(path)
        paths.append(path)
    with open(os.path.join(out, "index.txt"), "w") as fh:
        fh.write("file\tcontact sheet\tcell\tsize\n" + "\n".join(index) + "\n")
    print("%d sprite(s) on %d sheet(s):" % (len(files), len(paths)))
    for p in paths + [os.path.join(out, "index.txt")]:
        print(p)
    return 0


def plan_names(folder, rows, to=None, source=None):
    """Validate a names.csv; (problems, [(original, new)] still to apply). Missing original with its new already there is done.
    In place, a missing original whose new is also missing was renamed by a person: with `source` (the folder it was copied
    from) its pixels find the file under its human name, which is kept and written back to the row (r["human"]); else skipped."""
    problems, todo, seen_new, seen_old = [], [], set(), set()
    here = set(pngs(folder))
    claimed = {(r.get("original") or "").strip() for r in rows} | {(r.get("new") or "").strip() for r in rows}
    for r in rows:
        o, n = (r.get("original") or "").strip(), (r.get("new") or "").strip()
        if not (KEBAB_NAME.match(n) or HEX_NAME.match(n)):  # as check accepts: an identity row (new == the cut name) is fine
            problems.append("%s: bad name %r (lowercase kebab-case category-kind-descriptor.png, or the cut <hex>-<colour>.png)" % (o, n))
        if n in seen_new:
            problems.append("%s: duplicate new name %s" % (o, n))
        if o in seen_old:
            problems.append("duplicate original %s" % o)
        seen_new.add(n)
        seen_old.add(o)
        if o in here:
            todo.append((o, n))
        elif to is not None:
            problems.append("%s: not in %s" % (o, folder))
        elif n not in here:  # human-renamed (or lost): never a failure, never overwritten
            r["human"] = ""
            if source and os.path.isfile(os.path.join(source, o)):
                with open(os.path.join(source, o), "rb") as fh:
                    want = fh.read()
                for h in sorted(here - claimed):
                    with open(os.path.join(folder, h), "rb") as fh:
                        if fh.read() == want:
                            r["human"] = h
                            break
    if to is None:  # a new name must not land on a file the csv does not move away
        movers = {o for o, _ in todo}
        for o, n in todo:
            if n in here and n not in movers and n != o:
                problems.append("%s: %s already exists" % (o, n))
    return problems, [(o, n) for o, n in todo if o != n or to is not None]


def keep_csv(path):
    """Godot would import names.csv as a translation (*.translation beside it); a keep import stops that."""
    if not keep_ok(path):
        with open(path + ".import", "w") as fh:
            fh.write('[remap]\n\nimporter="keep"\n')


def keep_ok(path):
    imp = path + ".import"
    return os.path.isfile(imp) and 'importer="keep"' in open(imp).read()


def name(a):
    if getattr(a, "corrections", None):
        return corrections(a)
    a.csv or die("name needs --csv or --corrections")
    rows = read_csv(a.csv)
    problems, todo = plan_names(a.folder, rows, a.to, getattr(a, "source", None))
    if problems:
        for p in problems:
            print(p)
        die("%d problem(s) in %s; nothing changed" % (len(problems), a.csv))
    for r in rows:
        if "human" in r:
            print("%s: %s" % (r["original"], "human-named %s, kept%s" % (r["human"], "" if a.dry_run else " (csv updated)") if r["human"]
                              else "not in %s under any known name, skipped" % a.folder))
            if r["human"] and not a.dry_run:
                r["new"] = r["human"]
    if not a.dry_run and any(r.get("human") for r in rows):
        cols = list(read_csv(a.csv)[0])
        with open(a.csv, "w", newline="") as fh:
            w = csv.DictWriter(fh, fieldnames=cols, extrasaction="ignore")
            w.writeheader()
            w.writerows(rows)
    if not a.dry_run and a.to is None:
        keep_csv(a.csv)
    if a.to is None:
        if not a.dry_run:
            stage = []
            for i, (o, n) in enumerate(todo):  # via temporary names so swaps and chains are safe
                t = os.path.join(a.folder, ".tmp-%d.png" % i)
                os.rename(os.path.join(a.folder, o), t)
                stage.append((t, n))
                if os.path.exists(os.path.join(a.folder, o + ".import")):
                    os.remove(os.path.join(a.folder, o + ".import"))  # orphan: Godot writes a new one on import
            for t, n in stage:
                os.rename(t, os.path.join(a.folder, n))
    else:
        if not a.dry_run:
            os.makedirs(a.to, exist_ok=True)
        for o, n in todo:
            a.dry_run or shutil.copyfile(os.path.join(a.folder, o), os.path.join(a.to, n))  # the .import is never copied
    for o, n in todo:
        print("%s -> %s" % (o, n))
    print("%d sprite(s) %s%s" % (len(todo), "copied" if a.to else "renamed", " (dry run)" if a.dry_run else ""))
    if not a.dry_run and todo:
        print("next: godot --headless --path . --import, then commit the PNGs and their .import files")
    return 0


# ---- review --------------------------------------------------------------------------------------

def confidences(folder):
    path = os.path.join(folder, "names.csv")
    if not os.path.isfile(path):
        return {}
    return {(r.get("new") or "").strip(): (r.get("confidence") or "").strip() for r in read_csv(path)}


def review(a):
    """review.md (VS Code preview), review.html (large pixelated, side by side) and a blank corrections.csv."""
    from html import escape
    files, conf = pngs(a.folder), confidences(a.folder)
    rows = [(f, conf.get(f, "")) for f in files]
    if a.low_first:
        order = {"low": 0, "medium": 1, "high": 2, "": 3}
        rows.sort(key=lambda r: (order.get(r[1], 3), r[0]))
    with open(os.path.join(a.folder, "review.md"), "w") as fh:
        fh.write("# Sprite review: %s\n\nFill `corrections.csv` (`file,new_name`; blank = keep). %d sprites.\n\n" % (os.path.basename(a.folder.rstrip("/")), len(rows)))
        fh.write("| image | name | confidence |\n|---|---|---|\n")
        for f, c in rows:
            fh.write("| ![%s](%s) | `%s` | %s |\n" % (f, f, f, c))
    with open(os.path.join(a.folder, "review.html"), "w") as fh:
        fh.write("<!doctype html><meta charset=utf-8><title>Sprite review</title><style>body{font:14px sans-serif;background:#ddd}"
                 ".g{display:flex;flex-wrap:wrap;gap:8px}.c{background:#fff;padding:6px;width:%dpx;text-align:center}"
                 ".c img{image-rendering:pixelated;max-width:100%%;max-height:%dpx;min-height:64px;object-fit:contain}"
                 ".low{outline:3px solid #d44}.medium{outline:3px solid #db4}</style><div class=g>\n" % (a.size, a.size))
        for f, c in rows:
            fh.write('<div class="c %s"><img src="%s"><br><b>%s</b><br><small>%s</small></div>\n' % (escape(c), escape(f, True), escape(f), escape(c)))
        fh.write("</div>\n")
    cpath = os.path.join(a.folder, "corrections.csv")
    if os.path.isfile(cpath) and not a.force:
        print("kept existing %s (--force to blank it)" % cpath)
    else:
        with open(cpath, "w", newline="") as fh:
            w = csv.writer(fh, lineterminator="\n")
            w.writerow(["file", "new_name"])
            w.writerows([f, ""] for f, _ in rows)
    keep_csv(cpath)
    print("wrote review.md, review.html, corrections.csv in %s (%d sprites)" % (a.folder, len(rows)))
    return 0


def text_files():
    """Text files that may name a sprite by path (skips .git, .godot)."""
    for d, ds, fs in os.walk(ROOT):
        ds[:] = [x for x in ds if x not in (".git", ".godot")]
        for f in fs:
            if f.endswith((".tres", ".tscn", ".gd", ".cfg", ".md", ".json", ".godot", ".txt")):
                yield os.path.join(d, f)


def corrections(a):
    """Apply filled corrections.csv rows (file,new_name): rename the png + .import, names.csv, and res:// references."""
    os.path.isfile(a.corrections) or die("no csv " + a.corrections)
    with open(a.corrections, newline="") as f:
        allrows = list(csv.DictReader(f))
    if allrows and not {"file", "new_name"} <= set(allrows[0]):
        die("%s needs a header file,new_name" % a.corrections)
    rows = [r for r in allrows if (r["new_name"] or "").strip()]
    here, problems, todo = set(pngs(a.folder)), [], []
    for r in rows:
        o, n = r["file"].strip(), r["new_name"].strip()
        if not n.endswith(".png"):
            n += ".png"
        if o not in here:
            problems.append("%s: not in %s" % (o, a.folder))
        elif not (KEBAB_NAME.match(n) or HEX_NAME.match(n)):
            problems.append("%s: bad name %r" % (o, n))
        elif n != o:
            todo.append((o, n))
    movers = {o for o, _ in todo}
    news = [n for _, n in todo]
    for o, n in todo:
        if news.count(n) > 1:
            problems.append("%s: duplicate new name %s" % (o, n))
        if n in here and n not in movers:
            problems.append("%s: %s already exists" % (o, n))
    if problems:
        for p in problems:
            print(p)
        die("%d problem(s); nothing changed" % len(problems))
    for o, n in todo:
        print("%s -> %s" % (o, n))
    print("%d sprite(s) %s" % (len(todo), "to rename (dry run)" if a.dry_run else "renamed"))
    if a.dry_run or not todo:
        return 0
    stage = []
    for i, (o, n) in enumerate(todo):
        t = os.path.join(a.folder, ".tmp-%d.png" % i)
        os.rename(os.path.join(a.folder, o), t)
        imp = os.path.join(a.folder, o + ".import")
        if os.path.exists(imp):
            os.remove(imp)  # orphan: Godot writes a new one on import
        stage.append((t, n))
    for t, n in stage:
        os.rename(t, os.path.join(a.folder, n))
    mapping = dict(todo)
    cpath = os.path.join(a.folder, "names.csv")
    if os.path.isfile(cpath):
        crow = read_csv(cpath)
        for r in crow:
            if r["new"] in mapping:
                r["new"] = mapping[r["new"]]
        with open(cpath, "w", newline="") as fh:
            w = csv.DictWriter(fh, fieldnames=list(crow[0]), extrasaction="ignore", lineterminator="\n")
            w.writeheader()
            w.writerows(crow)
    rel = os.path.relpath(os.path.abspath(a.folder), ROOT).replace(os.sep, "/")
    refs = 0
    for path in text_files():
        if path.startswith(os.path.abspath(a.folder) + os.sep):
            continue
        try:
            txt = open(path).read()
        except (UnicodeDecodeError, OSError):
            continue
        new = txt
        for o, n in todo:
            new = new.replace("%s/%s" % (rel, o), "%s/%s" % (rel, n))
        if new != txt:
            open(path, "w").write(new)
            refs += 1
            print("updated references in %s" % os.path.relpath(path, ROOT))
    print("%d file(s) with references updated; next: `review --force`, godot --headless --path . --import, commit" % refs)
    return 0


# ---- check ---------------------------------------------------------------------------------------

def check(_a=None):
    problems = []
    # a synthetic 12x6 sheet: a 2x2 red block; a green pair touching only diagonally; a lone blue speck;
    # a second red block (same hex, so -2); a pair of unequal alpha (weighted average).
    w, h = 12, 6
    px = bytearray(w * h * 4)

    def put(x, y, rgba):
        px[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes(rgba)
    for x, y in ((0, 0), (1, 0), (0, 1), (1, 1)):
        put(x, y, (200, 0, 0, 255))
    put(4, 0, (0, 160, 0, 255))
    put(5, 1, (0, 160, 0, 255))
    put(9, 5, (0, 0, 255, 255))
    for x, y in ((6, 3), (7, 3), (6, 4), (7, 4)):
        put(x, y, (200, 0, 0, 255))
    put(10, 0, (200, 200, 200, 200))
    put(11, 0, (0, 0, 0, 50))  # alpha-weighted: 200*200/250 = 160 (a0), not the plain 100
    sheet = encode(w, h, bytes(px))
    with tempfile.TemporaryDirectory() as tmp:
        src = os.path.join(tmp, "sheet-probe.png")
        with open(src, "wb") as f:
            f.write(sheet)
        # reading order of each sprite's first pixel; the speck (1 px) is cut by min-size 2
        want = ["c80000-red.png", "00a000-green.png", "a0a0a0-gray.png", "c80000-red-2.png"]
        got = {plain: cut_sheet(src, os.path.join(tmp, "o%d" % plain), 2, plain=plain, quiet=True) for plain in (True, False)}
        dflt = cut_sheet(src, os.path.join(tmp, "o3"), quiet=True)  # default 4: only the two 4-px blocks
        if dflt != ["c80000-red.png", "c80000-red-2.png"]:
            problems.append("default min-size cut %s, wanted the two blocks only" % dflt)
        kept = cut_sheet(src, os.path.join(tmp, "o2"), 1, quiet=True)  # --min-size 1 keeps the speck
        if len(kept) != len(want) + 1 or "0000ff-blue.png" not in kept:
            problems.append("--min-size 1 should keep the 1-px speck, got %s" % kept)
        if got[True] != want:
            problems.append("synthetic sheet cut to %s, wanted %s" % (got[True], want))
        if got[True] != got[False]:
            problems.append("Pillow and the plain decoder disagree: %s vs %s" % (got[False], got[True]))
        for f in got[True]:
            with open(os.path.join(tmp, "o1", "sheet-probe", f), "rb") as fh:
                size = decode_plain(fh.read())[:2]
            if f.startswith("00a000") and size != (2, 2):
                problems.append("diagonal pair clipped to %s, wanted 2x2" % (size,))
            if f.startswith("c80000-red.png") and size != (2, 2):
                problems.append("block clipped to %s, wanted 2x2" % (size,))
    # name: a swap through temporary names, a copy that skips .import, a no-op re-run, and a bad name rejected
    with tempfile.TemporaryDirectory() as tmp:
        d = os.path.join(tmp, "s")
        os.makedirs(d)
        for f, c in (("aaaaaa-gray.png", 1), ("bbbbbb-gray.png", 2)):
            with open(os.path.join(d, f), "wb") as fh:
                fh.write(encode(1, 1, bytes((c, 0, 0, 255))))
        open(os.path.join(d, "aaaaaa-gray.png.import"), "w").close()
        swap = os.path.join(tmp, "swap.csv")
        with open(swap, "w") as fh:
            fh.write("original,new,confidence\naaaaaa-gray.png,unit-head-b.png,high\nbbbbbb-gray.png,unit-head-a.png,low\n")
        bad = os.path.join(tmp, "bad.csv")
        with open(bad, "w") as fh:
            fh.write("original,new\naaaaaa-gray.png,Unit_Head.png\nbbbbbb-gray.png,unit-head-a.png\n")
        ns = argparse.Namespace(folder=d, csv=swap, to=os.path.join(tmp, "auto"), dry_run=False)
        with open(os.devnull, "w") as dn:
            sys.stdout, real = dn, sys.stdout
            try:
                name(ns)
                copied = sorted(os.listdir(ns.to))
                ns.to = None
                name(ns)
                name(ns)  # re-run: nothing left to do
                if plan_names(d, read_csv(bad))[0] == []:
                    problems.append("name accepted the bad name Unit_Head.png")
                if any("bad name" in x for x in plan_names(d, [{"original": "729f95-gray.png", "new": "729f95-gray.png"}])[0]):
                    problems.append("name rejected an identity row (new is the <hex>-<colour>.png cut name)")
            finally:
                sys.stdout = real
        if copied != ["unit-head-a.png", "unit-head-b.png"]:
            problems.append("name --to copied %s" % copied)
        with open(os.path.join(d, "unit-head-b.png"), "rb") as fh:
            if decode_plain(fh.read())[2][0] != 1 or sorted(os.listdir(d)) != ["unit-head-a.png", "unit-head-b.png"]:
                problems.append("name in place did not rename aaaaaa-gray.png -> unit-head-b.png cleanly: %s" % sorted(os.listdir(d)))
        # a person renamed a file in the -auto folder: kept, csv updated, no failure
        os.rename(os.path.join(d, "unit-head-b.png"), os.path.join(d, "unit-sm-head-sandy.png"))
        with open(os.path.join(d, "unit-head-b.png.import"), "w"):
            pass
        os.remove(os.path.join(d, "unit-head-b.png.import"))
        human = argparse.Namespace(folder=d, csv=swap, to=None, dry_run=False, source=os.path.join(tmp, "src"))
        os.makedirs(human.source)
        with open(os.path.join(human.source, "aaaaaa-gray.png"), "wb") as fh:
            fh.write(encode(1, 1, bytes((1, 0, 0, 255))))
        with open(swap, "w") as fh:
            fh.write("original,new,confidence\naaaaaa-gray.png,unit-head-b.png,high\n")
        with open(os.devnull, "w") as dn:
            sys.stdout, real = dn, sys.stdout
            try:
                name(human)
            finally:
                sys.stdout = real
        if "unit-sm-head-sandy.png" not in open(swap).read() or sorted(os.listdir(d)) != ["unit-head-a.png", "unit-sm-head-sandy.png"]:
            problems.append("name overwrote or lost a human-renamed file: %s" % sorted(os.listdir(d)))
    # split: two 3x3 blocks joined by one pixel come apart, and every pixel is kept (the bridge joins one side)
    w, h = 7, 3
    px = bytearray(w * h * 4)
    for x, y in [(x, y) for x in range(3) for y in range(3)] + [(3, 1)] + [(x, y) for x in range(4, 7) for y in range(3)]:
        px[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes((9, 9, 9, 255))
    pieces = split_islands(w, h, bytes(px), 4)
    if len(pieces) != 2 or sum(len(p) for p in pieces) != 19 or min(len(p) for p in pieces) < 9:
        problems.append("split: 3x3 + bridge + 3x3 gave %s, wanted two pieces keeping all 19 pixels" % [len(p) for p in pieces])
    # the committed output: every name is <hex>-<colour>[-n].png or descriptive kebab-case, and imported
    sorted_dir = os.path.join(ROOT, OUT)
    for dirpath, _, files in os.walk(sorted_dir):
        for f in files:
            if f.endswith(".png"):
                rel = os.path.relpath(os.path.join(dirpath, f), ROOT)
                if not (HEX_NAME.match(f) or KEBAB_NAME.match(f)):
                    problems.append("%s: not named <hex>-<colour>.png or category-kind-descriptor.png (Util/sprites.py cut, name)" % rel)
                if f == "names.csv" and not keep_ok(os.path.join(dirpath, f)):
                    problems.append("%s: not a keep import (Godot would write *.translation; sprites.py name sets it)" % rel)
                if not os.path.exists(os.path.join(dirpath, f + ".import")) and f != "names.csv":
                    problems.append("%s: not imported (godot --headless --path . --import)" % rel)
    for p in problems:
        print(p)
    print("sprites.py check: %s" % ("%d problem(s)" % len(problems) if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("cut", help="cut sheets into one PNG per sprite, named by average colour")
    c.add_argument("sheets", nargs="+", help="sheet PNGs (read only)")
    c.add_argument("--out", default=os.path.join(ROOT, OUT), help="output root (default Assets/sorted; a folder per sheet)")
    c.add_argument("--min-size", type=int, default=4, help="skip islands under this many pixels, so area < 4 is skipped by default (1 keeps every speck)")
    c.add_argument("--dry-run", action="store_true", help="list, write nothing")
    sp = sub.add_parser("split", help="cut PNGs at one-pixel bridges (two sprites touching by a pixel) into one PNG per piece")
    sp.add_argument("pngs", nargs="+", help="sprite PNGs (a folder's parts, e.g. monster-part-1.png)")
    sp.add_argument("--out", help="output folder (default: beside each PNG)")
    sp.add_argument("--min-size", type=int, default=8, help="a piece needs at least this many pixels to be cut off; smaller fragments join their neighbour")
    sp.add_argument("--replace", action="store_true", help="delete each source PNG once it is split")
    sp.add_argument("--dry-run", action="store_true")
    hd = sub.add_parser("heads", help="crop each unit sprite's head (down to the neck) into Assets/heads/<sheet>/<name>-head.png")
    hd.add_argument("inputs", nargs="+", help="sprite folders or PNGs")
    hd.add_argument("--out", default=os.path.join(ROOT, "Assets/heads"), help="output root (gitignored; a folder per source sheet)")
    hd.add_argument("--match", default="unit-*,monster-*", help="comma list of filename globs to take (default unit-*,monster-*; '' = all)")
    hd.add_argument("--skip", default="*-head-*", help="globs to leave out (default *-head-*: sprites that already are heads)")
    hd.add_argument("--fraction", type=float, default=0.4, help="fallback head height as a fraction of the sprite when no neck is found")
    hd.add_argument("--neck", type=float, default=0.75, help="a neck is a row narrower than this x the head's widest row")
    hd.add_argument("--all-parts", dest="main_only", action="store_false", help="keep every island in the crop (default: only the largest, which drops a held weapon or loose hand)")
    hd.add_argument("--dry-run", action="store_true")
    t = sub.add_parser("contact", help="labelled, upscaled contact sheets of a sprite folder (scratch output; needs Pillow)")
    t.add_argument("folder")
    t.add_argument("--csv", help="names.csv (original,new,confidence): labels show the proposed name")
    t.add_argument("--only", choices=["low", "medium", "high"], help="with --csv: only rows of this confidence")
    t.add_argument("--cols", type=int, default=6)
    t.add_argument("--rows", type=int, default=4, help="rows per sheet")
    t.add_argument("--zoom", type=int, default=8)
    t.add_argument("--out", help="output dir (default: a new temp dir)")
    n = sub.add_parser("name", help="copy (--to) or rename in place each original to its new name from a names.csv")
    n.add_argument("folder")
    n.add_argument("--csv")
    n.add_argument("--corrections", help="a filled corrections.csv (file,new_name) from `review`: renames in place, updates names.csv and res:// references")
    n.add_argument("--to", help="copy into this folder instead of renaming; the source is untouched")
    n.add_argument("--source", help="the folder the sprites were copied from: finds a file a person renamed, by its pixels, and keeps its name")
    n.add_argument("--dry-run", action="store_true")
    rv = sub.add_parser("review", help="review.md, review.html and a blank corrections.csv for a person to check a folder's names")
    rv.add_argument("folder")
    rv.add_argument("--size", type=int, default=160, help="html card size in px (default 160)")
    rv.add_argument("--low-first", action="store_true", help="list low-confidence sprites first (default: by name)")
    rv.add_argument("--force", action="store_true", help="blank an existing corrections.csv")
    sub.add_parser("check", help="synthetic sheet through both decoders; Assets/sorted names and imports")
    a = ap.parse_args()
    sys.exit({"cut": cut, "split": split, "heads": heads, "contact": contact, "name": name, "review": review, "check": check}[a.cmd](a))


if __name__ == "__main__":
    main()
