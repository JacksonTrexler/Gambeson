#!/usr/bin/env python3
"""The tome, the 1.5-handed prayer and the planted weapon (docs/folk/tome.md), written from the tables here.

Jackson, 2026-12-27: "1.5 handed prayer (hands together), tome (chant, read head tilt towards tome) / for 2h weapons have units rest
them on the ground while chanting / praying / casting if they need to gesture with their other hand". All of it is composition
(docs/folk/magic.md), not separate sets:

  plant      a weapon tweak for two-handed grips (twohand, pole, maul, heavy, greatsword): the casts that let the near hand gesture rest
             the weapon on the ground beside the unit, held by the far hand at the pommel or shaft (a frame's "plant": folk_grip.planted
             solves the arm so its lowest pixel lands on the ground row: a sword point down, a hammer or maul head down, a halberd or staff
             butt down); the lead in lowers it in both hands, the lead out lifts it back to the set's own guard.
  half       the same for a hand-and-a-half weapon in two hands (or in one with nothing in the other: the "+half" mark); the prayer
             stands it point down before the chest, both hands together on the hilt, its point on the ground.
  tome       an open tome in the near hand (the "+tome" mark: an off-hand item whose sidecar "reads"): it is held open at the chest
             through the casts, the head bowed toward it to read at the start (lift, gather), then the far hand gestures; a chant (a
             murmured reading loop), a read (an idle reading loop: the eyes down the page, a page turned), their leads, and a tome cast in
             place of the style's cast. The page turns are the tome's "pages" drawings, picked by a frame's "book".

  python3 Util/folk_tome.py build      # writes Assets/rigs/folk.d/67-tome.json (and the cleric casts' tome and half frames via folk_cleric)
  python3 Util/folk_tome.py art        # the open tome's pages (Assets/parts/weapon/tome-page-*-ai.png) and the tome's sidecar keys
  python3 Util/folk_tome.py sample     # tome-*.png / .gif to /mnt/project-files/screenshots/tavern/
  python3 Util/folk_tome.py check      # frame counts and leads; the planted weapon on the ground; both hands on the hilt
"""
import copy, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = "Assets/rigs/folk.d/67-tome.json"
ART = "Assets/parts/weapon"
FIGS = ("s-tome-cleric-ai", "s-tome-caster-ai", "s-cleric-bastard-ai", "s-caster-halberd-ai", "j-cleric-battle-ai")


# ---- the open tome (python3 Util/folk_tome.py art) ----
PAGE = ["#9c8f70", "#c8bc9a", "#e6dcc0"]  # 3 the gutter's shade, 2 a page, 1 a page's top edge
COVER = ["#44090f", "#8d263e"]  # c the cover's dark, C its red
KEY = {"1": PAGE[2], "2": PAGE[1], "3": PAGE[0], "c": COVER[0], "C": COVER[1]}
_BASE = {(-2, -2): "c", (-1, -2): "2", (0, -2): "2", (1, -2): "3", (2, -2): "2", (3, -2): "2", (4, -2): "c",
         (-1, -1): "c", (0, -1): "C", (1, -1): "C", (2, -1): "C", (3, -1): "c", (0, 0): "c"}  # held from below: the hand (the grip) under its left page


def _page(extra):
    d = dict(_BASE)
    d.update(extra)
    return d


PAGES = {
    "open": _page({(-1, -3): "1", (0, -3): "1", (2, -3): "1", (3, -3): "1"}),  # both pages up, the gutter between
    "turn": _page({(-1, -3): "1", (0, -3): "1", (2, -3): "2", (3, -3): "1", (2, -4): "1"}),  # the right page lifting
    "turn2": _page({(-1, -3): "1", (0, -3): "1", (1, -3): "2", (3, -3): "1", (1, -4): "1"}),  # standing up over the gutter
}


def art():
    import folk
    from PIL import Image
    for n, pts in PAGES.items():
        img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
        for (x, y), c in sorted(pts.items()):
            h = KEY[c]
            img.putpixel((12 + x, 12 + y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
        stem = os.path.join(ART, "tome-page-%s-ai" % n)
        folk.save_png(img, os.path.join(ROOT, stem + ".png"))  # unchanged pixels: the file left as it is
        side = {"title": "tome, %s ??" % ("open" if n == "open" else "a page turning"), "ai": True, "slot": "offhand", "body": "medium",
                "pose": n, "class": "tome", "rig": "folk", "hold": "grip", "materials": {"paper": PAGE, "trim": COVER}}
        _json(stem + ".json", side)
    p = os.path.join(ART, "tome-nne-ai.json")
    s = rig.load(p)
    s["reads"] = True
    s["pages"] = {n: os.path.join(ART, "tome-page-%s-ai.png" % n) for n in PAGES}
    _json(p, s)


# ---- poses ----
def F(stage, **k):
    f = {"stage": stage}
    f.update(k)
    f.setdefault("weight", "both")
    f.setdefault("gravity", "mid")
    return f


TOME = [41, 41]  # the near hand at the chest (1, -10): the open tome under the chin
TOME_LOW = [31, 31]  # a pixel down and in (0, -9): the thumb pushing a page over
HOLD_UP = [15, 40]  # half way up from the off-hand hold (the leads)
SIDE = [18, 30]  # the far hand at the side
LEGS = {"ll": [-10, -6], "lr": [10, 6]}
READ = {"tilt": 12, "gaze": 14}  # the head bowed a pixel toward the tome, the eyes down and forward on it
OH = {"own_hand": True}


def T(stage, book="open", **k):
    """A tome frame: the near hand holds the tome open at the chest unless it says otherwise, the far hand at the side."""
    f = F(stage, **k)
    f.update(OH)
    f.setdefault("al", list(TOME))
    f.setdefault("ar", list(SIDE))
    f.setdefault("w", 86)
    for kk, v in LEGS.items():
        f.setdefault(kk, list(v))
    if book:
        f["book"] = book
    return f


def _chant():
    """A murmured reading, looped: the head bowed to the tome (leaning in a pixel as the words come), the lips moving, a page pushed over
    with the thumb, a blink."""
    fr = [
        T("rest", mouth="closed", **READ),
        T("murmur", mouth="open", **READ),
        T("murmur", mouth="closed", tilt=14, gaze=14),
        T("murmur", mouth="open", tilt=14, gaze=12),
        T("turn", book="turn", al=list(TOME_LOW), mouth="closed", tilt=12, gaze=12),
        T("turn", book="turn2", al=list(TOME_LOW), mouth="open", tilt=12, gaze=14),
        T("murmur", mouth="closed", eyes="closed", **READ),
        T("murmur", mouth="open", **READ)]
    return {"title": "chant: a murmured reading from the open tome, looped ??", "fps": 6, "loop": True, "needs": "tome", "frames": fr}


def _read():
    """Reading, looped (an idle): the eyes going down the page and back up, a page turned, a blink; the far hand breathing at the side."""
    fr = [
        T("rest", **READ),
        T("read", ar=[18, 31], **READ),
        T("read", ar=[18, 31], tilt=12, gaze=12),
        T("read", tilt=12, gaze=12),
        T("turn", book="turn", al=list(TOME_LOW), tilt=12, gaze=14),
        T("turn", book="turn2", al=list(TOME_LOW), ar=[18, 31], tilt=12, gaze=14),
        T("read", eyes="closed", ar=[18, 31], **READ),
        T("read", **READ)]
    return {"title": "read: an idle over the open tome, looped ??", "fps": 5, "loop": True, "needs": "tome", "frames": fr}


def _tome_in():
    return {"title": "the tome raised and opened (in to the chant or read) ??", "fps": 8, "needs": "tome", "frames": [
        T("lift", book=None, al=list(HOLD_UP)),
        T("open", book="turn2", tilt=12)]}


def _tome_out():
    return {"title": "the tome closed and lowered (out of the chant or read) ??", "fps": 8, "needs": "tome", "frames": [
        T("close", book="turn", tilt=12),
        T("lower", book=None, al=list(HOLD_UP))]}


def _cast():
    """The style's cast with a tome: the words read off the page, then the far hand raised, the light gathered in it and sent out."""
    fr = [
        T("lift", ar=[30, 60], mouth="open", **READ),
        T("gather", book="turn", ar=[40, 100], mouth="closed", energy={"kind": "mote", "size": 1, "at": "hand_r", "dx": 1}, **READ),
        T("charge", ar=[75, 140], lean=-1, gaze=2, mouth="open", gravity="high",
          energy={"kind": "orb", "size": 1, "at": "hand_r", "dx": 2, "dy": -1}),
        T("peak", ar=[75, 140], lean=-1.5, gaze=2, eyes="squint", gravity="high",
          energy={"kind": "flash", "size": 1, "at": "hand_r", "dx": 3, "dy": -1}),
        T("release", ar=[40, 100], lean=2, eyes="squint", mouth="open", ll=[-15, -18], lr=[19, 9],
          energy={"kind": "bolt", "size": 2, "at": "hand_r", "dx": 5}),
        T("follow", ar=[40, 100], lean=2.5, mouth="exhale", ll=[-15, -18], lr=[19, 9],
          energy={"kind": "burst", "size": 2, "at": "hand_r", "dx": 5}),
        T("ease", ar=[34, 80], lean=1.5, ll=[-12, -12], lr=[14, 8], energy={"kind": "orb", "size": 1, "at": "hand_r", "dx": 3}),
        T("settle", ar=[22, 36], lean=0.5, **READ)]
    return {"title": "cast with a tome: read, then the far hand raised and the light sent out ??", "fps": 12, "needs": "tome",
            "replaces": "cast", "frames": fr}


ANIMS = {"tome_chant": _chant, "tome_read": _read, "tome_in": _tome_in, "tome_out": _tome_out, "tome_cast": _cast}


# ---- the tweaks ----
ONEHAND_OPS = [{"op": "over", "at": ["flash", "release", "follow"], "add": {"al": [-24, -14]}, "energy": {"dx": 6}}]  # as compose.tweaks.onehand
MID = {"op": "over", "at": ["lift", "ease"], "set": {"plant": {"mid": True}}}  # lowered in both hands (in), lifted back (out)
TWEAKS = {
    "plant": {"title": "a two-handed weapon rested on the ground (point, head or butt down), held by the far hand; the near hand casts; "
                       "lowered in both hands on the way in, back to the set's guard on the way out ??",
              "for": ["onehand"], "tw_from": ["onehand"], "swap": True, "set": {"plant": True, "back": ["ar"]},
              "ops": ONEHAND_OPS + [MID], "guard": ["settle"]},
    "half": {"title": "a hand-and-a-half weapon in both hands (or in one, the other hand free): as plant; the prayer stands it point down "
                      "before the chest, both hands on the hilt ??",
             "for": ["onehand"], "tw_from": ["plant", "onehand"], "swap": True, "set": {"plant": True, "back": ["ar"]},
             "ops": ONEHAND_OPS + [MID], "guard": ["settle"]},
    "tome": {"title": "an open tome in the near hand at the chest: read at the start (the head bowed to it), then the far hand casts ??",
             "for": ["offhand"], "set": {"al": TOME, "own_hand": True, "book": "open"},
             "ops": [{"op": "over", "at": ["lift", "gather"], "set": dict(READ), "drop": ["look"]}]},
}
TWEAK_OF = {"twohand": "plant", "pole": "plant", "maul": "plant", "heavy": "plant", "greatsword": "plant", "bastard": "half",
            "+half": "half", "+tome": "tome"}
STAFF_KEYS = {"swap": False, "ops": [MID]}  # a cast written for a weapon in the far hand: planted where it is, no swap
STAFF_CASTS = ("staff_chant", "staff_barrier", "staff_imbue_self", "staff_imbue_other")
PLANT = {
    "_note": "docs/folk/tome.md: how a weapon rests on the ground (folk_grip.planted). kinds: turns tried in order, x the far hand's "
             "columns from the shoulders' middle, mid the turn and hold it is lowered and lifted in, in both hands; ground the row it "
             "stands on (cell anchors); dx the columns tried about x for an exact landing.",
    "ground": -1, "dx": [0, 1, -1, 2, -2, 3, -3],
    "classes": {"polearm": "butt", "staff": "butt"},
    "kinds": {"point": {"turns": [-67.5, -45], "x": 6, "mid": -22.5, "mid_hold": [4, 4], "over": False},
              "butt": {"turns": [67.5], "x": 8, "mid": 67.5, "mid_hold": [6, 4], "mid_over": False, "over": False}},
}


# ---- the cleric's casts: their tome and half frames (folk_cleric.casts calls cleric_extras) ----
VIGIL = {"plant": {"x": 2, "over": True, "turn": -67.5}, "two": True, "hilt": 1, "ll": [-10, -6], "lr": [10, 6], "gravity": "mid",
         "lean": 0.5, "drop": ["tilt"], "energy": {"at": "hand_r", "dx": 0, "dy": 4, "kind": "orb"}}  # standing, the blade point down on the ground before it
STANDING = {"ll": [-10, -6], "lr": [10, 6], "gravity": "mid", "lean": 0.5}
BOOK_LIGHT = {"at": "hand_l", "dx": 3, "dy": -3}  # the light over the open page


def cleric_tw():
    """{cast: {tweak: [8 frames' tw]}} for the cleric's casts (None: nothing of its own)."""
    out = {}
    out["cleric_pray"] = {
        "half": [STANDING, VIGIL, VIGIL, VIGIL, VIGIL, VIGIL, STANDING, None],
        "tome": [{"ar": [-20, 30]}] + [{"ar": [10, 40], "w": 86, "over": False, "energy": dict(BOOK_LIGHT)}] * 5 + [{"ar": [-20, 30]}, None]}
    out["cleric_heal"] = {"tome": [None] + [{"energy": {"at": "hand_r"}}] * 5 + [None, None]}
    shadow = [{"at": "hand_r", "tags": ["shadow"]}]
    out["cleric_curse"] = {"tome": [
        {"ar": [-10, 10]},
        {"ar": [-24, -60], "energy": {"at": "hand_r"}},
        {"ar": [-30, -80], "energy": {"at": "hand_r"}},
        {"ar": [-30, -80], "energy": {"at": "hand_r"}},
        {"ar": [80, 80], "energy": {"at": "hand_r", "dx": 6}, "fx": shadow},
        {"ar": [80, 80], "energy": {"at": "hand_r", "dx": 10}, "fx": shadow},
        {"ar": [46, 60], "fx": shadow},
        None]}
    def motes(n, dx, dy):  # as folk_cleric.motes, nearer the far hand (it reaches further out than the near one: kept inside the pad)
        return [{"kind": "mote", "size": 1, "at": "hand_r", "dx": dx + 2 * i, "dy": dy + (i % 2) * 3 - 1, "phase": (i + 1) % 4} for i in range(n)]
    out["cleric_bless"] = {"tome": [None] * 4 + [{"energy": [{"kind": "orb", "size": 1, "at": "hand_r", "dx": 1}] + motes(2, 4, -1)},
                                                 {"energy": motes(3, 3, 2)}, {"energy": motes(2, 5, 4)}, None]}
    for n in ("cleric_turn", "cleric_ward"):
        out[n] = {"tome": [None] * 8}
    return out


def cleric_extras(A):
    """The cleric casts (folk_cleric.casts's compose.anims) with the tweaks they take here and their frames' tw for them."""
    tw = cleric_tw()
    for n, a in A.items():
        if n not in tw and n != "cleric_ward":
            continue
        ts = list(a.get("tweaks", []))
        for t in ("plant", "half", "tome"):
            if t not in ts:
                ts.append(t)
        a["tweaks"] = ts
        if n == "cleric_ward":  # its weapon is in the far hand as written (planted where it stands): no swap
            a["tweak_keys"] = {"plant": copy.deepcopy(STAFF_KEYS), "half": copy.deepcopy(STAFF_KEYS)}
        for t, rows in tw.get(n, {}).items():
            for f, d in zip(a["frames"], rows):
                if d:
                    f.setdefault("tw", {})[t] = copy.deepcopy(d)
    return A


STYLES = ["cleric", "caster_general"]  # who reads from a tome (a figure of another style keeps its own cast and has no chant)


def overlay():
    anims = {}
    for n, f in ANIMS.items():
        anims[n] = f()
        anims[n]["styles"] = list(STYLES)
    for n in STAFF_CASTS:  # the staff casts (folk.d/50-magic.json): a two-handed weapon planted where the staff stands
        anims[n] = {"tweaks": ["plant", "half"], "tweak_keys": {"plant": copy.deepcopy(STAFF_KEYS), "half": copy.deepcopy(STAFF_KEYS)}}
    return {"_about": "the tome, the 1.5-handed prayer and the planted weapon (Util/folk_tome.py build writes it; docs/folk/tome.md). ??",
            "grips": {"plant": PLANT},
            "compose": {"tweak_of": dict(TWEAK_OF), "tweaks": copy.deepcopy(TWEAKS), "anims": anims}}


def _json(path, data):
    with open(os.path.join(ROOT, path), "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


def build():
    _json(OUT, overlay())
    print("wrote", OUT)
    import folk_cleric
    folk_cleric.build()


# ---- checks ----
NEW = ("tome_chant", "tome_read")
LEADS = ("tome_in", "tome_out")


def fig_of(name):
    return rig.load("Assets/uv/folk/figures/%s.json" % name)


def played(fig):
    """The figure's animations as the game plays them (armed for its marked set)."""
    import folk, folk_compose
    return folk.armed(folk.anims(fig.get("style", "steady")), folk_compose.casting_set(fig))


def poses(fig, name):
    """The figure's frames of an animation as drawn: posed and gripped."""
    import folk, folk_body, folk_grip
    style = fig.get("style", "steady")
    st = folk.stand(style)
    return [folk_grip.gripped(fig, folk_body.posed(fig, folk.full(style, p), st, name, k)) for k, p in enumerate(played(fig)[name]["frames"])]


def weapon_cells(fig, pose):
    """The held weapon's pixels as drawn on the pose, in cell anchors (the frame's origin at 0, 0)."""
    import folk, folk_body, folk_grip
    fr = folk.bones(folk_body.body_of(fig), pose)[1]
    hx, hy, g = fr["hand_r"]
    return sorted((hx + x, hy + y) for x, y in folk_grip.weapon_px(fig["weapon"], g))


def grounded(fig, pose):
    """Whether the planted weapon's lowest pixel stands on the ground row (grips.plant.ground)."""
    import folk_grip
    g = int(folk_grip.rules().get("plant", {}).get("ground", -1))
    return max(y for _, y in weapon_cells(fig, pose)) == g


def hands_together(fig, pose):
    """Both hands on the weapon, one above the other (the near hand on the hilt within 2 px of the far one)."""
    import folk, folk_body
    fr = folk.bones(folk_body.body_of(fig), pose)[1]
    a, b = fr["hand_l"], fr["hand_r"]
    return abs(a[0] - b[0]) <= 2 and abs(a[1] - b[1]) <= 2


def check():
    errs = []
    import folk
    tc = fig_of("s-tome-cleric-ai")
    A = played(tc)
    for n in NEW:
        if len(A.get(n, {}).get("frames", [])) != 8:
            errs.append("%s: %d frames (want 8)" % (n, len(A.get(n, {}).get("frames", []))))
    for n in LEADS:
        if len(A.get(n, {}).get("frames", [])) != 2:
            errs.append("%s: %d frames (want 2)" % (n, len(A.get(n, {}).get("frames", []))))
    if A["cast"]["frames"][0].get("book") != "open":
        errs.append("the tome cleric's cast is not the tome's")
    if "tome_chant" in played(fig_of("r-cleric-field-ai")):
        errs.append("a cleric without a tome chants from one")
    for fn, names in (("j-cleric-battle-ai", ("cleric_pray", "cleric_bless")), ("s-caster-halberd-ai", ("invoke_raise", "staff_chant"))):
        f = fig_of(fn)
        for n in names:
            ps = poses(f, n)
            for k, p in enumerate(ps):
                stage = played(f)[n]["frames"][k].get("stage")
                if stage in ("lift", "ease", "settle"):
                    continue
                if not p.get("planted") or not grounded(f, p):
                    errs.append("%s %s %d (%s): the weapon is not on the ground" % (fn, n, k, stage))
    bc = fig_of("s-cleric-bastard-ai")
    for k, p in enumerate(poses(bc, "cleric_pray")):
        if 1 <= k <= 5 and not (p.get("planted") and grounded(bc, p) and hands_together(bc, p)):
            errs.append("bastard pray %d: both hands not together on the planted hilt" % k)
    return errs


# ---- samples ----
SHOTS = "/mnt/project-files/screenshots/tavern"


def sample():
    import folk_grip as G
    from PIL import Image
    os.makedirs(SHOTS, exist_ok=True)
    shots = [
        ("half-pray", "s-cleric-bastard-ai", ["cleric_pray", "cleric_pray_held"]),
        ("chant", "s-tome-cleric-ai", ["tome_in", "tome_chant", "tome_chant", "tome_out"]),
        ("read", "s-tome-caster-ai", ["tome_in", "tome_read", "tome_read", "tome_out"]),
        ("cast-cleric", "s-tome-cleric-ai", ["cast", "cleric_bless", "cleric_curse"]),
        ("cast-caster", "s-tome-caster-ai", ["cast", "invoke_raise"]),
        ("battle-pray", "j-cleric-battle-ai", ["cleric_pray", "cleric_bless"]),
        ("halberd-cast", "s-caster-halberd-ai", ["invoke_raise", "staff_chant"]),
    ]
    rows = {}
    for key, fn, names in shots:
        f = fig_of(fn)
        fr = G.frames_of(f, ["idle"] + sorted(set(names)), pad=8)
        seq = fr["idle"][:2]
        for n in names:
            seq = seq + fr[n]
        seq = seq + fr["idle"][:2]
        G.gif(seq, os.path.join(SHOTS, "tome-%s.gif" % key), ms=130)
        strips = [G.strip_img(fr[n], 8) for n in dict.fromkeys(names)]
        sheet = Image.new("RGBA", (max(s.width for s in strips), sum(s.height for s in strips) + 8 * (len(strips) - 1)), (20, 22, 20, 255))
        y = 0
        for s in strips:
            sheet.paste(s, (0, y))
            y += s.height + 8
        sheet.save(os.path.join(SHOTS, "tome-%s.png" % key))
        rows[key] = seq
    n = max(len(s) for s in rows.values())  # the overview: every sample side by side, each looping on its own
    keys = list(rows)
    W, H = rows[keys[0]][0].size
    seq = []
    for i in range(n):
        img = Image.new("RGBA", (W * len(keys), H), (58, 66, 54, 255))
        for j, k in enumerate(keys):
            img.alpha_composite(rows[k][i % len(rows[k])], (j * W, 0))
        seq.append(img)
    G.gif(seq, os.path.join(SHOTS, "tome-overview.gif"), ms=130, scale=6)
    print("wrote samples to", SHOTS)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "build":
        build()
    elif cmd == "art":
        art()
    elif cmd == "sample":
        sample()
    elif cmd == "check":
        e = check()
        for x in e:
            print("error:", x)
        print("%d errors" % len(e))
        sys.exit(1 if e else 0)


if __name__ == "__main__":
    main()
