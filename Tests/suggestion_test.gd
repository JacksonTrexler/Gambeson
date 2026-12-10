extends Test

# What a unit would prefer to do (Scripts/Suggestion.gd; Tuning/suggestion.tres; docs/plans/w38-suggestions.md; F184): the AI's planner as it reads the
# field, shown to the player; a commanded unit says less as the leader's cha and its own fall.

func ready() -> Command:
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(3, 3), v(3): Vector2i(9, 3), v(4): Vector2i(9, 5)})
	for u in [v(1), v(2)]:
		u.charisma = 14
		u.wisdom = 14
		u.refresh()
	sharp(v(2))
	return Command.new(b, v(1))


# A commanded unit points at the foe and the tile it would walk to; with a leader of low cha it gets less across (no tile, then no foe, a dimmer glow);
# the leader's own unit is not throttled.
func test_clarity_follows_leader_cha() -> void:
	var cmd := ready()
	var clear := Suggestion.make(b, v(2), cmd)
	ok(clear.foe != null and clear.tile != null and clear.foe in [v(3), v(4)], "clear: it names a foe and a tile")
	ok(Suggestion.make(b, v(1), cmd).clarity == INF, "the leader's own unit is not throttled")
	v(1).charisma = 8
	v(1).wisdom = 8
	v(1).refresh()
	var faint := Suggestion.make(b, v(2), cmd)
	ok(faint.clarity < clear.clarity and faint.share < clear.share, "a poor leader hears less (%.2f -> %.2f)" % [clear.clarity, faint.clarity])
	ok(faint.tile == null and faint.foe != null, "too faint to say where to go, still able to name a foe")
	v(1).charisma = 1
	v(1).refresh()
	v(2).charisma = 1
	v(2).refresh()
	ok(Suggestion.make(b, v(2), cmd).empty(), "and below that, nothing at all")


# A sound suggestion followed earns the leader trust (the bond), once a turn; planning spends none of the unit's guesses.
func test_trust_and_no_spend() -> void:
	var cmd := ready()
	v(2).intelligence = 16
	v(2).refresh()
	var left := b.prediction.left(v(2), &"strength")
	var steps := b.prediction.left(v(2), Prediction.MOVE)
	var s := Suggestion.make(b, v(2), cmd)
	ok(s.tile != null, "it has a tile")
	b.move(v(3), Vector2i(4, 3))
	var near := Suggestion.make(b, v(2), cmd)
	ok(near.foe == v(3) and near.foe_skill != null and near.tile == null, "a foe in reach: strike it, no walking")
	ok(b.prediction.left(v(2), &"strength") == left and b.prediction.left(v(2), Prediction.MOVE) == steps, "planning spends no guesses")
	s.sound[&"tile"] = true
	var was := b.bonds.of(v(1), v(2))
	ok(not s.follow(b, cmd, s.tile + Vector2i(1, 0)), "somewhere else: no trust")
	ok(s.follow(b, cmd, s.tile) and b.bonds.of(v(1), v(2)) > was, "its sound tile: the bond grows")
	ok(not s.follow(b, cmd, s.tile), "once a turn")
	s.sound[&"tile"] = false
	v(2).remove_meta(&"trusted_at")
	ok(not s.follow(b, cmd, s.tile), "an unsound one earns nothing")


# With nobody to mend, a unit with a boon (a buff) points at the ally lacking it, not one that has it.
func test_boon() -> void:
	var cmd := ready()
	v(2).intelligence = 16
	v(2).refresh()
	v(2).learned.append(slot(load("res://Skills/rally.tres")))
	v(2).sync_bar()
	var s := Suggestion.make(b, v(2), cmd)
	ok(s.friend == v(1) and s.friend_skill == load("res://Skills/rally.tres"), "a boon: the ally lacking it (%s)" % [s.friend])
	ok(AI._gives(v(2)).has(load("res://Skills/rally.tres")), "Rally is a boon the planner gives")
