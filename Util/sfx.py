#!/usr/bin/env python3
"""Gambeson feedback cues: a cue (Cues/<name>.tres, fired by Feedback.fire(&"<name>", ctx)) and its placeholder sounds
(Assets/Audio/<file>.wav), the way icon.py draws placeholder art: a real sound replaces a placeholder by taking its path
(or by changing the path in the cue). Assets/Sounds/ is the user's sound library: this tool never writes there.

  python3 Util/sfx.py build [cue ...] [--force] [--dry-run]   # the recipes below: missing WAVs and cues (--force: rewrite)
  python3 Util/sfx.py list                                    # the recipes, and which cues exist
  python3 Util/sfx.py check

A recipe (CUES) is the cue's starting point: its sounds as a tone sketch and its CueSound / CueHaptic settings. Once a cue
exists its .tres is the truth (tune it in the Inspector); build leaves it alone without --force. The music layers (LAYERS)
are synced loops of one length with a smpl loop chunk, listed in Tuning/feedback.tres.
check: every cue's streams exist and are imported, every Feedback.fire(&"x") in Scripts/ and Behaviours/ (and every &"ui_x" in UiFeel.gd) has Cues/x.tres,
every music layer exists.
"""
import argparse, math, os, random, re, struct, sys, wave

from tres import Doc, die, exists, files, import_project, read, write, ROOT

RATE = 22050
AUDIO = "Assets/Audio"
FORBIDDEN = "Assets/Sounds"  # the user's library (untracked): never written
STATS = ["strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"]

# A tone sketch: a list of notes, each (start s, length s, freq Hz -> freq Hz, wave, gain, decay); wave sine, tri, square, noise, puff (noise
# through a soft low-pass: a breath, not a hiss).
# Settings go on the cue's CueSound (bus, volume_db, pitch_by..., cooldown, voices, pref, pick_by, pick_keys) and
# "haptic": ms (with "haptic_gate": (key, min, max)).
CUES = {
    "lock_fill": dict(sounds={"lock_fill": [(0, .22, 520, 600, "sine", .25, 6)]}, bus="UI", volume_db=-10,
                      pitch_by="progress", by_from=0, by_to=1, pitch_from=0.9, pitch_to=1.3, cooldown=0.1, voices=1),
    "lock_ready": dict(sounds={"lock_ready": [(0, .3, 1320, 1320, "sine", .35, 9), (0, .3, 1980, 1980, "sine", .2, 12)]},
                       bus="UI", volume_db=-4, haptic=20),
    "confirm": dict(sounds={"confirm": [(0, .012, 0, 0, "noise", .5, 0), (0, .14, 660, 660, "sine", .45, 14)]}, bus="UI",
                    pitch_by="stat", pitch_keys=STATS, by_from=0, by_to=5, pitch_from=0.8, pitch_to=1.4),
    "held": dict(sounds={"held": [(0, .03, 300, 300, "sine", .35, 40)]}, bus="UI", volume_db=-6),
    "cancel": dict(sounds={"cancel": [(0, .16, 700, 300, "sine", .3, 8)]}, bus="UI", volume_db=-6),
    "invalid": dict(sounds={"invalid": [(0, .12, 110, 90, "sine", .6, 18), (0, .03, 0, 0, "noise", .2, 0)]}, bus="UI"),
    "turn_start": dict(sounds={"turn_start_ally": [(0, .12, 523, 523, "sine", .4, 10), (.09, .12, 659, 659, "sine", .4, 10), (.18, .25, 784, 784, "sine", .4, 7)],
                               "turn_start_foe": [(0, .14, 392, 392, "square", .18, 9), (.11, .14, 330, 330, "square", .18, 9), (.22, .3, 262, 262, "square", .18, 6)]},
                       bus="UI", pick_by="side", pick_keys=["ally", "foe"], cooldown=0.3),
    "tick": dict(sounds={"tick": [(0, .03, 1000, 1000, "sine", .4, 60)]}, bus="UI", volume_db=-4, pref="timer_ticks",
                 pitch_by="left", by_from=7, by_to=1, pitch_from=0.9, pitch_to=1.3, haptic=20, haptic_gate=("left", 0, 3)),
    "heartbeat": dict(sounds={"heartbeat": [(0, .12, 55, 50, "sine", .8, 14), (.18, .12, 55, 50, "sine", .55, 14)]}, bus="UI",
                      volume_db=-6, pref="timer_ticks"),
    "out_of_time": dict(sounds={"out_of_time": [(0, .45, 160, 140, "sine", .5, 4)]}, bus="UI"),
    "turn_end": dict(sounds={"turn_end": [(0, .35, 0, 0, "noise", .25, -1)]}, bus="UI", volume_db=-6),
    "half_baked": dict(sounds={"half_baked": [(0, .2, 440, 430, "sine", .3, 8), (0, .2, 466, 450, "sine", .25, 8)]}, bus="SFX"),
    "fizzled": dict(sounds={"fizzled": [(0, .3, 0, 0, "noise", .3, 10), (0, .2, 220, 120, "sine", .2, 10)]}, bus="SFX"),
}

# The UI family (UiFeel: every control's hover, focus, press, toggle, slider step, tab, pick, back and error): one root (A, 440 Hz) and its
# pentatonic neighbours, a sine body with a quick overtone and a soft puff of air at the start, a short tail, no square. Hover sits well
# under press (volume_db); a rise says on or forward, a fall says off or back.
UI_BODY = lambda f, g=.5, d=22, n=.16: [(0, n, f, f * .985, "sine", g, d), (0, n * .6, f * 2, f * 2, "sine", g * .3, d * 1.7)]
UI_PUFF = (0, .02, 0, 0, "puff", .22, 0)
CUES.update({
    "ui_hover": dict(sounds={"ui_hover": [(0, .05, 1320, 1320, "sine", .3, 70)]}, bus="UI", volume_db=-14, cooldown=0.06, voices=2),
    "ui_focus": dict(sounds={"ui_focus": [(0, .09, 660, 655, "sine", .4, 38), (0, .05, 1320, 1320, "sine", .1, 60)]}, bus="UI", volume_db=-11, cooldown=0.05, voices=2),
    "ui_press": dict(sounds={"ui_press": UI_BODY(440) + [UI_PUFF]}, bus="UI", volume_db=-5, cooldown=0.03, voices=3),
    "ui_toggle": dict(sounds={"ui_toggle_off": [(0, .09, 659, 640, "sine", .45, 24), (.06, .13, 440, 430, "sine", .45, 24)],
                              "ui_toggle_on": [(0, .09, 440, 450, "sine", .45, 24), (.06, .13, 659, 668, "sine", .45, 24)]},
                      bus="UI", volume_db=-6, pick_by="on", cooldown=0.05, voices=2),
    "ui_slide": dict(sounds={"ui_slide": [(0, .06, 880, 880, "sine", .4, 46), (0, .03, 1760, 1760, "sine", .08, 80)]}, bus="UI", volume_db=-10,
                     pitch_by="ratio", by_from=0, by_to=1, pitch_from=0.75, pitch_to=1.5, cooldown=0.045, voices=1),
    "ui_tab": dict(sounds={"ui_tab": [(0, .035, 0, 0, "puff", .3, 0), (0, .12, 587, 587, "sine", .45, 24), (.035, .1, 880, 880, "sine", .2, 30)]},
                   bus="UI", volume_db=-6, pitch_by="step", by_from=-1, by_to=1, pitch_from=0.92, pitch_to=1.08, cooldown=0.05, voices=2),
    "ui_pick": dict(sounds={"ui_pick": [(0, .1, 587, 587, "sine", .45, 24), (.07, .16, 880, 880, "sine", .45, 20), (.07, .1, 1760, 1760, "sine", .1, 40)]},
                    bus="UI", volume_db=-6, cooldown=0.05, voices=2),
    "ui_back": dict(sounds={"ui_back": [(0, .18, 587, 440, "sine", .45, 18), (0, .1, 1174, 880, "sine", .12, 30), (0, .02, 0, 0, "puff", .18, 0)]},
                    bus="UI", volume_db=-7, cooldown=0.08, voices=2),
    "ui_error": dict(sounds={"ui_error": [(0, .08, 247, 233, "sine", .55, 30), (.1, .12, 196, 185, "sine", .55, 26), (0, .2, 247, 185, "tri", .08, 18)]},
                     bus="UI", volume_db=-8, cooldown=0.12, voices=1),
})

# The forge kit's moments (Builder fires them through Feedback.fire; buttons sound through UiFeel, so none of these is a click): the same root and
# sine body as the UI family, a little longer. save: two rising notes (sealed); try: a sweep up into a bright ring (lit); bad: one soft low dip (less
# than ui_error, which a refused press already plays); good: a rising ding (the last problem gone); place: a tiny tick, jittered (a drag is a patter).
CUES.update({
    "forge_save": dict(sounds={"forge_save": [(0, .12, 440, 440, "sine", .45, 20), (.08, .2, 659, 659, "sine", .45, 16), (.08, .12, 1320, 1320, "sine", .1, 36)]},
                       bus="UI", volume_db=-6, cooldown=0.1, voices=2),
    "forge_try": dict(sounds={"forge_try": [(0, .03, 0, 0, "puff", .3, 0), (0, .22, 330, 880, "sine", .4, 9), (.12, .22, 880, 880, "sine", .35, 14), (.12, .12, 1760, 1760, "sine", .1, 30)]},
                      bus="UI", volume_db=-5, cooldown=0.15, voices=1),
    "forge_bad": dict(sounds={"forge_bad": [(0, .1, 233, 208, "sine", .5, 30), (0, .04, 0, 0, "puff", .2, 0)]},
                      bus="UI", volume_db=-10, cooldown=0.15, voices=1),
    "forge_good": dict(sounds={"forge_good": [(0, .1, 880, 880, "sine", .4, 22), (.06, .22, 1320, 1320, "sine", .4, 14), (.06, .12, 1760, 1760, "sine", .08, 30)]},
                       bus="UI", volume_db=-8, cooldown=0.2, voices=1),
    "forge_place": dict(sounds={"forge_place": [(0, .025, 0, 0, "puff", .25, 0), (0, .05, 1047, 1047, "sine", .35, 60)]},
                        bus="UI", volume_db=-14, cooldown=0.05, voices=2),
})

LOOP = 8.0  # seconds every music layer runs: one length, so they stay in sync (whole cycles of every partial)
LAYERS = {  # file -> partials (freq Hz, gain), an amplitude pulse (Hz, depth)
    "music_layer_1": ([(55, .22), (82.5, .12), (110, .05)], (0.125, .2)),
    "music_layer_2": ([(110, .1), (165, .07), (220, .04)], (1.0, .6)),
    "music_layer_3": ([(220, .06), (277.5, .05), (330, .05)], (2.0, .8)),
}


def safe(p):
    os.path.normpath(p).startswith(FORBIDDEN) and die("%s is the user's sound library: never written" % FORBIDDEN)
    return p


def render(notes):
    n = int(RATE * max(s + l for s, l, *_ in notes)) + 1
    out = [0.0] * n
    rnd = random.Random(7)
    for s, l, f0, f1, kind, gain, decay in notes:
        a, m, ph, soft = int(s * RATE), int(l * RATE), 0.0, 0.0
        for i in range(m):
            t = i / RATE
            f = f0 + (f1 - f0) * i / max(m - 1, 1)
            ph += 2 * math.pi * f / RATE
            if kind == "noise":
                v = rnd.uniform(-1, 1)
            elif kind == "puff":
                soft += 0.25 * (rnd.uniform(-1, 1) - soft)  # a one-pole low-pass: the hiss without its top
                v = soft * 2.5
            elif kind == "tri":
                v = 2.0 / math.pi * math.asin(math.sin(ph))
            elif kind == "square":
                v = 1.0 if math.sin(ph) >= 0 else -1.0
            else:
                v = math.sin(ph)
            env = math.sin(math.pi * i / m) if decay < 0 else math.exp(-decay * t)  # decay -1: a swell (a whoosh)
            env *= min(1.0, i / (RATE * 0.004), (m - i) / (RATE * 0.006))  # no clicks at either end
            out[a + i] += v * gain * env
    return out


def wav_bytes(samples, loop=False):
    import io
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32000)) for v in samples))
    data = buf.getvalue()
    if loop:  # a smpl chunk: Godot's WAV import (loop mode Detect) loops the whole file
        smpl = struct.pack("<9I", 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0) + struct.pack("<6I", 0, 0, 0, len(samples) - 1, 0, 0)
        data += b"smpl" + struct.pack("<I", len(smpl)) + smpl
        data = data[:4] + struct.pack("<I", len(data) - 8) + data[8:]
    return data


def layer(partials, pulse):
    n = int(RATE * LOOP)
    hz, depth = pulse
    return [sum(g * math.sin(2 * math.pi * f * i / RATE) for f, g in partials) * (1 - depth * (0.5 - 0.5 * math.cos(2 * math.pi * hz * i / RATE)))
            for i in range(n)]


def put_wav(name, samples, a, loop=False):
    p = safe("%s/%s.wav" % (AUDIO, name))
    if exists(p) and not a.force:
        return False
    if a.dry_run:
        print("would write", p)
        return True
    os.makedirs(os.path.join(ROOT, AUDIO), exist_ok=True)
    with open(os.path.join(ROOT, p), "wb") as f:
        f.write(wav_bytes(samples, loop))
    print("wrote", p)
    return True


def lit(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(float(v))
    return '"%s"' % v


def cue_tres(name, r):
    d = Doc('[gd_resource type="Resource" script_class="Cue" format=3]')
    streams = ", ".join(d.res("AudioStream", "res://%s/%s.wav" % (AUDIO, s)) for s in r["sounds"])
    props = ["streams = Array[AudioStream]([%s])" % streams, 'bus = &"%s"' % r.get("bus", "SFX")]
    for k in ("volume_db", "by_from", "by_to", "pitch_from", "pitch_to", "cooldown"):
        if k in r:
            props.append("%s = %s" % (k, lit(r[k])))
    for k in ("pitch_by", "pick_by"):
        if k in r:
            props.append('%s = &"%s"' % (k, r[k]))
    for k in ("pitch_keys", "pick_keys"):
        if k in r:
            props.append("%s = Array[StringName]([%s])" % (k, ", ".join('&"%s"' % x for x in r[k])))
    if "voices" in r:
        props.append("voices = %d" % r["voices"])
    if "pref" in r:
        props.append('pref = "%s"' % r["pref"])
    parts = [d.sub("Sound", "res://Scripts/CueSound.gd", props)]
    if "haptic" in r:
        hp = ["ms = %d" % r["haptic"], 'pref = "haptics"']
        if "haptic_gate" in r:
            k, lo, hi = r["haptic_gate"]
            hp += ['gate = &"%s"' % k, "gate_min = %s" % lit(lo), "gate_max = %s" % lit(hi)]
        parts.append(d.sub("Haptic", "res://Scripts/CueHaptic.gd", hp))
    d.props = ["script = " + d.res("Script", "res://Scripts/Cue.gd"),
               "components = Array[%s]([%s])" % (d.res("Script", "res://Scripts/CueComponent.gd"), ", ".join(parts))]
    return d.text()


def build(a):
    names = a.cues or list(CUES)
    for n in names:
        n in CUES or die("no recipe for %s (%s)" % (n, ", ".join(CUES)))
    wrote = False
    for n in names:
        r = CUES[n]
        for s, notes in r["sounds"].items():
            wrote |= put_wav(s, render(notes), a)
        p = "Cues/%s.tres" % n
        if not exists(p) or a.force:
            write(p, cue_tres(n, r), a.dry_run)
            wrote = True
    if not a.cues:
        for n, (partials, pulse) in LAYERS.items():
            wrote |= put_wav(n, layer(partials, pulse), a, loop=True)
    if wrote and not a.dry_run:
        import_project()
    return check()


def show(_a):
    for n, r in CUES.items():
        print("%-12s %-4s %s%s" % (n, r.get("bus", "SFX"), ", ".join(r["sounds"]), "" if exists("Cues/%s.tres" % n) else "  (not built)"))
    print("music layers:", ", ".join(LAYERS))
    return 0


def check(_a=None):
    problems = []
    for p in files("Cues", ".tres"):
        for path in re.findall(r'path="res://([^"]+)"', read(p)):
            if path.startswith("Scripts/"):
                continue
            if not exists(path):
                problems.append("%s: its stream %s is missing (python3 Util/sfx.py build)" % (p, path))
            elif not exists(path + ".import"):
                problems.append("%s: not imported (godot --headless --path . --import)" % path)
    fire = re.compile(r'Feedback\.fire\(&"(\w+)"')
    for top in ("Scripts", "Behaviours"):
        for p in files(top, ".gd"):
            for n in sorted(set(fire.findall(read(p)))):
                if not exists("Cues/%s.tres" % n):
                    problems.append('%s fires &"%s": no Cues/%s.tres (add a recipe to Util/sfx.py, then build)' % (p, n, n))
    for n in sorted(set(re.findall(r'(?:fire\(|return )&"(ui_\w+)"', read("Scripts/UiFeel.gd")))):  # (UiFeel fires its cues through its own fire(), by name)
        exists("Cues/%s.tres" % n) or problems.append('Scripts/UiFeel.gd names &"%s": no Cues/%s.tres (add a recipe to Util/sfx.py, then build)' % (n, n))
    for path in re.findall(r'path="res://([^"]+\.wav)"', read("Tuning/feedback.tres")):
        exists(path) or problems.append("Tuning/feedback.tres: music layer %s is missing (python3 Util/sfx.py build)" % path)
    for p in problems:
        print(p)
    print("sfx.py check: %s" % ("%d problem(s)" % len(problems) if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build", help="the recipes' missing placeholder WAVs and cues")
    b.add_argument("cues", nargs="*", help="only these (default: every recipe, and the music layers)")
    b.add_argument("--force", action="store_true", help="rewrite existing WAVs and cues from the recipes")
    b.add_argument("--dry-run", action="store_true")
    sub.add_parser("list", help="the recipes")
    sub.add_parser("check", help="every cue's streams exist; every fired cue exists")
    a = ap.parse_args()
    sys.exit({"build": build, "list": show, "check": check}[a.cmd](a))


if __name__ == "__main__":
    main()
