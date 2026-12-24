#!/usr/bin/env python3
"""Gambeson skill authoring: write a skill and wire it in (`new`), and catch the wiring pitfalls (`check`).

  python3 Util/skill.py new kick --tags physical,blunt,str,martial,offensive --intensity low --stat strength \\
      [--impact tame] [--penalty minor] [--requires "test=concealed share=0.3 edge=1"] [--check "against=wisdom save=true ranked=true"] [--cost "high stamina, low ap"] \\
      --range-per-rank 1 --behaviour kick --tree general_martial --after brutal_strike \\
      --branch-tier 1 [--role fighter] [--prereq snare] [--effect "stat=luck amount=-1 per_rank=true"] \\
      [--set rolls=false] [--passive] [--lent] [--test] [--no-import] [--dry-run]
  python3 Util/skill.py new alluring --trait --tags siren ...  # a trait: always on, no hotbar slot (Unit.equipped()); declared, never inferred
  python3 Util/skill.py trait starsap [--off]   # declare an existing passive a trait (or take the declaration off)
  python3 Util/skill.py tag pet +bond -nature [--dry-run]   # edit a skill's tags (+t adds, -t takes off, a bare t adds), then check (an unknown tag is flagged: it must be one the rules read)
  python3 Util/skill.py wire kick --role fighter / --tree brawn --after punch  # an existing skill learned from a class or tree (the forges' Learned by)
  python3 Util/skill.py known-tags  # write Assets/content/known_tags.json for the game's validator (Scripts/Forge/ContentCheck.gd); a lint line when stale; the game greps the scripts live outside an export
  python3 Util/skill.py check       # cheap, plain text: run before every commit (Tests/skills_test.gd runs it too)
  python3 Util/skill.py drift       # information: hand-set AP / cost against the cost calculator's (Scripts/Pricing.gd)
  python3 Util/skill.py modifiers   # information: skills no modifier fits, and why - to parameterize (Scripts/Modifiers.gd)
  python3 Util/skill.py terms kick  # one skill's terms: channels, intensity, impact, contingencies, price, modifiers
  python3 Util/skill.py cost kick "high ap, low cost"         # set (or change) a skill's cost profile; prints its price
  python3 Util/skill.py cost kick hand --ap 4 --points 1      # back to a hand price
  python3 Util/skill.py knob kick --range 0.5                # a balance knob (docs/plans/w4-knobs.md): a coefficient on a channel's scaling (impact, range, modified; 1 = none)
  python3 Util/skill.py knob gank --beta +                   # the secret tags β (beta_up / beta_down) and d (cohen_up / cohen_down), + or -; "off" takes one away; --clear takes all
  python3 Util/skill.py knobs                                # information: the skills carrying a knob
  python3 Util/skill.py migrate [--dry-run]  # hand prices a profile reproduces exactly at every rank -> that profile

A cost profile (Skill.costs; Scripts/Pricing.gd profile(), docs/plans/w2-cost.md) skews the computed price:
comma-separated clauses "[level] [only|prefers] <dimension>" - levels no, low, moderate (the default), high,
very high (light/heavy, free/cheap too; every word is a rung of the check ladder, Difficulty.WORDS: hard, very hard...); dimensions ap, cost (whatever pays), or a reserve: mana, stamina, focus,
sweet nothings ("mana" alone: preferred, paid with first; "mana only": nothing else pays) - plus "flat rank"
(every rank costs as rank I) or "steep rank" (rank's growth doubled), or "even" (the baseline).

`new` writes a skill in terms (intensity, impact, penalty, a requirement: Scripts/SkillTerms.gd), priced by the cost
calculator (Scripts/Pricing.gd) by its --cost profile (default "even") unless --hand-priced, then shows its terms and the modifiers it fits. It writes Skills/<id>.tres, a behaviour stub (Behaviours/<b>.gd) if it names one that doesn't exist (and then,
and only then, a test stub, Tests/<id>_test.gd: a data-only skill is covered by Tests/sweep_test.gd; --test forces one), puts the skill on a tree (Trees/ or Roles/ <file>, beside --after's branch or at the
end of --root's) and in --role's options, imports, then checks. It edits text by anchors and stops if one is
missing. Stubs carry STUB: check fails until they're filled in. Plain python3, no dependencies.
"""
import argparse, datetime, os, re, subprocess, sys

from tres import (ROOT, REF, die, exists, read, write, files, sections, ext_ids, ext_id_for, items, add_ext, free_id,
                  literal, effect_section, names, composition_problems)
STUB = "STUB(skill.py)"
FLAG_CEILING = 84  # (-6 2026-12-23: channel, strike_ap, strike_cost and blast -> Behaviours/channel.gd, grapples and drowns -> grip.gd, Metea's strike through the cast_at() hook (docs/plans/w97-verbs-b.md]; -2 2026-12-23: lays and rifts -> Behaviours/trap.gd and rift.gd through the cast_at() hook (docs/plans/w95-verbs-a.md]; -1 2026-12-22: chain -> Behaviours/chain.gd (docs/plans/w83-cast-b1d.md]; -1 2026-12-22: investigated -> Behaviours/investigated.gd (5 skills]; -1 2026-12-22: disables -> Behaviours/disable.gd; -2 2026-12-22: engulfs and mist_only -> Behaviours/engulf.gd; -2 2026-12-22: god_tag and carry -> Behaviours/god_rider.gd (docs/plans/w82-cast-b1b.md]; -8 2026-12-22: cast review Stage B folds (docs/plans/w82-cast-b.md]: prays -> Behaviours/pray.gd, links -> link.gd, respecs -> respec.gd, binds -> bind.gd, sure_crit and recast_on_crit -> critical.gd, levels_down -> level_drain.gd, kills -> slay.gd; +1 2026-12-17: gist: a skill's fixed one-line summary where its data can't say it; Gist.of(] computes the rest, and check counts the fixed ones as refactor candidates (docs/plans/w70-gist.md]; +1 2026-11-22: shows_boon: the shows_* look family (vibe, tags, names] a trait carries to the Unit; what a deceiver claims to be doing for those it fools (Read.boon], Seaborn; +1 2026-11-19: `scaling`, the Terms group's balance-knob coefficients, docs/plans/w4-knobs.md; +1 2026-11-19: `no_density`, the Terms group's declared reason a skill is ineligible for Density, docs/plans/w4-density.md; -1 2026-11-18: `inherent` went; `priced` became `costs`, the cost profile, docs/plans/w2-cost.md; -22 2026-11-15: tile skills and the self/utility block became behaviours, forced movement one Displace (docs/plans/consolidation.md, B4 and B5); -3 +1 2026-11-14: `save`, `resisted` and `drags_to` became one `check`, a SkillCheck (docs/plans/checks.md); +5 2026-11-14: the Terms group every skill shares - intensity, impact, penalty, requires, priced; -1: `pings` became Behaviours/clairvoyance.gd; -1: `cinders` was dead - its Effect does the work) @export vars on Skill.gd: new behaviour goes in Behaviours/, not a new flag (CLAUDE.md).
def _does():  # Scripts/Forge/ContentCheck.gd DOES: a behaviour's hooks that do something (one list for both checks; Behaviour.hooks())
    m = re.search(r"const DOES := \[(.*?)\]", read("Scripts/Forge/ContentCheck.gd"), re.S) if exists("Scripts/Forge/ContentCheck.gd") else None
    return tuple(re.findall(r'"(\w+)"', m.group(1))) if m else ()
HOOKS = _does()  # apply, dealt and Behaviour's hooks: what a behaviour does in or outside a cast (apply_at: a tile skill's cast)
def skill_refs(secs):  # Branch sub_resource id -> skill ext id
    return {s["attrs"]["id"]: REF.search(s["props"]["skill"]).group(2)
            for s in secs if s["kind"] == "sub_resource" and "skill" in s["props"] and REF.search(s["props"]["skill"])}


# --- check

def skill_names():
    """{skill id: its shown name with any " ??" off} - the shown name is what the player sees, so two skills may not share one."""
    out = {}
    for p in files("Skills", ".tres"):
        m = re.search(r'^\[resource\].*?^name = "([^"]*)"', read(p), re.M | re.S)
        out[os.path.basename(p)[:-5]] = (m.group(1) if m else "").removesuffix("??").strip()
    return out


def check_names(problems):
    """Ids are file names, so unique already; shown names are not, so each is checked (ignoring case and the " ??" of an
    AI's name): Symphony was once two skills, the Bard's and the Wizard's. No exceptions."""
    seen = {}
    for sid, n in sorted(skill_names().items()):
        seen.setdefault(n.lower(), []).append(sid)
    for n, ids in seen.items():
        for i in ids if len(ids) > 1 else []:  # each one (ContentCheck flags the skill it checks)
            problems.append('Skills/%s.tres: the shown name "%s" is also on %s - a skill name is unique (rename one; its id and icon with it)' % (i, n, ", ".join(x for x in ids if x != i)))


def check_name_shape(problems):
    """docs/skill-design.md: rank is a field, never a numeral on the name; a name is a word or two, not a sentence."""
    for sid, n in sorted(skill_names().items()):
        bare = n.replace(" ??", "")
        if re.search(r"\s(I|II|III|IV|V|VI|VII|VIII|IX|X)$", bare):
            problems.append('Skills/%s.tres: the name "%s" ends in a rank numeral - rank is a field (docs/skill-design.md)' % (sid, n))
        if len(bare.split()) > 5:
            problems.append('Skills/%s.tres: the name "%s" is over five words (docs/skill-design.md)' % (sid, n))


def check_refs(problems):
    for p in files(".", ".tres"):
        text = read(p)
        secs = sections(text)
        ids = {}
        for s in secs:
            if s["kind"] in ("ext_resource", "sub_resource"):
                i = s["attrs"].get("id")
                if i in ids:
                    problems.append("%s: id %s declared twice" % (p, i))
                ids[i] = s["kind"]
            path = s["attrs"].get("path", "")
            if s["kind"] == "ext_resource" and path.startswith("res://") and not os.path.exists(os.path.join(ROOT, path[6:])):
                problems.append("%s: ext_resource %s points at a missing file" % (p, path))
        for kind, i in REF.findall(text):
            want = "ext_resource" if kind == "Ext" else "sub_resource"
            if ids.get(i) != want:
                problems.append('%s: %sResource("%s") has no %s with that id' % (p, kind, i, want))


def check_reachable(problems):
    used = set()
    for top, ext in ((".", ".tres"), (".", ".tscn"), ("Scripts", ".gd"), ("Behaviours", ".gd")):
        for p in files(top, ext):
            if p.startswith("Skills/"):
                continue
            used.update(re.findall(r"res://Skills/\w+\.tres", read(p)))
    for p in files("Skills", ".tres"):  # a skill another grants (Stonegift: Stoneskin) counts too
        used.update(x for x in re.findall(r"res://Skills/\w+\.tres", read(p)) if x != "res://" + p)
    for p in sorted(files("Skills", ".tres")):
        if "res://" + p not in used:
            problems.append("%s: on no tree, role or item, and granted by nothing - nobody can get it" % p)


FLAVOUR = {"idealism", "lawful"}  # tags only lore reads, for now (Coordinate, Judgement)


def script_tags():  # any &"tag" in Scripts/ or Behaviours/: the words the rules ask about (item.py known() too)
    out = set()
    for p in list(files("Scripts", ".gd")) + list(files("Behaviours", ".gd")):
        out.update(re.findall(r'&"(\w+)"', read(p)))
    return out


def known_tags():  # what the rules can ask about: any &"tag" in the scripts, class names, tags 2+ skills share, FLAVOUR
    known = set(FLAVOUR) | script_tags()
    counts = {}
    for p in files("Skills", ".tres"):
        for t in set(re.findall(r'&"(\w+)"', read(p))):
            counts[t] = counts.get(t, 0) + 1
    known.update(t for t, n in counts.items() if n > 1)
    known.update(os.path.splitext(os.path.basename(p))[0] for p in files("Roles", ".tres"))
    return known


KNOWN_FILE = "Assets/content/known_tags.json"  # the game's copy (Scripts/Forge/ContentCheck.gd): an exported build has no script text to grep


def known_json():
    import json
    return json.dumps({"skills": sorted(known_tags()), "scripts": sorted(script_tags())}, indent=0) + "\n"


def write_known(_a=None):
    """`skill.py known-tags`: write KNOWN_FILE from the scripts and skills (mechanic.py tag, skill.py new and tag run it too)."""
    os.makedirs(os.path.join(ROOT, os.path.dirname(KNOWN_FILE)), exist_ok=True)
    p = os.path.join(ROOT, KNOWN_FILE)
    text = known_json()
    if not os.path.exists(p) or open(p).read() != text:
        open(p, "w").write(text)
        print("%s: written" % KNOWN_FILE)
    return 0


def known_stale():  # the JSON is for exported builds only (a source run greps the scripts live), so stale is a lint, not a problem
    p = os.path.join(ROOT, KNOWN_FILE)
    return not os.path.exists(p) or open(p).read() != known_json()


def check_tags(problems):
    known = known_tags()
    for p in sorted(files("Skills", ".tres")):
        for s in sections(read(p)):
            if s["kind"] == "resource" and "tags" in s["props"]:
                for t in re.findall(r'&"(\w+)"', s["props"]["tags"]):
                    if t not in known:
                        problems.append('%s: tag "%s" is nowhere in Scripts/ (a typo? the Glossary and the rules only know their own)' % (p, t))


def check_uids(problems):
    for top in ("Scripts", "Behaviours", "Tests", "Scenes", "Util"):
        for p in files(top, ".gd"):
            if not os.path.exists(os.path.join(ROOT, p + ".uid")):
                problems.append("%s: no %s.uid (run godot --headless --path . --import, and commit it)" % (p, os.path.basename(p)))
    try:
        tracked = set(subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n"))
    except (OSError, subprocess.CalledProcessError):
        return
    for p in tracked:
        if p.endswith(".gd") and p + ".uid" not in tracked and os.path.exists(os.path.join(ROOT, p + ".uid")):
            problems.append("%s.uid: not committed beside %s (git add it)" % (p, p))


UNUSED_OK = ("Behaviours/slot_cost.gd",)  # a behaviour that waits for the first skill to need it: slot_cost (a skill's slots, over its rarity's), tested on made skills


def check_behaviours(problems):
    used = "\n".join(read(p) for p in files("Skills", ".tres"))
    for p in files("Behaviours", ".gd"):
        text = read(p)
        if "func describe(" not in text and "func describe_as(" not in text:
            problems.append("%s: no describe() or describe_as() - a behaviour does and says, side by side" % p)
        m = re.search(r'^extends "res://(Behaviours/\w+\.gd)"', text, re.M)
        whole = text + (read(m.group(1)) if m else "")  # a behaviour extending another (theseus.gd: summon_per_rank.gd) has its hooks
        if not any("func %s(" % f in whole for f in HOOKS):  # dealt: after an active's damage lands (Energy Transfer)
            problems.append("%s: no apply() or hook (%s) - it does nothing" % (p, ", ".join(HOOKS)))
        if "res://" + p not in used and p not in UNUSED_OK and not any('extends "res://%s"' % p in read(q) for q in files("Behaviours", ".gd")):  # a base others extend (assault_call.gd: Pack Hunt, Strike Team)
            problems.append("%s: no skill uses it" % p)
        if "func react(" in text:  # the reaction seam (Battle.react()): effects tagged reaction count on what reacts
            for sp in files("Skills", ".tres"):
                st = read(sp)
                if "res://" + p in st and '&"reaction"' not in st:
                    problems.append("%s: its behaviour reacts (%s) but it isn't tagged reaction" % (sp, p))


TAPPING = ("helpless", "sleep")  # Effect stats that take a unit's actions away: a skill putting one on taps


def check_check_tags(problems):
    """The check tag seam (Unit.check_bonus()): a check carries its skill's tags, so a skill that can tap a unit
    must carry `taps`, and one that executes `execute` - else what helps with such checks (Bless) misses it."""
    def stat_of(path):
        m = re.search(r'^stat = "(\w+)"', read(path), re.M) if os.path.exists(os.path.join(ROOT, path)) else None
        return m.group(1) if m else ""
    for p in sorted(files("Skills", ".tres")):
        text = read(p)
        tags = set(re.findall(r'&"(\w+)"', next((x["props"]["tags"] for x in sections(text) if x["kind"] == "resource" and "tags" in x["props"]), "")))
        stats = set(re.findall(r'^stat = "(\w+)"', text, re.M))
        for ref in re.findall(r'path="res://((?:Effects|Behaviours)/[\w/]+\.(?:tres|gd))"', text):
            if ref.startswith("Effects/"):
                stats.add(stat_of(ref))
            else:
                stats.update(stat_of(e) for e in re.findall(r'preload\("res://(Effects/[\w/]+\.tres)"\)', read(ref)))
        if stats & set(TAPPING) and "taps" not in tags:
            problems.append('%s: it can tap a unit (puts on %s) but has no "taps" tag - checks carry their skill\'s tags, so what helps with checks that tap would miss it' % (p, "/".join(sorted(stats & set(TAPPING)))))
        if "res://Behaviours/slay.gd" in text and "execute" not in tags:
            problems.append('%s: it executes (kills) but has no "execute" tag - what helps against executes would miss it' % p)


def trait_tagged(text):
    return '&"trait"' in next((x["props"].get("tags", "") for x in sections(text) if x["kind"] == "resource"), "")


def check_traits(problems):
    """A trait (Unit.equipped(): always on, no hotbar slot) is declared, never inferred (docs/plans/w3-traits.md): the tag
    `trait`, written by `skill.py new --trait` / `skill.py trait`. It has nothing to cast, switch or disable, so it is
    a plain always-on passive: not a toggle, hybrid or pillar. And a unit scene holds one as innate (unit.py new --trait),
    never among what it learned, where a trait isn't one of its slotted skills."""
    for p in sorted(files("Skills", ".tres")):
        text = read(p)
        if trait_tagged(text):
            res = next(x for x in sections(text) if x["kind"] == "resource")["props"]
            if res.get("passive") != "true" or any(res.get(k) == "true" for k in ("toggle", "hybrid")):
                problems.append("%s: tagged trait but not an always-on passive (a trait takes no slot, so it can't be cast or switched)" % p)
            elif '&"pillar"' in res.get("tags", "") or '&"foundation"' in res.get("tags", ""):
                problems.append("%s: tagged trait but a pillar (pillars sit on the hotbar for a curse to reach; a trait is out of its reach)" % p)
    for p in sorted(files("Scenes", ".tscn")):
        text = read(p)
        paths = {i: pth for pth, i in re.findall(r'path="([^"]+)" id="(\w+)"', text)}
        subs = {}
        for m in re.finditer(r'\[sub_resource [^\]]*id="(\w+)"\]\n((?:.+\n?)*)', text):
            k = re.search(r'^skill = ExtResource\("(\w+)"\)', m.group(2), re.M)
            if k:
                subs[m.group(1)] = paths.get(k.group(1), "").replace("res://", "")
        for node in text.split("\n[node ")[1:]:
            lm = re.search(r'^learned = .*$', node, re.M)
            for i in re.findall(r'SubResource\("(\w+)"\)', lm.group(0)) if lm else []:
                f = subs.get(i, "")
                if f and os.path.exists(os.path.join(ROOT, f)) and trait_tagged(read(f)):
                    problems.append("%s: %s is a trait but listed as learned: a unit's trait is innate (python3 Util/unit.py trait <unit> %s)" % (p, f, os.path.basename(f)[:-5]))


def check_equipment(problems):
    """Equipment (the tag: Armor) is what an item lends as part of what it does (docs/plans/w3-lent.md, ?196): never a hotbar skill.
    It is an always-on passive (no toggle, hybrid or pillar), on no tree, no role's options and no unit's learned list, so
    nobody learns it. Taking no slot is the item's link, not the skill's (docs/plans/w6-link.md): item.py check (run below)
    fails any item lending an equipment skill optional (lends are free unless optional, ?214); Tests/lent_test.gd holds the bar."""
    equip = []
    for p in sorted(files("Skills", ".tres")):
        res = next(x for x in sections(read(p)) if x["kind"] == "resource")["props"]
        if '&"equipment"' not in res.get("tags", ""):
            continue
        equip.append(p)
        if res.get("passive") != "true" or any(res.get(k) == "true" for k in ("toggle", "hybrid")) or '&"pillar"' in res.get("tags", ""):
            problems.append("%s: tagged equipment but not an always-on passive (an item lends it: nothing to cast, switch or disable)" % p)
    for p in sorted(files("Trees", ".tres")) + sorted(files("Roles", ".tres")):
        text = read(p)
        for f in equip:
            if 'path="res://%s"' % f in text:
                problems.append("%s: lists %s, which is equipment: an item lends it, no tree or class offers it (an item lends it free)" % (p, f))
    for p in sorted(files("Scenes", ".tscn")):
        text = read(p)
        for f in equip:
            if 'path="res://%s"' % f in text:
                problems.append("%s: holds %s, which is equipment: an item lends it, a unit never learns it" % (p, f))


def check_flags(problems):
    n = len(re.findall(r"^@export var ", read("Scripts/Skill.gd"), re.M))
    if n > FLAG_CEILING:
        problems.append("Scripts/Skill.gd: %d fields, over the creep alarm at %d - a new field is fine when it removes duplication or "
                        "enables a shared system (CLAUDE.md); confirm it with `python3 Util/skill.py ceiling \"<field: why>\"`, "
                        "which raises FLAG_CEILING with that note, and list the field as a question for the user" % (n, FLAG_CEILING))


def check_declared(problems):
    """A skill .tres sets only fields Scripts/Skill.gd declares (a stray one, like the intensity `new` once wrote on Juggle,
    is a typo or a removed field: the loader drops it)."""
    decl = set(re.findall(r"^@export(?:_\w+(?:\([^)]*\))?)? var (\w+)", read("Scripts/Skill.gd"), re.M))
    for p in sorted(files("Skills", ".tres")):
        for s in sections(read(p)):
            if s["kind"] == "resource":
                for k in s["props"]:
                    if k not in decl and k != "script" and not k.startswith("metadata/"):  # metadata: Content.gid() / mark_keyed(), the editor's own (item.py too)
                        problems.append("%s: sets %s, which Scripts/Skill.gd does not declare" % (p, k))


def raise_ceiling(note):
    """Raise FLAG_CEILING to the current field count, noting why (the creep alarm: the user confirms it later)."""
    n = len(re.findall(r"^@export var ", read("Scripts/Skill.gd"), re.M))
    p = os.path.join(ROOT, "Util/skill.py")
    t = open(p).read()
    m = re.search(r"^FLAG_CEILING = (\d+)  # \(", t, re.M)
    if not m:
        print("FLAG_CEILING line not found"); return 1
    if n <= int(m.group(1)):
        print("%d fields, ceiling %d: nothing to raise" % (n, int(m.group(1)))); return 0
    entry = "+%d %s: %s; " % (n - int(m.group(1)), datetime.date.today().isoformat(), note.replace(")", "]"))
    t = t[:m.start()] + "FLAG_CEILING = %d  # (%s" % (n, entry) + t[m.end():]
    open(p, "w").write(t)
    print("FLAG_CEILING %d -> %d; list the new field as a question in todo.md for the user" % (int(m.group(1)), n))
    return 0


def _gd_dict(path, name, key_re=r'&"([^"]+)"', val_re=r'(&"\w+"|[-\d.]+)'):
    """The `name`-keyed dictionary literal (one `&"key": value` pair per match) in a Scripts/*.gd file, as a dict."""
    t = read(path)
    m = re.search(r"(?:const %s :=|&\"%s\":) \{(.*?)\}" % (name, name), t, re.S) or die("%s: no %s" % (path, name))
    out = {}
    for k, v in re.findall(key_re + r":\s*" + val_re, m.group(1)):
        out[k] = v[2:-1] if v.startswith("&") else (v if v == "[" else float(v))
    return out


# The one table of difficulty words (Scripts/Difficulty.gd WORDS: word -> rung, in LADDER's order) and what Pricing makes of
# them for a cost profile (its levels by rung, plus the cost-only words): read from the .gd files, never restated here.
DIFFICULTY_WORDS = _gd_dict("Scripts/Difficulty.gd", "WORDS")
LADDER_RUNGS = list(_gd_dict("Scripts/Difficulty.gd", "LADDER", val_re=r"(\[)").keys())
MAGNITUDES = list(_gd_dict("Scripts/Difficulty.gd", "MAGNITUDE").keys())
_RUNG_WEIGHT = _gd_dict("Scripts/Pricing.gd", "levels")
_COST_WORDS = _gd_dict("Scripts/Pricing.gd", "level_words")
LEVELS = {w: _RUNG_WEIGHT[r] for w, r in {**DIFFICULTY_WORDS, **_COST_WORDS}.items() if r in _RUNG_WEIGHT}


def difficulty_word(word):
    """The ladder rung a difficulty word names (Difficulty.word()), or ""."""
    return DIFFICULTY_WORDS.get(" ".join(word.lower().replace("_", " ").split()), "")


# Cost profiles (Skill.costs), as Scripts/Pricing.gd profile() reads them: LEVELS comes from the same tables.
RANK_WORDS = {"flat": 0.0, "scaled": 1.0, "steep": 2.0}
GENERIC = ("cost", "energy", "resource")
RESERVES = ("mana", "stamina", "focus", "sweet_nothings")  # Reserves/<id>.tres
HOW = ("only", "needs", "prefers")


def profile(text):
    """A cost profile read: {ap, cost, rank, reserve, only}; dies-free: raises ValueError with what's wrong."""
    out = {"ap": 1.0, "cost": 1.0, "rank": 1.0, "reserve": "", "only": False}
    seen = False
    for raw in re.split(r",|;| and ", text.lower()):
        raw = raw.strip()
        words = raw.replace("sweet nothings", "sweet_nothings").replace("sweet nothing", "sweet_nothings").split()
        while len(words) > 1 and words[-1] in ("cost", "costs") and words[-2] in ("ap",) + GENERIC + RESERVES:
            words.pop()
        if not words or words == ["even"]:
            continue
        if len(words) == 2 and words[1] == "rank" and words[0] in RANK_WORDS:
            out["rank"] = RANK_WORDS[words[0]]
            continue
        how = next((x for x in HOW if x in words), "")
        words = [x for x in words if x not in HOW]
        if not words:
            raise ValueError('"%s": %s what?' % (raw, how))
        dim = words.pop()
        level = " ".join(words)
        if level and level not in LEVELS:
            raise ValueError('"%s": no level "%s" (%s)' % (raw, level, ", ".join(LEVELS)))
        w = LEVELS.get(level, 1.0)
        if dim in ("health", "hp", "life"):
            raise ValueError('"%s": no skill costs health yet (a mechanic first: new-mechanic)' % raw)
        if dim == "ap":
            if how:
                raise ValueError('"%s": only, needs and prefers name a resource, not AP' % raw)
            out["ap"] = w
            continue
        if dim not in GENERIC + RESERVES:
            raise ValueError('"%s": no dimension "%s" (ap, %s, or <flat|scaled|steep> rank)' % (raw, dim, ", ".join(GENERIC + RESERVES)))
        if seen:
            raise ValueError('"%s": a second resource (a skill has one cost)' % raw)
        seen = True
        if how and dim in GENERIC:
            raise ValueError('"%s": only, needs and prefers name a reserve (%s)' % (raw, ", ".join(RESERVES)))
        out["cost"] = w
        if dim in RESERVES:
            out["reserve"], out["only"] = dim, how in ("only", "needs")
    return out


def check_costs(problems):
    """Every cost profile parses, belongs to an active (or hybrid), and says "X only" exactly where it needs X."""
    for p in sorted(files("Skills", ".tres")):
        res = next((x for x in sections(read(p)) if x["kind"] == "resource"), None)
        if not res or "costs" not in res["props"]:
            continue
        text = res["props"]["costs"].strip('"')
        try:
            prof = profile(text)
        except ValueError as e:
            problems.append("%s: cost profile %s" % (p, e))
            continue
        if not text:
            problems.append('%s: costs = "" is hand-priced: drop the line (skill.py cost %s hand)' % (p, p[7:-5]))
        if res["props"].get("passive") == "true" and res["props"].get("hybrid") != "true":
            problems.append("%s: a cost profile on a passive (it costs nothing)" % p)
        needs = REF.search(res["props"].get("needs", ""))
        needs_path = ext_ids(sections(read(p))).get(needs.group(2)) if needs else None
        want = "res://Reserves/%s.tres" % prof["reserve"] if prof["only"] else None
        if needs_path != want:
            problems.append("%s: its profile says %s but its needs is %s (skill.py cost sets both)" % (
                p, '"%s only"' % prof["reserve"] if want else "no reserve only", needs_path or "none"))


def check_stubs(problems):
    for top, ext in (("Tests", ".gd"), ("Behaviours", ".gd"), ("Skills", ".tres")):
        for p in files(top, ext):
            for k, line in enumerate(read(p).split("\n")):
                m = re.search(r"STUB\((\w+\.py)\)", line)  # any tool's stub: skill.py, unit.py...
                if m:
                    problems.append("%s:%d: a stub %s wrote, still to fill in" % (p, k + 1, m.group(1)))


def check_icons(problems):
    import icon
    for sid in icon.missing_skill_icons():
        problems.append("Skills/%s.tres: no %s/%s.png (python3 Util/icon.py skill %s)" % (sid, icon.SKILL_ICONS, sid, sid))
    for f in os.listdir(os.path.join(ROOT, icon.SKILL_ICONS)):
        if f.endswith(".png") and not os.path.exists(os.path.join(ROOT, "Skills", f[:-4] + ".tres")):
            problems.append("%s/%s: an icon for no skill (renamed? move it with the skill)" % (icon.SKILL_ICONS, f))
    import item
    problems.extend(item.problems())  # every item and loot table: icons, tags, rarity, qualities, lent skills (item.py check)


def check_difficulty_words(problems):  # every difficulty a skill imposes or an item sets (difficulty, picks, prised) is a word on the ladder (Difficulty.WORDS)
    for top in ("Skills", "Items"):
        for p in files(top, ".tres"):
            for m in re.finditer(r'^(difficulty|picks|prised) = &"([^"]*)"', read(p), re.M):
                if m.group(2) and not difficulty_word(m.group(2)):
                    problems.append('%s: %s "%s" is no difficulty word (Scripts/Difficulty.gd WORDS: %s)' % (p, m.group(1), m.group(2), ", ".join(LADDER_RUNGS)))


def terms(*args):  # Util/terms.gd headless. A stale or missing class cache (a fresh worktree) makes it fail to parse and print nothing a check reads (a silent ok, or a half-read run), so one --import settles it and it runs again.
    cmd = ["godot", "--headless", "--path", ROOT, "-s", "Util/terms.gd", "--"] + list(args)
    r = subprocess.run(cmd, capture_output=True, text=True)
    if "Parse Error" in r.stdout + r.stderr:
        subprocess.run(["godot", "--headless", "--path", ROOT, "--import"], capture_output=True)
        r = subprocess.run(cmd, capture_output=True, text=True)
    return r


def check_knobs(problems):  # balance knobs (Skill.scaling, the β and d tags) against what each skill scales by (SkillTerms.knob_problems()), read headless
    r = terms("knobs-check")
    problems.extend(l for l in r.stdout.split("\n") if l.startswith("Skills/"))


KNOB_TAGS = {"beta": ("beta_up", "beta_down"), "cohen": ("cohen_up", "cohen_down")}
KNOB_WORDS = ("impact", "range", "modified")


def knob(a):
    """Set or clear skill a.id's balance knobs: Skill.scaling coefficients, and the beta / cohen tags (+ or -). Only the
    resource section is touched; `check` (knobs-check) holds them to what the skill scales by."""
    p = "Skills/%s.tres" % a.id
    os.path.exists(os.path.join(ROOT, p)) or die("no %s" % p)
    text = read(p)
    at = re.search(r"^\[resource\]$", text, re.M) or die("%s: no [resource]" % p)
    head, body = text[:at.end()], text[at.end():]
    have = dict((k, float(v)) for k, v in re.findall(r'&"(\w+)": ([\d.]+)', next(iter(re.findall(r"^scaling = (.*)$", body, re.M)), "")))
    tags_line = re.search(r"^tags = Array\[StringName\]\(\[(.*)\]\)$", body, re.M) or die("%s: no tags line" % p)
    tags = re.findall(r'&"(\w+)"', tags_line.group(1))
    if a.clear:
        have = {}
        tags = [x for x in tags if x not in sum(KNOB_TAGS.values(), ())]
    for w in KNOB_WORDS:
        v = getattr(a, w)
        if v is None:
            continue
        v >= 0 or die("--%s: a coefficient is 0 or more" % w)
        if v == 1.0:
            have.pop(w, None)  # 1 is the default
        else:
            have[w] = v
    for k, (up, down) in KNOB_TAGS.items():
        s = getattr(a, k)
        if s is None:
            continue
        s in ("+", "-", "off") or die("--%s: + - or off" % k)
        tags = [x for x in tags if x not in (up, down)] + ([up] if s == "+" else [down] if s == "-" else [])
    body = re.sub(r"^scaling = .*\n", "", body, flags=re.M)
    body = body.replace(tags_line.group(0), "tags = Array[StringName]([%s])" % ", ".join('&"%s"' % x for x in tags))
    if have:
        line = "scaling = Dictionary[StringName, float]({%s})\n" % ", ".join('&"%s": %s' % (w, literal("scaling", str(have[w]))) for w in KNOB_WORDS if w in have)
        body = body.rstrip("\n") + "\n" + line
    write(p, head + body, a.dry_run)
    if not a.dry_run:
        report("terms", a.id)
    return 0


def check_density(problems):  # Density's one rule (SkillTerms.density_why()) against each skill's no_density, read headless as the game does
    r = terms("density-check")
    problems.extend(l for l in r.stdout.split("\n") if l.startswith("Skills/"))


def check_gists(problems):  # each skill's gist (Gist.of()), read headless: a digit or nothing is a problem; coverage and weak ones are information
    r = terms("gist-check")
    problems.extend(l for l in r.stdout.split("\n") if l.startswith("Skills/"))
    for l in r.stdout.split("\n"):
        if l.startswith("lint: ") or l.startswith("gist: "):
            print(l)


def set_gist(a):
    """Fix a skill's gist by hand (Skill.gist), where its data can't say it: one line, no digits (the numbers are the minutiae).
    No text: print the computed one. --clear: back to computed."""
    p = os.path.join(ROOT, "Skills", a.id + ".tres")
    os.path.exists(p) or die("no Skills/%s.tres" % a.id)
    if not a.text and not a.clear:
        return report("gist", a.id)
    text = "" if a.clear else a.text.strip()
    if re.search(r"\d", text) or "\n" in text or '"' in text:
        die("a gist is one line without digits or double quotes: %r" % text)
    t = open(p).read()
    head, sep, body = t.partition("\n[resource]\n")
    sep or die("Skills/%s.tres: no [resource] section" % a.id)
    body = re.sub(r'^gist = ".*"\n', "", body, flags=re.M)
    if text:
        body = re.sub(r'^(name = ".*"\n)', lambda m: m.group(1) + 'gist = "%s"\n' % text, body, count=1, flags=re.M)
    open(p, "w").write(head + sep + body)
    print("%s: gist %s" % (a.id, repr(text) if text else "computed"))
    return 0


def check(_args=None):
    problems = []
    for f in (check_refs, check_names, check_name_shape, check_reachable, check_tags, check_uids, check_behaviours, check_check_tags, check_traits, check_equipment, check_flags, check_declared, check_costs, check_stubs, check_icons, check_density, check_knobs, check_difficulty_words, check_gists):
        f(problems)
    problems.extend(composition_problems())  # SkillRoot.includes: the trees a tree is composed of (role.py check too)
    for p in problems:
        print(p)
    if known_stale():
        print("lint: %s is stale (a tag was added or dropped); refresh it before an export: python3 Util/skill.py known-tags" % KNOWN_FILE)
    print("skill.py check: %s" % ("%d problem%s" % (len(problems), "" if len(problems) == 1 else "s") if problems else "ok"))
    return 1 if problems else 0


# --- new

def tier_section(i, spec, ext):
    m = re.fullmatch(r"(\d+):(.*)", spec) or die('--tier "%s": want RANK:PARTS, e.g. 1:1d4+strength or 3:2+1d6' % spec)
    lines = ['[sub_resource type="Resource" id="Tier_%d"]' % i, 'script = ExtResource("%s")' % ext, "rank = " + m.group(1)]
    for part in filter(None, m.group(2).split("+")):
        d = re.fullmatch(r"(\d+)d(\d+)", part)
        if d:
            lines.append("dice = Vector2i(%s, %s)" % d.groups())
        elif part.isdigit():
            lines.append("power = " + part)
        elif part == "direct":
            lines.append("direct = true")
        else:
            lines.append('stat = &"%s"' % part)
    return "\n".join(lines)


# The user's damage intensities (words on Difficulty's ladder) -> (the Difficulty.MAGNITUDE word each reads as, the dice a
# new skill's rank I tier rolls). The magnitude is Difficulty.magnitude(): the rung's place less one.
INTENSITY = {w: (MAGNITUDES[max(LADDER_RUNGS.index(difficulty_word(w)) - 1, 0)], dice) for w, dice in
             {"low": "1d4", "moderate_low": "1d6", "moderate": "1d10", "high": "2d6", "extreme": "2d12"}.items()}
REQUIRES = ("hp_below", "hp_above", "energy_above", "energy_below", "target_hp_below", "target_hp_above", "ally_within", "concealed", "ambush")


def terms_props(a, ext, subs, props):
    """The skill's terms (Scripts/SkillTerms.gd): intensity, impact, penalty, requirement, and priced unless
    hand-priced. Written so the cost calculator prices it and modifiers find it eligible."""
    if a.intensity:
        a.intensity in INTENSITY or die("--intensity: one of %s" % ", ".join(INTENSITY))
        word, dice = INTENSITY[a.intensity]
        if a.tier:  # a hand-set tier may not read as that intensity: name it
            props.append('intensity = &"%s"' % word)
        else:  # its rank I tier from the intensity (+ its stat mod if --stat): SkillTerms derives the same word from it, so the field stays unset
            a.tier = ["1:%s%s" % (dice, "+" + a.stat if a.stat else "")]
    if a.impact:
        a.impact in ("tame", "impactful") or die("--impact: tame or impactful")
        props.append('impact = &"%s"' % a.impact)
    if a.penalty:
        a.penalty in ("minor", "major", "severe") or die("--penalty: minor, major or severe")
        props.append('penalty = &"%s"' % a.penalty)
    if a.requires:
        kv = dict(x.partition("=")[::2] for x in a.requires.split())
        kv.get("test") in REQUIRES or die('--requires "test=<%s> share=0.2 hit=2 damage=0 edge=1 per_rank=false"' % "|".join(REQUIRES))
        ext.append('[ext_resource type="Script" path="res://Scripts/Requirement.gd" id="5_requirement"]')
        lines = ['[sub_resource type="Resource" id="Requirement_1"]', 'script = ExtResource("5_requirement")', 'test = &"%s"' % kv.pop("test")]
        for k, v in kv.items():
            k in ("share", "hit", "damage", "edge", "per_rank") or die("--requires: no field %s" % k)
            lines.append("%s = %s" % (k, literal(k, v) if k != "share" else (v if "." in v else v + ".0")))
        subs.append("\n".join(lines))
        props.append('requires = SubResource("Requirement_1")')
    if a.check:
        ext.append('[ext_resource type="Script" path="res://Scripts/SkillCheck.gd" id="%s"]' % CHECK_EXT)
        subs.append(check_section(dict(x.partition("=")[::2] for x in a.check.split())))
        props.append('check = SubResource("SkillCheck_1")')
    if not a.passive and not a.hand_priced:  # its AP and cost from the cost calculator (Scripts/Pricing.gd), by its profile
        text = a.cost or "even"
        try:
            prof = profile(text)
        except ValueError as e:
            die("--cost %s" % e)
        props.append('costs = "%s"' % text)
        if prof["only"]:
            ext.append('[ext_resource type="Resource" path="res://Reserves/%s.tres" id="7_needs"]' % prof["reserve"])
            props.append('needs = ExtResource("7_needs")')


CHECK_EXT = "6_skill_check"
CHECK_FIELDS = {"stat": "name", "against": "name", "save": "bool", "ranked": "bool", "edge": "int", "range_penalty": "int",
                "tags": "names", "suspicion": "bool"}  # Scripts/SkillCheck.gd


def check_section(kv, ext=CHECK_EXT):  # a skill's declared check (Skill.check): --check "against=wisdom save=true ranked=true"
    lines = ['[sub_resource type="Resource" id="SkillCheck_1"]', 'script = ExtResource("%s")' % ext]
    for k, v in kv.items():
        kind = CHECK_FIELDS.get(k) or die("--check: no field %s (%s)" % (k, ", ".join(CHECK_FIELDS)))
        lines.append("%s = %s" % (k, '&"%s"' % v if kind == "name" else (names(v) if kind == "names" else v)))
    return "\n".join(lines)


def skill_tres(a):
    ext = ['[ext_resource type="Script" path="res://Scripts/Skill.gd" id="1_skill"]']
    subs, props = [], ['script = ExtResource("1_skill")', 'name = "%s"' % a.title]
    if not a.human:
        props.append("ai = true")  # an AI's design: shown "Name ??" until a human reviews it (CLAUDE.md)
    if a.glyph:
        props.append('glyph = "%s"' % a.glyph)
    if a.passive:
        props.append("passive = true")
    if a.tags:
        props.append("tags = Array[StringName]([%s])" % ", ".join('&"%s"' % t for t in a.tags.split(",")))
    if a.effect:
        ext.append('[ext_resource type="Script" path="res://Scripts/Effect.gd" id="2_effect"]')
        subs += [effect_section(i + 1, e, "2_effect") for i, e in enumerate(a.effect)]
        props.append('effects = Array[ExtResource("2_effect")]([%s])' % ", ".join('SubResource("Effect_%d")' % (i + 1) for i in range(len(a.effect))))
    terms_props(a, ext, subs, props)
    for key in ("ap", "cost", "radius", "radius_per_rank"):
        v = getattr(a, key)
        if key in ("ap", "cost") and not a.hand_priced:
            continue  # --cost is the profile, unless hand-priced
        if v is not None:
            props.append("%s = %s" % (key, literal(key, v)))
    if a.tier:
        ext.append('[ext_resource type="Script" path="res://Scripts/Tier.gd" id="3_tier"]')
        subs += [tier_section(i + 1, t, "3_tier") for i, t in enumerate(a.tier)]
        props.append('tiers = Array[ExtResource("3_tier")]([%s])' % ", ".join('SubResource("Tier_%d")' % (i + 1) for i in range(len(a.tier))))
    if a.behaviour:
        ext.append('[ext_resource type="Script" path="res://Scripts/Behaviour.gd" id="4_behaviour"]')
        for b in a.behaviour:
            ext.append('[ext_resource type="Script" path="res://Behaviours/%s.gd" id="b_%s"]' % (b, b))
            subs.append('[sub_resource type="Resource" id="Behaviour_%s"]\nscript = ExtResource("b_%s")' % (b, b))
        props.append('behaviours = Array[ExtResource("4_behaviour")]([%s])' % ", ".join('SubResource("Behaviour_%s")' % b for b in a.behaviour))
    for kv in a.set:
        k, _, v = kv.partition("=")
        props.append("%s = %s" % (k, literal(k, v)))
    head = '[gd_resource type="Resource" script_class="Skill" format=3]'
    return "\n\n".join([head, "\n".join(ext)] + subs + ["[resource]\n" + "\n".join(props)]) + "\n"


BEHAVIOUR_STUB = '''extends Behaviour

# %(title)s: what it does, in a line or two. %(stub)s


# An active skill's: runs as it lands. A passive's works through Behaviour's hooks instead (lets_word,
# hurt, healing, affinity, command_mod, ordered: Scripts/Behaviour.gd) - replace this with those it needs, or add a hook there.
func apply(c: Cast) -> void:
	pass  # %(stub)s: c.battle, c.caster, c.target, c.rank; c.put(effect, turns) puts one on the target


func describe(rank: int) -> String:
	return "%(stub)s %(title)s at rank %%d" %% rank  # Glossary markup, one line: what apply() does
'''

TEST_STUB = '''extends Test

# %(title)s (Skills/%(id)s.tres). %(stub)s: what it does, and what these tests pin down.

var %(id)s: Skill = load("res://Skills/%(id)s.tres")


func test_%(id)s() -> void:
	v(1).learned.append(slot(%(id)s, 2))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	ok(%(id)s.describe(2) != "", "%(stub)s: it says what it does: %%s" %% %(id)s.describe(2))
'''


def put_on_tree(a, sid):
    p = next((x for x in ("Trees/%s.tres" % a.tree, "Roles/%s.tres" % a.tree) if os.path.exists(os.path.join(ROOT, x))), None)
    p or die("--tree %s: no Trees/%s.tres or Roles/%s.tres" % (a.tree, a.tree, a.tree))
    text = read(p)
    secs = sections(text)
    path = "res://Skills/%s.tres" % sid
    if ext_id_for(secs, path):
        die("%s already has %s" % (p, path))
    branch = ext_id_for(secs, "res://Scripts/Branch.gd") or die("%s: no Branch.gd ext_resource" % p)
    sk = free_id(secs, "s_" + sid)
    bid = free_id(secs, "Branch_" + sid)
    roots = [s for s in secs if s["kind"] in ("sub_resource", "resource") and "branches" in s["props"]]
    if a.after:
        aid = ext_id_for(secs, "res://Skills/%s.tres" % a.after) or die("%s: --after %s isn't on it" % (p, a.after))
        anchor = next((b for b, s in skill_refs(secs).items() if s == aid), None) or die("%s: no branch for %s" % (p, a.after))
        root = next((r for r in roots if 'SubResource("%s")' % anchor in r["props"]["branches"]), None) or die("%s: %s is on no root" % (p, a.after))
    else:
        root = next((r for r in roots if a.root in (None, r["props"].get("name", "").strip('"'))), None) or die("%s: no root %s" % (p, a.root))
        anchor = (items(root["props"]["branches"]) or [None])[-1]  # None: a new tree's first skill (role.py --tree)
    lines = ['[sub_resource type="Resource" id="%s"]' % bid, 'script = ExtResource("%s")' % branch, 'skill = ExtResource("%s")' % sk]
    if a.prereq:
        skill_ext = ext_id_for(secs, "res://Scripts/Skill.gd")
        if not skill_ext:  # a new tree (role.py) declares no Skill.gd yet: declare it
            skill_ext = free_id(secs, "skill")
            text = add_ext(text, '[ext_resource type="Script" path="res://Scripts/Skill.gd" id="%s"]' % skill_ext)
        pre = [ext_id_for(secs, "res://Skills/%s.tres" % x) or die("%s: --prereq %s isn't on it" % (p, x)) for x in a.prereq.split(",")]
        lines.append('after = Array[ExtResource("%s")]([%s])' % (skill_ext, ", ".join('ExtResource("%s")' % x for x in pre)))
    if a.branch_tier:
        lines.append("tier = %d" % a.branch_tier)
    if a.needs:
        lines.append("needs = %d" % a.needs)
    if anchor is None:  # the first branch: before the [resource] (or the root's own section), alone in its list
        at = re.search(r"^\[resource\]$", text, re.M) if root["kind"] == "resource" else \
            re.search(r'^\[sub_resource type="Resource" id="%s"\]$' % re.escape(root["attrs"]["id"]), text, re.M)
        text = text[:at.start()] + "\n".join(lines) + "\n\n" + text[at.start():]
        text, n = re.subn(r"^(branches = Array\[[^\]]*\]\(\[)\]\)", lambda mm: mm.group(1) + 'SubResource("%s")])' % bid, text, count=1, flags=re.M)
        n == 1 or die("%s: no empty branches list to start" % p)
        return p, add_ext(text, '[ext_resource type="Resource" path="%s" id="%s"]' % (path, sk))
    # the new Branch section goes right after the anchor's section
    m = re.search(r'^\[sub_resource type="Resource" id="%s"\]$' % re.escape(anchor), text, re.M) or die("no section %s" % anchor)
    nxt = re.compile(r"^\[", re.M).search(text, m.end())
    cut = nxt.start() if nxt else len(text)
    text = text[:cut].rstrip("\n") + "\n\n" + "\n".join(lines) + "\n\n" + text[cut:]
    old = 'SubResource("%s")' % anchor
    text, n = re.subn(r"^(branches = .*?)%s" % re.escape(old), lambda mm: mm.group(1) + old + ', SubResource("%s")' % bid,
                      text, count=0, flags=re.M)
    n == 1 or die("%s: %s is in %d branches lists, want 1" % (p, anchor, n))
    return p, add_ext(text, '[ext_resource type="Resource" path="%s" id="%s"]' % (path, sk))


def put_in_options(role, sid):
    p = "Roles/%s.tres" % role
    text = read(p)
    secs = sections(text)
    skill_ext = ext_id_for(secs, "res://Scripts/Skill.gd")
    if not skill_ext:  # a class that has offered no skill outright yet (the Cleric, the Druid): its type comes with the first
        skill_ext = free_id(secs, "skill_script")
        text = add_ext(text, '[ext_resource type="Script" path="res://Scripts/Skill.gd" id="%s"]' % skill_ext)
    oid = free_id(secs, "opt_" + sid)
    item = 'ExtResource("%s")' % oid
    if re.search(r"^options = ", text, re.M):
        text = re.sub(r"^(options = .*)\]\)$", lambda m: m.group(1) + ", " + item + "])", text, count=1, flags=re.M)
    else:
        text = re.sub(r"^(\[resource\]\n(?:.+\n)*?)(roots = )", lambda m: m.group(1) + 'options = Array[ExtResource("%s")]([%s])\n' % (skill_ext, item) + m.group(2),
                      text, count=1, flags=re.M)
        if "options = " not in text:  # a class with no roots of its own (the Warlock): at the end of its resource
            text = text.rstrip("\n") + '\noptions = Array[ExtResource("%s")]([%s])\n' % (skill_ext, item)
    return p, add_ext(text, '[ext_resource type="Resource" path="res://Skills/%s.tres" id="%s"]' % (sid, oid))


def wire(a):
    """Puts an existing skill where it is learned: --role R (Role.options) and/or --tree T (--after S, or --root). Text-anchored, as `new` does:
    only the lines a skill adds change, so the Skillforge (editor and game) never rewrites a shared Roles/Trees file with a resource saver."""
    sid = a.id
    exists("Skills/%s.tres" % sid) or die("Skills/%s.tres: no such skill" % sid)
    a.tree or a.role or die("give --role and/or --tree (with --after or --root)")
    path = "res://Skills/%s.tres" % sid
    out = []
    if a.tree:
        p = next((x for x in ("Trees/%s.tres" % a.tree, "Roles/%s.tres" % a.tree) if exists(x)), None)
        p or die("--tree %s: no Trees/%s.tres or Roles/%s.tres" % (a.tree, a.tree, a.tree))
        if ext_id_for(sections(read(p)), path):
            print("%s already has %s" % (p, sid))
        else:
            out.append(put_on_tree(a, sid))
    for r in filter(None, (a.role or "").split(",")):
        r = r.strip()
        exists("Roles/%s.tres" % r) or die("--role %s: no Roles/%s.tres" % (r, r))
        if ext_id_for(sections(read("Roles/%s.tres" % r)), path):
            print("Roles/%s.tres already has %s" % (r, sid))
        else:
            out.append(put_in_options(r, sid))
    for p, text in out:
        write(p, text, a.dry_run)
    return 0


def new(a):
    sid = a.id
    re.fullmatch(r"[a-z][a-z0-9_]*", sid) or die("the id is a file name: lower_snake (kick, second_wind)")
    if a.ap and not a.passive and not a.hand_priced:
        die("--ap sets a hand price: add --hand-priced (and say why), or give a --cost profile (\"high mana, low ap\")")
    if a.hand_priced and a.cost and not re.fullmatch(r"\d+", a.cost):
        die("--hand-priced takes --cost as a number (Energy); a profile is for skills the calculator prices")
    a.title = a.title or sid.replace("_", " ").title()
    if os.path.exists(os.path.join(ROOT, "Skills/%s.tres" % sid)):
        die("Skills/%s.tres exists" % sid)
    clash = [i for i, n in skill_names().items() if n.lower() == a.title.removesuffix("??").strip().lower()]
    clash and die('--title "%s": Skills/%s.tres already has that shown name - a skill name is unique (pick another)' % (a.title, clash[0]))
    if a.trait:  # declared here, never inferred: always on, no slot (Unit.equipped())
        a.passive = True
        a.tags = ",".join(filter(None, [a.tags, "trait"])) if "trait" not in (a.tags or "").split(",") else a.tags
        any(re.match(r"(toggle|hybrid)=true", x) for x in a.set) and die("--trait: a trait is a plain always-on passive (no toggle or hybrid)")
    a.tree or a.role or a.trait or a.lent or die("give --tree (and --after or --root) and/or --role, or nobody can learn it (a --trait may go to a unit instead: python3 Util/unit.py trait <unit> <id>) - or --lent, for a skill only an item lends (Item.skills)")
    out = [("Skills/%s.tres" % sid, skill_tres(a))]
    own_rule = a.test  # a test file only for a behaviour of its own (a new Behaviours/*.gd), or when asked: data-only skills ride the sweep (CLAUDE.md)
    for b in a.behaviour:
        if not os.path.exists(os.path.join(ROOT, "Behaviours/%s.gd" % b)):
            out.append(("Behaviours/%s.gd" % b, BEHAVIOUR_STUB % {"title": a.title, "stub": STUB}))
            own_rule = True
    if own_rule and not os.path.exists(os.path.join(ROOT, "Tests/%s_test.gd" % sid)):
        out.append(("Tests/%s_test.gd" % sid, TEST_STUB % {"title": a.title, "id": sid, "stub": STUB}))
    if a.tree:
        out.append(put_on_tree(a, sid))
    for r in filter(None, (a.role or "").split(",")):  # several classes offer it outright: --role fighter,druid
        out.append(put_in_options(r.strip(), sid))
    os.makedirs(os.path.join(ROOT, "Behaviours"), exist_ok=True)
    for p, text in out:
        write(p, text, a.dry_run)
    if not a.dry_run:
        import icon
        icon.skill_icon(sid, a.glyph)  # a placeholder of its mark: replace the PNG with art any time
    if a.dry_run:
        return 0
    if not a.no_import:
        print("importing (writes the .gd.uid files)...")
        subprocess.run(["godot", "--headless", "--path", ROOT, "--import"], capture_output=True)
    report("terms", sid)  # its channels, price and the modifiers it fits: none listed means too concrete
    print("\nnext: fill in the stubs, then `python3 Util/skill.py check` and the tests (CLAUDE.md)")
    own_rule or print("no test file: Tests/sweep_test.gd casts it; a rule of its own is tested where that rule lives")
    write_known()
    return check()


def set_cost(sid, text, ap=None, points=None, dry=False):
    """Set skill sid's cost profile (or text "hand": a hand price, ap and points): the costs line, its needs
    to match "X only", and no hand ap/cost lines beside a profile."""
    p = "Skills/%s.tres" % sid
    os.path.exists(os.path.join(ROOT, p)) or die("no %s" % p)
    whole = read(p)
    at = re.search(r"^\[resource\]$", whole, re.M) or die("%s: no [resource]" % p)
    head, body = whole[:at.end()], whole[at.end():]
    secs = sections(whole)
    res = next(x for x in secs if x["kind"] == "resource")
    res["props"].get("passive") != "true" or res["props"].get("hybrid") == "true" or die("%s is a passive: it costs nothing" % sid)
    body = re.sub(r"^(costs|priced|cost_per_rank|ap|cost) = .*\n", "", body, flags=re.M)
    if text == "hand":
        ap is not None and points is not None or die("hand: give --ap and --points")
        body = body.rstrip("\n") + "\nap = %s\ncost = %d\n" % (literal("ap", str(ap)), int(points))
    else:
        try:
            prof = profile(text)
        except ValueError as e:
            die("cost profile %s" % e)
        had = REF.search(res["props"].get("needs", ""))
        had_path = ext_ids(secs).get(had.group(2)) if had else None
        want = "res://Reserves/%s.tres" % prof["reserve"] if prof["only"] else None
        if had_path and had_path != want:
            die('%s needs %s: say "%s only" in the profile, or remove its needs line first' % (sid, had_path, os.path.basename(had_path)[:-5].replace("_", " ")))
        if want and not had_path:
            rid = ext_id_for(secs, want) or free_id(secs, "needs")
            if not ext_id_for(secs, want):
                head = add_ext(head, '[ext_resource type="Resource" path="%s" id="%s"]' % (want, rid))
            body = body.rstrip("\n") + '\nneeds = ExtResource("%s")\n' % rid
        body = body.rstrip("\n") + '\ncosts = "%s"\n' % text
    write(p, head + body, dry)


def set_trait(a):
    """Add (or with --off, take off) the trait tag on skill a.id: the one declaration of what always works with no slot."""
    p = "Skills/%s.tres" % a.id
    os.path.exists(os.path.join(ROOT, p)) or die("no %s" % p)
    text = read(p)
    res = next(x for x in sections(text) if x["kind"] == "resource")["props"]
    m = re.search(r"^tags = Array\[StringName\]\(\[(.*)\]\)$", text, re.M) or die("%s: no tags line to edit" % p)
    tags = re.findall(r'&"(\w+)"', m.group(1))
    if a.off:
        tags = [t for t in tags if t != "trait"]
    else:
        res.get("passive") == "true" or die("%s is not a passive: a trait is always on, with nothing to cast" % a.id)
        any(res.get(k) == "true" for k in ("toggle", "hybrid")) and die("%s is a toggle or hybrid: a trait can't be switched or used" % a.id)
        tags = tags if "trait" in tags else tags + ["trait"]
    write(p, text[:m.start()] + "tags = Array[StringName]([%s])" % ", ".join('&"%s"' % t for t in tags) + text[m.end():], a.dry_run)
    print("%s: %s" % (a.id, "no longer a trait: slotted again" if a.off else "a trait: always on, no hotbar slot (give it to a unit: python3 Util/unit.py trait <unit> %s)" % a.id))
    return 0 if a.dry_run else check()


def set_tags(sid, changes, dry=False):
    """Add (+tag, or a bare tag) and take off (-tag) tags on skill `sid`: the one place a skill's tags line is edited, then `check` (an unknown tag, a trait that isn't a passive...)."""
    p = "Skills/%s.tres" % sid
    os.path.exists(os.path.join(ROOT, p)) or die("no %s" % p)
    changes or die("tag %s: nothing to do: give +tag to add or -tag to take off" % sid)
    text = read(p)
    m = re.search(r"^tags = Array\[StringName\]\(\[(.*)\]\)$", text, re.M) or die("%s: no tags line to edit" % p)
    tags = re.findall(r'&"(\w+)"', m.group(1))
    was = list(tags)
    for c in changes:
        t = c.lstrip("+-")
        re.fullmatch(r"[a-z][a-z0-9_]*", t) or die('tag "%s": a tag is lower-case words joined by _' % c)
        if c.startswith("-"):
            t in tags or die("%s has no tag %s (it has: %s)" % (sid, t, ", ".join(tags)))
            tags = [x for x in tags if x != t]
        elif t not in tags:
            tags.append(t)
    write(p, text[:m.start()] + "tags = Array[StringName]([%s])" % ", ".join('&"%s"' % t for t in tags) + text[m.end():], dry)
    print("%s: tags %s -> %s" % (sid, ", ".join(was) or "none", ", ".join(tags) or "none"))
    dry or write_known()
    return 0 if dry else check()


def cost(a):
    set_cost(a.id, a.profile, a.ap, a.points, a.dry_run)
    if not a.dry_run:
        report("terms", a.id)
    return 0


def migrate(a):
    """Hand prices a profile reproduces exactly at every rank (Util/terms.gd infer) -> that profile."""
    r = terms("infer")
    kept = []
    for line in r.stdout.split("\n"):
        if "\t" not in line:
            continue
        sid, text = line.split("\t")
        if text == "-":
            kept.append(sid)
        else:
            set_cost(sid, text, dry=a.dry_run)
    print("kept hand-priced (no profile reproduces them at every rank): %s" % ", ".join(kept))
    return 0


def report(mode, *args):  # Util/terms.gd, headless: reads the skills as the game does
    r = terms(mode, *args)
    out = [l for l in r.stdout.split("\n") if l.strip() and not l.startswith("Godot Engine")]
    print("\n".join(out))
    return 0


def fold(a):
    """A one-skill Skill.gd field folds into a behaviour (cast review Stage B, docs/plans/w82-cast-b.md): Skills/<id>.tres gains
    Behaviours/<behaviour>.gd on its behaviours (--set k=v: the behaviour's @export values, as Godot text; a res://X.tres value
    becomes an ext_resource), the fields named by --drop go, and an ext_resource nothing references any more goes with them.
    --replace old: a behaviour family folding into a component (docs/plans/w84-cast-b4.md): Behaviours/<old>.gd's place on the
    skill goes to the component, with the --set exports. Data only; then check."""
    path = os.path.join(ROOT, "Skills/%s.tres" % a.id)
    os.path.exists(path) or die("no Skills/%s.tres" % a.id)
    os.path.exists(os.path.join(ROOT, "Behaviours/%s.gd" % a.behaviour)) or die("no Behaviours/%s.gd: write the behaviour first" % a.behaviour)
    lines = read("Skills/%s.tres" % a.id).split("\n")
    sets = []
    for kv in a.set:  # k=res://X.tres: an ext_resource for it, the value ExtResource(its id)
        k, _, v = kv.partition("=")
        if v.startswith("res://") and v.endswith(".tres"):
            rid = "r_%s" % os.path.basename(v)[:-5]
            if not any('id="%s"' % rid in l for l in lines):
                ext = [i for i, l in enumerate(lines) if l.startswith("[ext_resource")]
                lines.insert(ext[-1] + 1, '[ext_resource type="Resource" path="%s" id="%s"]' % (v, rid))
            kv = '%s = ExtResource("%s")' % (k, rid)
        elif " = " not in kv:
            kv = "%s = %s" % (k, v)
        sets.append(kv)
    if a.replace:  # a behaviour folds into a component: the old one's sub_resource and script become the new one's, its exports go
        old, sid = a.replace, "b_%s" % a.behaviour
        text = "\n".join(lines)
        ('Behaviours/%s.gd"' % old) in text or die("Skills/%s.tres has no %s" % (a.id, old))
        text = re.sub(r'path="res://Behaviours/%s\.gd" id="[^"]+"' % re.escape(old), 'path="res://Behaviours/%s.gd" id="%s"' % (a.behaviour, sid), text)
        text = re.sub(r'\[sub_resource type="Resource" id="Behaviour_%s"\]\nscript = ExtResource\("[^"]+"\)\n(?:[^\n\[]+\n)*' % re.escape(old),
                      '[sub_resource type="Resource" id="Behaviour_%s"]\nscript = ExtResource("%s")\n%s' % (a.behaviour, sid, "".join(l + "\n" for l in sets)), text)
        text = text.replace('SubResource("Behaviour_%s")' % old, 'SubResource("Behaviour_%s")' % a.behaviour)
        if not text.endswith("\n"):
            text += "\n"
        if a.dry_run:
            print(text)
            return 0
        open(path, "w").write(text)
        print("Skills/%s.tres: %s -> %s" % (a.id, old, a.behaviour))
        return check(a)
    for f in a.drop:
        hit = [i for i, l in enumerate(lines) if re.match(r"^%s = " % re.escape(f), l)]
        hit or die("Skills/%s.tres sets no %s" % (a.id, f))
        del lines[hit[0]]
    text = "\n".join(lines)
    base = re.search(r'path="res://Scripts/Behaviour\.gd" id="([^"]+)"', text)
    bid = base.group(1) if base else "b_behaviour"
    sid = "b_%s" % a.behaviour
    ('id="%s"' % sid) not in text or die("Skills/%s.tres already has %s" % (a.id, a.behaviour))
    ext = [i for i, l in enumerate(lines) if l.startswith("[ext_resource")]
    add = ([] if base else ['[ext_resource type="Script" path="res://Scripts/Behaviour.gd" id="%s"]' % bid]) + \
        ['[ext_resource type="Script" path="res://Behaviours/%s.gd" id="%s"]' % (a.behaviour, sid)]
    lines[ext[-1] + 1:ext[-1] + 1] = add
    res = lines.index("[resource]")
    sub = ['[sub_resource type="Resource" id="Behaviour_%s"]' % a.behaviour, 'script = ExtResource("%s")' % sid] + sets + [""]
    lines[res:res] = sub
    res = lines.index("[resource]")
    have = [i for i, l in enumerate(lines) if l.startswith("behaviours = ") and i > res]
    if have:
        lines[have[0]] = re.sub(r"\]\)\s*$", ', SubResource("Behaviour_%s")])' % a.behaviour, lines[have[0]]).replace("([, ", "([")
    else:
        end = max(i for i, l in enumerate(lines) if l.strip()) + 1
        lines.insert(end, 'behaviours = Array[ExtResource("%s")]([SubResource("Behaviour_%s")])' % (bid, a.behaviour))
    text = "\n".join(lines)
    for s in [s for s in sections(text) if s["kind"] == "ext_resource"]:  # one only a dropped field pointed at
        i = s["attrs"].get("id")
        if 'ExtResource("%s")' % i not in text:
            text = re.sub(r'^\[ext_resource [^\n]*id="%s"\]\n' % re.escape(i), "", text, flags=re.M)
    if not text.endswith("\n"):
        text += "\n"
    if a.dry_run:
        print(text)
        return 0
    open(path, "w").write(text)
    print("Skills/%s.tres: + %s%s" % (a.id, a.behaviour, "".join(" - %s" % f for f in a.drop)))
    return check(a)


def main():
    if sys.argv[1:2] == ["tag"]:  # -tag looks like an option to argparse: read the words by hand
        rest = [x for x in sys.argv[2:] if x != "--dry-run"]
        len(rest) >= 2 or die("usage: skill.py tag <id> +tag -tag ... [--dry-run]")
        sys.exit(set_tags(rest[0], rest[1:], "--dry-run" in sys.argv))
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    n = sub.add_parser("new", help="write a skill and wire it in")
    n.add_argument("id", help="file name: kick -> Skills/kick.tres")
    n.add_argument("--title", help="shown name (default: from the id)")
    n.add_argument("--human", action="store_true", help="a person named and designed it: no ai = true (no ?? on its name)")
    n.add_argument("--glyph", help="up to 2 characters for its placeholder icon (default: its initials)")
    n.add_argument("--tags", help="comma separated: physical,blunt,str,martial")
    n.add_argument("--passive", action="store_true")
    n.add_argument("--trait", action="store_true", help="a trait: an always-on passive (implies --passive, adds the trait tag) that takes no hotbar slot and sits at the hotbar's far right; may go on no tree (a unit's innate: unit.py trait)")
    n.add_argument("--ap", help="a hand price, with --hand-priced (default: the cost calculator's)")
    n.add_argument("--cost", help='its cost profile: "high mana, low ap", "very high ap, no cost, flat rank" (default "even"); with --hand-priced, the Energy cost')
    n.add_argument("--hand-priced", action="store_true", help="keep --ap/--cost (a number) rather than the cost calculator's price")
    n.add_argument("--intensity", help="its damage: low, moderate_low, moderate, high, extreme (writes its rank I tier unless --tier)")
    n.add_argument("--stat", help="with --intensity: the stat whose mod its damage adds (strength...)")
    n.add_argument("--impact", help="its unique effect beyond damage: tame or impactful (default: from its fields)")
    n.add_argument("--penalty", help="what it costs its user: minor, major, severe (default: from its fields)")
    n.add_argument("--requires", help='a contingency: "test=energy_above share=0.2 hit=2" (Scripts/Requirement.gd)')
    n.add_argument("--check", help='its check in place of the attack roll: "against=wisdom save=true ranked=true" (Scripts/SkillCheck.gd: stat, against, save, ranked, edge, range_penalty, tags, suspicion)')
    n.add_argument("--radius", help="range before rank")
    n.add_argument("--range-per-rank", dest="radius_per_rank")
    n.add_argument("--tier", action="append", default=[], help="damage by rank: 1:1d4+strength, 3:2+1d6+direct")
    n.add_argument("--effect", action="append", default=[], help='"stat=luck amount=-1 per_rank=true name=Hexed"')
    n.add_argument("--behaviour", action="append", default=[], help="Behaviours/<name>.gd, stubbed if missing")
    n.add_argument("--test", action="store_true", help="stub Tests/<id>_test.gd though it has no behaviour of its own (a new behaviour always gets one)")
    n.add_argument("--set", action="append", default=[], help="any other Skill field: key=value (a .tres literal)")
    n.add_argument("--tree", help="Trees/<x>.tres or Roles/<x>.tres it goes on")
    n.add_argument("--after", help="the skill whose branch it goes beside (and whose root)")
    n.add_argument("--root", help="or: the root (by name) it goes at the end of")
    n.add_argument("--prereq", help="skills to learn first, comma separated (Branch.after)")
    n.add_argument("--needs", type=int, help="a capstone: how many of its root's other skills it needs (Branch.needs)")
    n.add_argument("--branch-tier", type=int, help="its tier on a general tree (Branch.tier)")
    n.add_argument("--role", help="Roles/<x>.tres it's offered by outright (Role.options); comma separated for several")
    n.add_argument("--lent", action="store_true", help="on no tree or role: an item lends it (Util/item.py new --skill), so nobody learns it")
    n.add_argument("--no-import", action="store_true")
    n.add_argument("--dry-run", action="store_true", help="print what it would write")
    w = sub.add_parser("wire", help="put an existing skill where it is learned: wire <id> --role R and/or --tree T --after S (text edits only)")
    w.add_argument("id")
    w.add_argument("--role", help="Roles/<x>.tres it is offered by outright (Role.options); comma separated for several")
    w.add_argument("--tree", help="Trees/<x>.tres or Roles/<x>.tres it goes on")
    w.add_argument("--after", help="the skill whose branch it goes beside (and whose root)")
    w.add_argument("--root", help="or: the root (by name) it goes at the end of")
    w.add_argument("--prereq", help="skills to learn first, comma separated (Branch.after)")
    w.add_argument("--needs", type=int, help="a capstone: how many of its root's other skills it needs (Branch.needs)")
    w.add_argument("--branch-tier", type=int, help="its tier on a general tree (Branch.tier)")
    w.add_argument("--dry-run", action="store_true")
    tr = sub.add_parser("trait", help="declare an existing passive a trait (always on, no hotbar slot), or --off")
    tr.add_argument("id")
    tr.add_argument("--off", action="store_true", help="take the declaration off: it is slotted again")
    tr.add_argument("--dry-run", action="store_true")
    sub.add_parser("tag", help="edit a skill's tags: tag <id> +tag -tag [--dry-run] (then check)")
    sub.add_parser("check", help="catch the wiring pitfalls")
    sub.add_parser("known-tags", help="write Assets/content/known_tags.json, the tags the game's validator knows (for exports; check lints when it's stale)")
    g = sub.add_parser("gist", help="a skill's one-line gist: print the computed one, or fix it by hand where data can't say it (--clear: computed again)")
    g.add_argument("id")
    g.add_argument("text", nargs="?")
    g.add_argument("--clear", action="store_true")
    ce = sub.add_parser("ceiling", help="raise the Skill.gd field creep alarm (FLAG_CEILING) to the current count, with a note")
    ce.add_argument("note", help="the field and why it removes duplication or enables a shared system")
    sub.add_parser("drift", help="hand-set prices against the cost calculator's (information)")
    sub.add_parser("modifiers", help="skills no modifier fits, and why (information)")
    sub.add_parser("density", help="skills Density / Diluted can't trade on, and their declared reason (no_density); check holds them in step")
    t = sub.add_parser("terms", help="one skill's terms")
    t.add_argument("id")
    c = sub.add_parser("cost", help='set a skill\'s cost profile: cost kick "high ap, low cost" (or: cost kick hand --ap 4 --points 1)')
    c.add_argument("id")
    c.add_argument("profile", help='"high mana, low ap", "mana only", "very high ap, no cost, flat rank", "even"; or hand')
    c.add_argument("--ap", type=float, help="with hand: its AP")
    c.add_argument("--points", type=int, help="with hand: its Energy cost")
    c.add_argument("--dry-run", action="store_true")
    kn = sub.add_parser("knob", help="a balance knob on a skill that scales badly: a coefficient on a channel (impact, range, modified), or the secret tags beta, cohen")
    kn.add_argument("id")
    for w in KNOB_WORDS:
        kn.add_argument("--" + w, type=float, help="its coefficient on %s scaling (default 1)" % w)
    kn.add_argument("--beta", help="+ or -: the scaling stronger or weaker (the tag β); off removes it")
    kn.add_argument("--cohen", help="+ or -: early ranks stronger or weaker, smoothing out (the tag d); off removes it")
    kn.add_argument("--clear", action="store_true", help="take every knob off")
    kn.add_argument("--dry-run", action="store_true")
    sub.add_parser("knobs", help="the skills carrying a balance knob, and what they do (information)")
    fo = sub.add_parser("fold", help="a one-skill field folds into a behaviour: fold <id> <behaviour> [--set k=v] [--drop field] (data only; then check)")
    fo.add_argument("id")
    fo.add_argument("behaviour")
    fo.add_argument("--set", action="append", default=[], help="the behaviour's @export value, Godot text: item=ExtResource(\"4_shackles\")")
    fo.add_argument("--drop", action="append", default=[], help="a Skill.gd field the behaviour takes over")
    fo.add_argument("--replace", help="the behaviour it takes the place of (a family folding into a component): its sub_resource and script are re-pointed, its exports dropped")
    fo.add_argument("--dry-run", action="store_true")
    mg = sub.add_parser("migrate", help="hand prices a profile reproduces exactly at every rank -> that profile")
    mg.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    if a.cmd == "ceiling":
        sys.exit(raise_ceiling(a.note))
    if a.cmd == "wire":
        sys.exit(wire(a))
    if a.cmd == "trait":
        sys.exit(set_trait(a))
    if a.cmd == "cost":
        sys.exit(cost(a))
    if a.cmd == "migrate":
        sys.exit(migrate(a))
    if a.cmd == "gist":
        sys.exit(set_gist(a))
    if a.cmd == "knob":
        sys.exit(knob(a))
    if a.cmd in ("drift", "modifiers", "density", "knobs"):
        sys.exit(report(a.cmd))
    if a.cmd == "terms":
        sys.exit(report("terms", a.id))
    if a.cmd == "fold":
        sys.exit(fold(a))
    if a.cmd == "known-tags":
        sys.exit(write_known(a))
    sys.exit(new(a) if a.cmd == "new" else check(a))


if __name__ == "__main__":
    main()
