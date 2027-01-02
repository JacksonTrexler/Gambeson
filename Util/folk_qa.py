#!/usr/bin/env python3
"""Folk figure artifact gate (docs/sprite-qa.md; the user, 2026-12-25: "have delegates double check work to catch breaks and
artifacting"). Renders folk figures through Util/folk.py's own compose (never a copy of it) and flags, per frame, breaks, specks,
holes, off-ramp colours, jitter, drift, clipping, limb parity, fused legs and one-sided light. Every threshold is a named knob below.

  python3 Util/folk_qa.py check [--full] [--only <word>]   # exit 1 on errors; warnings print; --full: every spec x style x body
  python3 Util/folk_qa.py check --gate                     # exit 1 only on errors above Util/folk_qa_baseline.json (baseline rewrites it)
  python3 Util/folk_qa.py check --godot [--seed N --samples N]  # the game's runtime frames (Godot UvFolk) vs the composer, plus the label-free checks
  python3 Util/folk_qa.py report [--full] [--only <word>]  # the findings grouped by code, then spec/style/body/anim (never fails)
  python3 Util/folk_qa.py sheet <out.png> [--full] [--all] # 4x contact sheet: flagged frames boxed red, codes under them
  python3 Util/folk_qa.py refs                             # the label-free checks over the user's hand-made sprites (must pass)
  python3 Util/folk_qa.py selftest                         # each check fires on a mutated frame and not on the clean one

What it renders (default): every preset and figure spec in its own style/body/species, the bare wanderer (first figure) on every
style x body and every species, and every rig routine on it. --full: every spec on every style x body, routines included.
Part labels come from the composer itself: folk_materials.owners is asked to record which part drew each pixel (body texels name
their rest-layout letter), and pixels a material tag changed (drips, glow, dirt) are exempt from the colour and island checks.
Plain python3 plus PIL.
"""
import argparse, contextlib, glob, json, os, statistics, sys
from collections import Counter, defaultdict, deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, rel
from PIL import Image, ImageDraw
import folk, folk_body, folk_compose, folk_face, rig
import folk_materials as FM

# ---- knobs (every threshold; docs/sprite-qa.md names each) ----
PAD = 16                # columns rendered either side of the cell, to see what a frame loses past its runtime pad (OVERFLOW)
RUNTIME_PAD = 8         # columns the game keeps either side of the cell (UvDoll.PAD, addons/paperdoll/uv_doll.gd): past them is lost
SPECK_MAX = 2           # a detached island this size or smaller is a SPECK; bigger is an ISLAND (a broken-off part)
HOLE_MAX = 4            # an enclosed transparent region this size or smaller, ringed by one part, is a HOLE (bigger: a real gap)
JOINT_DETOUR = 2        # a joint's two segments may link through other opaque pixels this many steps longer than their distance
JITTER_PX = 2           # the head may shift on its neck this many px between consecutive frames; more is JITTER_HEAD
JERK_PX = 1             # a head move the pose asks for (neck, look, turn, tilt) bigger than this in a calm animation is JERK_HEAD
TORSO_JUMP_PX = 2       # the trunk may move this many px between consecutive frames of a calm animation (CALM); more is JITTER_TORSO
FEET_DRIFT_PX = 0       # in a calm animation the feet's lowest row may move this much; more is DRIFT
FOOT_SLIDE_PX = 1       # ... and a planted foot's column this much
CALM = ("idle", "ready", "guard", "debuffed")  # animations that stand in place (feet planted, small breathing motion)
PARITY_PX = 2           # an arm and a leg's thickness (median row width) may differ by this; more is LIMB_PARITY (refs: dwarf arm 2, leg 4)
REF_ARM_MIN_W = 2       # a reference "arm" thinner than this is a shaft or string sprite_metrics counted (held weapons count): no parity
LIGHT_SIDE_MAX = 0.30   # torso: mean over rows of V(left edge) - V(right edge); beyond is LIGHT_SIDE (the refs reach .29: held loosely)
LIGHT_MIN_W = 3         # rows narrower than this (edge to edge, px) don't count toward LIGHT_SIDE
REF_ALPHA = 128         # a reference pixel at this alpha or more is opaque (the sheet cutter left soft edges on some)
FIG_COLOURS_MAX = 25    # distinct colours in a frame after merging near tones (spec section 2 says 24; the refs reach 25: unit-mage-green)
MERGE_TOL = 14          # tones this close on every channel count as one colour for FIG_COLOURS (spec section 1's "merged (+-14)")
TONES_MAX = 4           # tones per ramp (spec section 2)
PART_COLOURS_MAX = 12   # distinct declared colours one piece shows in a frame (spec section 2: 12 per part)
HEAD_SLIDE_PX = 2       # the head's chin row vs the torso's top row may differ from idle k0 by this many rows (a head sinking in)
HEAD_SLIDE_X = 3        # ... and its centre column vs the torso top's centre by this many (lean and turns move it a little)
STIFF_PX = 15           # a looping animation changing fewer pixels than this per frame on average is STIFF (idle runs 17-90)
DERIVED_MAX = 0.05      # share of a frame's pixels in derived shading tones (dim x192/256 etc., on no ramp) above which DERIVED warns
COVER_MIN = 0.85        # a torso-slot piece must paint this share of the torso ('t') texels (a harvest box that caught a strap)
WALKS = ("walk",)       # cycles whose legs should cross once each way (NO_CROSS)
LEGS_FRAC_MIN = 0.21    # idle k0: crotch-to-floor rows over the figure's height (weapon left out) at least this: the refs' lower quartile (median .24; Journeyer .25)
REF_LEGS_FRAC_MIN = 0.14  # ... a reference with legs (3+ rows) at least this (their own floor: the refs' lower quartile is, by definition, under LEGS_FRAC_MIN for a quarter of them)
LEGS_ROWS_FOUND = 3     # a reference measuring fewer leg rows than this has a robe or no legs: not judged
ARM_CONTRAST = 30       # a forearm/hand pixel within this (max RGB channel) of the torso pixel beside it has no contrast with it
ARM_MERGE_FRAC = 0.4    # ARM_MERGED: this share of a forearm+hand's outline (4-neighbour cells) is no-contrast torso ...
ARM_MERGE_MIN = 5       # ... and at least this many outline cells (an arm hanging beside the torso touches it for 15-25%)
ARM_HIDDEN_FRAC = 0.35  # ARM_LOST: a forearm+hand shows at most this share of its pixels' most in any frame of the case (the arm is hidden behind the torso or a prop)
ARM_HIDDEN_MIN = 8      # ... and only where the arm shows at least this many pixels at its most (a 3 px stub has nothing to lose)
LAYER_RUN_MIN = 3       # LAYER_POP: an arm that changes draw layer (front/back of the torso) stays there fewer frames than this: a pop, not a swing
W_FLICKER_DEG = 6       # W_FLICKER: a weapon angle (the pose's w) in A, B, A frames whose B is within this many degrees past the boundary of A's 22.5-degree drawing step flicks for one frame (a quarter step)
GODOT_SAMPLES = 6       # --godot: random FolkSampler figures dumped through the game's runtime beside the repo's figure specs (seeded by --seed)
RUNTIME_CODES = ("ALPHA", "ISLAND", "SPECK", "OFF_RAMP", "COLOURS")  # codes that need no part labels: run on the runtime's own frames
RUNTIME_FX = "!"        # a runtime animation ending in this carries an effect (a hit flash, a slash arc: detached and recoloured on purpose): only ALPHA is checked
COLOUR_CODES = ("OFF_RAMP", "COLOURS")  # ... and a figure with material tags (dirt, glow, drips recolour by design: the labelled path knows which pixels) skips these on its runtime frames
BASELINE = os.path.join(ROOT, "Util/folk_qa_baseline.json")  # check --gate: counts per code per figure/animation (baseline rewrites it)
SHEET_SCALE = 4         # contact sheet magnification
SHEET_MAX_ROWS = 80     # rows on one sheet (an animation of one case is a row; the most flagged first)

FX_SOLID = False        # pixels a material tag recoloured count toward connectivity (True: also those it added, i.e. drips)
ERRORS = {"RUNTIME_DIFF", "LEGS_SHORT", "EYES_DOUBLE", "GLEAM_OFF", "OVERFLOW", "ALPHA", "ISLAND", "SPECK", "JOINT_GAP", "HEAD_OFF", "HOLE", "OFF_RAMP", "TONES", "DRIFT", "JITTER_HEAD"}
WARNS = {"ARM_MERGED", "ARM_LOST", "LAYER_POP", "FLOAT", "NO_CROSS", "STIFF", "HEAD_SLIDE", "BELOW_GROUND", "DERIVED", "BLACK", "COVER", "JERK_HEAD", "CLIP", "ORPHAN", "COLOURS", "PART_COLOURS", "JITTER_TORSO", "LIMB_PARITY", "FUSED", "LIGHT_SIDE", "W_FLICKER"}
TEXT = {
    "OVERFLOW": "pixels past the cell's side (lost at run time)", "ALPHA": "alpha other than 0 or 255",
    "ISLAND": "a part broken off the body (8-connectivity)", "SPECK": "a stray 1-2 px speck off the body",
    "JOINT_GAP": "upper and lower limb segments apart at the joint", "HEAD_OFF": "the head floats off the neck/torso",
    "HOLE": "a transparent hole inside one part", "OFF_RAMP": "a colour on no declared ramp (or its house shading)",
    "TONES": "a ramp with more than 4 tones", "DRIFT": "feet baseline or planted foot moves in a calm animation",
    "EYES_DOUBLE": "eye-coloured pixels beyond the eye layer's (baked eyes showing beside moved ones)",
    "GLEAM_OFF": "the weapon gleam drawn off the weapon", "FLOAT": "no foot on the ground row in a walk or calm frame",
    "NO_CROSS": "the legs never cross in a walk cycle", "STIFF": "a loop barely moves", "HEAD_SLIDE": "the head sits off its idle place on the torso",
    "BELOW_GROUND": "a weapon below the ground row", "DERIVED": "many pixels in derived (off-ramp) shading tones",
    "BLACK": "pure #000000 pixels", "COVER": "a torso piece covers too little of the torso",
    "JITTER_HEAD": "the head jumps on its neck between frames", "JERK_HEAD": "the pose swings the head far in one frame (calm)", "CLIP": "touches the cell's edge",
    "ORPHAN": "a pixel hanging off one neighbour of another part", "COLOURS": "too many colours in the frame (merged)",
    "PART_COLOURS": "one piece shows more than 12 colours", "JITTER_TORSO": "the trunk jumps in a calm animation",
    "LIMB_PARITY": "arm and leg thickness differ", "FUSED": "the legs touch down their whole length in idle",
    "LIGHT_SIDE": "light from one side (left/right halves differ)",
    "RUNTIME_DIFF": "the game's frame (UvFolk in Godot) differs from the Python composer's, or one of them lacks it",
    "LEGS_SHORT": "legs short of the hand-made figures (crotch-to-floor rows over height)",
    "ARM_MERGED": "a forearm/hand lost against a same-colour torso", "ARM_LOST": "a forearm/hand hidden (most of it) in a frame",
    "LAYER_POP": "an arm changes draw layer (front/back) for only a frame or two in a loop",
    "W_FLICKER": "the weapon snaps to another 22.5-degree step for one frame (A, B, A) because w barely crosses a step boundary",
}
N8 = [(dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy]
N4 = [(1, 0), (-1, 0), (0, 1), (0, -1)]
GROUP = {}  # rest letter -> part group
for _g, _ls in (("trunk", "ntbs"), ("arm_l", "uah"), ("arm_r", "UAH"), ("leg_l", "ikf"), ("leg_r", "IKF")):
    for _c in _ls:
        GROUP[_c] = _g
CHAINS = ["tuah", "tUAH", "sikf", "sIKF"]  # trunk then limb segments root to tip: each consecutive pair is a joint
HEADS = {FM.HEAD: "head", FM.HAIR: "hair", FM.HELM: "helmet", FM.EYES: "eyes"}


# ---- render through folk.compose, recording owners, poses and effect pixels ----
class Frame:
    __slots__ = ("img", "px", "lab", "grp", "fx", "added", "pose", "anchors", "anim", "k", "cell", "lit", "under")

    def __init__(self):
        self.lit, self.under = set(), {}  # a cast's energy: the pixels it lights; the labels its stamp covers


@contextlib.contextmanager
def recording(out, fig):
    """folk.frame, FM.owners, FM.apply and folk_compose.energy wrapped: each frame drawn is appended to out with its owners and effect pixels."""
    f0, o0, a0, e0 = folk.frame, FM.owners, FM.apply, folk_compose.energy
    cur = {}
    tones = {tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) for el in folk_compose.rules().get("elements", {}).values() if isinstance(el, list) for h in el}

    def energy(img, fig_, ctx, fr_, o, pose, sub=None):
        """A cast's energy: its stamp (element tones) is an fx layer; the pixels it lights (tinted toward its light tone) are lit."""
        before = img.copy()
        e0(img, fig_, ctx, fr_, o, pose, sub)
        b, a = before.load(), img.load()
        ch = [(x, y) for y in range(img.height) for x in range(img.width) if a[x, y] != b[x, y]]
        cur["stamp"] = {k for k in ch if a[k][:3] in tones}
        cur["lit"] = set(ch) - cur["stamp"]

    def owners(fig_, ctx):
        cur["own"] = {}
        return cur["own"]

    def apply(img, fig_, ctx, pose, sub, own):
        before = img.copy()
        a0(img, fig_, ctx, pose, sub, own)
        b, a = before.load(), img.load()
        cur["added"] = {(x, y) for y in range(img.height) for x in range(img.width) if a[x, y][3] and not b[x, y][3]}
        cur["fx"] = cur["added"] | {k for k in own if 0 <= k[0] < img.width and 0 <= k[1] < img.height and b[k] != a[k]}

    def frame(fig_, ctx, pose, sub=None, pad=0):
        cur.clear()
        img = f0(fig_, ctx, pose, sub, PAD)
        fr = Frame()
        p = dict(pose)
        if ctx.get("skirt") and not p.get("skirt"):
            p["skirt"] = ctx["skirt"]
        fr.img, fr.pose, fr.cell = img, p, folk.R()["cell"]
        fr.anchors = folk.skin(folk_body.body_of(fig_), p)[1]
        fr.anim, fr.k = (sub or {}).get("a", "?"), (sub or {}).get("k", 0)
        stamp, fr.lit = cur.get("stamp", set()), cur.get("lit", set())
        label(fr, cur.get("own", {}))
        fr.under = {k: fr.lab[k] for k in stamp if k in fr.lab and fr.lab[k] != "fx"}  # what a cast's energy covers (an arm holding an orb still shows)
        fr.fx = cur.get("fx", set()) | stamp | fr.lit
        fr.added = cur.get("added", set()) | (stamp - set(fr.under))  # sparks in the air may float free; energy over the body still joins it
        for k in stamp:
            if k in fr.lab:
                fr.lab[k], fr.grp[k] = "fx", "fx"
        out.append(fr)
        return img
    folk.frame, FM.owners, FM.apply, folk_compose.energy = frame, owners, apply, energy
    try:
        yield
    finally:
        folk.frame, FM.owners, FM.apply, folk_compose.energy = f0, o0, a0, e0


def label(fr, own):
    """fr.px {xy: rgba} opaque pixels; fr.lab {xy: letter or layer name or 'fx'}; fr.grp {xy: part group}."""
    p = fr.img.load()
    W, H = fr.img.size
    fr.px = {(x, y): p[x, y] for y in range(H) for x in range(W) if p[x, y][3]}
    fr.lab, fr.grp = {}, {}
    for k in fr.px:
        o = own.get(k)
        if o is None:
            lab = "fx"
        elif o[0] < FM.HEAD:
            lab = folk.letter_at(o[1], o[2])
        else:
            lab = HEADS.get(o[0], "weapon")
        fr.lab[k] = lab
        fr.grp[k] = GROUP.get(lab, "head" if lab in HEADS.values() else lab)


def render(fig, routines=False):
    """Every frame of the figure (folk.compose, armed as the game plays it), then each rig routine from its start animation's first frame."""
    out = []
    with recording(out, fig):
        folk.compose(fig)
        if routines:
            style = fig.get("style", folk.R()["default_style"])
            ctx = folk.prepare(fig)
            st = folk.stand(style)
            A = folk.anims(style)
            for n, ro in folk.R().get("routines", {}).items():
                start = folk.full(style, A[ro["from"]]["frames"][0]) if ro.get("from") in A else st
                for k, pz in enumerate(folk_body.build(start, ro["steps"], st)):
                    pz = {q: v for q, v in pz.items() if not q.startswith("_")}
                    folk.frame(fig, ctx, folk_body.posed(fig, folk.full(style, pz), st, "routine:" + n, k), {"a": "routine:" + n, "k": k})
    return out


def palette(fig):
    """(declared, derived): the figure's declared tones (every piece's materials as its ramps recolour them: folk.darker's table, and
    every colour a recoloured piece draws; uv.py check holds the pieces' own tones to their ramps) and the house shading folk derives from them (dim, the chin's dim twice, the face's two depths and the nose's and mouth's own, the gleam)."""
    import parts, uv
    spec = parts.table("spec")
    paths = list(fig.get("textures", [])) + [fig[k] for k in ("head", "hair", "helmet", "weapon", "offhand") if fig.get(k)]
    paths += sorted(glob.glob(os.path.join(ROOT, uv.UV, "eyes", "eyes-*-ai.png")))
    if fig.get("offhand"):  # an open tome's pages (its sidecar's "pages": docs/folk/tome.md)
        side = uv.load(uv.side_of(fig["offhand"]))
        paths += [side["pages"][k] for k in sorted(side.get("pages", {}))]
    paths = [rel(p) if os.path.isabs(p) else p for p in paths]
    dk = folk.darker(paths, fig.get("ramps", {}), spec)
    declared = {c[:3] for c in list(dk) + list(dk.values())}
    for p in paths:  # what each piece draws as recoloured: raw art kept as drawn (a harvested head's own tones) is the art's, not folk's
        declared |= {c[:3] for c in uv.recolored(p, fig.get("ramps", {}), spec)[0].getdata() if c[3]}
    fns = [lambda c: folk.dim(c + (255,))[:3], lambda c: folk_face.shaded(c + (255,), 1)[:3], lambda c: folk_face.shaded(c + (255,), 2)[:3]]
    for tb in ("nose_depth", "mouth_depth"):  # the nose's and the mouth's own depths (folk.d/76-faces.json)
        for d in sorted(int(k) for k in folk_face.conf().get(tb, {})):
            fns.append(lambda c, d=d, tb=tb: folk_face.shaded(c + (255,), d, tb)[:3])
    derived, level = set(), set(declared)
    for _ in range(3):  # the chin's dim twice over a face shade is three deep
        level = {f(c) for c in level for f in fns}
        derived |= level
    derived |= {c[:3] for c in folk.GLEAM}
    return declared, derived - declared


# ---- geometry helpers ----
def components(pts):
    """8-connected components of a set of points, largest first."""
    pts, seen, out = set(pts), set(), []
    for s in pts:
        if s in seen:
            continue
        comp, q = [], [s]
        seen.add(s)
        while q:
            x, y = q.pop()
            comp.append((x, y))
            for dx, dy in N8:
                n = (x + dx, y + dy)
                if n in pts and n not in seen:
                    seen.add(n)
                    q.append(n)
        out.append(comp)
    return sorted(out, key=len, reverse=True)


def holes(opaque, W, H):
    """Transparent 4-connected regions that don't reach the image's border."""
    outside, q = set(), deque()
    for x in range(W):
        for y in (0, H - 1):
            if (x, y) not in opaque:
                q.append((x, y))
    for y in range(H):
        for x in (0, W - 1):
            if (x, y) not in opaque:
                q.append((x, y))
    outside.update(q)
    while q:
        x, y = q.popleft()
        for dx, dy in N4:
            n = (x + dx, y + dy)
            if 0 <= n[0] < W and 0 <= n[1] < H and n not in opaque and n not in outside:
                outside.add(n)
                q.append(n)
    inner = {(x, y) for y in range(H) for x in range(W) if (x, y) not in opaque and (x, y) not in outside}
    out, seen = [], set()
    for s in inner:
        if s in seen:
            continue
        comp, q = [], [s]
        seen.add(s)
        while q:
            x, y = q.pop()
            comp.append((x, y))
            for dx, dy in N4:
                n = (x + dx, y + dy)
                if n in inner and n not in seen:
                    seen.add(n)
                    q.append(n)
        out.append(comp)
    return out


def cheb(a, b):
    return max(abs(a[0] - b[0]), abs(a[1] - b[1]))


def linked(A, B, opaque, limit):
    """Is there an 8-path from A to B through opaque pixels of at most limit steps?"""
    B = set(B)
    dist = {p: 0 for p in A}
    q = deque(A)
    while q:
        p = q.popleft()
        if p in B:
            return True
        if dist[p] >= limit:
            continue
        for dx, dy in N8:
            n = (p[0] + dx, p[1] + dy)
            if n in opaque and n not in dist:
                dist[n] = dist[p] + 1
                q.append(n)
    return False


def value(c):
    return max(c[0], c[1], c[2]) / 255.0


def merged_count(cols, tol=MERGE_TOL):
    reps = []
    for c in sorted(cols, key=lambda c: (c[0] + c[1] + c[2], c)):
        if not any(max(abs(c[i] - r[i]) for i in range(3)) <= tol for r in reps):
            reps.append(c)
    return len(reps)


def edge_shift(b0, b1, hid=()):
    """A rigid shift between two bboxes (x0, y0, x1, y1): per axis the smaller of the two edges' moves when both move the same way
    (one edge moving alone is a jostle or an occlusion, not a jump). hid: edge indices (0-3) covered in either frame: no shift read."""
    def ax(i, j):
        d0, d1 = b1[i] - b0[i], b1[j] - b0[j]
        if i in hid and j in hid:
            return None  # both edges covered: no reading on this axis
        if i in hid or j in hid:  # one covered: the other edge alone
            return d1 if i in hid else d0
        return min(d0, d1, key=abs) if (d0 > 0) == (d1 > 0) and d0 and d1 else 0
    return ax(0, 2), ax(1, 3)


COVERS = ("arm_l", "arm_r", "weapon")  # parts that may pass in front of the head and hide one of its edges


def hidden_edges(fr, pts):
    """Edges (0 left, 1 top, 2 right, 3 bottom) of pts' bbox that an arm or weapon pixel touches from outside: covered, not moved."""
    x0, y0, x1, y1 = bbox(pts)
    out = set()
    for i, ring in ((0, [(x0 - 1, y) for y in range(y0, y1 + 1)]), (2, [(x1 + 1, y) for y in range(y0, y1 + 1)]),
                    (1, [(x, y0 - 1) for x in range(x0, x1 + 1)]), (3, [(x, y1 + 1) for x in range(x0, x1 + 1)])):
        if any(fr.grp.get(q) in COVERS for q in ring):
            out.add(i)
    return out


def bbox(pts):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return (min(xs), min(ys), max(xs), max(ys))


def light_side(px, pts):
    """Mean over rows of V at the row's left edge minus V at its right edge (spec section 2: shadow on both outer edges; light from
    one side lights one edge every row). Positive: lit from the left."""
    rows = defaultdict(list)
    for x, y in pts:
        rows[y].append(x)
    d = [value(px[(min(xs), y)]) - value(px[(max(xs), y)]) for y, xs in rows.items() if max(xs) - min(xs) >= LIGHT_MIN_W]
    return statistics.mean(d) if d else 0.0


def row_widths(pts):
    rows = defaultdict(list)
    for x, y in pts:
        rows[y].append(x)
    return [len(v) for v in rows.values()]


def leg_share(px):
    """(leg rows, height) of a figure's pixels by sprite_metrics' crotch landmark, or None where it finds no legs."""
    import sprite_metrics as SM
    im = Image.new("RGBA", (max(x for x, _ in px) + 1, max(y for _, y in px) + 1), (0, 0, 0, 0))
    for k, c in px.items():
        im.putpixel(k, c)
    m = SM.measure(im) or {}
    return (m["leg_rows"], m["height"]) if m.get("leg_rows") else None


def arm_merge(fr, ls):
    """(no-contrast outline cells, outline cells, arm px) of the forearm+hand letters ls against the torso beside them; None: not shown."""
    arm = {p for p, l in fr.lab.items() if l in ls}
    if not arm:
        return None
    cells = [(p, (p[0] + dx, p[1] + dy)) for p in arm for dx, dy in N4 if (p[0] + dx, p[1] + dy) not in arm]
    low = sum(1 for p, q in cells if fr.grp.get(q) == "trunk" and max(abs(a - b) for a, b in zip(fr.px[p][:3], fr.px[q][:3])) <= ARM_CONTRAST)
    return low, len(cells), len(arm)


# ---- the checks ----
def frame_checks(fr, pal, robe):
    """[(code, message, [xy])] for one frame."""
    out = []
    px, grp, lab = fr.px, fr.grp, fr.lab
    declared, derived = pal
    W, H = fr.img.size
    c0, c1 = PAD, PAD + fr.cell - 1
    opaque = set(px)
    over = [k for k in px if k[0] < c0 - RUNTIME_PAD or k[0] > c1 + RUNTIME_PAD]
    if over:
        out.append(("OVERFLOW", "%d px of %s past the runtime pad" % (len(over), "/".join(sorted({lab[k] for k in over}))), over))
    edge = [k for k in px if k[1] == 0 or (grp[k] != "weapon" and (k[0] <= c0 or k[0] >= c1)) or k[0] in (c0 - RUNTIME_PAD, c1 + RUNTIME_PAD)]
    if edge:
        out.append(("CLIP", "%d px of %s on the cell edge (a weapon: the pad's; any: the top row)" % (len(edge), "/".join(sorted({lab[k] for k in edge}))), edge))
    alpha = [k for k, c in px.items() if c[3] != 255]
    if alpha:
        out.append(("ALPHA", "%d px" % len(alpha), alpha))
    solid = opaque if FX_SOLID else opaque - fr.added  # pixels a material tag added (drips) may fall free
    comps = components(solid)
    for comp in comps[1:]:
        parts = Counter(lab[p] for p in comp).most_common(2)
        what = "/".join(p for p, _ in parts)
        out.append(("SPECK" if len(comp) <= SPECK_MAX else "ISLAND", "%d px of %s" % (len(comp), what), comp))
    for p in solid:
        if lab[p] in ("fx", "eyes", "hair"):  # hair: strand tips hang off one pixel on purpose (the refs' messy heads do)
            continue
        nb = [n for n in ((p[0] + dx, p[1] + dy) for dx, dy in N8) if n in opaque]
        if len(nb) != 1:
            continue
        pair = {lab[p], lab[nb[0]]}
        if grp[nb[0]] != grp[p] and grp[nb[0]] != "fx" and not (pair & {"weapon"} and pair & {"h", "H"}):  # a pommel past the fist
            out.append(("ORPHAN", "%s pixel on %s" % (lab[p], lab[nb[0]]), [p]))
    by = defaultdict(list)
    for p, l in lab.items():
        by[l].append(p)
    for ch in CHAINS:
        for a, b in zip(ch, ch[1:]):
            A, B = by.get(a), by.get(b)
            if not A or not B:
                continue
            d = min(cheb(p, q) for p in A for q in B)
            if d > 1 and not linked(A, B, opaque, d + JOINT_DETOUR):
                near = [p for p in A if min(cheb(p, q) for q in B) <= d + 1] + [q for q in B if min(cheb(p, q) for p in A) <= d + 1]
                out.append(("JOINT_GAP", "%s-%s %d px apart" % (a, b, d - 1), near))
    head = [p for p, g in grp.items() if g == "head"]
    body = [p for p, g in grp.items() if g not in ("head", "weapon")]
    if head and body:
        hs = set(head)
        if not any((p[0] + dx, p[1] + dy) in hs for p in body for dx, dy in N8):
            out.append(("HEAD_OFF", "head not touching the body", head))
    for h in holes(opaque, W, H):
        if len(h) > HOLE_MAX:
            continue
        ring = {grp[n] for p in h for n in ((p[0] + dx, p[1] + dy) for dx, dy in N4) if n in px}
        ring.discard("fx")
        if len(ring) == 1 and "weapon" not in ring:
            out.append(("HOLE", "%d px in %s" % (len(h), ring.pop()), h))
    off = [p for p, c in px.items() if c[:3] not in declared and c[:3] not in derived and p not in fr.fx]
    if off:
        cols = Counter(px[p][:3] for p in off)
        srcs = Counter(lab[p] for p in off).most_common(3)
        out.append(("OFF_RAMP", "%d px, %d colours (%s) on %s" % (len(off), len(cols), " ".join("#%02x%02x%02x" % c for c, _ in cols.most_common(3)),
                                                                   "/".join(s for s, _ in srcs)), off))
    n = merged_count({c[:3] for p, c in px.items() if lab[p] != "fx" and p not in fr.lit})  # a cast's energy and its light carry their own tones
    if n > FIG_COLOURS_MAX:
        out.append(("COLOURS", "%d merged colours" % n, []))
    piece = defaultdict(set)
    for p, c in px.items():
        if c[:3] in declared:
            piece[lab[p] if lab[p] in HEADS.values() or lab[p] in ("weapon", "fx") else "body"].add(c[:3])
    for k, cs in piece.items():
        if k != "body" and len(cs) > PART_COLOURS_MAX:
            out.append(("PART_COLOURS", "%s %d colours" % (k, len(cs)), []))
    gl = [p for p, c in px.items() if c[:3] in {g[:3] for g in folk.GLEAM} and lab[p] not in ("weapon", "fx")]  # on a face or body
    if gl:
        out.append(("GLEAM_OFF", "gleam centre on %s" % lab[gl[0]], gl))
    black = [p for p, c in px.items() if c[:3] == (0, 0, 0)]
    if black and (fr.anim == "idle" and fr.k == 0 or any(lab[p] != "eyes" for p in black)):  # on eyes (spec allows): once a case
        out.append(("BLACK", "%d px #000000 on %s" % (len(black), "/".join(sorted({lab[p] for p in black}))), black))
    gy = folk.R()["origin"][1] - 1  # the ground row: feet stand on it
    below = [p for p, g in grp.items() if g == "weapon" and p[1] > gy]
    if below:
        out.append(("BELOW_GROUND", "%d weapon px below row %d" % (len(below), gy), below))
    if (fr.anim in CALM or fr.anim in WALKS) and not any(p[1] == gy for p, g in grp.items() if g != "weapon"):
        out.append(("FLOAT", "lowest body row %d, ground %d" % (max((p[1] for p, g in grp.items() if g != "weapon"), default=-1), gy), []))
    nd = sum(1 for p, c in px.items() if c[:3] in derived and p not in fr.fx)
    if px and nd / len(px) > DERIVED_MAX and fr.anim == "idle" and fr.k == 0:  # house-wide, so once a case
        out.append(("DERIVED", "%d%% of px in derived shading tones" % round(100 * nd / len(px)), [p for p, c in px.items() if c[:3] in derived]))
    if fr.anim == "idle":
        L, Rr = by.get("i", []) + by.get("k", []), by.get("I", []) + by.get("K", [])
        if L and Rr and not robe:
            rows = {y for _, y in L} & {y for _, y in Rr}
            fused = bool(rows) and all(min(x for x, y in Rr if y == r) - max(x for x, y in L if y == r) <= 1 for r in rows)
            if fused:
                out.append(("FUSED", "no gap between the legs in %d rows" % len(rows), L + Rr))
        if fr.k == 0:
            ls = None if robe or fr.pose.get("skirt") else leg_share({p: c for p, c in px.items() if grp[p] != "weapon"})
            if ls and ls[0] < LEGS_FRAC_MIN * ls[1]:
                out.append(("LEGS_SHORT", "legs %d rows of %d (%.2f; refs' lower quartile %.2f)" % (ls[0], ls[1], ls[0] / ls[1], LEGS_FRAC_MIN), []))
            arm = by.get("u", []) + by.get("a", [])  # the near arm (al, in front)
            legs = [by.get("i", []) + by.get("k", []), by.get("I", []) + by.get("K", [])]
            if arm and all(legs) and not robe:  # the thicker leg's median row (one leg may stand half behind the other)
                aw, lw = statistics.median(row_widths(arm)), max(statistics.median(row_widths(L)) for L in legs)
                leg = legs[0] + legs[1]
                if abs(aw - lw) > PARITY_PX:
                    out.append(("LIMB_PARITY", "arm %g px, leg %g px" % (aw, lw), arm + leg))
            s = light_side(px, by.get("t", []))  # the torso only: a head's hair sweeps to one side in the refs too
            if abs(s) > LIGHT_SIDE_MAX:
                out.append(("LIGHT_SIDE", "torso %s edge lighter by %.2f V" % ("left" if s > 0 else "right", abs(s)), by.get("t", [])))
    for ls, name in (("ah", "near"), ("AH", "far")):
        am = arm_merge(fr, ls)
        if am and am[0] >= ARM_MERGE_MIN and am[0] >= ARM_MERGE_FRAC * am[1]:
            out.append(("ARM_MERGED", "%s forearm+hand: %d of %d outline cells are torso within %d of its colour" % (name, am[0], am[1], ARM_CONTRAST),
                        [p for p, l in lab.items() if l in ls]))
    return out


def case_checks(frames):
    """[(index in frames, code, message, [xy])] over one figure's frames together: a forearm+hand showing a third of its most."""
    out = []
    for ls, name in (("ah", "near"), ("AH", "far")):
        n = [sum(1 for l in f.lab.values() if l in ls) + sum(1 for l in f.under.values() if l in ls) for f in frames]  # behind an orb it holds: shown
        top = max(n, default=0)
        if top < ARM_HIDDEN_MIN:
            continue
        for i, f in enumerate(frames):
            if n[i] <= ARM_HIDDEN_FRAC * top:
                out.append((i, "ARM_LOST", "%s forearm+hand shows %d of its %d px" % (name, n[i], top), [p for p, l in f.lab.items() if l in ls]))
    return out


def anim_checks(frames, loop):
    """[(index in frames, code, message, [xy])] across one animation's consecutive frames."""
    out = []
    pairs = list(zip(range(len(frames) - 1), range(1, len(frames))))
    if loop and len(frames) > 2:
        pairs.append((len(frames) - 1, 0))
    calm = frames[0].anim in CALM
    for i, j in pairs:
        a, b = frames[i], frames[j]
        ha = [p for p, g in a.grp.items() if g == "head"]
        hb = [p for p, g in b.grp.items() if g == "head"]
        if ha and hb:
            sx, sy = edge_shift(bbox(ha), bbox(hb), hidden_edges(a, ha) | hidden_edges(b, hb))
            na, nb_ = head_at(a), head_at(b)
            nx, ny = nb_[0] - na[0], nb_[1] - na[1]
            ex, ey = (0 if sx is None else sx - nx), (0 if sy is None else sy - ny)
            if max(abs(ex), abs(ey)) > JITTER_PX:
                out.append((j, "JITTER_HEAD", "head moved %+d,%+d on its neck from frame %d" % (ex, ey, a.k), hb))
            elif calm and max(abs(nx), abs(ny)) > JERK_PX:
                out.append((j, "JERK_HEAD", "the pose moves the head %+d,%+d from frame %d (neck, look, turn, tilt)" % (nx, ny, a.k), hb))
        ta = [p for p, g in a.grp.items() if g == "trunk"]
        tb = [p for p, g in b.grp.items() if g == "trunk"]
        if calm and ta and tb:
            sx, sy = edge_shift(bbox(ta), bbox(tb), hidden_edges(a, ta) | hidden_edges(b, tb))
            sx, sy = sx or 0, sy or 0
            if max(abs(sx), abs(sy)) > TORSO_JUMP_PX:
                out.append((j, "JITTER_TORSO", "trunk moved %+d,%+d from frame %d" % (sx, sy, a.k), tb))
    if loop and len(frames) > 2:
        ch = [len(set(frames[i].px.items()) ^ set(frames[j].px.items())) // 2 for i, j in pairs]
        if statistics.mean(ch) < STIFF_PX:
            out.append((0, "STIFF", "%.1f px change a frame (%s)" % (statistics.mean(ch), ",".join(map(str, ch))), []))
    if frames[0].anim in WALKS:
        sgn = set()
        for f in frames:
            L = [p for p, l in f.lab.items() if l == "k"]
            Rr = [p for p, l in f.lab.items() if l == "K"]
            if L and Rr:
                d = statistics.mean(x for x, _ in L) - statistics.mean(x for x, _ in Rr)
                if abs(d) >= 0.5:
                    sgn.add(d > 0)
        if len(sgn) < 2:
            out.append((0, "NO_CROSS", "the shins keep their sides all cycle", []))
    if calm:
        for side, lt in (("l", "f"), ("r", "F")):
            feet = [[p for p, l in f.lab.items() if l == lt] for f in frames]
            if not all(feet):
                continue
            base = [max(y for _, y in ft) for ft in feet]
            cols = [statistics.median(x for x, _ in ft) for ft in feet]
            for j in range(1, len(frames)):
                if abs(base[j] - base[0]) > FEET_DRIFT_PX or abs(cols[j] - cols[0]) > FOOT_SLIDE_PX:
                    out.append((j, "DRIFT", "foot_%s %+d,%+d from frame 0" % (side, cols[j] - cols[0], base[j] - base[0]), feet[j]))
    for i in range(len(frames)):  # weapon flicker: three consecutive frames (a loop's wrap the seam) drawing the weapon at step A, B, A where B's w sits just past A's boundary
        if len(frames) < 3 or (not loop and i in (0, len(frames) - 1)):
            continue
        tri = [frames[i - 1], frames[i], frames[(i + 1) % len(frames)]]
        ws = [f.pose.get("w") for f in tri]
        if None in ws or not any(l == "weapon" for f in tri for l in f.lab.values()):
            continue
        u = [(float(w) - folk.REST_W) / 22.5 for w in ws]
        st = [folk.rnd(x) for x in u]
        if st[0] == st[2] != st[1] and (abs(u[1] - st[0]) - 0.5) * 22.5 <= W_FLICKER_DEG:
            out.append((i, "W_FLICKER", "w %g is %.1f deg past step %+d's edge between w %g and %g (k%d-%d)" %
                        (ws[1], (abs(u[1] - st[0]) - 0.5) * 22.5, st[0], ws[0], ws[2], tri[0].k, tri[2].k), []))
    for limb in ("al", "ar"):  # draw layer per frame: the pose's back list; a run of the other layer shorter than LAYER_RUN_MIN pops
        seq = [limb in (f.pose.get("back") or []) for f in frames]
        n = len(seq)
        if n < 3 or len(set(seq)) < 2:
            continue
        start = next(i for i in range(n) if seq[i] != seq[i - 1]) if loop else 0  # a loop's runs wrap around the seam
        runs, i = [], 0
        while i < n:
            j = i
            while j + 1 < n and seq[(start + j + 1) % n] == seq[(start + i) % n]:
                j += 1
            runs.append(((start + i) % n, j - i + 1, seq[(start + i) % n]))
            i = j + 1
        for r, (at, ln, back) in enumerate(runs):
            if ln < LAYER_RUN_MIN and (loop or 0 < r < len(runs) - 1):
                out.append((at, "LAYER_POP", "%s is %s the torso for only %d frame%s (k%d-%d)" % (limb, "behind" if back else "in front of", ln, "s" * (ln > 1),
                                                                                                 frames[at].k, frames[(at + ln - 1) % n].k), []))
    return out


def head_offset(fr):
    """(head bbox centre x - the visible neck's mean x (0 when the neck is hidden), chin row - torso top row), or None."""
    lab = {**fr.lab, **fr.under}  # under a cast's energy the head and torso are still there
    head = [p for p, l in lab.items() if (l in HEADS.values() or GROUP.get(l) == "head") and l != "hair"]
    t = [p for p, l in lab.items() if l == "t"]
    if not head or not t:
        return None
    hb = bbox(head)
    top = min(y for _, y in t)
    neck = [x for (x, y), l in fr.lab.items() if l == "n"]  # the neck's visible pixels: the column the head should sit over
    dx = (hb[0] + hb[2]) / 2.0 - statistics.mean(neck) if neck else 0.0
    return (dx, hb[3] - top)


def head_at(fr):
    """Where the pose puts the head's joint: the neck anchor plus its look, tilt and turn nudges, as folk.frame places it."""
    import uv
    x, y = fr.anchors["neck"]
    lx, ly = uv.LOOK.get(fr.pose.get("look") or "", (0, 0))
    x, y = x + lx, y + ly
    if fr.pose.get("tilt") is not None:
        t = folk.tilt_offset(int(fr.pose["tilt"]))
        x, y = x + t[0], y + t[1]
    turn = int(fr.pose.get("turn", 0))
    return (x + (turn > 0) - (turn < 0), y)


def static_checks():
    """[(code, message)] on the data alone: ramp tone counts; each body's arm and leg widths."""
    import parts
    out = []
    for m, rs in parts.table("ramps")["materials"].items():
        for n, ts in rs.items():
            if isinstance(ts, list) and len(ts) > TONES_MAX:
                out.append(("TONES", "ramps.json %s.%s has %d tones" % (m, n, len(ts))))
    import uv
    rest = folk.R()["rest"]
    tex = [(u, v) for v, row in enumerate(rest) for u, ch in enumerate(row) if ch == "t"]
    for png in sorted(glob.glob(os.path.join(ROOT, "Assets/uv/pieces/folk/*-ai.png"))):
        side = uv.load(uv.side_of(rel(png)))
        if side.get("slot") != "torso":
            continue
        im = Image.open(png).convert("RGBA")
        got = sum(1 for k in tex if k[0] < im.width and k[1] < im.height and im.getpixel(k)[3])
        if got < COVER_MIN * len(tex):
            out.append(("COVER", "%s paints %d of %d torso texels" % (rel(png), got, len(tex))))
    for name, B in folk.R()["bodies"].items():
        if abs(B["arm"][3] - B["leg"][2]) > PARITY_PX:
            out.append(("LIMB_PARITY", "body %s: arm width %d, leg width %d" % (name, B["arm"][3], B["leg"][2])))
    for name, S in folk.R().get("species", {}).items():
        B = folk_body.body_of({"species": name})
        if abs(B["arm"][3] - B["leg"][2]) > PARITY_PX:
            out.append(("LIMB_PARITY", "species %s: arm width %d, leg width %d" % (name, B["arm"][3], B["leg"][2])))
    return out


# ---- the run ----
def specs():
    pre = sorted(glob.glob(os.path.join(ROOT, folk.OUT, "presets", "*.json")))
    return pre + folk.figures()


def cases(full=False, only=None):
    """[(label dict, fig, routines?)]."""
    Rg = folk.R()
    out = []
    for p in specs():
        fig = rig.load(p)
        name = os.path.basename(p)[:-5].replace("-ai", "")
        if full:
            for st in Rg["styles"]:
                for b in Rg["bodies"]:
                    out.append(({"spec": name, "style": st, "body": b}, dict(fig, style=st, body=b), True))
        else:
            out.append(({"spec": name, "style": fig.get("style", Rg["default_style"]), "body": folk_body.body_name(fig)}, fig, False))
    if not full and folk.figures():
        base = rig.load(folk.figures()[0])
        name = os.path.basename(folk.figures()[0])[:-5].replace("-ai", "")
        for st in Rg["styles"]:
            for b in Rg["bodies"]:
                out.append(({"spec": name, "style": st, "body": b}, dict(base, style=st, body=b), st == Rg["default_style"] and b == "medium"))
        for sp in Rg.get("species", {}):
            f = dict(base, species=sp)
            f.pop("body", None)
            out.append(({"spec": name + "+" + sp, "style": f.get("style", Rg["default_style"]), "body": folk_body.body_name(f)}, f, False))
    if only:
        out = [c for c in out if any(only in str(v) for v in c[0].values())]
    return out


def robed(fig):
    """A long robe's skirt hides the legs (no leg checks)."""
    import uv
    return any(uv.load(uv.side_of(t)).get("skirt") == "long" for t in fig.get("textures", []))


def case_findings(lab, fig, frames):
    """Every finding for one figure's rendered frames (the frame, animation and case checks), as run() lists them."""
    found = []
    pal = palette(fig)
    robe = robed(fig)
    rows = defaultdict(list)
    for i, fr in enumerate(frames):
        rows[fr.anim].append(i)
        for code, msg, xy in frame_checks(fr, pal, robe):
            found.append(dict(lab, code=code, sev="error" if code in ERRORS else "warn", anim=fr.anim, k=fr.k, msg=msg, xy=xy, i=i))
    ref = next((head_offset(f) for f in frames if f.anim == "idle"), None)
    f0 = next((f for f in frames if f.anim == "idle"), None)
    ecol = {f0.px[p][:3] for p, l in f0.lab.items() if l == "eyes"} if f0 else set()
    base = sum(1 for p, c in f0.px.items() if c[:3] in ecol and f0.lab[p] != "eyes") if f0 else 0
    for i, fr in enumerate(frames):
        extra = [p for p, c in fr.px.items() if c[:3] in ecol and fr.lab[p] != "eyes"]
        if ecol and len(extra) > base and any(l == "eyes" for l in fr.lab.values()):
            found.append(dict(lab, code="EYES_DOUBLE", sev="error", anim=fr.anim, k=fr.k, msg="%d eye-coloured px off the eye layer (idle k0: %d)" %
                              (len(extra), base), xy=extra, i=i))
        off = head_offset(fr)
        if ref and off and (abs(off[1] - ref[1]) > HEAD_SLIDE_PX or abs(off[0] - ref[0]) > HEAD_SLIDE_X):
            found.append(dict(lab, code="HEAD_SLIDE", sev="warn", anim=fr.anim, k=fr.k, msg="head %+g,%+g from its idle place on the torso" %
                              (off[0] - ref[0], off[1] - ref[1]), xy=[p for p, g in fr.grp.items() if g == "head"], i=i))
    for i, code, msg, xy in case_checks(frames):
        found.append(dict(lab, code=code, sev="error" if code in ERRORS else "warn", anim=frames[i].anim, k=frames[i].k, msg=msg, xy=xy, i=i))
    loops = {n: a.get("loop", False) for n, a in folk.anims(fig.get("style", folk.R()["default_style"])).items()}
    for n, idx in rows.items():
        for j, code, msg, xy in anim_checks([frames[i] for i in idx], loops.get(n, False)):
            found.append(dict(lab, code=code, sev="error" if code in ERRORS else "warn", anim=n, k=frames[idx[j]].k, msg=msg, xy=xy, i=idx[j]))
    return found


def run(full=False, only=None, keep=False):
    """findings [{code, sev, spec, style, body, anim, k, msg, xy}] and, with keep, the frames per case."""
    found, kept = [], []
    for code, msg in static_checks():
        found.append({"code": code, "sev": "error" if code in ERRORS else "warn", "spec": "(data)", "style": "", "body": "", "anim": "",
                      "k": -1, "msg": msg, "xy": []})
    for lab, fig, routines in cases(full, only):
        frames = render(fig, routines)
        found += case_findings(lab, fig, frames)
        if keep:
            kept.append((lab, frames))
    return found, kept


def runtime_frame(img, anim, k, fig_cell):
    """A label-free Frame from a runtime image (8 px pad) set in the 16 px pad canvas the checks expect: every pixel 'the body'."""
    g = Frame()
    g.img = Image.new("RGBA", (fig_cell + 2 * PAD, img.height), (0, 0, 0, 0))
    g.img.paste(img, (PAD - RUNTIME_PAD, 0))
    p = g.img.load()
    g.px = {(x, y): p[x, y] for y in range(g.img.height) for x in range(g.img.width) if p[x, y][3]}
    g.lab = {k_: "t" for k_ in g.px}
    g.grp = {k_: "trunk" for k_ in g.px}
    g.pose, g.anchors, g.anim, g.k, g.cell, g.fx, g.added = {}, {}, anim, k, fig_cell, set(), set()
    return g


def frame_diff(py_img, gd_img, cell):
    """[xy in the Python canvas] where the runtime's frame (8 px pad) differs from the composer's (16 px pad) as the game would show it."""
    want = py_img.crop((PAD - RUNTIME_PAD, 0, PAD + cell + RUNTIME_PAD, py_img.height))
    a, b = want.load(), gd_img.load()
    return [(x + PAD - RUNTIME_PAD, y) for y in range(gd_img.height) for x in range(gd_img.width) if (a[x, y][3] or b[x, y][3]) and a[x, y] != b[x, y]]


def godot_dump(out, seed, samples):
    """Run Util/folk_qa_dump.gd (UvFolk.frames at the game's pad) into out: the figures' meta."""
    import shutil, subprocess
    exe = shutil.which("godot")
    if not exe:
        sys.exit("folk_qa --godot: no `godot` on the PATH")
    r = subprocess.run([exe, "--headless", "--path", ROOT, "-s", "Util/folk_qa_dump.gd", "--", out, str(seed), str(samples)], capture_output=True, text=True)
    if not os.path.exists(os.path.join(out, "figs.json")):
        sys.exit("folk_qa --godot: the dump failed (run `godot --headless --path . --import` after adding scripts)\n" + (r.stdout + r.stderr)[-1500:])
    return json.load(open(os.path.join(out, "figs.json")))


def run_godot(seed=1, samples=GODOT_SAMPLES, keep_dir=None):
    """findings for the game's own frames: the repo's figure specs and `samples` random sampler figures dumped through Godot's UvFolk (the
    runtime path, every animation it plays, weapon sets and hit flashes too), against the Python composer's (RUNTIME_DIFF), the Python
    frames of the same figures through every check, and the label-free checks (RUNTIME_CODES) on every runtime frame."""
    import tempfile
    out = keep_dir or tempfile.mkdtemp(prefix="folk_qa_")
    os.makedirs(out, exist_ok=True)
    meta = godot_dump(out, seed, samples)
    found = []
    for m in meta:
        fig = json.loads(json.dumps(m["fig"]).replace("res://", ""))
        lab = {"spec": "runtime:" + m["name"].replace("-ai", ""), "style": fig.get("style", folk.R()["default_style"]), "body": folk_body.body_name(fig)}
        frames = render(fig)
        found += case_findings(lab, fig, frames)
        py = {(f.anim, f.k): f for f in render({k_: v for k_, v in fig.items() if k_ != "fx"})}  # UvFolk.frames plays no baked fx (only UvFolk.compose does), so compare without them
        pal = palette(fig)
        cell = folk.R()["cell"]
        tagged = bool(fig.get("material_tags"))
        for anim, n in m["anims"].items():
            strip = Image.open(os.path.join(out, "%s__%s.png" % (m["name"], anim))).convert("RGBA")
            w = strip.width // n
            for k in range(n):
                gd = strip.crop((k * w, 0, (k + 1) * w, strip.height))
                rf = runtime_frame(gd, anim, k, cell)
                here = dict(lab, anim=anim, k=k, i=-1)
                p = py.get((anim, k))
                diff = []
                if p is not None:
                    diff = frame_diff(p.img, gd, cell)
                    if diff:
                        found.append(dict(here, code="RUNTIME_DIFF", sev="error", msg="%d px differ from the Python composer's frame" % len(diff), xy=diff))
                elif anim in {f.anim for f in frames}:
                    found.append(dict(here, code="RUNTIME_DIFF", sev="error", msg="the runtime has frame %d of %s, the Python composer's has %d" %
                                      (k, anim, sum(1 for f in frames if f.anim == anim)), xy=[]))
                if p is not None and not diff:  # the Python frame, labelled, went through every check already
                    continue
                for code, msg, xy in frame_checks(rf, pal, False):
                    if code in RUNTIME_CODES and not (anim.endswith(RUNTIME_FX) and code != "ALPHA") and not (tagged and code in COLOUR_CODES):
                        found.append(dict(here, code=code, sev="error" if code in ERRORS else "warn", msg="runtime: " + msg, xy=xy))
    return found


def report(found, out=sys.stdout, per=6):
    by = defaultdict(list)
    for f in found:
        by[f["code"]].append(f)
    for code in sorted(by, key=lambda c: (c not in ERRORS, c)):
        fs = by[code]
        print("%s %s: %d frames - %s" % ("error" if code in ERRORS else "warn ", code, len(fs), TEXT[code]), file=out)
        grp = defaultdict(list)
        for f in fs:
            grp[(f["spec"], f["style"], f["body"], f["anim"])].append(f)
        for n, (key, g) in enumerate(sorted(grp.items(), key=lambda kv: -len(kv[1]))):
            if n >= per:
                print("    ... %d more groups" % (len(grp) - per), file=out)
                break
            ks = sorted({f["k"] for f in g if f["k"] >= 0})
            print("    %s %s %s %s%s: %s" % (key + ((" k" + ",".join(map(str, ks))) if ks else "",) + (g[0]["msg"],)), file=out)


def summary(found):
    c = Counter(f["code"] for f in found)
    e = sum(v for k, v in c.items() if k in ERRORS)
    w = sum(v for k, v in c.items() if k not in ERRORS)
    return e, w, c


def baseline_of(found):
    """{"errors": {"spec/style/body": {"CODE@anim": n}}, "warnings": {"spec/style/body": {"CODE": n}}}: counts of findings, no frame lists.
    Errors are held per animation (a new break in a figure that already has others elsewhere still shows); warnings per figure."""
    out = {"errors": defaultdict(Counter), "warnings": defaultdict(Counter)}
    for f in found:
        key = "%s/%s/%s" % (f["spec"], f["style"], f["body"])
        if f["code"] in ERRORS:
            out["errors"][key]["%s@%s" % (f["code"], f["anim"] or "-")] += 1
        else:
            out["warnings"][key][f["code"]] += 1
    return {k: {a: dict(sorted(b.items())) for a, b in sorted(v.items())} for k, v in out.items()}


def cmd_baseline(a):
    found, _ = run()
    b = baseline_of(found)
    doc = {"_note": "Counts of folk_qa findings per figure (spec/style/body) at the last `folk_qa.py baseline`: errors per animation, warnings per figure. "
           "`folk_qa.py check --gate` fails only on counts above these (docs/sprite-qa.md). Rewrite with `folk_qa.py baseline` after fixing art (the counts only go down) "
           "or adding a figure. Default `check` set only.", "errors": b["errors"], "warnings": b["warnings"]}
    with open(BASELINE, "w") as fh:
        fh.write("{\n")
        fh.write(' "_note": %s,\n' % json.dumps(doc["_note"]))
        for i, sec in enumerate(("errors", "warnings")):
            fh.write(' "%s": {\n' % sec)
            fh.write(",\n".join('  %s: %s' % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in doc[sec].items()))
            fh.write("\n }%s\n" % ("," if i == 0 else ""))
        fh.write("}\n")
    e, w, _ = summary(found)
    print("folk_qa baseline: %s written (%d errors, %d warnings in %d figures)" % (rel(BASELINE), e, w, len(set(b["errors"]) | set(b["warnings"]))))


def gate(found, strict=False, base=None):
    """The new findings: those above the baseline's count for their figure/animation/code (errors; warnings too when strict)."""
    if base is None:
        try:
            base = json.load(open(BASELINE))
        except OSError:
            sys.exit("folk_qa: no %s; run `folk_qa.py baseline` first" % rel(BASELINE))
    seen, new = Counter(), []
    for f in found:
        err = f["code"] in ERRORS
        if not err and not strict:
            continue
        key = "%s/%s/%s" % (f["spec"], f["style"], f["body"])
        sub = "%s@%s" % (f["code"], f["anim"] or "-") if err else f["code"]
        seen[(err, key, sub)] += 1
        if seen[(err, key, sub)] > base["errors" if err else "warnings"].get(key, {}).get(sub, 0):
            new.append(f)
    return new


def cmd_check(a):
    if a.gate and a.full:
        sys.exit("folk_qa: the baseline covers the default set; --gate and --full don't mix")
    if a.godot and (a.gate or a.full or a.only):
        sys.exit("folk_qa: --godot runs its own sample; it doesn't mix with --gate, --full or --only")
    found = run_godot(a.seed, a.samples) if a.godot else run(a.full, a.only)[0]
    e, w, c = summary(found)
    if a.gate:
        new = gate(found, a.strict)
        report(new)
        ne = sum(1 for f in new if f["code"] in ERRORS)
        print("folk_qa check --gate: %d new errors, %d new warnings%s vs the baseline (%d errors, %d warnings now)" %
              (ne, len(new) - ne, "" if a.strict else " (warnings not gated: --strict)", e, w))
        sys.exit(1 if new else 0)
    report(found)
    print("folk_qa check: %d errors, %d warnings (%s)" % (e, w, ", ".join("%s %d" % kv for kv in sorted(c.items()))))
    sys.exit(1 if e else 0)


def cmd_report(a):
    found, _ = run(a.full, a.only)
    report(found, per=1000)
    e, w, _ = summary(found)
    print("folk_qa report: %d errors, %d warnings" % (e, w))


def cmd_sheet(a):
    found, kept = run(a.full, a.only, keep=True)
    sheet(found, kept, a.out, a.all)
    report(found)
    e, w, _ = summary(found)
    print("folk_qa sheet: %d errors, %d warnings" % (e, w))


def sheet(found, kept, out, everything=False):
    sc = SHEET_SCALE
    flags = defaultdict(list)
    for f in found:
        if "i" in f:
            flags[(f["spec"], f["style"], f["body"], f["i"])].append(f)
    rows = []
    for lab, frames in kept:
        anims = defaultdict(list)
        for i, fr in enumerate(frames):
            anims[fr.anim].append(i)
        for n, idx in anims.items():
            hit = any(flags.get((lab["spec"], lab["style"], lab["body"], i)) for i in idx)
            if hit or everything:
                rows.append((lab, n, idx, frames))
    weight = lambda r: -sum(10 if f["sev"] == "error" else 1 for i in r[2] for f in flags.get((r[0]["spec"], r[0]["style"], r[0]["body"], i), []))
    rows.sort(key=weight)
    if len(rows) > SHEET_MAX_ROWS:
        print("sheet: the %d most flagged of %d rows (--only narrows it)" % (SHEET_MAX_ROWS, len(rows)))
    rows = rows[:SHEET_MAX_ROWS]
    x0 = PAD - RUNTIME_PAD  # each frame shown as the game keeps it: the cell and its runtime pad, the pad greyed
    if not rows:
        rows_n, cols = 1, 1
    else:
        rows_n, cols = len(rows), max(len(r[2]) for r in rows)
    cw = (32 + 2 * RUNTIME_PAD + 2) * sc
    rh = 32 * sc + 24
    img = Image.new("RGBA", (220 + cols * (cw + 4), 4 + rows_n * rh), (40, 40, 44, 255))
    dr = ImageDraw.Draw(img)
    if not rows:
        dr.text((4, 4), "no findings", fill=(230, 230, 230, 255))
    for r, (lab, n, idx, frames) in enumerate(rows):
        y = 4 + r * rh
        dr.text((4, y + 4), "%s\n%s %s\n%s" % (lab["spec"], lab["style"], lab["body"], n), fill=(230, 230, 230, 255))
        for c, i in enumerate(idx):
            fr = frames[i]
            x = 220 + c * (cw + 4)
            g = Image.new("RGBA", fr.img.size, (90, 143, 60, 255))
            gp = g.load()
            for xx in list(range(PAD)) + list(range(PAD + fr.cell, fr.img.width)):  # past the cell
                for yy in range(fr.img.height):
                    gp[xx, yy] = (70, 70, 74, 255)  # past the cell
            g.alpha_composite(fr.img)
            fl = flags.get((lab["spec"], lab["style"], lab["body"], i), [])
            gp = g.load()
            for f in fl:  # the flagged pixels tinted
                for p in f["xy"][:400]:
                    if 0 <= p[0] < g.width and 0 <= p[1] < g.height:
                        q = gp[p]
                        gp[p] = (min(255, q[0] // 2 + 128), q[1] // 2, q[2] // 2, 255) if f["sev"] == "error" else (min(255, q[0] // 2 + 120), min(255, q[1] // 2 + 100), q[2] // 3, 255)
            g = g.crop((x0 - 1, 0, x0 + fr.cell + 2 * RUNTIME_PAD + 1, fr.img.height))  # 1 px past the pad either side shows OVERFLOW
            img.paste(g.resize((cw, 32 * sc), Image.NEAREST), (x, y))
            if fl:
                err = any(f["sev"] == "error" for f in fl)
                dr.rectangle((x - 2, y - 2, x + cw + 1, y + 32 * sc + 1), outline=(230, 40, 40, 255) if err else (240, 200, 40, 255), width=2)
                codes = sorted({f["code"] for f in fl})
                dr.text((x, y + 32 * sc + 2), " ".join(codes)[:34], fill=(255, 120, 120, 255) if err else (240, 210, 90, 255))
            dr.text((x + 2, y + 2), str(fr.k), fill=(255, 255, 255, 255))
    img.save(out)
    print("wrote", out, "(%d rows)" % len(rows))


# ---- the references: label-free versions over the user's own sprites ----
def ref_legs(px, h, w):
    """The legs' median run width over the rows, from the feet up, that show two runs inside the hip span (sprite_metrics' crotch
    rule), the bottom 2 rows (feet) left out; None: no legs found (a robe, a monster)."""
    import sprite_metrics as SM
    rows = defaultdict(list)
    for x, y in px:
        rows[y].append(x)
    cx = round(statistics.median(x for x, _ in px))
    hip = SM.core(sorted(rows.get(int(h * 0.6), [])), cx) or [cx, cx]
    lo, hi = hip[0] - 2, hip[-1] + 2
    ws, y = [], h - 1
    while y > h * 0.4:
        rs = SM.runs(sorted(x for x in rows.get(y, []) if lo <= x <= hi))
        if len(rs) < 2:
            if ws or y < h - 3:
                break
        elif y < h - 2:
            ws += [len(r) for r in rs]
        y -= 1
    return statistics.median(ws) if ws else None


def ref_checks(png):
    """[(code, message)] for one hand-made sprite, the label-free versions: islands and specks; holes in the head (above sprite_metrics'
    neck: a pinhole elsewhere may sit between two parts of one colour family, which a sprite without labels can't tell apart); orphan
    pixels below the head (hair tips hang off one pixel by design); merged colours; arm vs leg thickness; light from one side on the
    torso. Not checked here: off-ramp (no declared ramps), jitter and drift (one frame), fused legs (a robe looks the same)."""
    import sprite_metrics as SM
    from recolor import families
    img = Image.open(png).convert("RGBA")
    p = img.load()
    bb = img.getbbox()
    out = []
    if any(0 < p[x, y][3] < 255 for y in range(img.height) for x in range(img.width)):
        out.append(("alpha", "soft edges (binarised at %d; not a finding: the sheet cutter's)" % REF_ALPHA))
    img = img.crop(bb)
    for y in range(img.height):  # binarised
        for x in range(img.width):
            c = img.getpixel((x, y))
            img.putpixel((x, y), c[:3] + (255,) if c[3] >= REF_ALPHA else (0, 0, 0, 0))
    W, H = img.size
    p = img.load()
    px = {(x, y): p[x, y] for y in range(H) for x in range(W) if p[x, y][3]}
    comps = components(set(px))
    for comp in comps[1:]:
        out.append(("SPECK" if len(comp) <= SPECK_MAX else "ISLAND", "%d px at %s" % (len(comp), comp[0])))
    tone = families(img, 5, set())[1]
    fam = {k: tone.get(c[:3], ("eye", 0))[0] for k, c in px.items()}
    m = SM.measure(img) or {}
    neck = m.get("head_h") if m.get("kind") == "figure" else H
    for h in holes(set(px), W, H):
        if len(h) <= HOLE_MAX and neck and all(q[1] < neck for q in h):
            ring = {fam[n] for q in h for n in ((q[0] + dx, q[1] + dy) for dx, dy in N4) if n in px}
            if len(ring) == 1:
                out.append(("HOLE", "%d px at %s" % (len(h), h[0])))
    for k in px:
        nb = [n for n in ((k[0] + dx, k[1] + dy) for dx, dy in N8) if n in px]
        if len(nb) == 1 and fam[nb[0]] != fam[k] and neck is not None and k[1] >= neck:
            out.append(("ORPHAN", "at %s" % (k,)))
    n = merged_count({c[:3] for c in px.values()})
    if n > FIG_COLOURS_MAX:
        out.append(("COLOURS", "%d merged colours" % n))
    lw = ref_legs(px, H, W) if m.get("kind") == "figure" else None
    if m.get("arm_w") is not None and m["arm_w"] >= REF_ARM_MIN_W and lw is not None and abs(m["arm_w"] - lw) > PARITY_PX:
        out.append(("LIMB_PARITY", "arm %g leg %g" % (m["arm_w"], lw)))
    if m.get("leg_rows", 0) >= LEGS_ROWS_FOUND and m["leg_rows"] < REF_LEGS_FRAC_MIN * m["height"]:
        out.append(("LEGS_SHORT", "legs %d rows of %d" % (m["leg_rows"], m["height"])))
    if m.get("head_h"):
        torso = [k for k in px if m["head_h"] <= k[1] < m["head_h"] + (H - m["head_h"]) // 2]
        s = light_side(px, torso)
        if abs(s) > LIGHT_SIDE_MAX:
            out.append(("LIGHT_SIDE", "torso by %.2f" % s))
    return out


def cmd_refs(a):
    import sprite_metrics as SM
    bad = 0
    worst = Counter()
    for png in SM.refs():
        fs = [f for f in ref_checks(png) if f[0] in ERRORS or (a.warn and f[0] in WARNS)]
        for f in fs:
            worst[f[0]] += 1
        if fs:
            bad += 1
            print("%s: %s" % (rel(png), "; ".join("%s %s" % f for f in fs)))
    n = len(SM.refs())
    print("folk_qa refs: %d of %d hand-made sprites pass%s" % (n - bad, n, (" (" + ", ".join("%s %d" % kv for kv in worst.items()) + ")") if worst else ""))
    sys.exit(1 if bad and not a.warn else 0)


# ---- selftest: each check fires on a mutation and not on the clean frame ----
def selftest_cases():
    """(name, code, mutate(frames) -> frames to check): each copies the clean wanderer idle frames and breaks one thing."""
    import copy

    def clone(fr):
        g = Frame()
        g.img = fr.img.copy()
        g.pose, g.anchors, g.anim, g.k, g.cell, g.fx, g.added = fr.pose, fr.anchors, fr.anim, fr.k, fr.cell, set(fr.fx), set(fr.added)
        g.px, g.lab, g.grp = dict(fr.px), dict(fr.lab), dict(fr.grp)
        return g

    def put(g, k, c, lab):
        g.px[k], g.lab[k], g.grp[k] = c, lab, GROUP.get(lab, "head" if lab in HEADS.values() else lab)
        g.img.putpixel(k, c)

    def drop(g, k):
        g.px.pop(k, None), g.lab.pop(k, None), g.grp.pop(k, None)
        g.img.putpixel(k, (0, 0, 0, 0))

    def move(g, pts, dx, dy):
        cols = {k: (g.px[k], g.lab[k]) for k in pts}
        for k in pts:
            drop(g, k)
        for (x, y), (c, l) in cols.items():
            put(g, (x + dx, y + dy), c, l)

    def speck(fs):
        g = clone(fs[0])
        put(g, (PAD + 2, 3), fs[0].px[next(iter(fs[0].px))], "t")
        return [g]

    def offramp(fs):
        g = clone(fs[0])
        k = next(p for p, l in g.lab.items() if l == "t")
        put(g, k, (255, 0, 255, 255), "t")
        return [g]

    def joint(fs):  # the forearm and hand moved 2 px away from the upper arm, out into the air
        g = clone(fs[0])
        move(g, [p for p, l in g.lab.items() if l in "ah"], -3, 2)
        return [g]

    def island(fs):
        g = clone(fs[0])
        move(g, [p for p, l in g.lab.items() if l in "ah"], -5, 0)
        return [g]

    def head_off(fs):
        g = clone(fs[0])
        move(g, [p for p, gg in g.grp.items() if gg == "head"], 0, -2)
        return [g]

    def hole(fs):
        g = clone(fs[0])
        ts = [p for p, l in g.lab.items() if l == "t"]
        k = next(p for p in sorted(ts) if all((p[0] + dx, p[1] + dy) in g.lab and g.lab[(p[0] + dx, p[1] + dy)] == "t" for dx, dy in N8))
        drop(g, k)
        return [g]

    def jump(fs):
        gs = [clone(f) for f in fs]
        g = gs[3]
        move(g, [p for p, gg in g.grp.items() if gg == "head"], 3, 0)  # 3 px sideways on one frame, the neck still
        return gs

    def drift(fs):
        gs = [clone(f) for f in fs]
        move(gs[4], [p for p, l in gs[4].lab.items() if l == "f"], 0, -1)
        return gs

    def overflow(fs):
        g = clone(fs[0])
        c = next(iter(g.px.values()))
        put(g, (PAD - RUNTIME_PAD - 1, 20), c, "weapon")  # a blade tip a pixel past the runtime pad
        return [g]

    def light(fs):
        g = clone(fs[0])
        for p, l in list(g.lab.items()):
            if l == "t" and p[0] < statistics.mean(q[0] for q, ll in g.lab.items() if ll == "t"):
                c = g.px[p]
                put(g, p, (min(255, c[0] + 110), min(255, c[1] + 110), min(255, c[2] + 110), 255), "t")
        return [g]

    def fuse(fs):
        g = clone(fs[0])
        L = [p for p, l in g.lab.items() if l in "ik"]
        Rr = [p for p, l in g.lab.items() if l in "IK"]
        for y in {p[1] for p in L} & {p[1] for p in Rr}:
            x0 = max(x for x, yy in L if yy == y)
            x1 = min(x for x, yy in Rr if yy == y)
            for x in range(x0 + 1, x1):
                put(g, (x, y), g.px[(x0, y)], g.lab[(x0, y)])
        return [g]

    def parity(fs):
        g = clone(fs[0])
        for p in [p for p, l in g.lab.items() if l in "ua"]:
            for d in (1, 2, 3):
                q = (p[0] - d, p[1])
                if q not in g.px:
                    put(g, q, g.px[p], g.lab[p])
        return [g]

    def orphan(fs):
        g = clone(fs[0])
        ts = [p for p, l in g.lab.items() if l == "h"]
        tip = max(ts, key=lambda p: p[1])
        put(g, (tip[0] - 1, tip[1] + 1), g.px[tip], "f")  # a boot pixel hanging off the fist
        return [g]
    def black(fs):
        g = clone(fs[0])
        put(g, next(p for p, l in g.lab.items() if l == "t"), (0, 0, 0, 255), "t")
        return [g]

    def below(fs):
        g = clone(fs[0])
        gy = folk.R()["origin"][1] - 1
        tip = max((p for p in g.px if p[1] == gy), key=lambda p: p[0])
        put(g, (tip[0], gy + 1), g.px[tip], "weapon")
        return [g]

    def floating(fs):
        g = clone(fs[0])
        move(g, list(g.px), 0, -1)
        return [g]

    def legs_short(fs):  # the tall wanderer (clean: 5 leg rows of 22) with its legs' lowest 3 rows cut off and the figure standing on what is left
        fig = rig.load(folk.figures()[0])
        base = [f for f in render(dict(fig, body="tall")) if f.anim == "idle"]
        g = clone(base[0])
        rows = sorted({p[1] for p, l in g.lab.items() if l in "fFkK"})
        for p in [p for p, l in g.lab.items() if l in "ikfIKF" and p[1] >= rows[-1] - 2]:
            drop(g, p)
        return [g], [base[0]]

    def arm_merge_(fs):  # the near forearm+hand drawn in the torso's colour over the torso
        g = clone(fs[0])
        tc = Counter(g.px[p] for p, l in g.lab.items() if l == "t").most_common(1)[0][0]
        arm = [p for p, l in g.lab.items() if l in "ah"]
        move(g, arm, 4, 0)
        for p in [p for p, l in g.lab.items() if l in "ah"]:
            put(g, p, tc, g.lab[p])
        return [g]

    def arm_lost(fs):  # one frame where the near forearm+hand is hidden but for 2 px
        gs = [clone(f) for f in fs]
        keep = [p for p, l in gs[3].lab.items() if l in "ah"][:2]
        for p in [p for p, l in gs[3].lab.items() if l in "ah" and p not in keep]:
            drop(gs[3], p)
        return gs

    def layer_pop(fs):  # the sword arm in front of the torso for one frame of a loop that has it behind
        gs = [clone(f) for f in fs]
        gs[3].pose = dict(gs[3].pose, back=[])
        return gs

    def w_flicker(fs):  # the blade at the same step for three frames but one, whose w crosses the step's edge by 1.25 degrees
        gs = [clone(f) for f in fs]
        for g, w in zip(gs[2:5], (66, 55, 66)):
            g.pose = dict(g.pose, w=w)
        return gs

    return [("pure black torso pixel", "BLACK", black), ("weapon flicks one step for a frame", "W_FLICKER", w_flicker), ("legs cut to 2 rows", "LEGS_SHORT", legs_short), ("forearm lost on the torso", "ARM_MERGED", arm_merge_),
            ("forearm hidden for a frame", "ARM_LOST", arm_lost), ("sword arm in front for one frame", "LAYER_POP", layer_pop), ("blade pixel under the ground", "BELOW_GROUND", below),
            ("whole figure 1 px up", "FLOAT", floating),
            ("speck", "SPECK", speck), ("off-ramp pixel", "OFF_RAMP", offramp), ("joint gap", "JOINT_GAP", joint),
            ("broken-off forearm", "ISLAND", island), ("head 2 px up off the neck", "HEAD_OFF", head_off), ("hole in the torso", "HOLE", hole),
            ("3 px head jump", "JITTER_HEAD", jump), ("foot lifted in idle", "DRIFT", drift), ("past the cell", "OVERFLOW", overflow),
            ("lit from the left", "LIGHT_SIDE", light), ("legs fused", "FUSED", fuse), ("arm 4 px thick", "LIMB_PARITY", parity),
            ("orphan boot pixel", "ORPHAN", orphan)]


def _head_up(Rg):
    Rg["styles"]["steady"]["anims"]["idle"]["frames"][3]["head"] = [0, -4]


def _broad(Rg):  # the large body's shoulders on the medium body: its far arm lifts off the torso (as large's does in triumph)
    Rg["bodies"]["medium"].update({k: Rg["bodies"]["large"][k] for k in ("torso", "arm", "shoulder_drop", "shoulder_slope")})


def _long_neck(Rg):
    Rg["bodies"]["medium"]["neck"] = [2, 2, -3]


RIG_MUTATIONS = [("rig: idle k3 head 4 px up", ["JERK_HEAD", "HEAD_OFF"], _head_up),
                 ("rig: large shoulders on medium", ["JOINT_GAP", "ISLAND"], _broad),
                 ("rig: medium head untucked 3", ["HEAD_OFF", "ISLAND", "JOINT_GAP"], _long_neck)]


def codes_of(frames, pal):
    """Counter of code -> findings plus flagged pixels (so one more pixel on an already flagged frame still counts)."""
    got = Counter()
    for fr in frames:
        for code, _, xy in frame_checks(fr, pal, False):
            got[code] += 1 + len(xy)
    for _, code, _, xy in case_checks(frames):
        got[code] += 1 + len(xy)
    by = defaultdict(list)
    for fr in frames:
        by[fr.anim].append(fr)
    for fs in by.values():
        for _, code, _, xy in anim_checks(fs, True):
            got[code] += 1 + len(xy)
    return got


def cmd_selftest(a):
    fig = rig.load(folk.figures()[0])
    frames = [f for f in render(fig) if f.anim == "idle"]
    pal = palette(fig)
    clean = codes_of(frames, pal)
    fails = 0
    print("clean wanderer idle: %s" % (dict(clean) or "no findings"))
    for name, code, mut in selftest_cases():
        made = mut(frames)
        base = clean
        if isinstance(made, tuple):  # a mutation on frames of its own: (mutated, the same unmutated)
            made, was = made
            base = codes_of(was, pal)
        got = codes_of(made, pal)
        ok = got[code] > base[code]
        fails += not ok
        print("%s %-26s -> %s fires: %s (now %s)" % ("ok  " if ok else "FAIL", name, code, "yes" if ok else "no", dict(got - base)))
    import copy
    Rg = folk.R()
    clean_all = codes_of(render(fig), pal)
    print("clean wanderer, every animation: %s" % dict(clean_all))
    for name, codes, edit in RIG_MUTATIONS:  # the rig itself broken in memory (the cached folk.json), the idle re-rendered
        keep = copy.deepcopy(Rg)
        try:
            edit(Rg)
            got = codes_of(render(fig), pal)
        finally:
            Rg.clear()
            Rg.update(keep)
        ok = any(got[c] > clean_all[c] for c in codes)
        fails += not ok
        print("%s %-26s -> %s fires: %s (now %s)" % ("ok  " if ok else "FAIL", name, "/".join(codes), "yes" if ok else "no", dict(got - clean_all)))
    f = lambda code, anim, n=1: [dict(spec="s", style="steady", body="medium", code=code, anim=anim, k=i, msg="", xy=[]) for i in range(n)]
    was = f("HOLE", "idle", 2) + f("CLIP", "run", 3)
    base = baseline_of(was)
    cases = [("gate: same findings pass", was, 0), ("gate: one more error in the same animation", was + f("HOLE", "idle"), 1),
             ("gate: a new error in another animation", was + f("SPECK", "run"), 1), ("gate: an error in a new figure", was + [dict(f("HOLE", "idle")[0], spec="t")], 1),
             ("gate: fewer errors pass", f("HOLE", "idle"), 0), ("gate: a new warning isn't gated", was + f("CLIP", "run"), 0)]
    for name, got, want in cases:
        ok = len(gate(got, False, base)) == want
        fails += not ok
        print("%s %-26s -> %d new (want %d)" % ("ok  " if ok else "FAIL", name, len(gate(got, False, base)), want))
    r0 = frames[0]
    gd = r0.img.crop((PAD - RUNTIME_PAD, 0, PAD + r0.cell + RUNTIME_PAD, r0.img.height))
    gd2 = gd.copy()
    px0 = next(k for k in r0.px if k[0] - PAD + RUNTIME_PAD < gd.width)
    gd2.putpixel((px0[0] - PAD + RUNTIME_PAD, px0[1]), (255, 0, 255, 255))
    gd3 = gd.copy()
    gd3.putpixel((1, 2), (200, 200, 200, 255))  # a lone pixel in the sky of a runtime frame
    for name, got, want in (("runtime: identical frame", frame_diff(r0.img, gd, r0.cell), 0), ("runtime: one pixel differs", frame_diff(r0.img, gd2, r0.cell), 1),
                            ("runtime: a speck in a label-free frame", [c for c, _, _ in frame_checks(runtime_frame(gd3, "idle", 0, r0.cell), pal, False) if c == "SPECK"], 1)):
        ok = len(got) == want
        fails += not ok
        print("%s %-26s -> %d (want %d)" % ("ok  " if ok else "FAIL", name, len(got), want))
    ok = len(gate(was + f("CLIP", "run"), True, base)) == 1
    fails += not ok
    print("%s %-26s" % ("ok  " if ok else "FAIL", "gate: --strict counts warnings"))
    n = len(selftest_cases()) + len(RIG_MUTATIONS) + len(cases) + 4
    print("folk_qa selftest: %d of %d mutations caught" % (n - fails, n))
    sys.exit(1 if fails else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    for n, fn in (("check", cmd_check), ("report", cmd_report)):
        c = sp.add_parser(n)
        c.add_argument("--full", action="store_true")
        c.add_argument("--only")
        if n == "check":
            c.add_argument("--gate", action="store_true", help="fail only on findings above Util/folk_qa_baseline.json (a regression gate)")
            c.add_argument("--strict", action="store_true", help="with --gate: warnings count too")
            c.add_argument("--godot", action="store_true", help="the game's runtime path: dump figures through Godot's UvFolk, compare with the Python composer, check them")
            c.add_argument("--seed", type=int, default=1, help="with --godot: the sampler seed")
            c.add_argument("--samples", type=int, default=GODOT_SAMPLES, help="with --godot: random sampler figures beside the repo's figures")
        c.set_defaults(fn=fn)
    sp.add_parser("baseline").set_defaults(fn=cmd_baseline)
    s = sp.add_parser("sheet")
    s.add_argument("out")
    s.add_argument("--full", action="store_true")
    s.add_argument("--only")
    s.add_argument("--all", action="store_true", help="clean animations too")
    s.set_defaults(fn=cmd_sheet)
    r = sp.add_parser("refs")
    r.add_argument("--warn", action="store_true", help="warnings too")
    r.set_defaults(fn=cmd_refs)
    sp.add_parser("selftest").set_defaults(fn=cmd_selftest)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
