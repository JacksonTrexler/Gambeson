class_name Mirage
extends RefCounted

# An illusion laid as ground (a Layer over a tile whose Terrain is tagged `illusion`: Illusory Spikes): it has the look of a hazard and is not
# one. Everything about it is one state per viewer and illusion, Layer.seen: 0 fooled, 1 unmasked (it knows it is only an illusion), 2 immune (it
# does nothing to it). The caster's side is always immune. Its rank is the trickery it carries (a cast's rank + the caster's mod; an ambient one
# its terrain's `level`).
# - Fooled, stepping on it: its dice as Illusion Damage (Unit.hold_illusory()), for rank rounds, and the unit knows now: unmasked.
# - Unmasked: a Blur save (wis, IllusionTuning.blur_difficulty, easier by unmask_ease ranks) sets what share of it lands; passing it, the
#   mental block is past: immune. Phantom pain, and aware of it (it recovers resting).
# - Looking: d20 + wis mod against d20 + rank (+ immune_hardness for the step from unmasked to immune). An attack that reaches the tile goes
#   right through it (struck(): the attacker looks at an edge and a bonus); a viewer glances at the nearest it hasn't looked at as its turn
#   starts (glance()); the word spreads as any suspicion of a tile does (Battle.suspect()).
# Numbers: Tuning/illusion.tres.


static func is_mirage(l: Battle.Layer) -> bool:
	return &"illusion" in l.terrain.tags


static func mirages(b: Battle, c: Vector2i) -> Array[Battle.Layer]:
	var out: Array[Battle.Layer] = []
	for l: Battle.Layer in b.layers.get(c, []):
		if is_mirage(l):
			out.append(l)
	return out


# 0 fooled, 1 unmasked, 2 immune: what o makes of the illusion l at c. Told of it (it suspects the tile) it is unmasked at least.
static func level(o: Unit, c: Vector2i, l: Battle.Layer) -> int:
	if l.faction != null and Faction.friends(o.faction, l.faction):
		return 2
	return maxi(l.seen.get(o, 0), 1 if o.suspects(c) > 0 else 0)


# How much of an illusion's blow o still weighs when it plans a walk over c: IllusionTuning.fooled_share fooled (it takes it for real, but its
# Illusion Damage recovers with rest, so a point is worth under a point of HP), known_share once unmasked (it knows, and the phantom pain still bites),
# none immune: the caster's side walks over it as over plain ground.
static func weight(o: Unit, c: Vector2i, l: Battle.Layer) -> float:
	match level(o, c, l):
		0:
			return IllusionTuning.current().fooled_share
		1:
			return IllusionTuning.current().known_share
	return 0.0


# The worth of the ground at c (`ter`, Terrain.worth()) as o reads it: the illusion's own `detrimental` is not ground it fears once it is immune
# to every illusion there (and nothing else on the tile is detrimental), so it does not go round what cannot touch it.
static func worth(b: Battle, o: Unit, c: Vector2i, ter: Terrain) -> int:
	var w := ter.worth()
	if w >= 0 or &"detrimental" not in ter.tags or c not in b.layers:
		return w
	var minds := mirages(b, c)
	if minds.is_empty() or minds.any(func(l: Battle.Layer): return level(o, c, l) < 2):
		return w
	if &"detrimental" in b.ground_of(c).tags or b.layers[c].any(func(l: Battle.Layer): return not is_mirage(l) and &"detrimental" in l.terrain.tags):
		return w
	return w + 1


static func _raise(b: Battle, o: Unit, c: Vector2i, l: Battle.Layer, to: int) -> void:
	if level(o, c, l) < to:
		l.seen[o] = to
	b.suspect(o, c)


# o looks at the illusion l at c: a check of its wis against the trickery (the layer's rank), harder to get to immunity from unmasked.
# Winning, it goes up a step. `edge`/`bonus`: what eases it. True if it won.
static func look(b: Battle, o: Unit, c: Vector2i, l: Battle.Layer, bonus := 0, edge := 0) -> bool:
	var at := level(o, c, l)
	if at >= 2:
		return false
	var t := IllusionTuning.current()
	o.animate(&"investigating")
	var vs := b.check(o, &"wisdom", null, &"", {bonus = bonus - b.distance_penalty(o, o.cell, c), edge = edge, their_bonus = l.rank + (t.immune_hardness if at == 1 else 0), tags = [&"survey"]})
	if vs.won:
		_raise(b, o, c, l, at + 1)
	b.inspected.emit(o, c, vs.mine.total, vs.theirs.total)
	return vs.won


# A blow by `by` reached c (Battle.expose()): it goes right through an illusion there, which is plain to see.
static func struck(b: Battle, c: Vector2i, by: Unit) -> void:
	if by == null or not by.is_alive():
		return
	var t := IllusionTuning.current()
	for l in mirages(b, c):
		look(b, by, c, l, t.struck_bonus, t.struck_edge)


# As o's side's turn starts: the nearest illusion within glance_reach it hasn't looked at yet, one look (Battle._look_harder()).
static func glance(b: Battle, o: Unit) -> void:
	var near: Array[Vector2i] = []
	var reach := IllusionTuning.current().glance_reach + maxi(roundi(Perception.recon_rank(o, [&"survey"])), 0)
	for c: Vector2i in b.layers.keys():
		if c not in o.noticed and Command.tiles(o.cell, c) <= reach and not mirages(b, c).is_empty():
			near.append(c)
	if near.is_empty():
		return
	near.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return Command.tiles(o.cell, x) < Command.tiles(o.cell, y))
	o.noticed[near[0]] = true
	for l in mirages(b, near[0]):
		look(b, o, near[0], l)


# u ended a walk (or was put) on c: each illusion there does what it can to it.
static func step(b: Battle, u: Unit, c: Vector2i) -> void:
	for l in mirages(b, c):
		if not u.is_alive():
			return
		var at := level(u, c, l)
		if at >= 2:
			continue
		var t := l.terrain
		var raw := float(b.roll(t.dice) * t.times + t.bonus)
		var tags: Array[StringName] = t.damage_tags.duplicate()
		tags.append(&"illusory")
		if at == 0:
			u.hit(raw, tags, null, l.rank)
			_raise(b, u, c, l, 1)  # it hurt: now it knows
			continue
		var tune := IllusionTuning.current()
		var vs := b.check(u, &"wisdom", null, Difficulty.dc(tune.blur_difficulty, maxi(l.rank - tune.unmask_ease, 0)), {role = &"defensive", kind = Check.Kind.SAVE, tags = [&"blurry"]})
		var share := maxf(Check.blurred([&"blurry"], vs), tune.blur_floor) if vs.won else Check.blurred([&"blurry"], vs)
		if share > 0.0:
			u.hit(raw * share, tags, null, l.rank)
			if u.illusory > 0:
				u.illusory_aware = true  # it knows it is only that
		if vs.won:
			_raise(b, u, c, l, 2)  # past the mental block
