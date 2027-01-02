#!/usr/bin/env python3
"""The cleric (docs/folk/cleric.md): a movement style and its composed signature casts, written from the tables here.

Jackson, 2026-12-26: "cleric animation styles, prayer, blessings, curses etc". The style (Assets/rigs/folk.d/60-cleric.json) is calm,
upright and measured: a slow breath with the near hand resting on the holy symbol at the chest, an unhurried walk, a mace or hammer
brought down from overhead and a staff jab, the symbol raised as a ward. The signature actions are composed animations
(Assets/rigs/folk.d/65-cleric-casts.json, compose.anims with "styles": ["cleric"], docs/folk/magic.md): pray, bless, heal, smite, curse,
ward and turn undead, 8 frames each (2 in from idle, 2 out to it) with charged variants (pray and heal also held). Every frame poses the
near arm itself ("own_hand"), so a holy symbol in the off hand rises with it; the far hand holds whatever the figure carries (a staff, a
mace or hammer) or nothing, so each works with a staff, a one-handed weapon and the symbol, or bare hands.

  python3 Util/folk_cleric.py build      # writes the two overlays from the tables below
  python3 Util/folk_cleric.py art        # the mace (Assets/parts/weapon/mace-nne-ai.*), the field cleric's weapon
  python3 Util/folk_cleric.py sample     # cleric-*.png strips and cleric-*.gif to /mnt/project-files/screenshots/tavern/
  python3 Util/folk_cleric.py check      # frame counts and leads
"""
import copy, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STYLE_OUT = "Assets/rigs/folk.d/60-cleric.json"
CASTS_OUT = "Assets/rigs/folk.d/65-cleric-casts.json"
FIGS = ("j-cleric-sun-ai", "j-cleric-battle-ai", "r-cleric-field-ai")


def F(stage, **k):
    """A frame: its stage, both feet down at mid height unless it says otherwise."""
    f = {"stage": stage}
    f.update(k)
    f.setdefault("weight", "both")
    f.setdefault("gravity", "mid")
    return f


# ---- the style ----
STAND = {"al": [-18, -24], "ar": [18, 30], "ll": [-10, -6], "lr": [10, 6], "w": 86, "back": ["ar"], "shade": ["ll"]}
CHEST = [10, 50]  # the near hand at the chest (0, -9), on the holy symbol: the symbol under the chin
LEGS = {"ll": [-10, -6], "lr": [10, 6]}
SET = {"ll": [-12, -8], "lr": [12, 8]}  # feet set a little wider: ready, the casts


def _idle():
    # a slow breath: the hand on the symbol rises a pixel with the chest, the head lifts a pixel at the top of it, a blink on the way down
    AL = [[10, 50], [10, 56], [12, 64], [12, 66], [12, 62], [10, 56], [10, 52], [10, 50]]
    AR = [[18, 30], [18, 31], [19, 33], [19, 34], [19, 33], [18, 31], [18, 30], [18, 30]]
    stages = ["rest", "inhale", "full", "hold", "exhale", "ease", "blink", "rest"]
    out = []
    for i in range(8):
        f = F(stages[i], own_hand=True, al=AL[i], ar=AR[i], w=86, lean=0)
        if i in (3, 4):
            f["tilt"] = 4
        if i == 6:
            f["eyes"] = "closed"
        out.append(f)
    return {"fps": 6, "loop": True, "frames": out}


def _walk():
    """An unhurried walk: caster_general's legs at 0.8 of their stride, the far arm swinging less, the near hand kept at the chest."""
    import folk
    src = folk.anims("caster_general")["walk"]["frames"]
    st = folk.stand("caster_general")
    out = []
    bob = [[10, 50], [12, 62], [10, 56], [10, 50], [10, 50], [12, 62], [10, 56], [10, 50]]
    for i, p in enumerate(src):
        f = copy.deepcopy(p)
        for k in ("ll", "lr"):
            v = list(p[k])
            f[k] = [round(st[k][0] + (v[0] - st[k][0]) * 0.8, 1), round(st[k][1] + (v[1] - st[k][1]) * 0.8, 1)] + v[2:]
        f["ar"] = [round(18 + (p["ar"][0] - 16.0) * 0.6, 1), round(30 + (p["ar"][1] - 26.0) * 0.6, 1)]
        f["al"] = bob[i]
        f["own_hand"] = True
        f["lean"] = 0.2
        f["back"] = ["ar"]
        f.pop("hair", None)
        if i in (1, 5):
            f["hair"] = ["up", 1]
        out.append(f)
    return {"fps": 12, "loop": True, "frames": out}


R0 = [10, 50]  # the near hand on the symbol at the chest
RU = [12, 64]  # a pixel higher
RF = [55, 55]  # held out before the chest (2, -11)
RF2 = [65, 65]  # a pixel higher (2, -12)
RO = [75, 75]  # as far out as it goes (3, -13)
STYLE_ANIMS = {
    "idle": _idle,
    "walk": _walk,
    "walk_in": lambda: {"fps": 10, "frames": [
        F("lift", own_hand=True, al=R0, ar=[18, 30], w=86, lean=0.2, ll=[-10, -8], lr=[11, 4]),
        F("step", own_hand=True, al=[11, 58], ar=[16, 28], w=86, lean=0.2, ll=[-7, -14], lr=[14, 4])]},
    "walk_out": lambda: {"fps": 10, "frames": [
        F("slow", own_hand=True, al=[11, 58], ar=[18, 30], w=86, lean=0.2, ll=[-7, -8], lr=[10, 4]),
        F("halt", own_hand=True, al=R0, ar=[18, 30], w=86, lean=0, **LEGS)]},
    # ready: the symbol held out before the chest, the weapon forward and low, a murmured prayer
    "ready": lambda: {"fps": 8, "loop": True, "frames": [
        F("poised", own_hand=True, al=RF, ar=[28, 52], w=66, lean=-0.5, **SET),
        F("breathe", own_hand=True, al=[60, 60], ar=[28, 54], w=66, lean=-0.5, **SET),
        F("murmur", own_hand=True, al=[60, 60], ar=[29, 56], w=66, lean=-0.5, mouth="open", **SET),
        F("murmur", own_hand=True, al=[60, 60], ar=[29, 56], w=66, lean=-0.5, mouth="closed", tilt=4, **SET),
        F("murmur", own_hand=True, al=[60, 60], ar=[29, 56], w=66, lean=-0.5, mouth="open", tilt=4, **SET),
        F("hold", own_hand=True, al=[60, 60], ar=[28, 54], w=66, lean=-0.5, mouth="closed", **SET),
        F("blink", own_hand=True, al=RF, ar=[28, 52], w=66, lean=-0.5, eyes="closed", **SET),
        F("poised", own_hand=True, al=RF, ar=[28, 52], w=66, lean=-0.5, **SET)]},
    "ready_in": lambda: {"fps": 10, "frames": [
        F("lift", own_hand=True, al=[30, 52], ar=[22, 40], w=76, lean=-0.3, ll=[-11, -7], lr=[11, 7]),
        F("raise", own_hand=True, al=[45, 50], ar=[26, 48], w=70, lean=-0.5, **SET)]},
    "ready_out": lambda: {"fps": 10, "frames": [
        F("lower", own_hand=True, al=[45, 50], ar=[24, 44], w=72, lean=-0.3, ll=[-11, -7], lr=[11, 7]),
        F("drop", own_hand=True, al=[24, 50], ar=[19, 32], w=84, lean=0, **LEGS)]},
    # hurt: a jolt back, eyes shut, the symbol clutched; the cleric steadies at once and stands upright again
    "hurt": lambda: {"fps": 16, "frames": [
        F("jolt", own_hand=True, lean=-3, x=-0.5, al=[12, 66], ar=[24, 40], w=80, eyes="closed", mouth="grimace", tilt=6),
        F("recoil", own_hand=True, lean=-5, x=-1, al=[14, 70], ar=[30, 44], w=76, eyes="closed", mouth="grimace", tilt=6,
          hair=["right", 1], ll=[-12, -5], lr=[13, 8]),
        F("clutch", own_hand=True, lean=-4, x=-1, al=[14, 70], ar=[26, 40], w=78, eyes="closed", mouth="frown", tilt=6,
          ll=[-12, -5], lr=[13, 8]),
        F("steady", own_hand=True, lean=-3, x=-0.5, al=[12, 64], ar=[22, 36], w=82, eyes="half", mouth="frown"),
        F("breath", own_hand=True, lean=-2, al=[11, 58], ar=[20, 34], w=84, eyes="half", mouth="exhale"),
        F("upright", own_hand=True, lean=-1, al=[10, 54], ar=[19, 32], w=85, eyes="half"),
        F("settle", own_hand=True, lean=-0.5, al=R0, ar=[18, 30], w=86),
        F("recover", own_hand=True, lean=0, al=R0, ar=[18, 30], w=86)]},
    # triumph: the far hand (staff, weapon) raised to the sky in thanks, a soft light on it, then the head bowed
    "triumph": lambda: {"fps": 10, "frames": [
        F("lift", own_hand=True, al=R0, ar=[50, 110], w=100, lean=-0.5, mouth="smile"),
        F("raise", own_hand=True, al=R0, ar=[60, 120], w=100, lean=-1, look="ne", mouth="smile"),
        F("offer", own_hand=True, al=RU, ar=[75, 140], w=90, lean=-1.5, gaze=2, mouth="smile",
          energy={"kind": "flash", "size": 1, "at": "tip", "dy": 1}),
        F("glow", own_hand=True, al=RU, ar=[75, 140], w=90, lean=-1.5, gaze=2, mouth="smile", eyes="half",
          energy={"kind": "orb", "size": 2, "at": "tip", "dy": 1}),
        F("glow", own_hand=True, al=RU, ar=[75, 140], w=90, lean=-1.5, gaze=2, mouth="smile", eyes="closed",
          energy={"kind": "orb", "size": 1, "at": "tip", "dy": 1}),
        F("lower", own_hand=True, al=R0, ar=[60, 100], w=100, lean=-0.5, mouth="smile", eyes="closed"),
        F("bow", own_hand=True, al=R0, ar=[22, 40], w=88, lean=1, tilt=12, mouth="smile", eyes="closed"),
        F("rise", own_hand=True, al=R0, ar=[18, 30], w=86, lean=0, mouth="smile")]},
    # defeated: down to the knees, the hands brought together in a last prayer, then slumped forward
    "defeated": lambda: {"fps": 8, "frames": [
        F("buckle", own_hand=True, lean=2, al=[12, 60], ar=[16, 28], w=70, eyes="half", mouth="gasp", tilt=12,
          ll=[-9, -18], lr=[18, 8]),
        F("sink", own_hand=True, lean=3, al=[12, 60], ar=[22, 8], w=90, eyes="half", tilt=12, ll=[-8, -34], lr=[32, 8],
          gravity="low"),
        F("kneel", own_hand=True, lean=4, al=[12, 64], ar=[24, 2], w=90, eyes="closed", tilt=12, ll=[-7, -55], lr=[50, 5],
          gravity="low"),
        F("pray", own_hand=True, lean=4, al=[12, 64], ar=[24, 2], w=90, eyes="closed", tilt=12, ll=[-7, -55], lr=[50, 5],
          gravity="low"),
        F("sag", own_hand=True, lean=8, al=[14, 40], ar=[12, 40], w=0, eyes="closed", tilt=12, ll=[-6, -70], lr=[62, 2],
          gravity="low"),
        F("fall", own_hand=True, lean=12, al=[6, 20], ar=[6, 12], w=-40, eyes="closed", head=[0, 1], tilt=12, ll=[-4, -82],
          lr=[74, 0], gravity="low", hair=["up", 1]),
        F("still", own_hand=True, lean=14, al=[2, 6], ar=[4, 8], w=-60, eyes="closed", head=[0, 1], tilt=12, ll=[-3, -86],
          lr=[78, 0], gravity="low"),
        F("still", own_hand=True, lean=14, al=[2, 6], ar=[4, 8], w=-60, eyes="closed", head=[0, 1], tilt=12, ll=[-3, -86],
          lr=[78, 0], gravity="low")]},
    # attack: the mace or hammer lifted, held high over the head, brought down in one measured blow, the symbol kept at the chest
    "attack": lambda: {"fps": 14, "frames": [
        F("lift", own_hand=True, al=R0, ar=[40, 120], w=110, lean=-1, look="ne", ll=[-10, -6], lr=[12, 7]),
        F("raise", own_hand=True, al=RU, ar=[130, -140], w=180, lean=-2, ll=[-10, -5], lr=[13, 8], gravity="high"),
        F("swing", own_hand=True, al=R0, ar=[140, 144], w=65, lean=1, ll=[-14, -16], lr=[18, 8]),
        F("strike", own_hand=True, al=[8, 40], ar=[66, 80], w=-45, gleam=True, lean=4, tilt=0, ll=[-17, -24], lr=[22, 9],
          gravity="low", hair=["left", 1]),
        F("impact", own_hand=True, al=[8, 40], ar=[56, 70], w=-36, lean=4, tilt=0, ll=[-17, -24], lr=[22, 9],
          gravity="low"),
        F("follow", own_hand=True, al=[8, 44], ar=[40, 50], w=-50, lean=3, ll=[-15, -20], lr=[20, 8]),
        F("recoil", own_hand=True, al=R0, ar=[28, 44], w=45, lean=1.5, ll=[-12, -12], lr=[15, 7]),
        F("recover", own_hand=True, al=R0, ar=[20, 34], w=70, lean=0.5, ll=[-10, -8], lr=[11, 6])]},
    # thrust: the staff (or weapon) drawn back at the hip, then jabbed out level, the near hand steadying on the symbol
    "thrust": lambda: {"fps": 14, "frames": [
        F("draw", own_hand=True, al=R0, ar=[0, 50], w=40, lean=-1, look="e", ll=[-11, -7], lr=[12, 9]),
        F("cock", own_hand=True, al=RU, ar=[-24, 60], w=22, lean=-2, ll=[-12, -8], lr=[13, 12], gravity="high"),
        F("jab", own_hand=True, al=R0, ar=[36, 70], w=10, lean=2, ll=[-16, -18], lr=[20, 12]),
        F("strike", own_hand=True, al=[8, 40], ar=[58, 72], w=0, gleam=True, lean=4, tilt=0, ll=[-19, -26], lr=[24, 12],
          gravity="low"),
        F("hold", own_hand=True, al=[8, 40], ar=[56, 70], w=0, lean=4, tilt=0, ll=[-19, -26], lr=[24, 12],
          gravity="low"),
        F("withdraw", own_hand=True, al=R0, ar=[40, 64], w=10, lean=2.5, ll=[-16, -18], lr=[20, 10]),
        F("recoil", own_hand=True, al=R0, ar=[26, 50], w=40, lean=1, ll=[-12, -10], lr=[14, 7]),
        F("recover", own_hand=True, al=R0, ar=[20, 34], w=74, lean=0.5, ll=[-10, -7], lr=[11, 6])]},
    # cast: the far hand raised, the light gathered in it, then sent out at the foe; the near hand on the symbol. The light stays clear of
    # the head and torso (the live part tree draws no energy: Tests/folk_tree_test.gd's parity holds)
    "cast": lambda: {"fps": 14, "frames": [
        F("call", own_hand=True, al=R0, ar=[40, 120], w=100, lean=-0.5, eyes="half", energy={"kind": "mote", "size": 1, "at": "hand_r", "dx": 1}),
        F("focus", own_hand=True, al=R0, ar=[55, 125], w=96, lean=-1, eyes="closed", mouth="closed",
          energy={"kind": "orb", "size": 1, "at": "hand_r", "dx": 1, "dy": -1}),
        F("rise", own_hand=True, al=RU, ar=[75, 140], w=92, lean=-1.5, gaze=2, mouth="closed", gravity="high",
          energy={"kind": "orb", "size": 1, "at": "hand_r", "dx": 2, "dy": -1}, **SET),
        F("raised", own_hand=True, al=RU, ar=[75, 140], w=92, lean=-1.5, gaze=2, eyes="squint", gravity="high",
          energy={"kind": "flash", "size": 1, "at": "hand_r", "dx": 3, "dy": -1}, **SET),
        F("thrust", own_hand=True, al=R0, ar=[40, 100], w=60, lean=2, eyes="squint", mouth="open",
          energy={"kind": "bolt", "size": 2, "at": "hand_r", "dx": 5}, ll=[-15, -18], lr=[19, 9]),
        F("release", own_hand=True, al=R0, ar=[40, 100], w=60, lean=2.5, mouth="exhale",
          energy={"kind": "burst", "size": 2, "at": "hand_r", "dx": 5}, ll=[-15, -18], lr=[19, 9]),
        F("follow", own_hand=True, al=R0, ar=[34, 80], w=70, lean=1.5, energy={"kind": "orb", "size": 1, "at": "hand_r", "dx": 3},
          ll=[-12, -12], lr=[14, 8]),
        F("ease", own_hand=True, al=R0, ar=[22, 36], w=84, lean=0.5, ll=[-10, -7], lr=[11, 6])]},
    # guard: the holy symbol (or an open hand) thrust out as a ward, a radiant arc before it, the weapon drawn in at the side
    "guard": lambda: {"fps": 12, "frames": [
        F("raise", own_hand=True, al=[40, 52], ar=[22, 20], w=88, lean=-0.5, ll=[-11, -6], lr=[12, 6]),
        F("ward", own_hand=True, al=[50, 52], ar=[22, 10], w=90, lean=-1.5, eyes="half", ll=[-13, -6], lr=[15, 5]),
        F("ward", own_hand=True, al=RF, ar=[22, 8], w=90, lean=-2, eyes="squint", mouth="open", ll=[-14, -6], lr=[16, 4],
          energy={"kind": "spread", "size": 1, "at": "hand_l", "dx": 3}),
        F("shine", own_hand=True, al=RF, ar=[22, 8], w=90, lean=-2, eyes="squint", mouth="closed", ll=[-14, -6], lr=[16, 4],
          energy={"kind": "spread", "size": 2, "at": "hand_l", "dx": 4}),
        F("hold", own_hand=True, al=RF, ar=[22, 8], w=90, lean=-2, eyes="squint", ll=[-14, -6], lr=[16, 4],
          energy={"kind": "spread", "size": 2, "at": "hand_l", "dx": 4}),
        F("held", own_hand=True, al=RF, ar=[22, 8], w=90, lean=-1.5, eyes="half", ll=[-14, -6], lr=[16, 4],
          energy={"kind": "spread", "size": 1, "at": "hand_l", "dx": 3}),
        F("lower", own_hand=True, al=RF, ar=[22, 16], w=88, lean=-1, ll=[-12, -6], lr=[13, 6]),
        F("lowered", own_hand=True, al=[30, 52], ar=[20, 26], w=86, lean=-0.5, ll=[-10, -6], lr=[10, 6])]},
}


def style():
    anims = {n: f() for n, f in STYLE_ANIMS.items()}
    return {
        "_about": "the cleric style (Util/folk_cleric.py build writes it; docs/folk/cleric.md): calm, upright, measured; its signature casts "
                  "are composed (folk.d/65-cleric-casts.json). ??",
        "styles": {"cleric": {
            "title": "cleric",
            "_note": "a cleric's carriage: upright and still, the weight even, the near hand resting on the holy symbol at the chest; blows "
                     "come down from overhead, unhurried; the symbol is raised as a ward. Every frame poses the near arm itself (own_hand), so "
                     "an off-hand symbol stays in it. The animations it does not name come from caster_general",
            "like": "caster_general",
            "amp": 1.0,
            "stand": copy.deepcopy(STAND),
            "roles": ["cleric"],
            "anims": anims}}}


# ---- the composed casts ----
# Hands (medium body, standing): the near hand reaches 3 px in front of the neck at most and is drawn under the head, so it gestures at
# the chest (a holy symbol in it stays under the chin); the far hand reaches 10 px out and clears the face when raised. So bare hands and
# a staff gesture with the far hand; with a one-handed weapon (a mace or hammer) in the far hand, the near hand lifts the symbol.
REST = [10, 50]  # near hand at the chest (0, -9): the symbol under the chin
FWD = [55, 55]  # near hand out before the chest (2, -11)
OUT = [75, 75]  # near hand as far out as it goes below the chin (3, -13)
BACK = [-30, -80]  # near hand drawn back behind the hip (-9, -12)
SIDE = [18, 30]  # far hand at the side (6, -9): a staff upright, a mace up, an empty hand relaxed
HIGH = [105, 160]  # far hand raised up and out, clear of the face (7, -19)
REACH = [80, 80]  # far hand out level with the shoulder (10, -14)
LEVEL = [70, 70]  # far hand out, a little lower (10, -13)
STAFF_UP = [75, 140]  # far hand raised before the face (8, -17): a staff upright, its head just under the cell's top
SYM = [45, 45]  # the symbol held out before the chest (1, -10): its top a row over the neck
SYM_OUT = [55, 55]  # as far out as the near hand reaches (2, -11)
OH = {"own_hand": True}
HOLD = {"al": REST, "ar": SIDE, "w": 86}


def C(stage, tw=None, **k):
    """A cast frame: own_hand (an off-hand symbol stays in the near hand), the near hand at the chest and the far one at the side unless it
    says otherwise; tw {staff, onehand}: the frame as that weapon tweak plays it (docs/folk/magic.md), both arms always written, since the
    tweak swaps them first."""
    f = F(stage, **k)
    f.update(OH)
    for kk, v in HOLD.items():
        f.setdefault(kk, copy.deepcopy(v))
    if tw:
        f["tw"] = {}
        for t, d in tw.items():
            g = {"al": copy.deepcopy(f["al"]), "ar": copy.deepcopy(f["ar"]), "w": f.get("w", 86), "back": ["ar"], "over": f.get("over", False)}
            if t == "onehand":  # a mace or hammer stays down at the side while the near hand lifts the symbol
                g.update({"ar": copy.deepcopy(SIDE), "w": 86})
            if t == "tome":  # the near hand holds the open tome where the tweak sets it (folk_tome TWEAKS.tome)
                del g["al"]
            e = f.get("energy")
            if isinstance(e, dict):  # the energy back where the frame put it (the tweak swapped its hand and pushed it out); its size kept, so a charge still grows
                g["energy"] = {"at": e.get("at", "hand_l"), "dx": e.get("dx", 0), "dy": e.get("dy", 0)}
            elif isinstance(e, list):
                g["energy"] = copy.deepcopy(e)
            g.update(copy.deepcopy(d))
            f["tw"][t] = g
    return f


def motes(n, dx, dy, at="hand_r", size=1):
    """Light falling on someone in front: n small motes spread out ahead of the anchor, alternately higher and lower."""
    return [{"kind": "mote", "size": size, "at": at, "dx": dx + 2 * i, "dy": dy + (i % 2) * 3 - 1, "phase": (i + 1) % 4} for i in range(n)]


KNEEL = {"ll": [-7, -55], "lr": [50, 5]}
HALF = {"ll": [-9, -24], "lr": [26, 8]}  # going down to the knee, or coming up
PRAY = {"al": [30, 60], "ar": [-60, 20], "w": 90, "over": True}  # the hands together at the chest: a staff or mace upright before it
T2 = ["staff", "onehand"]


# a prayer kept up: murmured (the mouth moving), the light on the hands breathing, the bowed head lifting a pixel and bowing again
PRAY_HELD = {"op": "loop", "at": "charge", "frames": [
    {"set": {"mouth": "closed", "tilt": 12, "energy": {"kind": "orb", "size": s, "at": "between", "dx": 1}}} if i < 4 else
    {"set": {"mouth": "closed", "energy": {"kind": "orb", "size": s, "at": "between", "dx": 1}}, "drop": ["tilt"]}
    for i, s in enumerate([1, 1, 2, 2, 2, 2, 1, 1])]}
for _i, _m in ((1, "open"), (3, "open"), (5, "open")):
    PRAY_HELD["frames"][_i]["set"]["mouth"] = _m


def CURSE_TW(al=None):
    """The curse with a weapon: as bare-handed (the near hand does the rite), but a symbol in that hand kept under the chin."""
    return {"staff": {}, "onehand": ({"al": list(al)} if al else {})}


def PRAY_TW(energy, ar=(24, 2)):
    """Praying with a weapon: it stays planted upright at the side (a staff, a mace, a hammer), the near hand (and symbol) at the chest."""
    d = {"al": [12, 64], "ar": list(ar), "w": 90, "over": False}
    if energy is not None:
        d["energy"] = energy
    return {"staff": dict(d), "onehand": dict(d)}

FIST_UP = HIGH  # bare hands: the fist raised up and out, clear of the face (raised behind the head, its light sat on the hair: review-8)


def SMITE_TW(ar, w):
    """Smiting with a weapon: raised behind the head and brought down (a bare fist goes up and out instead), drawn as the untweaked frame."""
    d = {"ar": list(ar), "w": w}
    return {"staff": dict(d), "onehand": dict(d), "tome": dict(d)}


def SMITE_KEYS():
    """A smite is a weapon swing, so a two-handed weapon (plant, half: folk_tome) swings it as a one-handed weapon does, not planted on the
    ground, and a tome's reader (tome) keeps the tome at the chest, its weapon swung (review-9: planted, the smite lit the ground; with a
    tome, the bare fist's frames hid the mace behind the head and lit the face)."""
    with open(os.path.join(ROOT, "Assets/rigs/folk.d/50-magic.json")) as f:
        oh = json.load(f)["compose"]["tweaks"]["onehand"]
    keys = {k: copy.deepcopy(oh[k]) for k in ("swap", "set", "ops") if k in oh}
    return {"plant": dict(keys), "half": copy.deepcopy(keys), "tome": {"ops": []}}

CASTS = {
    "cleric_pray": {
        "title": "pray: down on one knee, the hands together (a weapon planted at the side), a soft light on them ??", "fps": 8,
        "variants": ["charged", "held"], "tweaks": T2, "held_ops": [PRAY_HELD],
        "frames": [
            C("lift", al=[20, 56], ar=[-30, 30], w=90, lean=1, eyes="half", tilt=12, **HALF, tw=PRAY_TW(None, [22, 8])),
            C("gather", lean=2, eyes="closed", tilt=12, gravity="low", **PRAY, **KNEEL, tw=PRAY_TW(None)),
            C("charge", lean=2, eyes="closed", mouth="open", tilt=12, gravity="low", energy={"kind": "mote", "size": 1, "at": "between", "dx": 1},
              **PRAY, **KNEEL, tw=PRAY_TW({"at": "hand_l", "dx": 1})),
            C("peak", lean=2, eyes="closed", mouth="closed", tilt=12, gravity="low", energy={"kind": "orb", "size": 1, "at": "between", "dx": 1},
              **PRAY, **KNEEL, tw=PRAY_TW({"at": "hand_l", "dx": 1})),
            C("release", lean=1.5, eyes="closed", mouth="open", gravity="low", energy={"kind": "orb", "size": 2, "at": "between", "dx": 1},
              **PRAY, **KNEEL, tw=PRAY_TW([{"kind": "orb", "size": 2, "at": "hand_l", "dx": 1}])),
            C("follow", lean=1.5, eyes="half", mouth="closed", look="n", gravity="low",
              energy=[{"kind": "orb", "size": 1, "at": "between", "dx": 1}],
              **PRAY, **KNEEL, tw=PRAY_TW([{"kind": "orb", "size": 1, "at": "hand_l", "dx": 1}])),
            C("ease", al=[20, 56], ar=[-30, 30], w=90, lean=1, eyes="half", **HALF, tw=PRAY_TW(None, [22, 8])),
            C("settle", lean=0, ll=[-10, -7], lr=[11, 6], tw={"staff": {}, "onehand": {}})]},
    "cleric_bless": {
        "title": "bless: the hand (staff, symbol) raised, then held out: light falls on the one before it ??", "fps": 10,
        "variants": ["charged"], "tweaks": T2,
        "frames": [
            C("lift", ar=[50, 110], lean=-0.5, eyes="half",
              tw={"staff": {"ar": [50, 110], "w": 100}, "onehand": {"al": [30, 52]}}),
            C("gather", ar=[90, 150], lean=-1, look="ne", energy={"kind": "mote", "size": 1, "at": "hand_r"},
              tw={"staff": {"ar": [60, 120], "w": 92, "energy": {"at": "tip"}}, "onehand": {"al": SYM, "energy": {"at": "hand_l", "dx": 2, "dy": -1}}}),
            C("charge", ar=HIGH, lean=-1.5, gaze=2, mouth="open", energy={"kind": "orb", "size": 1, "at": "hand_r", "dy": -1}, **SET,
              tw={"staff": {"ar": STAFF_UP, "w": 90, "energy": {"at": "tip", "dy": 2}}, "onehand": {"al": SYM_OUT, "energy": {"at": "hand_l", "dx": 3, "dy": -1}}}),
            C("peak", ar=HIGH, lean=-1.5, gaze=2, eyes="half", energy={"kind": "flash", "size": 1, "at": "hand_r", "dy": -1}, **SET,
              tw={"staff": {"ar": STAFF_UP, "w": 90, "energy": {"at": "tip", "dy": 2}}, "onehand": {"al": SYM_OUT, "energy": {"at": "hand_l", "dx": 3, "dy": -1}}}),
            C("release", ar=REACH, lean=1, mouth="closed", energy=[{"kind": "orb", "size": 1, "at": "hand_r", "dx": 1}] + motes(2, 6, -1), **SET,
              tw={"staff": {"ar": REACH, "w": 45, "energy": [{"kind": "orb", "size": 1, "at": "tip"}] + motes(2, 1, 2, "tip")},
                  "onehand": {"al": SYM_OUT, "energy": [{"kind": "orb", "size": 1, "at": "hand_l", "dx": 2}] + motes(2, 6, -1, "hand_l")}}),
            C("follow", ar=REACH, lean=1, eyes="half", mouth="smile", energy=motes(3, 6, 2), **SET,
              tw={"staff": {"ar": REACH, "w": 45, "energy": motes(3, 0, 4, "tip")}, "onehand": {"al": SYM_OUT, "energy": motes(3, 6, 2, "hand_l")}}),
            C("ease", ar=[46, 60], lean=0.5, mouth="smile", energy=motes(2, 8, 4),
              tw={"staff": {"ar": [46, 60], "w": 70, "energy": motes(2, 2, 6, "tip")}, "onehand": {"al": SYM, "energy": motes(2, 8, 4, "hand_l")}}),
            C("settle", lean=0, ar=[22, 36], tw={"staff": {"ar": [22, 36], "w": 84}, "onehand": {}})]},
    "cleric_heal": {
        "title": "heal: the hands laid out before it, a gentle gold light ??", "fps": 10,
        "variants": ["charged", "held"], "tweaks": T2,
        "frames": [
            C("lift", al=[30, 52], ar=[40, 50], lean=1, eyes="half", tw={"staff": {"ar": SIDE}, "onehand": {"al": SYM, "ar": SIDE}}),
            C("gather", al=FWD, ar=[60, 60], lean=2, eyes="half", ll=[-12, -10], lr=[14, 8],
              energy={"kind": "mote", "size": 1, "at": "between", "dx": 2, "tint": "buff"},
              tw={"staff": {"ar": SIDE, "energy": {"at": "hand_l", "dx": 2}}, "onehand": {"al": SYM, "ar": SIDE, "energy": {"at": "hand_l", "dx": 2}}}),
            C("charge", al=OUT, ar=LEVEL, lean=3, eyes="closed", mouth="closed", ll=[-13, -14], lr=[16, 8],
              energy={"kind": "orb", "size": 1, "at": "between", "dx": 2, "tint": "buff"},
              tw={"staff": {"ar": SIDE, "energy": {"at": "hand_l", "dx": 3}}, "onehand": {"al": SYM, "ar": SIDE, "energy": {"at": "hand_l", "dx": 3}}}),
            C("peak", al=OUT, ar=LEVEL, lean=3, eyes="closed", ll=[-13, -14], lr=[16, 8],
              energy={"kind": "orb", "size": 2, "at": "between", "dx": 2, "tint": "buff"},
              tw={"staff": {"ar": SIDE, "energy": {"at": "hand_l", "dx": 3}}, "onehand": {"al": SYM, "ar": SIDE, "energy": {"at": "hand_l", "dx": 3}}}),
            C("release", al=OUT, ar=LEVEL, lean=3, eyes="half", mouth="smile", ll=[-13, -14], lr=[16, 8],
              energy=[{"kind": "orb", "size": 2, "at": "between", "dx": 3, "tint": "buff"}, {"kind": "mote", "size": 1, "at": "between", "dx": 6, "dy": -4, "tint": "buff", "phase": 1}],
              tw={"staff": {"ar": SIDE, "energy": [{"kind": "orb", "size": 2, "at": "hand_l", "dx": 4, "tint": "buff"}, {"kind": "mote", "size": 1, "at": "hand_l", "dx": 7, "dy": -4, "tint": "buff", "phase": 1}]},
                  "onehand": {"al": SYM, "ar": SIDE, "energy": [{"kind": "orb", "size": 2, "at": "hand_l", "dx": 4, "tint": "buff"}, {"kind": "mote", "size": 1, "at": "hand_l", "dx": 7, "dy": -4, "tint": "buff", "phase": 1}]}}),
            C("follow", al=OUT, ar=LEVEL, lean=2.5, eyes="half", mouth="smile", ll=[-13, -14], lr=[16, 8],
              energy=[{"kind": "orb", "size": 1, "at": "between", "dx": 4, "tint": "buff"}, {"kind": "mote", "size": 1, "at": "between", "dx": 7, "dy": -6, "tint": "buff", "phase": 3}],
              tw={"staff": {"ar": SIDE, "energy": [{"kind": "orb", "size": 1, "at": "hand_l", "dx": 5, "tint": "buff"}, {"kind": "mote", "size": 1, "at": "hand_l", "dx": 8, "dy": -6, "tint": "buff", "phase": 3}]},
                  "onehand": {"al": SYM, "ar": SIDE, "energy": [{"kind": "orb", "size": 1, "at": "hand_l", "dx": 5, "tint": "buff"}, {"kind": "mote", "size": 1, "at": "hand_l", "dx": 8, "dy": -6, "tint": "buff", "phase": 3}]}}),
            C("ease", al=FWD, ar=[40, 50], lean=1, mouth="smile", ll=[-11, -8], lr=[12, 7], tw={"staff": {"ar": SIDE}, "onehand": {"al": SYM, "ar": SIDE}}),
            C("settle", lean=0, tw={"staff": {}, "onehand": {}})]},
    "cleric_smite": {
        "title": "smite: the weapon (or fist) raised, lit, and brought down ??", "fps": 14,
        "variants": ["charged"], "charged_ops": [{"op": "over", "at": "follow", "add": {"energy": -1}}], "tweaks": T2 + ["tome"],
        "tweak_keys": SMITE_KEYS(),
        "frames": [
            C("lift", ar=[40, 120], w=110, lean=-1, look="ne", tw=SMITE_TW([40, 120], 110)),
            C("gather", ar=FIST_UP, w=180, lean=-2, gravity="high", energy={"kind": "mote", "size": 1, "at": "tip"}, ll=[-10, -5], lr=[13, 8],
              tw=SMITE_TW([130, -140], 180)),
            C("charge", ar=FIST_UP, w=180, lean=-2, eyes="squint", mouth="closed", gravity="high",
              energy={"kind": "orb", "size": 1, "at": "tip"}, ll=[-10, -5], lr=[13, 8], tw=SMITE_TW([125, -135], 180)),
            C("peak", ar=FIST_UP, w=180, lean=-2.5, eyes="squint", gravity="high",
              energy={"kind": "flash", "size": 2, "at": "tip"}, ll=[-10, -5], lr=[13, 8], tw=SMITE_TW([125, -135], 180)),
            C("release", ar=[66, 80], w=-45, lean=4, mouth="exhale", tilt=0, gravity="low", hair=["left", 1],
              energy={"kind": "flash", "size": 1, "at": "tip", "dx": -2}, ll=[-17, -24], lr=[22, 9], tw=SMITE_TW([66, 80], -45)),
            C("follow", ar=[56, 70], w=-36, lean=4, tilt=0, gravity="low",
              energy={"kind": "burst", "size": 1, "at": "tip", "dx": -2}, ll=[-17, -24], lr=[22, 9], tw=SMITE_TW([56, 70], -36)),
            C("ease", ar=[30, 46], w=45, lean=1.5, ll=[-12, -12], lr=[15, 7], tw=SMITE_TW([30, 46], 45)),
            C("settle", ar=[20, 34], w=70, lean=0.5, ll=[-10, -8], lr=[11, 6], tw=SMITE_TW([20, 34], 70))]},
    "cleric_curse": {
        "title": "curse: a dark rite: the hand drawn back, a shadow gathered, then cast out at the foe ??", "fps": 10,
        "variants": ["charged"], "tweaks": T2,
        "frames": [
            C("lift", al=[-10, 10], lean=1, eyes="half", mouth="frown", tw=CURSE_TW()),
            C("gather", al=[-24, -60], lean=1.5, eyes="half", mouth="frown", look="e",
              energy={"kind": "mote", "size": 1, "at": "hand_l", "tint": "shadow"}, tw=CURSE_TW()),
            C("charge", al=BACK, lean=2.5, eyes="squint", mouth="closed", look="e", gravity="low",
              energy={"kind": "dark_orb", "size": 1, "at": "hand_l", "dx": -1, "tint": "void"}, **SET, tw=CURSE_TW()),
            C("peak", al=BACK, lean=2.5, eyes="squint", mouth="frown", look="e", gravity="low",
              energy={"kind": "dark_orb", "size": 2, "at": "hand_l", "dx": -1, "tint": "void"}, **SET, tw=CURSE_TW()),
            C("release", al=OUT, lean=3.5, eyes="squint", mouth="grimace", look="e",
              energy={"kind": "dark_orb", "size": 2, "at": "hand_l", "dx": 7, "tint": "void"},
              fx=[{"at": "hand_l", "tags": ["shadow"]}], ll=[-15, -18], lr=[19, 9], tw=CURSE_TW(SYM_OUT)),
            C("follow", al=OUT, lean=3.5, eyes="squint", mouth="grimace", look="e",
              energy={"kind": "dark_orb", "size": 1, "at": "hand_l", "dx": 11, "tint": "void"},
              fx=[{"at": "hand_l", "tags": ["shadow"]}], ll=[-15, -18], lr=[19, 9], tw=CURSE_TW(SYM_OUT)),
            C("ease", al=FWD, lean=1.5, eyes="half", mouth="frown", fx=[{"at": "hand_l", "tags": ["shadow"]}], ll=[-12, -10], lr=[13, 7], tw=CURSE_TW(SYM)),
            C("settle", lean=0.5, tw=CURSE_TW())]},
    "cleric_ward": {
        "title": "ward (sanctuary): the staff (or weapon, or hand) planted, a ring of light rising round it ??", "fps": 10,
        "variants": ["charged"],
        "frames": [
            C("lift", ar=[52, 64], w=91, lean=-0.5),
            C("gather", ar=[62, 84], w=90, lean=-1, gravity="high", eyes="half"),
            C("charge", al=FWD, ar=[24, 2], w=90, lean=0.5, eyes="closed", mouth="closed", gravity="low", hair=["down", 1],
              energy={"kind": "orb", "size": 1, "at": "tip"}, **SET),
            C("peak", al=FWD, ar=[24, 2], w=90, lean=0.5, eyes="closed", gravity="low",
              energy=[{"kind": "flash", "size": 1, "at": "tip"}, {"kind": "halo", "size": 1, "at": "body", "phase": 0}], **SET),
            C("release", al=OUT, ar=[24, 2], w=90, lean=0.5, eyes="half", mouth="open",
              energy=[{"kind": "orb", "size": 1, "at": "tip"}, {"kind": "halo", "size": 2, "at": "body", "phase": 1}], **SET),
            C("follow", al=OUT, ar=[24, 2], w=90, lean=0.5, eyes="half", mouth="closed",
              energy=[{"kind": "orb", "size": 1, "at": "tip"}, {"kind": "halo", "size": 3, "at": "body", "phase": 2}], **SET),
            C("ease", al=FWD, ar=[24, 4], w=90, lean=0, energy={"kind": "halo", "size": 2, "at": "body", "phase": 3}, **SET),
            C("settle", ar=[20, 26], w=88, lean=0)]},
    "cleric_turn": {
        "title": "turn undead: the hand (staff, symbol) thrust out at the foe, a blinding flash ??", "fps": 12,
        "variants": ["charged"], "tweaks": T2,
        "frames": [
            C("lift", ar=[30, 70], lean=0, look="e", tw={"staff": {"ar": [30, 70], "w": 80}, "onehand": {"al": [30, 52]}}),
            C("gather", ar=[40, 120], lean=-1, look="e", eyes="half", energy={"kind": "mote", "size": 1, "at": "hand_r"},
              tw={"staff": {"ar": [-20, 60], "w": 70, "energy": {"at": "tip"}}, "onehand": {"al": [20, 70], "energy": {"at": "hand_l"}}}),
            C("charge", ar=HIGH, lean=-1.5, look="e", eyes="squint", mouth="closed", energy={"kind": "orb", "size": 1, "at": "hand_r"},
              ll=[-12, -8], lr=[13, 8],
              tw={"staff": {"ar": [-30, 64], "w": 67.5, "energy": {"at": "tip"}}, "onehand": {"al": [10, 75], "energy": {"at": "hand_l"}}}),
            C("peak", ar=HIGH, lean=-2, look="e", eyes="squint", energy={"kind": "orb", "size": 2, "at": "hand_r"}, ll=[-12, -8], lr=[13, 8],
              tw={"staff": {"ar": [-30, 64], "w": 67.5, "energy": {"at": "tip"}}, "onehand": {"al": [10, 75], "energy": {"at": "hand_l"}}}),
            C("release", ar=REACH, lean=3, look="e", eyes="squint", mouth="open", energy={"kind": "flash", "size": 3, "at": "hand_r", "dx": 2},
              ll=[-17, -22], lr=[21, 9], hair=["left", 1],
              tw={"staff": {"ar": REACH, "w": 45, "energy": [{"kind": "flash", "size": 3, "at": "tip", "dx": 1}]},
                  "onehand": {"al": SYM_OUT, "energy": [{"kind": "flash", "size": 3, "at": "hand_l", "dx": 5}]}}),
            C("follow", ar=REACH, lean=3, look="e", eyes="squint", mouth="open", energy={"kind": "burst", "size": 2, "at": "hand_r", "dx": 2},
              ll=[-17, -22], lr=[21, 9],
              tw={"staff": {"ar": REACH, "w": 45, "energy": [{"kind": "burst", "size": 2, "at": "tip", "dx": 2}]},
                  "onehand": {"al": SYM_OUT, "energy": [{"kind": "burst", "size": 2, "at": "hand_l", "dx": 6}]}}),
            C("ease", ar=[50, 60], lean=1.5, energy={"kind": "orb", "size": 1, "at": "hand_r", "dx": 1}, ll=[-13, -12], lr=[15, 7],
              tw={"staff": {"ar": [50, 60], "w": 67.5, "energy": {"at": "tip", "dx": 0}}, "onehand": {"al": SYM, "energy": {"at": "hand_l", "dx": 2}}}),
            C("settle", lean=0.5, ll=[-10, -7], lr=[11, 6], tw={"staff": {}, "onehand": {}})]},
}


def casts():
    A = {}
    for n, spec in CASTS.items():
        a = copy.deepcopy(spec)
        a["styles"] = ["cleric"]
        if "charged" in a.get("variants", []):  # the flash before the release squinted against the light (the stock flash opens the eyes wide)
            a.setdefault("variant_ops", {})["charged"] = [{"op": "over", "at": "flash", "set": {"eyes": "squint"}}] + a.pop("charged_ops", [])
        if "held_ops" in a:  # its own held loop in place of the stock one
            a.setdefault("variant_ops", {})["held"] = a.pop("held_ops")
        A[n] = a
    import folk_tome
    folk_tome.cleric_extras(A)  # a two-handed weapon planted, the 1.5-handed prayer, an open tome (docs/folk/tome.md)
    return {"_about": "the cleric's signature casts (Util/folk_cleric.py build writes it; docs/folk/cleric.md): composed animations for the "
                      "cleric style alone, each 8 frames (lift, gather: in from idle; ease, settle: out to it) with charged variants. ??",
            "compose": {"anims": A, "stamps": halos()}}


def halos():
    """halo<size>_<phase>: the aura's rising ring without its back arc (the a-d letters, drawn behind the body): an open ring hugging the
    robe never closes a pinhole between it and the body, as the aura's closed ring does on a narrow figure (the sanctuary's ring)."""
    import folk
    S = folk.R()["compose"]["stamps"]
    out = {"_note_halo": "halo<size>_<phase>: the aura without its back arc (Util/folk_cleric.py halos) ??"}
    for k in sorted(S):
        if k.startswith("aura") and "_" in k:
            out["halo" + k[4:]] = ["".join("." if ch in "abcd" else ch for ch in row) for row in S[k]]
    return out


def _write(path, data):
    with open(os.path.join(ROOT, path), "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    print("wrote", path)


def build():
    _write(STYLE_OUT, style())
    _write(CASTS_OUT, casts())


# ---- the mace (python3 Util/folk_cleric.py art) ----
MACE_NNE = {(14, 1): "M", (13, 2): "M", (14, 2): "H", (15, 2): "M", (12, 3): "D", (13, 3): "L", (14, 3): "L", (15, 3): "L", (16, 3): "D",
            (13, 4): "M", (14, 4): "M", (15, 4): "D", (14, 5): "D", (13, 6): "W", (13, 7): "W", (13, 8): "w", (12, 9): "W", (12, 10): "W",
            (12, 11): "W", (12, 12): "w", (11, 13): "w", (11, 14): "D"}


def art():
    import folk_grip as G
    stem = os.path.join(G.ART_DIR, "mace-nne-ai")
    G._png(MACE_NNE, os.path.join(ROOT, stem + ".png"))
    side = {"title": "mace ??", "ai": True, "slot": "weapon", "body": "medium", "materials": G._materials(set(MACE_NNE.values())),
            "class": "axe"}
    with open(os.path.join(ROOT, stem + ".json"), "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")
    with open(os.path.join(ROOT, stem + ".tres"), "w") as f:
        f.write(G.TRES.format(png=stem + ".png", extra="", slot="weapon", title="mace ??", poses=""))
    print("wrote", stem + ".png")


# ---- checks and samples ----
SIGNATURE = tuple(CASTS)
STYLE_NAMES = ("idle", "walk", "ready", "hurt", "triumph", "defeated", "attack", "thrust", "guard", "cast")
LEADS = ("walk_in", "walk_out", "ready_in", "ready_out")


def check():
    import folk
    errs = []
    A = folk.anims("cleric")
    for n in STYLE_NAMES + SIGNATURE:
        if len(A.get(n, {}).get("frames", [])) != 8:
            errs.append("%s: %d frames (want 8)" % (n, len(A.get(n, {}).get("frames", []))))
    for n in LEADS:
        if len(A[n]["frames"]) != 2:
            errs.append("%s: %d frames (want 2)" % (n, len(A[n]["frames"])))
    for n in SIGNATURE:
        st = [f.get("stage") for f in A[n]["frames"]]
        if st[:2] != ["lift", "gather"] or st[-2:] != ["ease", "settle"]:
            errs.append("%s: leads %s" % (n, st))
        if len(A[n + "_charged"]["frames"]) != 13:
            errs.append("%s_charged: %d frames (want 13)" % (n, len(A[n + "_charged"]["frames"])))
    return errs


SHOTS = "/mnt/project-files/screenshots/tavern"


def fig_of(name):
    return rig.load("Assets/uv/folk/figures/%s.json" % name)


def _figs_all():
    """The overview's figures: the sun cleric (staff), the battle cleric (hammer), the field cleric (mace and symbol) and the field cleric
    bare-handed."""
    bare = fig_of("r-cleric-field-ai")
    bare.pop("weapon", None)
    bare.pop("offhand", None)
    return [fig_of("j-cleric-sun-ai"), fig_of("j-cleric-battle-ai"), fig_of("r-cleric-field-ai"), bare]


def sample(names=None, figs=("j-cleric-sun-ai", "j-cleric-battle-ai")):
    import folk_grip as G
    from PIL import Image
    os.makedirs(SHOTS, exist_ok=True)
    names = names or SIGNATURE
    for fn in figs:  # each action: an 8x strip and a GIF in from idle and back
        fig = fig_of(fn)
        key = fn.split("-")[2]
        fr = G.frames_of(fig, ["idle"] + list(names), pad=8)
        for n in names:
            G.strip_img(fr[n], 8).save(os.path.join(SHOTS, "cleric-%s-%s.png" % (n.replace("cleric_", ""), key)))
            G.gif(fr["idle"][:2] + fr[n] + fr["idle"][:2], os.path.join(SHOTS, "cleric-%s-%s.gif" % (n.replace("cleric_", ""), key)), ms=110)
    all4 = _figs_all()
    frs = [G.frames_of(f, list(names) + list(STYLE_NAMES), pad=8) for f in all4]
    W, H = frs[0][names[0]][0].size
    seq = []  # the overview: every action on the four, side by side, frame by frame
    for n in names:
        for k in range(8):
            img = Image.new("RGBA", (W * len(frs), H), (58, 66, 54, 255))
            for i, fr in enumerate(frs):
                img.alpha_composite(fr[n][k], (i * W, 0))
            seq.append(img)
    G.gif(seq, os.path.join(SHOTS, "cleric-overview.gif"), ms=120)
    for i, key in enumerate(("sun", "battle", "field", "bare")):  # the style's own animations, a row each
        rows = [G.strip_img(frs[i][n], 4) for n in STYLE_NAMES]
        sheet = Image.new("RGBA", (rows[0].width, sum(r.height for r in rows)), (20, 22, 20, 255))
        y = 0
        for r in rows:
            sheet.paste(r, (0, y))
            y += r.height
        sheet.save(os.path.join(SHOTS, "cleric-style-%s.png" % key))
    print("wrote samples to", SHOTS)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd == "build":
        build()
    elif cmd == "art":
        art()
    elif cmd == "sample":
        sample(sys.argv[2:] or None)
    elif cmd == "check":
        e = check()
        for x in e:
            print("error:", x)
        print("%d errors" % len(e))
        sys.exit(1 if e else 0)


if __name__ == "__main__":
    main()
