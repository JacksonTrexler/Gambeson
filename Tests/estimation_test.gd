extends Test

# The estimation skews (Perception.skew(): the one hook; Modest, Insolent, Arrogant, Bleeding heart, and Sycophant's tale: judgement_test;
# TemperTuning.modifiers; w37, docs/plans/w37-estimation.md). One table: each probe is an estimate the AI or the forecast makes, each
# temper's column the way it should move (-1 lower, +1 higher, 0 untouched) against an honest unit's. Rank scales it (Bio.modifier()).

var hit: Skill = load("res://Skills/strike.tres")

# probe -> {temper: direction}
const TABLE := {
	&"foe_stats": {&"insolent": -1},  # the stats it makes out on a foe (Read.stats)...
	&"ally_stats": {&"insolent": -1},  # ...and on an ally
	&"foe_defense": {&"insolent": -1},  # the Defense it takes a foe to have (the hit chance, the forecast and the AI both)
	&"foe_hp": {},  # a foe's HP is read as it is
	&"ally_hp": {&"bleeding_heart": -1},  # an ally's HP: seems more wounded
	&"own_blow": {&"arrogant": 1},  # what its own blow is expected to do (Prediction.read(): the forecast; AI.score())
	&"afford": {&"modest": 1},  # AP it must hold, once it has begun spending, to think it can pay (Battle.can_afford(believed))
}
const TEMPERS: Array[StringName] = [&"modest", &"insolent", &"arrogant", &"bleeding_heart"]


func probe(what: StringName) -> float:
	var u := v(1)
	match what:
		&"foe_stats":
			return b.read(u, v(3)).stats[&"strength"]
		&"ally_stats":
			return b.read(u, v(2)).stats[&"strength"]
		&"foe_defense":
			return b.read(u, v(3)).defense
		&"foe_hp":
			return b.read(u, v(3)).hp
		&"ally_hp":
			return b.read(u, v(2)).hp
		&"own_blow":
			return Prediction.read(u, 10.0, 10.0, 1.0, 0, &"power").hi
		&"afford":
			var cost := u.ap_cost(hit, u.funding(hit))
			u.moved = 1.0  # it has begun: not idle
			var need := 0.0
			while need < 3.0:  # how much more than the price it wants in hand
				u.ap.clear()
				u.ap.append(AP.new(cost * (1.0 + need)))
				if b.can_afford(u, hit, v(3), 0.0, true):
					break
				need += 0.05
			u.moved = 0.0
			return need
	return 0.0


func test_skews() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	for u in [v(1), v(2), v(3)]:
		sharp(u)
		u.strength = 14
	v(3).afflict(effect("defense", 12), 99)  # armor enough that a share of it is whole points
	var honest := {}
	for what in TABLE:
		honest[what] = probe(what)
	ok(honest[&"foe_stats"] == 14.0 and honest[&"afford"] == 0.0 and honest[&"own_blow"] == 10.0, "an honest unit reads things as they are (%s)" % [honest])
	for t in TEMPERS:
		v(1).bio = Bio.new()
		v(1).bio.behaviour = t
		for what in TABLE:
			var dir: int = TABLE[what].get(t, 0)
			var got := probe(what)
			ok(signf(got - honest[what]) == dir, "%s on %s: %s against %s (expected %d)" % [t, what, got, honest[what], dir])
	# a rank scales how far it is off (Bio.modifier()); and another's bio does not skew this unit's read
	v(1).bio = Bio.new()
	v(1).bio.behaviour = &"insolent"
	var rank1 := probe(&"foe_stats")
	v(1).bio.ranks[&"insolent"] = 3
	ok(probe(&"foe_stats") < rank1, "a higher rank underestimates more (%s, then %s)" % [rank1, probe(&"foe_stats")])
	v(1).bio = null
	v(2).bio = Bio.new()
	v(2).bio.behaviour = &"insolent"
	ok(probe(&"foe_stats") == honest[&"foe_stats"], "another unit's habit leaves this one's read alone")
	v(2).bio = null
	v(1).moved = 0.0
