extends SceneTree

# How often concealment and lies hold, by the viewer's wisdom and the trickster's rank and stat (docs/plans/w76-perception-balance.md).
# Not in the suite. Run:
#   godot --headless --path . -s Tests/sims/perception_sim.gd -- [hide] [lie] [front] [fight] [n=4] [rounds=4]
# hide   10 viewers (the 12 classes in turn, wisdom W) face 10 Rogues 4 tiles off, each with Hide rank R at dex D (re-hidden each round).
#        Each round every viewer looks harder (Battle._look_harder(): doubt, inspect), then every pair is read. Prints the share of
#        pairs where the hider holds (not located: Read.located()) and where its identity holds (net < 0), over rounds 1..rounds.
# lie    6 Bards with Disguise Self rank R at cha C, 6 foes of wisdom W 4 tiles off: the share of pairs deceived, round by round
#        as the foes look harder (doubt() grows suspicion).
# front  the same with Personify rank R (a front), viewers allied (Conspire on and off) and foes: the share deceived.
# vanish Vanishing Act by rank, cha 10 / 16 and viewer wisdom, as hide (Hide III dex 16 holds 1.00 against wis 10-12).
# fight  win rates: 10 Rangers (wis W) against 10 Rogues with Hide on their bar (dex 16); 6 Bards (cha 16, Disguise Self II and
#        Personify II) against 6 Clerics (wis W). Both sides by the AI for `rounds` x 3 rounds; a win: the other side down, or more standing.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const ROLES := ["fighter", "ranger", "mage", "cleric", "rogue", "bard", "berserker", "paladin", "druid", "warlock", "wizard", "sorcerer"]

var n := 4
var rounds := 4


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var which: Array[String] = []
	for a in args:
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("rounds="):
			rounds = int(a.substr(7))
		elif a in ["hide", "lie", "front", "fight", "vanish"]:
			which.append(a)
		elif a.begins_with("flags="):  # (while PerceptionTuning had its w76 switches: the before/after of card 5)
			for k in ["wis_in_net", "cha_in_trick", "rank_deceives", "one_defeat"]:
				PerceptionTuning.current().set(k, a == "flags=on")
	if which.is_empty():
		which = ["hide", "lie", "front", "fight", "vanish"]
	var probe: Variant = load(FIELD_SCRIPT).new()
	probe.isolate()
	if "vanish" in which:  # Vanishing Act (concealment and trickery per rank) by a cha-10 and a cha-16 specialist, as hide
		for c in [10, 16]:
			for rank in [1, 2, 3]:
				for w in [10, 12, 14]:
					await _hide(w, rank, c, &"vanishing_act", &"charisma")
	if "hide" in which:
		for d in [10, 16]:
			for rank in [1, 2, 3]:
				for w in [10, 12, 14]:
					await _hide(w, rank, d)
	if "lie" in which:
		for c in [14, 16]:
			for rank in [1, 2, 3]:
				for w in [8, 10, 12, 14]:
					await _lie(w, rank, c, &"disguise_self", false)
	if "front" in which:
		for c in [12, 14]:
			for rank in [1, 3]:
				for w in [8, 10, 12, 14]:
					await _lie(w, rank, c, &"persona", true)
	if "fight" in which:
		for w in [10, 14]:
			await _fight(w, true)
			await _fight(w, false)
	probe.clean_up()
	quit()


func _role(i: int) -> Resource:
	return load("res://Roles/%s.tres" % ROLES[i % ROLES.size()])


func _hide(w: int, rank: int, dex: int, skill_id := &"hide", stat := &"dexterity") -> void:
	var out := []
	for watched in [false, true]:
		var held := 0.0
		var masked := 0.0
		var pairs := 0
		var hide: Skill = load("res://Skills/%s.tres" % skill_id)
		for seed in n:
			var f: Variant = load(FIELD_SCRIPT).new()
			await f.open(self, seed, 24, 24)
			var viewers: Array[Unit] = []
			var hiders: Array[Unit] = []
			for i in 10:
				var h: Unit = f.add(f.nemes, load("res://Roles/rogue.tres"), Vector2i(8, 2 + i * 2), "H%d" % i)
				h.set(stat, dex)
				h.learned.append(f.slot(hide, rank)); h.sync_bar()
				f.roomy(h, 1)
				h.refresh()
				hiders.append(h)
			f.b.end_turn()
			if not watched:  # hidden before the viewers came: nobody watched it hide
				for h in hiders:
					f.b.cast(h, hide, h)
			for i in 10:
				var v: Unit = f.add(f.lancin, _role(i + seed), Vector2i(4, 2 + i * 2), "V%d" % i)
				v.wisdom = w
				v.refresh()
				viewers.append(v)
			for r in rounds:
				if watched:  # the hiders' turn: they hide (again) in the viewers' sight
					for h in hiders:
						f.b.cast(h, hide, h)
				f.b.end_turn()  # the viewers' turn: each looks harder as it starts (Battle._look_harder())
				for v in viewers:
					for h in hiders:
						var rd: Read = f.b.read(v, h)
						pairs += 1
						held += 0.0 if rd.located() else 1.0
						masked += 1.0 if rd.net < 0 else 0.0
				f.b.end_turn()
			f.close()
			await process_frame
		out.append("%s holds=%.2f masked=%.2f" % ["watched" if watched else "unseen", held / pairs, masked / pairs])
	print("SIM %s rank=%d %s=%d wis=%d %s" % [skill_id, rank, stat.substr(0, 3), dex, w, " ".join(out)])


# Liars (Bards) with `skill` at `rank` and cha `cha` against 6 viewers of wis `w`: the share deceived each round. `front`: also allies.
func _lie(w: int, rank: int, cha: int, skill_id: StringName, front: bool) -> void:
	var skill: Skill = load("res://Skills/%s.tres" % skill_id)
	var conspire: Skill = load("res://Skills/conspire.tres")
	var sides := {&"foe": [], &"ally": [], &"ally_conspire": []} if front else {&"foe": []}
	for side: StringName in sides:
		var per_round: Array[float] = []
		per_round.resize(rounds)
		per_round.fill(0.0)
		for seed in n:
			var f: Variant = load(FIELD_SCRIPT).new()
			await f.open(self, seed, 24, 24)
			var viewers: Array[Unit] = []
			var liars: Array[Unit] = []
			for i in 6:
				var l: Unit = f.add(f.nemes if side == &"foe" else f.lancin, load("res://Roles/bard.tres"), Vector2i(8, 2 + i * 3), "L%d" % i)
				l.charisma = cha
				l.learned.append(f.slot(skill, rank)); l.sync_bar()
				if side == &"ally_conspire":
					l.learned.append(f.slot(conspire, 1)); l.sync_bar()
				f.roomy(l, 2)
				l.refresh()
				liars.append(l)
			f.b.turn = liars[0].faction
			for l in liars:  # disguised before the viewers came: nobody watched (Battle.investigate())
				if not skill.passive:
					f.b.cast(l, skill, l)
			f.b.turn = f.lancin
			for i in 6:
				var v: Unit = f.add(f.lancin, _role(i + seed), Vector2i(4, 2 + i * 3), "V%d" % i)
				v.wisdom = w
				v.refresh()
				viewers.append(v)
			for r in rounds:
				for k in 2:  # the liars' turn (it disguises itself again once it lapses, in sight), then the viewers' (each looks harder at a foe as it starts)
					f.b.end_turn()
					for l in liars:
						if not skill.passive and f.b.turn == l.faction and not l.timed.keys().any(func(e: Effect): return e in skill.effects):
							f.b.cast(l, skill, l)
				var fooled := 0
				for v in viewers:
					for l in liars:
						fooled += 1 if f.b.read(v, l).deceived else 0
						if OS.get_cmdline_user_args().has("debug") and l == liars[0]:
							print("  r%d %s->%s trick=%.1f bare=%.1f recon=%.1f defeated=%.1f familiar=%s exposed=%d clout=%d suspects=%d deceived=%s" % [r, v.name, l.name, Perception.trick_rank(l, v, f.b), Perception.trick_rank(l, v, f.b, null, false), Perception.recon_rank(v, Perception.sizing(l)), Perception.defeated(l, v, f.b), Memories.familiar(v, l), l.exposed, l.clout(v.faction), v.suspects(l), f.b.read(v, l).deceived])
				per_round[r] += float(fooled) / (viewers.size() * liars.size()) / n
			f.close()
			await process_frame
		var mean: float = per_round.reduce(func(a, x): return a + x, 0.0) / rounds
		print("SIM %s rank=%d cha=%d wis=%d viewer=%s fooled=%.2f by_round=%s" % [skill_id, rank, cha, w, side, mean, ",".join(per_round.map(func(x): return "%.2f" % x))])


# Win rates (see the header). hiders: Rangers vs Rogues with Hide; else Bards (Disguise Self, Personify) vs Clerics.
func _fight(w: int, hiders: bool) -> void:
	var wins := 0.0
	var left := 0.0
	var hide: Skill = load("res://Skills/hide.tres")
	var disguise: Skill = load("res://Skills/disguise_self.tres")
	var persona: Skill = load("res://Skills/persona.tres")
	var size := 10 if hiders else 6
	for seed in n:
		var f: Variant = load(FIELD_SCRIPT).new()
		await f.open(self, seed, 28, 24)
		for i in size:
			var v: Unit = f.add(f.lancin, load("res://Roles/%s.tres" % ("ranger" if hiders else "cleric")), Vector2i(3, 1 + i * 2), "V%d" % i, 2)
			v.wisdom = w
			v.refresh()
			var t: Unit = f.add(f.nemes, load("res://Roles/%s.tres" % ("rogue" if hiders else "bard")), Vector2i(13, 1 + i * 2), "T%d" % i, 2)
			if hiders:
				t.dexterity = 16
				t.learned.append(f.slot(hide, 3)); t.sync_bar()
			else:
				t.charisma = 16
				t.learned.append(f.slot(disguise, 2)); t.sync_bar()
				t.learned.append(f.slot(persona, 2)); t.sync_bar()
			f.roomy(t, 2)
			t.refresh()
			if hiders:
				f.b.cast(t, hide, t)
			else:
				f.b.cast(t, disguise, t)
		for r in rounds * 3:
			f.play(f.lancin)
			f.play(f.nemes)
			if f.b.members(f.lancin).is_empty() or f.b.members(f.nemes).is_empty():
				break
		var mine: int = f.b.members(f.nemes).filter(func(u: Unit): return u.is_alive()).size()
		var theirs: int = f.b.members(f.lancin).filter(func(u: Unit): return u.is_alive()).size()
		wins += 1.0 if mine > theirs else (0.5 if mine == theirs else 0.0)
		left += mine - theirs
		f.close()
		await process_frame
	print("SIM fight %s wis=%d trickster_win=%.2f standing_diff=%.1f (seeds %d)" % ["rogues-hide" if hiders else "bards-lie", w, wins / n, left / n, n])
