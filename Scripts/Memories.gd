class_name Memories
extends RefCounted

# Long-term memory (F127): what a unit has learned of tricks, and who played them. One list, Unit.memories, of
# {sign: what a trick looked like (signature()), who: [the names that played it], settled: false}. A lesson is learned as
# a check against a trick is won (Battle.doubt(), suspect()) and is only pending: it settles when the unit
# rests (settle(), as its side's turn ends having rested), so a hurried fight teaches nothing lasting.
# A settled lesson makes the same unit, or the same kind of trick, easier to see through: familiar().
# slots() is the one cap on the list (-1: none) for whatever limits memory to bound.
#
# Places and forces (F132), a second store, Unit.recalls: roughly where things were, not tile by tile (no per-unit
# explored map: it would cost too much). A place is a special tile (a trap, a shrine: anything Terrain acts on whoever
# stands there) or a Locale; the most a unit keeps is its wisdom mod + intelligence mod, + its Surveyor rank. A force is
# a squad (Unit.squad; a unit with none is a squad of one) of those not on its side; its wisdom mod + charisma mod,
# + its Spy rank. Each is {kind, key, name, cell, since, detail} (+ count, share for a force): the rank is also its
# detail, how nearly the place is right (fuzz()), how well the count and condition are told (count(), condition()).
# Two tiers (w29, Tuning/memory.tres): Unit.recalls is short-term (the slots above), Unit.long_recalls long-term, `long_factor` times
# as many slots. Both fill from what a unit takes in; a rest consolidates the short into the long (settle()), which a new look
# does not replace but updates (the same key). Brain Drain sets aside the short only (Battle._on_forgetting()): the long stays, so
# dread() and pull() read both. Spy and Surveyor raise both (the rank is in the short slots, which the long ones multiply).

const PLACE := &"place"
const FORCE := &"force"


static var _tuning: MemoryTuning


static func tuning() -> MemoryTuning:
	if _tuning == null:
		_tuning = load("res://Tuning/memory.tres")
	return _tuning


static func slots(_u: Unit) -> int:
	return tuning().slots


# What a unit's trick looks like, in lowercase words: the vibe and identity it advertises, and the kinds of cover it holds
# (a rock that hides, foliage). The same words in another unit's trick are "the same strategy".
static func signature(t: Unit) -> String:
	var words: Array[String] = []
	for w in t.shows_vibe:
		words.append(w.to_lower())
	for w in t.shows_tags:
		words.append(String(w).to_lower())
	if t.stat(&"concealment", [&"dark", &"light", &"sound", &"sight"]) > 0:
		words.append("hides")
	words.sort()
	return ",".join(words)


# Whether t's trick was seen through before (a settled lesson names it, or its sign) by u.
static func familiar(u: Unit, t: Unit) -> bool:
	if u.memories.is_empty():
		return false
	var sign := signature(t)
	for m in u.memories:
		if m.settled and ((sign != "" and m.sign == sign) or String(t.name) in m.who):
			return true
	return false


# u learned of t's trick: a pending lesson (one per sign, with the names that played it), the oldest dropped past slots().
static func learn(u: Unit, t: Unit) -> void:
	var sign := signature(t)
	if sign == "":
		return
	for m in u.memories:
		if m.sign == sign:
			if String(t.name) not in m.who:
				m.who.append(String(t.name))
			return
	u.memories.append({sign = sign, who = [String(t.name)], settled = false})
	var cap := slots(u)
	while cap >= 0 and u.memories.size() > cap:
		u.memories.pop_front()


# u has rested: what it learned since stays.
static func settle(u: Unit) -> void:
	for m in u.memories:
		m.settled = true
	if u.forgotten():
		return
	for m in u.recalls:
		_keep(u.long_recalls, m.duplicate())  # the short-term is consolidated into the long-term
	_trim(u.long_recalls, PLACE, long_place_slots(u))
	_trim(u.long_recalls, FORCE, long_force_slots(u))


# What a known trick costs the one who knows it, in check points: the DC gap of EASIER rungs at `rank` (Difficulty.shifted()), taken off the trick's
# side of a contest. 0 when u has no lesson on t's trick.
static func ease(u: Unit, t: Unit, rank: int) -> int:
	if not familiar(u, t):
		return 0
	return Difficulty.dc(tuning().rung_at, rank) - Difficulty.shifted(tuning().rung_at, rank, tuning().easier)


# --- Places and forces (F132) ---

# Whether ground is worth remembering: it does something to whoever stands on it (a trap, a shrine, a power source).
static func special(t: Terrain) -> bool:
	return t != null and (t.is_trap() or not (t.effects.is_empty() and t.afflicts.is_empty() and t.at_end.is_empty()) or t.source)


# How many places and how many forces u keeps: its mods (never below none) + its Surveyor / Spy rank.
static func place_slots(u: Unit) -> int:
	var t := tuning()
	return maxi(0, roundi((u.mod(&"wisdom") + u.mod(&"intelligence")) * t.place_mod_weight)) + roundi(recall_of(u, PLACE) * t.rank_slots) + t.place_floor


static func force_slots(u: Unit) -> int:
	var t := tuning()
	return maxi(0, roundi((u.mod(&"wisdom") + u.mod(&"charisma")) * t.force_mod_weight)) + roundi(recall_of(u, FORCE) * t.rank_slots) + t.force_floor


# The long-term tier: long_factor times the short-term slots (so the Surveyor and Spy ranks raise it too), at least long_floor.
static func long_place_slots(u: Unit) -> int:
	return maxi(tuning().long_floor, roundi(place_slots(u) * tuning().long_factor))


static func long_force_slots(u: Unit) -> int:
	return maxi(tuning().long_floor, roundi(force_slots(u) * tuning().long_factor))


static func detail(u: Unit, kind: StringName) -> int:
	return roundi(recall_of(u, kind))


# u's Recall of one kind (place or force): the `recall` stat tagged by kind, plus the old per-kind stats (surveyor, spy), which
# stay readable as aliases for a wave so old data still works.
static func recall_of(u: Unit, kind: StringName) -> float:
	return u.stat(&"recall", [kind] as Array[StringName]) + u.stat(&"surveyor" if kind == PLACE else &"spy")


# What u recalls of one kind, newest last: the long-term, then the short-term (where a key is in both, the short one, which is fresher).
# `tier` &"short" or &"long" asks for one only.
static func recalled(u: Unit, kind: StringName, tier := &"") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in all(u, tier):
		if m.kind == kind:
			out.append(m)
	return out


static func all(u: Unit, tier := &"") -> Array[Dictionary]:
	if tier == &"short":
		return u.recalls
	if tier == &"long":
		return u.long_recalls
	var out: Array[Dictionary] = []
	for m in u.long_recalls:
		if not u.recalls.any(func(s: Dictionary): return s.key == m.key):
			out.append(m)
	out.append_array(u.recalls)
	return out


static func any(u: Unit) -> bool:
	return not (u.recalls.is_empty() and u.long_recalls.is_empty())


# u takes in what it can see: the special ground and locales within its sight, the squads of others in it. Called as its
# side's turn ends. The work is the sight's area (cells_near()), and nothing for a unit that has no slots.
static func take(b: Battle, u: Unit) -> void:
	if u.forgotten() or not u.is_alive():
		return
	Unit.begin_read()  # it only reads (what it keeps is in u.recalls): each unit's effects and its side's eyes are found once, not for every foe and tile
	var places := place_slots(u)
	var forces := force_slots(u)
	if places > 0:
		_take_places(b, u, places)
	if forces > 0:
		_take_forces(b, u, forces)
	_trim(u.recalls, PLACE, places)
	_trim(u.recalls, FORCE, forces)
	Unit.end_read()


static func _take_places(b: Battle, u: Unit, cap: int) -> void:
	var reach := b.perception_range(u)
	var seen := b.cells_near(u.cell, reach if reach >= 0.0 else tuning().sight)
	seen.sort_custom(func(x: Vector2i, y: Vector2i): return Vector2(x).distance_to(Vector2(u.cell)) < Vector2(y).distance_to(Vector2(u.cell)))
	var d := detail(u, PLACE)
	var plain_special := special(Battle.PLAIN)
	b.known_ground(u, u.cell)  # marks what u sees as explored, as the first look at a tile does
	var held := recalled(u, PLACE).size()  # only a note changes it: counted again then, not per cell (it merges both tiers: slow)
	for c in seen:
		var l := b.locale_at(c)
		if l:
			note(u, {kind = PLACE, key = "locale:" + l.name, name = l.name, cell = l.center(), detail = d}, b.turns_begun)
			held = recalled(u, PLACE).size()
			continue
		# known_ground() is the ground or plain: it reads the tile's visibility (slow), so only special ground is asked (what plain holds is the same)
		var t: Terrain = Battle.PLAIN if not (plain_special or special(b.terrain(c))) else b.known_ground(u, c)
		if special(t) and not _has(u, PLACE, t.name, c, maxi(1, fuzz(d))):
			note(u, {kind = PLACE, key = "tile:%s:%d,%d" % [t.name, c.x, c.y], name = t.name, cell = c, detail = d, bad = t.is_trap() or not t.afflicts.is_empty()}, b.turns_begun)
			held = recalled(u, PLACE).size()
		if held > cap + seen.size():
			break


static func _take_forces(b: Battle, u: Unit, _cap: int) -> void:
	var groups := {}
	for o: Unit in b.units.values():
		if o == u or not o.is_alive() or Faction.friends(u.faction, o.faction) or b.in_range(u, o) < 1:
			continue
		var key := Squad.key(o)
		groups.get_or_add(key, []).append(o)
	var d := detail(u, FORCE)
	for key in groups:
		var g: Array = groups[key]
		var at := Vector2.ZERO
		var share := 0.0
		for o: Unit in g:
			at += Vector2(o.cell)
			share += o.hp / float(maxi(o.max_hp, 1))
		var name := Squad.label(g[0])
		note(u, {kind = FORCE, key = key, name = name, cell = Vector2i((at / g.size()).round()), count = g.size(), share = share / g.size(), detail = d}, b.turns_begun)


# What a unit on u's side that leads it carries: the player's unit, and each squad's commander (AI._commander()). These get word of
# forces past their own sight (reach()).
static func leaders(b: Battle, side: Faction) -> Array[Unit]:
	var out: Array[Unit] = []
	var squads := {}
	for u: Unit in b.members(side):
		if not u.is_alive():
			continue
		if u == b.player:
			out.append(u)
		if u.squad != &"":
			squads.get_or_add(u.squad, []).append(u)
	for g: Array in squads.values():
		var c := AI._commander(g, b)
		if c != null and c not in out:
			out.append(c)
	return out


# Leaders' reach (w35): after commanding, a leader hears of the forces beyond its own sight from the allies near it: only from allies
# within its charisma mod in tiles (as it commands them: Command.rank_of()), only of forces within its charisma total in tiles. What an
# ally recalls (either tier) of a force that far from the leader and past its perception range is kept among the leader's recalls as
# the ally told it (its own slots trim them). Returns how many forces were told. Nothing where sight isn't limited: it sees all.
static func reach(b: Battle, leader: Unit) -> int:
	var sight := b.perception_range(leader)
	if sight < 0.0 or not leader.is_alive() or leader.forgotten():
		return 0
	var near := maxi(Command.rank_of(leader), 0)
	var far := roundi(leader.stat(&"charisma"))
	var told := 0
	for a: Unit in b.members(leader.faction):
		if a == leader or not a.is_alive() or Command.tiles(leader.cell, a.cell) > near:
			continue
		for m in all(a):
			if m.kind != FORCE:
				continue
			var d := Vector2(m.cell).distance_to(Vector2(leader.cell))
			var said := shared(b, a, leader, m)
			if d > sight and d <= far and not said.is_empty():
				note(leader, said, m.since)
				told += 1
	_trim(leader.recalls, FORCE, force_slots(leader))
	return told


# Gossip (Tea Talk): `from` tells `to` what it recalls, places and forces both, kept among its short-term recalls as told (its
# own slots trim them). Returns how many were new to it.
static func tell(from: Unit, to: Unit, b: Battle = null) -> int:
	var fresh := 0
	for m in all(from):
		var said := shared(b, from, to, m)
		if said.is_empty():
			continue
		if not to.recalls.any(func(x: Dictionary): return x.key == m.key) and not to.long_recalls.any(func(x: Dictionary): return x.key == m.key):
			fresh += 1
		note(to, said, m.since)
	_trim(to.recalls, PLACE, place_slots(to))
	_trim(to.recalls, FORCE, force_slots(to))
	return fresh


# What `from` passes on of recall m to `to` (the user, 2026-12-08: "units with poor charisma share a lower level of their insights with others, if
# any at all"): a copy told at less detail the poorer its charisma (Judgement.shares(): `share_drop` of detail per level short), nothing ({}) from the
# very poor. A Sycophant tells of a force as weaker than it is (its count and condition, as much less as it tells a foe weaker: Perception.skew() told power) unless `to`'s wisdom
# sees through it (Perception.sees_through(); needs the battle, for the turn). The one place a recall is said, for reach(), tell() and Scout.
static func shared(b: Battle, from: Unit, to: Unit, m: Dictionary) -> Dictionary:
	var drop := Judgement.shares(from)
	if drop < 0:
		return {}
	var out := m.duplicate()
	out.detail = m.detail - drop * JudgementTuning.current().share_drop
	if b != null and from.tempered(&"sycophant") and m.kind == FORCE and from != to and not Perception.sees_through(b, to, from, m.key):
		var k := Perception.skew(from, &"power", Perception.FOE, true)
		out.count = maxi(1, roundi(m.count * k))
		out.share = m.share * k
	return out


# Keep m among u's recalls (the same key: updated in place and made newest).
static func note(u: Unit, m: Dictionary, now: int) -> void:
	m.since = now
	_keep(u.recalls, m)


# Keep m among u's long-term recalls too (a report that is not a thing seen on the spot: Scout).
static func keep_long(u: Unit, m: Dictionary) -> void:
	_keep(u.long_recalls, m)


static func _keep(store: Array[Dictionary], m: Dictionary) -> void:
	for i in store.size():
		if store[i].key == m.key:
			store.remove_at(i)
			break
	store.append(m)


static func _has(u: Unit, kind: StringName, what: String, c: Vector2i, within: int) -> bool:
	for m in u.recalls:
		if m.kind == kind and m.name == what and Vector2(m.cell).distance_to(Vector2(c)) <= within:
			return true
	return false


# Past its slots, the oldest of a kind go first.
static func _trim(store: Array[Dictionary], kind: StringName, cap: int) -> void:
	var over := store.filter(func(m: Dictionary): return m.kind == kind).size() - cap
	var i := 0
	while over > 0 and i < store.size():
		if store[i].kind == kind:
			store.remove_at(i)
			over -= 1
		else:
			i += 1


# How many tiles off a recalled place is, at detail d.
static func fuzz(d: int) -> int:
	return maxi(0, tuning().fuzz - d)


# A force's number as u tells it: to the nearest COUNT_STEP - detail (a handful, fewer than that, is counted).
static func count(m: Dictionary) -> int:
	var step := maxi(1, tuning().count_step - m.detail)
	if m.count < step:
		return m.count  # a handful is counted
	return maxi(1, roundi(m.count / float(step)) * step)


# Its condition as u tells it: the HP share to the nearest 1/(CONDITION_STEPS + detail).
static func condition(m: Dictionary) -> float:
	var n := maxf(1.0, float(tuning().condition_steps + m.detail))  # a detail told below none (a poor speaker's) still leaves whole, half, spent
	return roundf(m.share * n) / n




# How dreadful tile c is to u by what it recalls: a remembered harmful place (a trap, ground that afflicts) within its fuzz of c, as
# dread() weighs a known trap (Battle._route(), only for ground it can't make out now). 0 with nothing recalled.
static func dread(u: Unit, c: Vector2i) -> float:
	for m in all(u):
		if m.kind == PLACE and m.get(&"bad", false) and Vector2(m.cell).distance_to(Vector2(c)) <= maxf(fuzz(m.detail), 0.0) + 0.5:
			return Battle.SUSPECT_TILES
	return 0.0


# What the forces u recalls add to the price of ending a walk on c: `toward` (-1 it seeks them: a bold temper, 1 it shuns them,
# 0 neither) times PULL, falling off to nothing at PULL_REACH tiles from where each was left (AI._approach()).
static func pull(u: Unit, c: Vector2i, toward: int) -> float:
	if toward == 0:
		return 0.0
	var n := 0.0
	for m in all(u):
		if m.kind == FORCE:
			n += clampf(1.0 - Vector2(m.cell).distance_to(Vector2(c)) / tuning().pull_reach, 0.0, 1.0)
	return toward * tuning().pull * n


# Put what u recalls in the short term aside (Brain Drain) and take it back, under what it learned meanwhile.
static func set_aside(u: Unit) -> Array[Dictionary]:
	var out := u.recalls
	u.recalls = []
	return out


static func give_back(u: Unit, kept: Array[Dictionary]) -> void:
	var now := u.recalls
	u.recalls = kept
	for m in now:
		note(u, m, m.since)
	_trim(u.recalls, PLACE, place_slots(u))
	_trim(u.recalls, FORCE, force_slots(u))
