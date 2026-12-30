class_name Disposition
extends RefCounted

# How a unit's character bends what it chooses (the user, 2026-12-28: "ai should not always be 'best move to win' unless it's an intelligent
# unit maintaining their composure: what does a spiteful warlock or fanatic cultist do to someone they don't like or don't want to be hit by?
# if direct confrontation seems suicidal, would such a person opt to support their allies / own egress through a support spell instead?";
# "prayer decision should be more common if a pious behavior is present"). One multiplier on any skill's worth (lean()), read where the AI
# weighs a skill (AI._pick(), _blast(), _lay(), _radiate()), so a new skill is leaned on by what it is, never by name:
#   - a skill is of one or more groups (groups()): divine (tagged divine: a prayer, a smite), hinder (a hostile skill that lays effects or
#     disables, damaging or not), blow (a hostile skill that only deals damage), support (a kindly skill for others), escape (a kindly skill on itself);
#   - a temper leans on a group by its rows in TemperTuning.modifiers (Bio.modifier(), rank-scaled like every temper number): lean_<group> on
#     any target, spite_<group> on a foe it dislikes (disliked(): one whose side has struck its own, one its grudges name, the one that last
#     struck it, or the foe it fears most - "someone they don't want to be hit by");
#   - a composed unit (composure(): sharp int and wis, little unease) plays to win: its temper's lean is damped by AiTuning.composed_damp x its
#     composure, so the cleverest, calmest units weigh skills nearly as the numbers say;
#   - a hopeless fight (hopeless(): the blows it expects where it would have to stand meet its HP) daunts any unit but a fanatic or a composed
#     one: its blows weigh AiTuning.daunted_blows as much, support and escape AiTuning.daunted_support more, and it walks no closer (AI._full()).
# Faith (pious, fanatic: TemperTuning.modifiers `faith`) adds HP-worth to a prayer's own (AI._radiate()), so a pious unit prays where its god
# has little to act on: leaning on faith may lose it the fight (the user: "I think its kind of funny that clerics who try to lean on their
# faith too much lose").

const GROUPS: Array[StringName] = [&"divine", &"hinder", &"blow", &"support", &"escape"]
const LEAST := 0.1  # the least share of its worth a lean leaves a skill

static var _groups: Dictionary[Skill, Array] = {}  # cache: a skill's groups never change in a fight


# The groups s is of (GROUPS), from its fields alone.
static func groups(s: Skill) -> Array:
	if s == null:
		return []
	if _groups.has(s):
		return _groups[s]
	var out: Array[StringName] = []
	if s.tagged(&"divine"):
		out.append(&"divine")
	if s.hostile:
		if not s.effects.is_empty() or s.disables() or s.tagged(&"cc"):
			out.append(&"hinder")  # (a blow that also lays something is a hinder: what a spiteful unit wants)
		elif s.tier(1) != null:
			out.append(&"blow")
	elif s.self_only:
		out.append(&"escape")
	else:
		out.append(&"support")
	_groups[s] = out
	return out


# How composed u is, 0 to 1: its int and wis mods against AiTuning.composed_mods (sharp minds), less its unease (AiTuning.composed_unease of it
# takes it all away). An intelligent unit keeping its composure plays to win (lean()).
static func composure(u: Unit) -> float:
	if u == null:
		return 0.0
	var tune := AiTuning.current()
	var wits := clampf(float(u.mod(&"intelligence") + u.mod(&"wisdom")) / maxf(tune.composed_mods, 1.0), 0.0, 1.0)
	return wits * (1.0 - clampf(u.unease / maxf(tune.composed_unease, 0.01), 0.0, 1.0))


# Whether u dislikes foe t (read as r): t's side has struck u's this fight (Unit.wrongs), its grudges name t (Bio.grudges), t struck it last,
# or t is `feared` (the foe whose blow it dreads most, as the caller found it: AI._feared()).
static func disliked(u: Unit, t: Unit, r: Read = null, feared: Unit = null) -> bool:
	if u == null or t == null or t == u:
		return false
	if t == feared or u.last_hit_by == t:
		return true
	if u.bio and not u.bio.grudges.is_empty() and Bio.names(u.bio.grudges, r):
		return true
	for f: Faction in t.wrongs:
		if Faction.friends(u.faction, f) and t.wrongs[f] > 0:
			return true
	return false


# u's leanings, once a turn (AI._disposed() keeps them in meta `leans`): group -> Vector2(lean, spite), its tempers' lean_<group> and spite_<group>
# rows (Bio.modifier()) damped by its composure (AiTuning.composed_damp x composure()). Empty for a unit with no temper.
static func leanings(u: Unit) -> Dictionary:
	var out := {}
	if u == null or u.bio == null or Bio.held(u.bio).is_empty():
		return out
	var keep := 1.0 - AiTuning.current().composed_damp * composure(u)
	for g: StringName in GROUPS:
		var v := Vector2(Bio.modifier(u.bio, StringName("lean_" + g), u), Bio.modifier(u.bio, StringName("spite_" + g), u)) * keep
		if not v.is_zero_approx():
			out[g] = v
	return out


# What u's character multiplies s's worth by, used on t: 1 for a unit with no temper that leans (and none daunted); never below LEAST.
# `daunted`: u reads the fight as hopeless and isn't one to press on regardless (daunted()). `leans`: leanings(u), when the caller holds them.
static func lean(u: Unit, s: Skill, t: Unit = null, r: Read = null, feared: Unit = null, daunted := false, leans: Variant = null) -> float:
	if u == null or s == null:
		return 1.0
	var gs := groups(s)
	var k := 1.0
	var table: Dictionary = leans if leans is Dictionary else leanings(u)
	if not table.is_empty():
		var spite := t != null and t != u and s.for_foes() and disliked(u, t, r, feared)
		for g: StringName in gs:
			if table.has(g):
				k += table[g].x + (table[g].y if spite else 0.0)
	if daunted:
		var tune := AiTuning.current()
		if &"blow" in gs:
			k *= tune.daunted_blows
		elif &"support" in gs or &"escape" in gs:
			k *= 1.0 + tune.daunted_support
	return maxf(k, LEAST)


# Whether any of u's tempers spites a foe it dislikes (a spite_<group> row): whom it fears is only worth finding then (AI._disposed()).
static func spites(u: Unit) -> bool:
	if u == null or u.bio == null:
		return false
	for g: StringName in GROUPS:
		if absf(Bio.modifier(u.bio, StringName("spite_" + g), u)) > 0.0001:
			return true
	return false


# HP-worth faith adds to a prayer by u (pious, fanatic: TemperTuning.modifiers `faith`): AI._radiate() adds it to what its god would act on.
static func faith(u: Unit) -> float:
	return maxf(Bio.modifier(u.bio, &"faith", u), 0.0) if u and u.bio else 0.0


# Whether a straight fight looks like death to u: the blows it expects (Exposure: its located foes' best blows on it, as it reads them, by their
# next turn) where it would have to stand - its own tile with a foe already in its reach, else beside the foe it would go for - meet
# AiTuning.hopeless of its HP, the foes that could reach it there outnumber it and the allies within AiTuning.hopeless_allies tiles of it, and
# it is down to AiTuning.hopeless_hp of its max HP or less: worn, alone and outmatched, not merely in a fight. `target`: that foe (null: its own tile).
static func hopeless(b: Battle, u: Unit, reads: Dictionary[Unit, Read], target: Unit = null) -> bool:
	if b == null or u == null or not u.is_alive():
		return false
	var tune := AiTuning.current()
	if float(u.hp) > tune.hopeless_hp * float(u.max_hp):
		return false  # still hale: a fight, not a lost cause (asked first: the cheapest test)
	var known := Exposure.foes(b, u, reads)
	if known.is_empty():
		return false
	var at: Vector2i = u.cell if target == null or not reads.has(target) else reads[target].cell
	var there := Exposure.at(known, at, 1)
	if float(there.damage) * (1.0 + CertainDeath.bias(u)) < tune.hopeless * maxf(float(u.hp), 1.0):
		return false
	var side := 1
	for o: Unit in b.members(u.faction) if u.faction else []:
		if o != u and o.is_alive() and not o.stopped() and Command.tiles(o.cell, u.cell) <= tune.hopeless_allies:
			side += 1
	return int(there.count) > side


# Whether u, reading the fight as hopeless(), is daunted by it: not a fanatic (it presses on regardless), not composed past
# AiTuning.composed (it plays to win, which its usual reckoning already does).
static func daunted(b: Battle, u: Unit, reads: Dictionary[Unit, Read], target: Unit = null) -> bool:
	if u == null or u.tempered(&"fanatic") or composure(u) >= AiTuning.current().composed:
		return false
	return hopeless(b, u, reads, target)
