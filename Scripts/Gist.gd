class_name Gist

# A skill's one-line summary, computed from what it is (the user, 2026-12-17: "Brainrot: Curses a nearby enemy,
# disabling skills"): "Verb range target, doing-this to-that." The verb is how it lands (its tags and what it does),
# the range word how far (tinted: gold for rank range, the stat's colour for a mod, a gradient for both), the target
# who, and the phrases what it does - each from data: Skill fields, Effect stats and tags, and what its behaviours add
# through one hook (Behaviour.gist_parts()). The words are WordsTuning's (Tuning/words.tres): numbers become words
# relative to a baseline (slightly, somewhat, greatly, hugely), so a gist never holds a digit. A skill's `gist` is
# fixed text for what data can't say yet (counted: skill.py check, Util/terms.gd gist-check).
#
# Everyone sees a gist; the numbers under it (Skill.markup()) are Perception.details()'s to give (Skill.tip()).


# What a skill's gist is built from: the verb and target a behaviour may set, the keys that choose a verb, and
# the phrases. A behaviour fills it in Behaviour.gist_parts(); weak: it set nothing a reader can use.
class Parts:
	var verb := ""  # leads the line; "" from keys
	var target := ""  # the target's noun ("" from Skill.target()): "companion", "tile"
	var keys: Array[StringName] = []  # what chooses the verb (WordsTuning.verbs): tags, damage, heal, summon...
	var does: PackedStringArray = []  # "disabling skills", "greatly improving defense"
	var reach := true  # false: no range word (a summon beside its caster, a passive)
	var when := ""  # a passive's trigger, a clause: "it lands a critical" (reads WordsTuning.when_frame); "" always on
	var vague := 0  # phrases that only echo a stat's name (no noun or phrase for it in WordsTuning): a one-skill stat, mostly

	func add(phrase: String) -> void:
		if phrase != "" and phrase not in does:
			does.append(phrase)

	func key(k: StringName) -> void:
		if k not in keys:
			keys.append(k)


# The gist of s at a rank as u has it (u null: its base), in Glossary markup, without its name: "Curses a
# {r:nearby} enemy, disabling skills."
static func of(s: Skill, rank := 1, u: Unit = null) -> String:
	if s.gist != "":
		return s.gist
	return line(s, parts(s, rank, u))


# fixed (its `gist` set by hand), weak (no phrase, or no verb but the fallback) or computed: skill.py check's coverage.
static func quality(s: Skill) -> StringName:
	if s.gist != "":
		return &"fixed"
	var p := parts(s, 1, null)
	return &"weak" if p.does.size() <= p.vague or _verb(s, p) == WordsTuning.current().fallback_verb else &"computed"


static func line(s: Skill, p: Parts) -> String:
	var w := WordsTuning.current()
	var noun: String = p.target if p.target != "" else w.targets.get(s.target(), "unit")
	var said: PackedStringArray = p.does.slice(0, w.max_phrases)
	if s.passive and p.verb == "" and not said.is_empty():
		return passive(said, p.when)
	var obj: String = noun
	if s.passive or noun == "itself":
		obj = "itself"
	elif s.auto:
		obj = "the nearest units"
	else:
		var r := reach(s) if p.reach else ""
		var lead := Glossary.plain(r) if r else noun
		var bare := noun.begins_with("it") or noun.begins_with("its ") or noun.begins_with("the ") or noun.ends_with("s") or noun.left(1) != noun.left(1).to_lower()
		var article := "" if bare else ("an " if lead.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ")
		obj = "%s%s%s" % [article, r + " " if r else "", noun]
	var out := "%s %s" % [_verb(s, p), obj]
	if not said.is_empty():
		out += ", " + _listed(said)
	return out + "."


static func _listed(said: PackedStringArray) -> String:
	return said[0] if said.size() == 1 else ", ".join(said.slice(0, -1)) + " and " + said[-1]


# A passive's line: what happens, always ("Greatly increases physical attack power.") or on its trigger ("When it
# lands a critical, it strikes again.").
static func passive(said: PackedStringArray, when := "") -> String:
	var w := WordsTuning.current()
	var then := _listed(PackedStringArray(Array(said).map(finite)))
	if when != "":
		return w.when_frame % [when, then]
	return then.left(1).to_upper() + then.substr(1) + "."


# A phrase made finite: its leading participle (after a degree word) as a verb - "greatly improving defense" ->
# "greatly increases defense", "striking again" -> "strikes again"; a phrase without one stays as it is.
static func finite(phrase: String) -> String:
	var w := WordsTuning.current()
	var words := phrase.split(" ")
	var i := 1 if words.size() > 1 and (words[0] in w.degrees or words[0] in w.damage_degrees) else 0
	var x := words[i]
	if not x.ends_with("ing") or x.length() < 5:
		return phrase
	var stem := x.left(-3)
	var last := stem.right(1)
	if x in w.finite_words:
		x = w.finite_words[x]
	elif stem.length() > 2 and last == stem.substr(stem.length() - 2, 1) and last not in ["l", "s", "f", "z"]:
		x = stem.left(-1) + "s"  # hitting -> hits
	elif stem.ends_with("l") and stem.substr(stem.length() - 2, 1) not in ["a", "e", "i", "o", "u", "l"] or last in ["v", "z", "c"]:
		x = stem + "es"  # disabling -> disables, neutralizing -> neutralizes
	elif stem.ends_with("y") and stem.substr(stem.length() - 2, 1) not in ["a", "e", "o", "u"]:
		x = stem.left(-1) + "ies"  # steadying -> steadies
	elif stem.length() > 4 and stem.ends_with("at"):
		x = stem + "es"  # coordinating -> coordinates
	elif stem.ends_with("sh") or stem.ends_with("ch") or stem.ends_with("ss") or last == "x":
		x = stem + "es"  # ambushing -> ambushes
	else:
		x = stem + "s"
	words[i] = x
	return " ".join(words)


static func _verb(s: Skill, p: Parts) -> String:
	var w := WordsTuning.current()
	if p.verb != "":
		return p.verb
	if s.passive:
		return w.hurt_verb if not s.effects.is_empty() and s.effects.all(func(e: Effect): return e.helps() < 0) else w.passive_verb
	for pair: Array in w.verbs:
		if pair[0] in p.keys:
			return pair[1]
	return w.fallback_verb


# What s is built from at a rank: its fields, its effects and its behaviours' parts.
static func parts(s: Skill, rank := 1, u: Unit = null) -> Parts:
	var p := Parts.new()
	for t in s.tags:
		p.key(t)
	var m := u.mods(s) if u else Modifiers.base(s)
	var ri := m.irank(rank, &"rank_impact")
	if s.lays:
		p.key(&"trap")
		p.add("laying a %s" % s.lays.name.to_lower())
	var t := s.tier(ri)
	if t:
		p.key(&"magic_damage" if &"magical" in s.tags else &"damage")
		p.add(damage(s, t, ri))
	if s.heals():
		p.key(&"heal")
		var hp := float(s.heal_bonus) + s.heal_mods.size() * WordsTuning.current().typical_mod / maxf(s.heal_split, 1)
		if hp > 0.0:
			p.add("%s restoring health" % degree(hp / 2.0))
		if s.restores > 0.0:
			p.add("returning AP")
	for f: StringName in FIELDS:
		if s.get(f):
			p.add(FIELDS[f])
			if f in FIELD_KEYS:
				p.key(FIELD_KEYS[f])
	if s.prays:
		p.verb = "Prays to"
		p.target = "its god"
	if s.rifts:
		p.verb = "Opens"
		p.target = "rift"
	if s.grants:
		p.key(&"buff")
	if s.grants:
		p.add("granting %s" % s.grants.title())
	var on := s.effects.filter(func(e: Effect): return e.min_rank <= rank)
	var said := {}  # one phrase a stat (Shields Up's two shieldings)
	for e: Effect in on:
		var harms := e.helps() < 0
		p.key(&"debuff" if harms and s.hostile and not s.self_only else &"buff")
		if e.stat in [&"defense", &"mitigate", &"guard", &"brace"] and not harms:
			p.key(&"shield")
		if e.stat == &"fear":
			p.key(&"fear")
		if &"cc" in e.bears:
			p.key(&"cc")
		if e.stat in said:
			continue
		said[e.stat] = true
		p.add(effect(e, ri if e.per_rank else rank))
		if not vivid(e):
			p.vague += 1
	if s.downed:
		p.add("lingering when downed")
	if s.has_look():
		p.add("putting forward a persona")
	if s.reserve and s.passive:
		p.add("granting %s" % s.reserve.name)
	if s.opens:
		p.add("cheapening casting with %s" % s.opens.name)
	if s.stand_in:
		p.add("letting %s stand in for %s" % [s.stand_in, " and ".join(s.replaces)])
	if not s.energy_as.is_empty():
		p.add("stretching Energy further")
	if s.waives:
		p.add("opening the %s tree" % ("caster" if s.waives == &"magical" else String(s.waives)))
	if s.renames:
		p.add("upgrading Strike")
	var c := Behaviour.Cast.new()
	c.caster = u
	c.skill = s
	c.rank = rank
	c.mods = m
	for bh in s.behaviours:
		if bh:
			bh.gist_parts(c, p)
	return p


# Skill fields that say what it does in a phrase (one-skill fields mostly: docs/plans/w70-gist.md lists them as
# refactor candidates, cast review stage B).
const FIELDS := {
	&"disables": "disabling skills", &"grapples": "holding it", &"levels_down": "draining its levels",
	&"kills": "threatening to kill it outright", &"binds": "shackling it", &"engulfs": "engulfing it", &"respecs": "reshaping its stats",
	&"prays": "blessing what is near as its god does", &"links": "linking its teammates", &"rifts": "to a demon domain", &"channel": "detonating at will",
	&"recast_on_crit": "striking again on a perfect roll", &"god_tag": "calling on its god", &"investigated": "drawing investigation",
	&"studies": "dabbling in other studies",
}


# The verb key a field adds (WordsTuning.verbs).
const FIELD_KEYS := {&"disables": &"curse", &"grapples": &"cc", &"levels_down": &"curse", &"kills": &"execute", &"binds": &"cc",
		&"engulfs": &"cc", &"respecs": &"buff", &"links": &"buff", &"channel": &"magic_damage"}


# The word for a ratio of a change to its baseline (WordsTuning.cuts, degrees).
static func degree(ratio: float, words: PackedStringArray = []) -> String:
	var w := WordsTuning.current()
	var said := words if not words.is_empty() else w.degrees
	var r := absf(ratio)
	for i in w.cuts.size():
		if r < w.cuts[i]:
			return said[i]
	return said[-1]


# What an effect does, as a phrase at a rank: "greatly improving defense", "taking damage over time". Status tooltips read
# it too (HUD.effect_icons()).
static func effect(e: Effect, rank := 1) -> String:
	var w := WordsTuning.current()
	var st := StringName(e.stat)
	if st in w.phrases:
		return w.phrases[st]
	var x := e.amount * (rank if e.per_rank else 1)
	var ratio: float
	var up: bool
	match e.op:
		"mul":
			ratio = (x - 1.0) / w.mul_baseline
			up = x > 1.0
		"scale", "divide":
			ratio = x / w.scale_baseline
			up = (x > 0.0) == (e.op == "scale")
		_:
			var base: float = w.baselines.get(st, w.default_share if absf(e.amount) < 1.0 else w.default_baseline)
			ratio = x / base
			up = x > 0.0
	var good := e.helps() > 0
	var how := ("improving" if good else "raising") if up else ("lowering" if not good else "reducing")
	return "%s %s %s" % [degree(ratio), how, noun(e)]


# Whether WordsTuning says what e's stat is (a noun or a phrase), rather than echoing its name.
static func vivid(e: Effect) -> bool:
	var w := WordsTuning.current()
	return StringName(e.stat) in w.nouns or StringName(e.stat) in w.phrases or e.stat in Effect.TITLES


# What an effect's stat is called, its tags (a patron, an element) filling <tags>.
static func noun(e: Effect) -> String:
	var w := WordsTuning.current()
	var said: String = w.nouns.get(StringName(e.stat), "<tags> " + e.title().trim_suffix(" ??").to_lower())
	var tagged := " ".join(e.tags.map(_tag_word))
	return said.replace("<tags>", tagged).strip_edges().replace("  ", " ")


# A tag in a phrase, coloured: a god by its name (Luun), anything else as it is.
static func _tag_word(t: StringName) -> String:
	for g in God.all():
		if g.id == t:
			return "{x:%s|%s}" % [t, String(t).capitalize()]
	return "{x:%s}" % t if Tags.coloured(t) else String(t)


# Its damage as a phrase: "dealing heavy {x:fire} damage", "draining energy".
static func damage(s: Skill, t: Tier, rank: int) -> String:
	var w := WordsTuning.current()
	var dice := float(t.dice.x) * (t.dice.y + 1) / 2.0
	if s.dice_per_rank:
		dice *= rank
	if s.dice_scale:
		dice *= Difficulty.scaled(s.dice_scale, rank)
	var avg := t.power + dice + (w.typical_mod if t.stat else 0.0)
	if s.hits_per_rank:
		avg *= rank
	var kind := ""
	for x in s.tags:
		if x in Glossary.DAMAGE_TAGS and x not in Tags.BROAD:
			kind = "{x:%s} " % x
			break
	if &"energy" in s.tags:
		return "draining %s energy" % degree(avg / w.damage_baseline, w.damage_degrees)
	return "dealing %s %sdamage" % [degree(avg / w.damage_baseline, w.damage_degrees), kind]


# Its range word in markup, "" for none (on itself, a passive): tinted gold where rank grows it, in the stat's colour where
# a mod or score does, a gradient where both do (Glossary's {g:} token).
static func reach(s: Skill) -> String:
	var w := WordsTuning.current()
	if s.passive or s.self_only or s.target() == &"self":
		return ""
	var tiles := s.radius + s.radius_per_rank
	var stat := &""
	if s.radius_mod:
		tiles += w.typical_mod
		stat = s.radius_mod
	if s.radius_stat:
		tiles += w.typical_score
		stat = s.radius_stat
	var ranked := s.radius_per_rank != 0.0 or s.reach_scale != &""
	if s.reach_scale:
		tiles = ceilf(Difficulty.MAGNITUDE[s.reach_scale])
	var word := w.range_words[-1]
	for i in w.range_cuts.size():
		if tiles < w.range_cuts[i]:
			word = w.range_words[i]
			break
	var short := String(stat).left(3)
	if ranked and stat:
		return "{g:%s|%s}" % [short, word]
	if ranked:
		return "{r:%s}" % word
	if stat:
		return "{x:%s|%s}" % [short, word]
	return word
