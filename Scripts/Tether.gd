class_name Tether
extends RefCounted

# The summon tether (the user, 2026-12-22: "a tumultuous entrancr / thin connection to this world"; the 12-21 undead rule: "a dazed perm
# dazed effect / trait indicating a weak connection to their undead mortal coil that an experienced summoner / quality item may mitigate or
# remove"). One rule every summon passes through (bind(): summon_per_rank.gd and all that build on it, Pet): its weight is what its summoner
# holds in hand, count x strength (weight()); past what the summoner bears (bears(): the summoning skill's rank, and the tether_ease stat of
# any item, passive or status it has), each of them is Dazed for good (Effects/dazed*.tres: less AP, str and dex), deeper the
# more of the weight it can't bear (steps()). A bonded companion (a Pet: it has a keeper) carries none and weighs nothing. A unit from another plane
# (planar: a Summon Demon's) also comes through with Portitis (Battle.portitis(): the shock of arriving, a few turns; the tether is for good).

const DAZED: Array[String] = ["res://Effects/dazed.tres", "res://Effects/dazed_str.tres", "res://Effects/dazed_dex.tres"]


# A summon u, just arrived through cast c, takes its tether; `planar`: it comes from another plane. Returns the steps of Dazed its summoner's
# own now carry (0: none).
static func bind(c: Behaviour.Cast, u: Unit, planar := false) -> int:
	if bonded(u):
		return 0
	u.raised_by = c.caster
	if planar:
		if not u.has_tag(&"planar"):
			u.tags.append(&"planar")
		c.battle.portitis(u)
	var n := steps(weight(c.battle, c.caster), bears(c.caster, c.impact_rank()))
	if n > 0:
		for u2 in held(c.battle, c.caster):
			for path in DAZED:
				u2.afflict(load(path), 0, n).lasting = true
	return n


# One bonded to its keeper (a Pet): no tether.
static func bonded(u: Unit) -> bool:
	return u.keeper != null


# What `by` summoned that is alive, not Disturbed (out of its hand) and not bonded.
static func held(b: Battle, by: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in b.units.values():
		if u.raised_by == by and u.is_alive() and not u.disturbed() and not bonded(u):
			out.append(u)
	return out


# One summon's strength: its level, plus a flat weight a body (TetherTuning).
static func strength(u: Unit) -> float:
	var t := TetherTuning.current()
	return maxf(u.level * t.per_level + t.per_body, 0.0)


# The weight of all `by` holds in hand: count x strength.
static func weight(b: Battle, by: Unit) -> float:
	return held(b, by).reduce(func(a: float, u: Unit): return a + strength(u), 0.0)


# The weight a summoner bears untethered: the summoning skill's rank, and its tether_ease (an item, a passive).
static func bears(by: Unit, rank: int) -> float:
	return rank * TetherTuning.current().ease_per_rank + by.stat(&"tether_ease")


# Steps of Dazed for weight w past what a summoner bears (e): the share of the weight it can't bear, of max_steps (rounded up). A share, so a
# summon that raises more a rank (a swarm) is Dazed as deeply at every rank, and one strong summon a summoner bears comes untethered.
static func steps(w: float, e: float) -> int:
	var t := TetherTuning.current()
	if not t.enabled or w <= e:
		return 0
	return clampi(ceili((w - e) / w * t.max_steps - 0.0001), 0, t.max_steps)


# For the AI's price (Behaviour.tethered()): the bodies' worth a summon of k more, each of weight `each` (scene_level()), takes: the share
# TetherTuning.ai_loss of every body in hand, new ones included, that Dazed would add (its steps after less before, of max_steps). 0 untethered.
static func lost(b: Battle, by: Unit, k: int, level: int, rank: int) -> float:
	var t := TetherTuning.current()
	var have := held(b, by).size()
	var w := weight(b, by)
	var e := bears(by, rank)
	var each := maxf(level * t.per_level + t.per_body, 0.0)
	var share := t.ai_loss / maxf(float(t.max_steps), 1.0)
	return maxf(float(have + k) * steps(w + k * each, e) * share - float(have) * steps(w, e) * share, 0.0)


# The level a summon of `scene` arrives at (its root's own, else a unit's default 1), read without raising one.
static func scene_level(scene: PackedScene) -> int:
	if scene == null:
		return 1
	var st := scene.get_state()
	for i in st.get_node_property_count(0):
		if st.get_node_property_name(0, i) == &"level":
			return int(st.get_node_property_value(0, i))
	return 1
