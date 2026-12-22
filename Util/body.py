#!/usr/bin/env python3
"""Gambeson body parameters (docs/sprite-components.md section 12): every sprite dimension, anchor offset and animation detail is a named
parameter (Assets/parts/body_params.json), composed in layers on the medium base: the body type (bodies.json bodies.<b>.params), the
figure's sprite tags and their parents (sprite_tags.json tags.<t>.params: presentation is a tag), then a per-figure override. The UV
derive (Util/uv.py derive_frame, UvFigure.derive_frame) and the checker read the composed set; Godot composes it in BodyParams.

  python3 Util/body.py show <body> [--presentation femme] [--tags a,b]   # the composed parameters, with each layer's part
  python3 Util/body.py set <layer> <param> <delta>    # a layer: a body (stout), a tag (femme), or a figure spec's path; deltas add,
                                                      # a vec takes dx,dy; a choice or limit takes its new value (JSON)
  python3 Util/body.py words [word ...]               # the vocabulary (Assets/parts/body_words.json): plain words -> parameters
  python3 Util/body.py sheet                          # docs/sprite-ref/bodies-params.png (+ walk GIFs): every body x presentation
  python3 Util/body.py check                          # the vocabulary resolves, every parameter is known and reachable by a word

Plain words are read by an agent (.claude/skills/body-tweak), not parsed here: the code side is the vocabulary and a deterministic `set`.
"""
import argparse, copy, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, rel
import parts

PRESENTATIONS = ("masculine", "neutral", "femme")
BODIES = ("small", "medium", "lanky", "stout", "large")
ANIMS = ("walk", "stand")  # a base's sidecar `anim`: its `<anim>.arm_turn` and `<anim>.stride` apply in derive


def registry():
    return parts.table("body_params")["params"]


def spec_of(name, reg=None):
    """A parameter's registry entry: its own, else its family's (grip.attack -> grip.*); None when unknown."""
    reg = reg or registry()
    if name in reg:
        return reg[name]
    fam = name.split(".")[0] + ".*"
    return reg.get(fam) if "." in name else None


def apply(P, layer, reg=None):
    reg = reg or registry()
    for n, v in (layer or {}).items():
        s = spec_of(n, reg)
        if s is None:
            continue  # body.py check reports it
        if s["kind"] == "delta":
            P[n] = P.get(n, 0) + v
        elif s["kind"] == "vec":
            a = P.get(n, [0, 0])
            P[n] = [a[0] + v[0], a[1] + v[1]]
        else:
            P[n] = copy.deepcopy(v)
    return P


def layers(body="medium", tags=(), override=None):
    """[(name, params)] in composition order: body, then the tags' closure parents first (a tag's own word wins a limit), then override."""
    bodies = parts.table("bodies")["bodies"]
    known = parts.table("sprite_tags")["tags"]
    b = bodies.get(body or "medium", {})
    out = [("body:%s" % (body or "medium"), b.get("params", {}))]
    for t in reversed(parts.sprite_tags(list(tags or []) + b.get("tags", []))):
        if known.get(t, {}).get("params"):
            out.append(("tag:%s" % t, known[t]["params"]))
    if override:
        out.append(("override", override))
    return out


def compose(body="medium", tags=(), override=None):
    """The composed parameters: every registry parameter's base, then each layer applied (BodyParams.compose in Godot)."""
    reg = registry()
    P = {n: copy.deepcopy(s["base"]) for n, s in reg.items() if not n.endswith(".*")}
    for _, l in layers(body, tags, override):
        apply(P, l, reg)
    return P


def delta(body):
    """The prefab parts' seam deltas (PartOps.fit, parts.derive_px) projected from a body's parameters (PartData.delta)."""
    P = compose(body)
    return {"torso_w": P["chest_w"], "torso_h": P["chest_h"], "leg_h": P["leg_upper_h"] + P["leg_lower_h"],
            "arm_h": P["chest_h"] + P["arm_upper_h"] + P["arm_lower_h"], "limb_w": P["limb_w"], "head": P["head"]}


DERIVE = ("neck_h", "shoulder_w", "shoulder_drop", "shoulder_slope", "chest_w", "chest_h", "waist_w", "hips_w", "arm_upper_h",
          "arm_lower_h", "leg_upper_h", "leg_lower_h", "limb_w", "feet_w")
ANCHORS = ("neck", "hand_l", "hand_r", "foot_l", "foot_r")


def relevant(P, anim):
    """What a UV base's derivation reads (its cache key): the shape deltas, the anchor offsets and this base's own animation details.
    Empty when the base comes out as drawn."""
    out = {n: P.get(n, 0) for n in DERIVE if P.get(n, 0)}
    for a in ANCHORS:
        v = P.get("anchor." + a, [0, 0])
        if v[0] or v[1]:
            out["anchor." + a] = list(v)
    for k in ("arm_turn", "stride"):
        if P.get("%s.%s" % (anim, k), 0):
            out["%s.%s" % (anim, k)] = P["%s.%s" % (anim, k)]
    return out


# ---- the layer files ----
def _layer_file(layer):
    """(file, key path, params dict) of a layer: a body, a tag, or a figure spec."""
    if layer in parts.table("bodies")["bodies"]:
        f = os.path.join(ROOT, "Assets/parts/bodies.json")
        return f, ["bodies", layer]
    if layer in parts.table("sprite_tags")["tags"]:
        return os.path.join(ROOT, "Assets/parts/sprite_tags.json"), ["tags", layer]
    p = layer if os.path.isabs(layer) else os.path.join(ROOT, layer)
    if os.path.exists(p) and p.endswith(".json"):
        return p, []
    die("unknown layer %r: a body (%s), a sprite tag, or a figure spec's path" % (layer, ", ".join(BODIES)))


def set_param(layer, name, value):
    """Edits one layer's parameter: a delta adds `value`, a vec adds [dx, dy], a choice or limit takes it. Returns (old, new)."""
    s = spec_of(name)
    if s is None:
        die("unknown parameter %r (python3 Util/body.py words lists them)" % name)
    f, keys = _layer_file(layer)
    data = json.load(open(f))
    node = data
    for k in keys:
        node = node[k]
    ps = node.setdefault("params", {})
    old = copy.deepcopy(ps.get(name))
    if s["kind"] == "delta":
        new = (old or 0) + value
    elif s["kind"] == "vec":
        o = old or [0, 0]
        new = [o[0] + value[0], o[1] + value[1]]
    else:
        new = value
    if new in (0, [0, 0]) and s["kind"] in ("delta", "vec"):
        ps.pop(name, None)
    else:
        ps[name] = new
    if not ps:
        node.pop("params")
    with open(f, "w") as fh:
        json.dump(data, fh, indent=1, ensure_ascii=False)
        fh.write("\n")
    return old, new


def parse_value(name, text):
    s = spec_of(name)
    if s and s["kind"] == "vec":
        a = [int(v) for v in text.replace("[", "").replace("]", "").split(",")]
        if len(a) != 2:
            die("a vec takes dx,dy")
        return a
    if s and s["kind"] == "delta":
        return int(text)
    return json.loads(text)


# ---- the vocabulary ----
def words():
    return parts.table("body_words")


def check(rep):
    reg = registry()
    vocab = words()
    reached = set()
    for w, axes in vocab["words"].items():
        for axis, names in axes.items():
            if axis.startswith("_"):
                continue
            if axis not in vocab["directions"]:
                rep.err("body_words.json", "%r: axis %r has no direction words" % (w, axis))
            for n in names:
                if spec_of(n, reg) is None:
                    rep.err("body_words.json", "%r -> %r: not a parameter in body_params.json" % (w, n))
                reached.add(n if n in reg else n.split(".")[0] + ".*")
    for n in reg:
        if n not in reached:
            rep.err("body_params.json", "%s: no word in body_words.json reaches it (an orphan parameter)" % n)
        if reg[n]["kind"] not in ("delta", "vec", "choice", "limit"):
            rep.err("body_params.json", "%s: kind %r" % (n, reg[n]["kind"]))
    for b, v in parts.table("bodies")["bodies"].items():
        for n in v.get("params", {}):
            if spec_of(n, reg) is None:
                rep.err("bodies.json", "%s: parameter %r is not in body_params.json" % (b, n))
    for t, v in parts.table("sprite_tags")["tags"].items():
        for n in v.get("params", {}):
            if spec_of(n, reg) is None:
                rep.err("sprite_tags.json", "%s: parameter %r is not in body_params.json" % (t, n))
    for p in PRESENTATIONS:
        if p not in parts.table("sprite_tags")["tags"]:
            rep.err("sprite_tags.json", "presentation %s is not a tag" % p)


# ---- commands ----
def cmd_show(a):
    tags = ([a.presentation] if a.presentation else []) + [t for t in (a.tags or "").split(",") if t]
    P = compose(a.body, tags)
    reg = registry()
    print("%s%s: %s" % (a.body, " + " + "+".join(tags) if tags else "", " -> ".join(n for n, _ in layers(a.body, tags))))
    for region in dict.fromkeys(s["region"] for s in reg.values()):
        print("  [%s]" % region)
        for n, s in reg.items():
            if s["region"] != region or n.endswith(".*"):
                continue
            by = ["%s %s" % (ln, json.dumps(l[n])) for ln, l in layers(a.body, tags) if n in l]
            print("    %-26s %-10s %s" % (n, json.dumps(P[n]), ("<- " + ", ".join(by)) if by else ""))
    fam = {n: v for _, l in layers(a.body, tags) for n, v in l.items() if n not in reg}
    for n, v in fam.items():
        print("    %-26s %s" % (n, json.dumps(v)))


def cmd_set(a):
    v = parse_value(a.param, a.value)
    old, new = set_param(a.layer, a.param, v)
    print("%s %s: %s -> %s" % (a.layer, a.param, json.dumps(old), json.dumps(new)))


def cmd_words(a):
    vocab = words()
    for w, axes in vocab["words"].items():
        if a.words and not any(q in w for q in a.words):
            continue
        print("%-20s %s" % (w, "; ".join("%s: %s" % (k, ", ".join(v)) for k, v in axes.items() if not k.startswith("_"))))
    if not a.words:
        for axis, d in vocab["directions"].items():
            print("[%s] %s" % (axis, ", ".join("%s %+d" % (k, v) for k, v in d.items())))


SHEET = "docs/sprite-ref/bodies-params.png"
GIFS = "docs/sprite-ref/bodies-params"


def cmd_sheet(a):
    import uv
    j = uv.load("%s/figures/a-journeyer-ai.json" % uv.UV)
    rows, walks = [], []
    for b in ("small", "medium", "lanky", "stout"):
        for p in (None,) + PRESENTATIONS:
            fig = dict(j, body=b, tags=[p] if p else [])
            w = uv.compose(fig)
            s = uv.compose(dict(fig, base="Assets/uv/stand-medium-ai.png"))[:1]
            name = "%s-%s-ai" % (b, p or "plain")
            rows.append(("%s, %s, walk + stand" % (b, p or "untagged"), name, w[:3] + s))
            walks.append((name, w))
    uv.render(rows, SHEET, None)
    _gifs(walks, uv)
    print("wrote", SHEET, "and", len(walks), "walk GIF pairs in", GIFS)


def _gifs(walks, uv):
    """One GIF with every body x presentation walking side by side (1x and 4x): the card's 'every presentation x body walking'."""
    from PIL import Image
    os.makedirs(os.path.join(ROOT, GIFS), exist_ok=True)
    cols = len(PRESENTATIONS) + 1
    rows = (len(walks) + cols - 1) // cols
    for sc, suf in ((1, ""), (4, "-4x")):
        frames = []
        for f in range(4):
            g = Image.new("RGB", (cols * 32 * sc, rows * 32 * sc), uv.GROUND[:3])
            for i, (_, w) in enumerate(walks):
                t = Image.new("RGBA", (32, 32), uv.GROUND)
                t.alpha_composite(w[f % len(w)])
                g.paste(t.resize((32 * sc, 32 * sc), Image.NEAREST).convert("RGB"), ((i % cols) * 32 * sc, (i // cols) * 32 * sc))
            frames.append(g)
        frames[0].save(os.path.join(ROOT, GIFS, "walk-all%s-ai.gif" % suf), save_all=True, append_images=frames[1:], duration=1000 // 6,
                       loop=0, disposal=1)


def cmd_check(a):
    rep = parts.Report()
    check(rep)
    for w in rep.warns:
        print("warn:", w)
    for e in rep.errors:
        print("ERROR:", e)
    print("body.py check: %d errors, %d warnings" % (len(rep.errors), len(rep.warns)))
    sys.exit(1 if rep.errors else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("show")
    s.add_argument("body")
    s.add_argument("--presentation", choices=PRESENTATIONS)
    s.add_argument("--tags")
    s.set_defaults(fn=cmd_show)
    s = sub.add_parser("set")
    s.add_argument("layer")
    s.add_argument("param")
    s.add_argument("value")
    s.set_defaults(fn=cmd_set)
    s = sub.add_parser("words")
    s.add_argument("words", nargs="*")
    s.set_defaults(fn=cmd_words)
    sub.add_parser("sheet").set_defaults(fn=cmd_sheet)
    sub.add_parser("check").set_defaults(fn=cmd_check)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
