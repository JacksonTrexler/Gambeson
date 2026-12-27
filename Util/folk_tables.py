"""The folk composer's shared constant tables (Assets/rigs/tables/folk.json), read here and by addons/paperdoll/folk_tables.gd
(FolkTables) so the Python baker and the GDScript runtime hold one copy. `python3 Util/folk_tables.py check` compares the enums
GDScript needs as literals (@export_enum on FolkBody) and the Bioforge pickers with it. Plain python3."""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "Assets", "rigs", "tables", "folk.json")
with open(PATH) as _f:
    T = json.load(_f)


def tup(rows):
    """Lists as tuples, nested too (a table's rows are read-only here)."""
    return tuple(tup(r) if isinstance(r, list) else r for r in rows)


LIMBS = tuple(T["limbs"])
NUMS = tuple(T["idiom"]["nums"])
MIRROR = dict(T["idiom"]["mirror"])
DROP = tuple(T["idiom"]["drop"])
BUILD = {k: (float(d) if kind == "f" else int(d)) for k, d, kind in T["build"]["keys"]}
WEIGHTS = tuple(T["build"]["weights"])
SWAP = dict(T["compose"]["swap"])
DEPTH = {int(k): v for k, v in T["face"]["depth"].items()}
LIFT = T["face"]["lift"]
MOUTHS = list(T["face"]["mouths"])
NOSES = list(T["face"]["noses"])
DIRS = [tuple(d) for d in T["hair"]["dirs"]]
N4 = [tuple(d) for d in T["hair"]["n4"]]
LENGTHS = dict(T["hair"]["lengths"])
BEARDS = tuple(T["hair"]["beards"])
STYLES = tuple(T["hair"]["styles"])
DROOP = {int(k): tuple(v) for k, v in T["hair"]["droop"].items()}
PATTERNS = tuple(T["garb"]["patterns"])
SIN = tuple(T["garb"]["sin"])
GLYPHS = json.loads(json.dumps(T["garb"]["glyphs"]))
HAT = json.loads(json.dumps(T["garb"]["hat"]))
ROBE = json.loads(json.dumps(T["garb"]["robe"]))
OWNERS = dict(T["materials"]["owners"])
COMPONENT = T["materials"]["component"]
MOTION = tuple(T["materials"]["motion"])
UPPER, SHADE, TORSO, SKIRT = (T["skin"][k] for k in ("upper", "shade", "torso", "skirt"))
REST_W = T["skin"]["rest_w"]
ADD = tuple(T["skin"]["add"])
CAPPED = T["skin"]["capped"]
GLEAM = [tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,) for h in T["skin"]["gleam"]]
JOSTLE = {k: tuple(v) for k, v in T["skin"]["jostle"].items()}
LEGS, TRUNK, ARMS = T["skin"]["legs"], T["skin"]["trunk"], T["skin"]["arms"]


def check(rep=None):
    """Errors (strings) where a literal GDScript copy has drifted from the table: FolkBody's mouth and nose enums, BioforgeFace's pickers."""
    out = []

    def read(path):
        with open(os.path.join(ROOT, path)) as f:
            return f.read()

    body = read("addons/paperdoll/folk_body.gd")
    for var, want in (("mouth", ["own"] + MOUTHS), ("nose", NOSES)):
        m = re.search(r'@export_enum\(([^)]*)\) var %s\b' % var, body)
        got = re.findall(r'"([^"]*)"', m.group(1)) if m else None
        if got != want:
            out.append("addons/paperdoll/folk_body.gd: @export_enum for %s is %s, Assets/rigs/tables/folk.json face says %s" % (var, got, want))
    return out


if __name__ == "__main__":
    errs = check()
    for e in errs:
        print("error:", e)
    print("folk_tables check: %d errors" % len(errs))
    sys.exit(1 if errs else 0)
