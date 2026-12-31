extends SceneTree

# What exhaustion does to skill use in mock fights (the user, 2026-12-28: "are units considering exhaust cost / is exhaustion increasing cost of
# skill spam enough / for long enough"): seeded fights between two sides of random classes, each unit with `skills` random actives from its
# class's tree, all played by AI.act, as Tests/sims/skill_use.gd's open field. Every paid use (Unit.paid) is read as it is paid: what its costs
# were raised by (Exhaustion.begun), what it kept of what it does (Exhaustion.held), and whether it repeats a skill its unit already used that turn.
# Not in the suite. Prints one WEAR line:
#   godot --headless --path . -s Tests/sims/wear_watch.gd -- [n=20] [size=5] [skills=6] [rounds=25]
# uses: paid uses a fight; worn: share paid above fresh; bitten: share paid at the bite or past it (x1.5 and up); rate: mean cost multiplier;
# kept: mean share of what it does a use kept (Exhaustion.potency); repeat: share of uses that repeat a skill its unit used earlier that turn;
# lasting: mean own turns a skill used twice in a turn stays bitten after (pressure >= 1 as its unit's turns begin), up to 5.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const FIELD := Vector2i(24, 20)
const GAP := 8
const SKIP_ROLES := ["monster"]


func _initialize() -> void:
	var n := 20
	var size := 5
	var skills := 6
	var rounds := 25
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("size="):
			size = int(a.substr(5))
		elif a.begins_with("skills="):
			skills = int(a.substr(7))
		elif a.begins_with("rounds="):
			rounds = int(a.substr(7))
	var roles: Array[Resource] = []
	for fn in DirAccess.get_files_at("res://Roles"):
		if fn.ends_with(".tres") and fn.get_basename() not in SKIP_ROLES:
			roles.append(load("res://Roles/" + fn))
	var probe: Variant = load(FIELD_SCRIPT).new()
	probe.isolate()
	Stats.enabled = false
	Exhaustion.on = true
	var tally := {uses = 0, worn = 0, bitten = 0, rate = 0.0, kept = 0.0, repeat = 0, doubled = 0, lasting = 0}
	var picker := RandomNumberGenerator.new()
	for seed in n:
		picker.seed = seed * 31 + 7
		var f: Variant = load(FIELD_SCRIPT).new()
		await f.open(self, seed, FIELD.x, FIELD.y)
		Exhaustion.on = true
		var turn_used := {}  # unit -> {skill: uses this turn}
		var watch := {}  # [unit, skill] -> own turns left to watch (a skill used twice in a turn)
		for s in [[f.lancin, 2], [f.nemes, 2 + GAP]]:
			for i in size:
				var role: Resource = roles[picker.randi() % roles.size()]
				var u: Unit = f.add(s[0], role, Vector2i(s[1] + i / 5, 3 + (i % 5) * 3), "%s%d" % [s[0].name.left(1), i], 0)
				_learn(f, u, role, skills, picker)
				u.paid.connect(func(who: Unit, sk: Skill, _w: Exhaustion.Wear) -> void:
					if sk.passive:
						return
					var rate: float = who.exhaustion.begun.get(sk, 1.0)
					tally.uses += 1
					tally.worn += 1 if rate > 1.0001 else 0
					tally.bitten += 1 if rate >= 1.5 - 0.0001 else 0
					tally.rate += rate
					tally.kept += float(who.exhaustion.held.get(sk, 1.0))
					var mine: Dictionary = turn_used.get_or_add(who, {})
					if mine.get(sk, 0) > 0:
						tally.repeat += 1
						if mine[sk] == 1:
							tally.doubled += 1
							watch[[who, sk]] = 5
					mine[sk] = mine.get(sk, 0) + 1)
		for u: Unit in f.b.units.values():
			u.suspicion.clear()
			for t: Unit in f.b.units.values():
				if u.faction != t.faction and Perception.cover(f.b, t) == 0:
					f.b.sighted(u.faction, t, t.cell)
		for r in rounds:
			for side: Faction in [f.lancin, f.nemes]:
				f.b.turn = side
				for k: Array in watch.keys():  # its own turn begins: still bitten?
					var who: Unit = k[0]
					if who.faction != side or watch[k] <= 0:
						continue
					if is_instance_valid(who) and who.is_alive() and who.exhaustion.of(k[1]) >= 1.0 - 0.0001:
						tally.lasting += 1
						watch[k] -= 1
					else:
						watch[k] = 0
				for who: Unit in turn_used.keys():
					if is_instance_valid(who) and who.faction == side:
						turn_used[who] = {}
				f.play(side)
				if f.b.phase != Battle.Phase.TURNS:
					break
			if f.b.phase != Battle.Phase.TURNS:
				break
		f.close()
		await process_frame
	var u := maxf(tally.uses, 1.0)
	print("WEAR n=%d size=%d skills=%d uses=%.1f worn=%d%% bitten=%d%% rate=%.2f kept=%.3f repeat=%d%% lasting=%.2f" % [n, size, skills, tally.uses / float(n),
		roundi(100.0 * tally.worn / u), roundi(100.0 * tally.bitten / u), tally.rate / u, tally.kept / u, roundi(100.0 * tally.repeat / u),
		float(tally.lasting) / maxf(tally.doubled, 1.0)])
	probe.clean_up()
	quit()


# Up to `count` random actives from anywhere in the role's tree that it could pay for (as skill_use.gd's open field).
func _learn(f: Variant, u: Unit, role: Resource, count: int, picker: RandomNumberGenerator) -> void:
	var pool: Array[Skill] = []
	for s in role.offered():
		if s and not s.passive and not s.stub and (s.ap > 0.0 or s.hostile) and s not in pool and not u.learned.any(func(x: Slot): return x.skill == s):
			pool.append(s)
	var kept := 0
	var got := 0
	while got < count and not pool.is_empty():
		var s: Skill = pool.pop_at(picker.randi() % pool.size())
		got += 1
		if u.funding(s) != null:
			u.learned.append(f.slot(s))
			kept += 1
	if kept > 0:
		f.roomy(u, kept)
	u.sync_bar()
	u.refresh()
