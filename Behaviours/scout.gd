extends Behaviour

# Scout, aimed at a tile (its direction from the caster): the caster Departs (Departure: off the field, Battle.stow()), visits
# the nearest of the squads of others off screen (Meadows.squads) within a cone of that direction - rank of them (Tuning/scout.tres) - and
# is back after its travel time: the tiles it travels (out through each, and home) / (its dexterity + rank x its dexterity mod) turns,
# at least one. It then reports what it saw of each squad as a recall of a force (Memories) in both tiers, short and long, at a
# detail of its rank: where it was and how many, as the squad stood when it set out. Rank is rank impact (squads, detail, speed).


# The squads off screen that stand against `by`, in the direction of `cell` from it (inside the cone), nearest first.
static func squads_toward(b: Battle, by: Unit, cell: Vector2i) -> Array[Squad]:
	var out: Array[Squad] = []
	var meadows := b.get_node_or_null("Meadows")
	var way := Vector2(cell - by.cell)
	if meadows == null or way == Vector2.ZERO:
		return out
	for s: Squad in meadows.squads:
		var to := Vector2(s.cell - by.cell)
		if not s.exploded and not Faction.friends(by.faction, s.faction) and (to == Vector2.ZERO or rad_to_deg(absf(way.angle_to(to))) <= ScoutTuning.current().cone):
			out.append(s)
	out.sort_custom(func(x: Squad, y: Squad): return Vector2(x.cell - by.cell).length() < Vector2(y.cell - by.cell).length())
	return out


# Who hears the report: the scout, and (ScoutTuning.report_up) its squad's commander and its party's leader, alive and not the scout.
static func recipients(b: Battle, scout: Unit) -> Array[Unit]:
	var out: Array[Unit] = [scout]
	if not ScoutTuning.current().report_up:
		return out
	var squad: Array = b.members(scout.faction).filter(func(m: Unit): return m.is_alive() and scout.squad != &"" and m.squad == scout.squad)
	for up: Unit in [AI._commander(squad, b), scout.follows]:
		if up != null and is_instance_valid(up) and up.is_alive() and up not in out:
			out.append(up)
	return out


# How many of them rank takes in.
static func visits(rank: int) -> int:
	return maxi(1, roundi(rank * ScoutTuning.current().squads_per_rank))


# The tiles from `from` through each stop in turn (and, a round trip, home again).
static func tiles(from: Vector2i, stops: Array[Vector2i]) -> float:
	var at := from
	var sum := 0.0
	for c in stops:
		sum += Vector2(c - at).length()
		at = c
	if ScoutTuning.current().round_trip:
		sum += Vector2(from - at).length()
	return sum


# Its turns away: tiles / (dex total + rank x dex mod), whole turns up, the least min_turns. A unit that can't move at all takes as long as it could.
static func travel_time(travelled: float, dex: float, dex_mod: float, rank: int) -> int:
	var speed := maxf(dex + rank * dex_mod, 1.0)
	return maxi(ScoutTuning.current().min_turns, ceili(travelled / speed))


func tile_target() -> StringName:
	return &"tile"


func fits_at(b: Battle, caster: Unit, cell: Vector2i, _fall := false) -> bool:
	return not squads_toward(b, caster, cell).is_empty()


func apply_at(c: Cast, cell: Vector2i) -> void:
	var u := c.caster
	var rank := c.impact_rank()
	var seen := squads_toward(c.battle, u, cell).slice(0, visits(rank))
	if seen.is_empty():
		return
	var stops: Array[Vector2i] = []
	var report: Array[Dictionary] = []
	for s: Squad in seen:
		stops.append(s.cell)
		report.append({kind = Memories.FORCE, key = String(s.id), name = s.name, cell = s.cell, count = s.size(), share = 1.0, detail = roundi(rank * ScoutTuning.current().detail_per_rank), since = c.battle.turns_begun})
	var away := travel_time(tiles(u.cell, stops), u.stat(&"dexterity"), u.mod(&"dexterity"), rank)
	var now := c.battle.turns_begun
	Departure.start(c.battle, u, away, func(back: Unit):
		for to in recipients(c.battle, back):
			for m in report:
				var said := m.duplicate() if to == back else Memories.shared(c.battle, back, to, m)  # to others, a poor speaker's word is thinner (Memories.shared())
				if not said.is_empty():
					Memories.note(to, said.duplicate(), now)
					Memories.keep_long(to, said.duplicate()))


func unfit() -> String:
	return "No squads that way"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "squads scouted")


func describe(rank: int) -> String:
	return "Aimed at a tile, the caster Departs: it leaves the field, visits the nearest {r:%d} squad%s of others off screen in that direction, and is back after its travel time, the tiles it travels there and home / (its dexterity + {r:%d} x its dexterity mod) turns. It then reports what it saw of each as a recall of a force, short and long term, at detail {r:%d}" % [visits(rank), Prep.s(visits(rank)), rank, rank]


func describe_as(c: Cast) -> String:
	return describe(c.impact_rank())


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Scouts"
	p.add("departing to look ahead")
