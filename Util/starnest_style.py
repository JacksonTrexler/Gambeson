#!/usr/bin/env python3
"""The Starnest style guide's tiles (docs/folk/demo.md), AI-made art and data:

  python3 Util/starnest_style.py build   ramps (Assets/tiles/ramps.json: circuit, rock, sym), the prop patterns and words
                                         (Assets/tiles/tiles.d/40-starnest.json), the parts (Assets/tiles/parts/), the star
                                         terrains' looks (startile, cracked startile, starpane, generator) and Purple Rock
                                         through Util/tile.py; the seven powered tiles through `Util/god tile` (their recipes)
  python3 Util/starnest_style.py sheet <out.png>   the labelled sheet: every tile, rock and the rock / void / circuit blends

Jackson, Dec 27 (verbatim): "artificial star tiles / circuits are a little bit like boardgame tiles: think green square white plus
on it, smooth yellow tiles for star tiles with star pattern, aether or celestial glass for starpanes. Generators have orange power
star symbol on them. / Include chunks of plain purple rock the circuits embed into: they bleed into the rocks the tiles infest but
freestanding / next to one another clean boundaries of grid tile system."

A circuit tile is a smooth face (ground `circuitface`), a bevel (prop `bevel` / `starface`, drawn in the face's own ramp by its
`ground` slot) and a bold symbol (prop `sym_*`, its own ramp); its edge `edge_grid` is a grid edge (TilePart.grid): it covers its
own cells as clean squares over anything, and creeps (`bleeds`, `bleed`) only into the Purple Rock ground.
"""
import json, math, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "Util"))

# ---- ramps: dark outline / shadow, side, face, highlight (a face is tone 2) ----
RAMPS = {
    "circuit": {
        "star": ["#6a4210", "#b8801c", "#f0c034", "#fde894"],      # startile: smooth yellow
        "cracked": ["#5a3a14", "#94661c", "#c49a34", "#e8cc78"],   # the broken startile: duller
        "aether": ["#121a40", "#26387a", "#34509a", "#a4e0f6"],    # starpane: celestial glass
        "generator": ["#17152a", "#2c2a46", "#403e62", "#77749a"], # generator: dark steel, its orange power star
        "heal": ["#0f3a1c", "#1d6a32", "#2c9a48", "#86dc98"],      # green square, white plus
        "empower": ["#4a0f12", "#8a1e22", "#c4362c", "#f28c6c"],   # red, white double chevron
        "protect": ["#0f1f4c", "#1e3e8c", "#3866cc", "#94b8f8"],   # blue, white shield
        "energize": ["#08383e", "#0e6c74", "#16a2aa", "#8aeeee"],  # teal, white bolt
        "debuff": ["#121216", "#22222a", "#34343e", "#5c5c6a"],    # slate, amber down arrow
        "daze": ["#180a1e", "#2c1436", "#441e58", "#723c8c"],      # plum, pink spiral
        "damage": ["#160707", "#2a0d0d", "#401313", "#6a2020"],    # black-red, red skull
    },
    "rock": {"purple": ["#33274a", "#4a3a66", "#614e85", "#7d68a4"]},
    "sym": {
        "white": ["#2a2a36", "#9aa0b0", "#eef1f7", "#ffffff"],
        "orange": ["#3e1606", "#b44a14", "#ff8a26", "#ffd08a"],
        "amber": ["#2e1a04", "#a8640e", "#f2a21e", "#ffe07a"],
        "pink": ["#2e0e22", "#a03a78", "#f26cc0", "#ffc8ec"],
        "red": ["#2a0606", "#9a1616", "#f03232", "#ff9a8a"],
    },
}

# ---- symbols: '#' tone 3, '+' tone 2, '-' tone 1; a tone-0 drop shadow (1, 1) is added where nothing is ----
SYM_ART = {
    "plus": [
        "....#####....",
        "....#####....",
        "....#####....",
        "....#####....",
        "#############",
        "#############",
        "#############",
        "#############",
        "#############",
        "....#####....",
        "....#####....",
        "....#####....",
        "....#####....",
    ],
    "chevrons": [
        "......#......",
        ".....###.....",
        "....#####....",
        "...#######...",
        "..####.####..",
        ".####...####.",
        "####..#..####",
        "###..###..###",
        "##..#####..##",
        "#..###.###..#",
        "..###...###..",
        ".###.....###.",
        "###.......###",
    ],
    "shield": [
        "#############",
        "######-######",
        "######-######",
        "######-######",
        "-------------",
        "######-######",
        "######-######",
        ".#####-#####.",
        ".#####-#####.",
        "..####-####..",
        "...###-###...",
        "....##-##....",
        ".....#-#.....",
        "......#......",
    ],
    "bolt": [
        "......######",
        ".....######.",
        "....######..",
        "...######...",
        "..######....",
        ".##########.",
        "##########..",
        "....#####...",
        "...#####....",
        "...####.....",
        "..####......",
        "..###.......",
        ".###........",
        ".##.........",
    ],
    "arrow_down": [
        "...#######...",
        "...#######...",
        "...#######...",
        "...#######...",
        "...#######...",
        "#############",
        ".###########.",
        "..#########..",
        "...#######...",
        "....#####....",
        ".....###.....",
        "......#......",
    ],
    "spiral": [
        "...#######...",
        "..##.....##..",
        ".##.......##.",
        "##..#####..##",
        "#..##...##..#",
        "#..#..#..#..#",
        "#..#..##.#..#",
        "#..##....#..#",
        "##..######..#",
        ".##........##",
        "..##......##.",
        "...########..",
    ],
    "skull": [
        "...#######...",
        "..#########..",
        ".###########.",
        ".###########.",
        ".##...#...##.",
        ".##...#...##.",
        ".###.###.###.",
        "..####.####..",
        "..#########..",
        "...#######...",
        "...#.#.#.#...",
        "...#######...",
    ],
}


def star_points(cx, cy, ro, ri, n=5, rot=-math.pi / 2):
    pts = []
    for i in range(2 * n):
        r = ro if i % 2 == 0 else ri
        a = rot + i * math.pi / n
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def inside(poly, x, y):
    c = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            c = not c
        j = i
    return c


def star_art(size, ro, ri, ch="#"):
    c = (size - 1) / 2.0
    poly = star_points(c, c + 0.6, ro, ri)
    return ["".join(ch if inside(poly, x, y) else "." for x in range(size)) for y in range(size)]


SYM_ART["power_star"] = star_art(17, 8.6, 3.7)


def tones(art, shadow=True):  # ascii art -> prop rows of tones 0-3 ('.' clear): '#' fill tone 2, lit tone 3 on its top-left rim, a tone-0 drop shadow down-right
    H, W = len(art), max(len(r) for r in art)
    grid = [["."] * (W + 1) for _ in range(H + 1)]
    m = {"#": "2", "+": "2", "-": "1"}
    solid = lambda x, y: 0 <= y < H and 0 <= x < len(art[y]) and art[y][x] in m
    for y, row in enumerate(art):
        for x, c in enumerate(row):
            if c in m:
                grid[y][x] = "3" if c == "#" and (not solid(x, y - 1) or not solid(x - 1, y)) else m[c]
    if shadow:
        for y, row in enumerate(art):
            for x, c in enumerate(row):
                if c in m and grid[y + 1][x + 1] == ".":
                    grid[y + 1][x + 1] = "0"
    return ["".join(r) for r in grid]


def bevel(star=False, cracks=False):  # the 32 x 32 face of a board-game tile: an outline, a lit top-left, a thick lower side
    N = 32
    g = [["."] * N for _ in range(N)]
    for y in range(N):
        for x in range(N):
            if x == 0 or y == 0 or x == N - 1 or y == N - 1:
                g[y][x] = "0"
            elif y >= N - 3 or x == N - 2:
                g[y][x] = "1"
            elif y == 1 or x == 1:
                g[y][x] = "3"
    g[N - 3][1] = "1"  # (the light stops where the side begins)
    for y in (1,):
        g[y][N - 2] = "1"
    if star:  # an embossed star in the middle, twinkles toward the corners
        s = star_art(11, 5.4, 2.3)
        for y, row in enumerate(s):
            for x, c in enumerate(row):
                if c == "#":
                    X, Y = x + 10, y + 9
                    g[Y][X] = "3"
        for y, row in enumerate(s):
            for x, c in enumerate(row):
                X, Y = x + 11, y + 10
                if c == "#" and g[Y][X] == ".":
                    g[Y][X] = "1"
        for cx, cy in ((6, 6), (25, 6), (6, 24), (25, 24)):
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                g[cy + dy][cx + dx] = "3"
            g[cy + 1][cx + 1] = "1"
    if cracks:  # the broken startile: a jagged split corner to corner
        path = [(4, 5), (5, 6), (6, 6), (7, 7), (8, 8), (9, 8), (10, 9), (11, 10), (12, 11), (13, 11), (14, 12), (15, 13), (16, 14),
                (17, 15), (17, 16), (18, 17), (19, 18), (20, 18), (21, 19), (22, 20), (23, 21), (24, 22), (25, 23), (26, 24), (27, 26),
                (12, 12), (11, 13), (10, 14), (9, 15), (8, 16), (20, 17), (21, 16), (22, 15), (23, 14)]
        for x, y in path:
            g[y][x] = "0"
            if g[y + 1][x] == ".":
                g[y + 1][x] = "3"
    return ["".join(r) for r in g]


PROPS = {
    "bevel": bevel(),
    "starface": bevel(star=True),
    "crackface": bevel(cracks=True),
}
for k, art in SYM_ART.items():
    PROPS["sym_" + k] = tones(art)


# ---- parts: id -> (kind, shown name, slots, settings) ----
SYMS = {  # symbol part -> (pattern, its ramp, the sigil word it says)
    "sym_plus": ("sym_plus", "sym.white", "heal"),
    "sym_chevrons": ("sym_chevrons", "sym.white", "empower"),
    "sym_shield": ("sym_shield", "sym.white", "protect"),
    "sym_bolt": ("sym_bolt", "sym.white", "energize"),
    "sym_arrow_down": ("sym_arrow_down", "sym.amber", "debuff"),
    "sym_spiral": ("sym_spiral", "sym.pink", "daze"),
    "sym_skull": ("sym_skull", "sym.red", "damage"),
    "sym_power_star": ("sym_power_star", "sym.orange", None),
}
SYM_NAMES = {"sym_plus": "Plus symbol", "sym_chevrons": "Chevron symbol", "sym_shield": "Shield symbol", "sym_bolt": "Bolt symbol",
             "sym_arrow_down": "Down arrow symbol", "sym_spiral": "Spiral symbol", "sym_skull": "Skull symbol",
             "sym_power_star": "Power star symbol"}
PARTS = {
    "circuitface": ("ground", "Circuit face", {"ground": "circuit.star"}, {"scale": 4, "octaves": 1, "cuts": "-1.0,-0.5,1.5", "noise_seed": 409}),
    "glassface": ("ground", "Aether glass", {"ground": "circuit.aether"}, {"scale": 4, "octaves": 2, "gain": 0.4, "cuts": "-1.0,0.5,0.9", "noise_seed": 441}),
    "purplerock": ("ground", "Purple rock", {"ground": "rock.purple"}, {"scale": 8, "octaves": 2, "gain": 0.5, "cuts": "0.3,0.5,0.74", "noise_seed": 421}),
    "bevel": ("prop", "Bevel", {"ground": "circuit.star"}, {"pattern": "bevel", "noise_seed": 431}),
    "starface": ("prop", "Star face", {"ground": "circuit.star"}, {"pattern": "starface", "noise_seed": 433}),
    "crackface": ("prop", "Cracked face", {"ground": "circuit.cracked"}, {"pattern": "crackface", "noise_seed": 439}),
    "edge_grid": ("edge", "Grid edge", {}, {"grid": "true", "bleeds": "purplerock", "bleed": 0.16, "rough": 0.3, "lumps": 4,
                                           "min_island": 8, "noise_seed": 443}),
    "edge_rock": ("edge", "Rock edge", {}, {"rough": 0.3, "lumps": 4, "min_island": 3, "noise_seed": 449}),
}
for pid, (pat, rp, _w) in SYMS.items():
    PARTS[pid] = ("prop", SYM_NAMES[pid], {"sym": rp}, {"pattern": pat, "noise_seed": 450 + len(PARTS)})

# the star terrains' looks (tile.py art): id -> (parts, edge, priority, ground ramp)
LOOKS = {
    "startile": (["circuitface", "starface"], "edge_grid", 5, "circuit.star"),
    "cracked_startile": (["circuitface", "crackface"], "edge_grid", 5, "circuit.cracked"),
    "starpane": (["glassface", "starmotes", "gleam", "bevel"], "edge_grid", 5, "circuit.aether"),
    "generator": (["circuitface", "bevel", "sym_power_star"], "edge_grid", 6, "circuit.generator"),
    "purple_rock": (["purplerock"], "edge_rock", 1, None),
}
# the seven powered tiles (Util/god tile, the words as before: their names and turn-end words kept)
POWERED = [
    ("Healing Star ??", "circuit.heal", "sym_plus", "heal"),
    ("Empowering Star ??", "circuit.empower", "sym_chevrons", "empower"),
    ("Warding Star ??", "circuit.protect", "sym_shield", "protect"),
    ("Energizing Star ??", "circuit.energize", "sym_bolt", "energize"),
    ("Withering Star ??", "circuit.debuff", "sym_arrow_down", "debuff"),
    ("Dazing Star ??", "circuit.daze", "sym_spiral", "daze"),
    ("Searing Star ??", "circuit.damage", "sym_skull", "damage"),
]
WORDS = {"boardgame": ["ground circuitface", "edge grid", "over 5", "part bevel"]}  # one word: a board-game circuit tile


def run(*cmd):
    print("+", " ".join(cmd))
    subprocess.run(cmd, cwd=ROOT, check=True)


def build():
    rp = os.path.join(ROOT, "Assets/tiles/ramps.json")
    d = json.load(open(rp))
    for fam, rs in RAMPS.items():
        d["materials"].setdefault(fam, {}).update(rs)
    json.dump(d, open(rp, "w"), indent=2)
    open(rp, "a").write("\n")
    data = {
        "_doc": "The Starnest style guide's tiles (Util/starnest_style.py writes this; docs/folk/demo.md). props: a circuit tile's bevel "
                "(bevel, starface, crackface: 32 x 32, in its face's own ramp) and the symbols (sym_*: a tone-2 fill lit top-left, a tone-0 "
                "drop shadow). sigil_shown: word -> parts that already say it (a board-game tile's own symbol): the dresser adds no sigil "
                "over them (TileCompose.dress). words.adjectives.boardgame: a board-game circuit tile in one word. AI-made.",
        "ai": True,
        "props": PROPS,
        "sigil_shown": dict({w: [pid] for pid, (_p, _r, w) in SYMS.items() if w}, energize=["sym_bolt", "sym_power_star"]),  # (a generator's power siphon says energize: its power star says it)
        "words": {"adjectives": WORDS},
    }
    with open(os.path.join(ROOT, "Assets/tiles/tiles.d/40-starnest.json"), "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    for pid, (kind, name, slots, sets) in PARTS.items():
        cmd = ["python3", "Util/tile.py", "part", pid, "--kind", kind, "--name", name]
        for k, v in slots.items():
            cmd += ["--slot", "%s=%s" % (k, v)]
        for k, v in sets.items():
            cmd += ["--set", "%s=%s" % (k, v)]
        run(*cmd)
    if not os.path.exists(os.path.join(ROOT, "Terrain/purple_rock.tres")):  # Jackson's words: "plain purple rock" (a name he gave)
        run("python3", "Util/tile.py", "new", "purple_rock", "--name", "Purple Rock", "--human", "--tags", "rock,stone", "--color", "#47375f")
    for tid, (parts, edge, pri, ground) in LOOKS.items():
        cmd = ["python3", "Util/tile.py", "art", tid, "--parts", ",".join(parts), "--edge", edge, "--priority", str(pri)]
        if ground:
            cmd += ["--ramp", "ground=%s" % ground]
        run(*cmd)
    for name, ramp, sym, word in POWERED:  # (god tile refuses a name that's taken: the old tile goes first; its gid changes)
        tid = name.replace(" ??", "").lower().replace(" ", "_")
        for f in ("Terrain/%s.tres" % tid, "Terrain/%s.recipe.json" % tid):
            if os.path.exists(os.path.join(ROOT, f)):
                os.remove(os.path.join(ROOT, f))
        run("Util/god", "tile", name, "boardgame", ramp, "glowy", sym, "--on-turn-end", word, "--agent")
    run("python3", "Util/tileforge.py", "render")
    blend_ref()


if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "preview":
    from PIL import Image
    tiles = [("star", "starface", None), ("aether", "bevel", None), ("generator", "bevel", ("orange", "sym_power_star")),
             ("heal", "bevel", ("white", "sym_plus")), ("empower", "bevel", ("white", "sym_chevrons")),
             ("protect", "bevel", ("white", "sym_shield")), ("energize", "bevel", ("white", "sym_bolt")),
             ("debuff", "bevel", ("amber", "sym_arrow_down")), ("daze", "bevel", ("pink", "sym_spiral")),
             ("damage", "bevel", ("red", "sym_skull")), ("cracked", "crackface", None)]
    hx = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
    im = Image.new("RGB", (len(tiles) * 34, 34), (10, 8, 22))
    for i, (r, face, sym) in enumerate(tiles):
        ramp = [hx(c) for c in RAMPS["circuit"][r]]
        for y in range(32):
            for x in range(32):
                im.putpixel((i * 34 + 1 + x, 1 + y), ramp[2])
        def put(rows, rp):
            W, H = max(len(a) for a in rows), len(rows)
            for y, row in enumerate(rows):
                for x, c in enumerate(row):
                    if c in "0123":
                        X, Y = x - W // 2 + 16, y - H // 2 + 16
                        if 0 <= X < 32 and 0 <= Y < 32:
                            im.putpixel((i * 34 + 1 + X, 1 + Y), rp[int(c)])
        put(PROPS[face], ramp)
        if sym:
            put(PROPS[sym[1]], [hx(c) for c in RAMPS["sym"][sym[0]]])
    im.resize((im.width * 5, im.height * 5), Image.NEAREST).save(sys.argv[2])


if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "build":
    build()

# ---- the labelled sheet ----
KEY = {".": "astral_void", "r": "purple_rock", "s": "startile", "c": "cracked_startile", "p": "starpane", "g": "generator",
       "H": "healing_star", "E": "empowering_star", "P": "warding_star", "N": "energizing_star", "W": "withering_star",
       "D": "dazing_star", "X": "searing_star"}
WORD = {"generator": "energize", "healing_star": "heal", "empowering_star": "empower", "warding_star": "protect", "energizing_star": "energize",
        "withering_star": "debuff", "dazing_star": "daze", "searing_star": "damage"}
# a rock chunk the circuits embed into (their edges creep into it), circuits beside one another (clean), a starpane wire over the
# void to a freestanding generator platform (clean)
FIELD = [
    "................",
    "..rrrrr.........",
    ".rrrrsrrr.......",
    ".rrrsgsrr..sss..",
    "rrrrrsrrpppsgs..",
    ".rrrrrrr...sss..",
    "..rrrHENr.......",
    "...rrWDXr.......",
    "....rrrr........",
]


def looks_dressed():  # as GroundLayer.look_for: each dressed with its power word (TileCompose.power_words; a generator's power siphon: energize)
    import tileforge as tf
    L = tf.looks()
    return {k: (tf.dress(L[t], [WORD[t]]) if t in WORD else L[t]) for k, t in KEY.items()}


def field(rows, scale=1):
    import tileforge as tf
    from PIL import Image
    L = looks_dressed()
    H, W = len(rows), len(rows[0])
    out = Image.new("RGBA", ((W + 1) * tf.T, (H + 1) * tf.T))
    at = lambda x, y: L[rows[min(max(y, 0), H - 1)][min(max(x, 0), W - 1)]]
    for j in range(H + 1):
        for i in range(W + 1):
            cs = [at(i - 1, j - 1), at(i, j - 1), at(i - 1, j), at(i, j)]
            out.paste(tf.image(tf.compose(cs, (i % tf.MACRO, j % tf.MACRO), tf.h32(7, i, j) % 16)), (i * tf.T, j * tf.T))
    out = out.crop((tf.T // 2, tf.T // 2, W * tf.T + tf.T // 2, H * tf.T + tf.T // 2))
    return out.resize((out.width * scale, out.height * scale), Image.NEAREST)


def sheet(out_path, S=3):
    import tileforge as tf
    from PIL import Image, ImageDraw
    L = looks_dressed()
    tiles = [("s", "Startile", "star pattern"), ("c", "Cracked", "startile"), ("p", "Starpane", "aether glass"),
             ("g", "Generator", "power star"), ("r", "Purple Rock", "plain rock"),
             ("H", "heal", "Healing"), ("E", "empower", "Empowering"), ("P", "protect", "Warding"),
             ("N", "energize", "Energizing"), ("W", "debuff", "Withering"), ("D", "daze", "Dazing"),
             ("X", "damage", "Searing")]
    cell, lab, gap = 2 * tf.T, 22, 12
    per = 6
    rows_n = (len(tiles) + per - 1) // per
    fw = field(FIELD)
    W = max(gap + per * (cell + gap), fw.width + 2 * gap)
    H = gap + rows_n * (cell + lab + gap) + 14 + fw.height + 14 + gap
    sh = Image.new("RGBA", (W, H), (12, 10, 24, 255))
    d = ImageDraw.Draw(sh)
    for n, (k, a, b) in enumerate(tiles):
        x0 = gap + (n % per) * (cell + gap)
        y0 = gap + (n // per) * (cell + lab + gap)
        sh.paste(field([k * 2, k * 2]), (x0, y0))
        d.text((x0, y0 + cell + 1), a, fill=(240, 236, 220, 255))
        d.text((x0, y0 + cell + 11), b, fill=(170, 166, 196, 255))
    y = gap + rows_n * (cell + lab + gap)
    d.text((gap, y), "rock chunk: circuits embedded creep into it; side by side and over the void: clean grid edges", fill=(240, 236, 220, 255))
    sh.paste(fw, (gap, y + 14))
    d.text((gap, y + 14 + fw.height + 2), "Util/starnest_style.py (tileforge.compose, the Ground layer's reference) ??", fill=(150, 146, 176, 255))
    sh = sh.resize((W * S, H * S), Image.NEAREST)
    sh.save(out_path)
    print("wrote", out_path)


# The blends TileCompose must draw as tileforge does (Tests/folk_demo_test.gd test_starnest_blends_match_the_reference): corner keys
# per tile (TL TR BL BR), window (1, 2), variant 3; written by build and by `python3 Util/starnest_style.py ref`.
BLENDS = ["srrr", "rssr", "s...", "sHsH", ".srs", "prrp", "gsrr", "Xr.r"]
BLEND_REF = "Assets/tiles/ref/_starnest.png"


def blend_ref():
    import tileforge as tf
    from PIL import Image
    L = looks_dressed()
    out = Image.new("RGBA", (len(BLENDS) * tf.T, tf.T))
    for i, b in enumerate(BLENDS):
        out.paste(tf.image(tf.compose([L[ch] for ch in b], (1, 2), 3)), (i * tf.T, 0))
    out.save(os.path.join(ROOT, BLEND_REF))
    print("wrote", BLEND_REF)


if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "ref":
    blend_ref()


if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "sheet":
    sheet(sys.argv[2] if len(sys.argv) > 2 else "/mnt/project-files/screenshots/tavern/starnest-style.png")
