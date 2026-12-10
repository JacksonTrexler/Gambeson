extends Test

# A player party on auto clearing a low-difficulty dungeon (the user, 2026-12-10 F189: "parties with a good build for a specific scenario
# should be able to clear lower to medium difficulty dungeons with minimal oversight and risk"). Not a test itself: Tests/auto_battle_test.gd
# runs it (a few seeds in the suite; `AUTO_N=30 godot --headless --path . -s Tests/run.gd -- auto_battle.test_party_clears` for the win rate).
# The Meadows' demons (the Rift formation: an Undine and its Sirens, scaled by difficulty) come in `waves` on one open field, the next once the
# last is down; the party (Fighter, Cleric, Ranger, Mage at level 1, `skills` skills each) keeps its wounds between them. The side acts as the
# HUD's auto battle does: a Command with auto_party, the leader then Command.idle(), AI.act each.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const FORMATION := "res://Formations/dog_pack.tres"
const FIELD := Vector2i(30, 16)
const GAP := 9  # tiles between the party and each wave
const PARTY := ["fighter", "cleric", "ranger", "mage"]


# One seeded run. Returns {won, waves, alive, rounds, foe_turns}: `foe_turns` the turns the foes took, a count a wave (one that
# never gets its turn, as when its side had fallen out of the turn order, is 0). `formation` is the waves' Formation resource path.
func run(t: SceneTree, seed: int, waves := 1, d := 1.0, skills := 4, rounds := 25, formation := FORMATION) -> Dictionary:
	var f: Variant = load(FIELD_SCRIPT).new()
	await f.open(t, seed, FIELD.x, FIELD.y)
	var form: Formation = load(formation)
	var party: Array[Unit] = []
	for i in PARTY.size():
		party.append(f.add(f.lancin, load("res://Roles/%s.tres" % PARTY[i]), Vector2i(2, 4 + i * 2), PARTY[i], skills))
	var command := Command.new(f.b, party[0])
	command.auto_party = true
	var wave := 0
	var spent := 0
	var foe_turns: Array[int] = []
	while wave < waves and not f.b.members(f.lancin).is_empty():
		f.b.phase = Battle.Phase.TURNS  # the last wave ended the fight: the next one reopens it
		var front := 0  # each wave comes at the party's front, GAP tiles on
		for p in party:
			if p.is_alive():
				front = maxi(front, p.cell.x)
		front = mini(front, FIELD.x - GAP - 3)
		var roster := form.roster(d)
		for i in roster.size():
			var u: Unit = f.b.summon(roster[i], f.nemes, Vector2i(front + GAP + i / 3, 4 + (i % 3) * 3))
			if u:
				for p in party:
					f.b.sighted(f.nemes, p, p.cell)
					f.b.sighted(f.lancin, u, u.cell)
		var r := 0
		foe_turns.append(0)
		while r < rounds and f.b.phase == Battle.Phase.TURNS and not f.b.members(f.nemes).is_empty() and not f.b.members(f.lancin).is_empty():
			f.b.turn = f.lancin
			command.new_turn()
			var acting: Array[Unit] = []
			if party[0].is_alive():
				acting.append(party[0])
			acting.append_array(command.idle())
			for u in acting:
				if u.is_alive():
					AI.act(f.b, u)
			f.b.end_turn()
			if f.b.phase == Battle.Phase.TURNS and f.b.turn == f.nemes:
				for u in f.b.members(f.nemes):
					AI.act(f.b, u)
				foe_turns[-1] += 1
				f.b.end_turn()
			r += 1
		spent += r
		if not f.b.members(f.nemes).is_empty():
			break
		wave += 1
	var out := {won = wave >= waves and not f.b.members(f.lancin).is_empty(), waves = wave, alive = f.b.members(f.lancin).size(), rounds = spent, foe_turns = foe_turns}
	f.close()
	return out
