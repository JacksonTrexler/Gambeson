extends Test

# Concealment, recon, trickery and Persona; traps, Darkstone, Darkvision, Tonefoolery, the Siren,
# and an AI that acts on what it perceives. Trap at (5,4); the Siren starts on a wet rock at (8,6).

const TRAP := Vector2i(5, 4)
var trap: Terrain = load("res://Terrain/trap.tres")
var darkstone: Skill = load("res://Skills/darkstone.tres")
var darkvision: Skill = load("res://Skills/darkvision.tres")
var glamour: Skill = load("res://Skills/glamour.tres")


func siren() -> Unit:
	return b.get_node("Units/Siren")


func icor() -> Unit:
	return b.get_node("Units/Icor")


func test_trap_reads() -> void:
	var r := b.read(v(1), TRAP)
	ok(r.net == -2 and r.name == "Grass" and r.hint == "disturbed earth?", "recon 0 vs concealment 2: looks like grass, 'disturbed earth?'")
	ok(r.cost == null and r.worth == null and r.aura == -1 and not r.known_bad(), "...with an ominous vibe but nothing known")
	ok(b.read(v(3), TRAP).net == -2, "Wary I gives 0.5 trap recon, rounded down at luck 0")
	v(3).learned[0].rank = 2
	ok(b.read(v(3), TRAP).net == -1 and b.read(v(3), TRAP).hint == "", "Wary II (recon 1): -1, no details")
	v(3).learned[0].rank = 4
	var r4 := b.read(v(3), TRAP)
	ok(r4.net == 0 and r4.name == "Spike Trap" and r4.cost == 1 and r4.known_bad(), "Wary IV (recon 2): its name, and that it's a trap")
	v(3).learned[0].rank = 6
	ok(b.read(v(3), TRAP).worth == -1, "Wary VI (recon 3): known bad ground")
	v(1).afflict(effect("recon", -1), 9)
	ok(b.read(v(1), TRAP).hint == "a prickle of unease", "-3: only a vibe")
	v(1).afflict(effect("recon", -2), 9)
	var r_4 := b.read(v(1), TRAP)
	ok(r_4.net <= -4 and r_4.name == "Grass" and r_4.aura == null and r_4.hint == "", "-4: just grass")
	var plain := b.read(v(2), Vector2i(0, 0))
	ok(plain.net == 0 and plain.name == "Grass" and plain.cost == 1 and plain.trap == false, "plain ground: no surprises")


func test_trap_springs() -> void:
	trap.dice = Vector2i(4, 1)  # always 4
	stage(lancin, {v(1): Vector2i(4, 4), v(3): Vector2i(9, 0)})
	ok(b.travel(v(1), Vector2i(7, 4)) == cells([TRAP]) and v(1).cell == TRAP, "the move stops on the trap")
	ok(v(1).hp == 7, "4 pierce: Favour 1% (pierce is physical), luck rounds 3.96 down -> 3")
	ok(b.revealed.has(TRAP) and b.read(v(2), TRAP).known_bad(), "sprung: revealed, and now everyone knows")
	stage(nemes, {v(3): Vector2i(4, 4), v(1): Vector2i(0, 0)})
	b.travel(v(3), Vector2i(7, 4))
	ok(v(3).hp == 7, "Wary I: 25% off trap damage, 4 -> 3")
	trap.dice = Vector2i(1, 6)


func test_wary_v() -> void:
	trap.dice = Vector2i(1, 1)
	trap.blast = 1.0
	stage(nemes, {v(3): Vector2i(4, 4), v(1): Vector2i(5, 3), v(4): Vector2i(5, 5)})
	v(3).learned[0].rank = 5
	b.travel(v(3), TRAP)
	ok(v(3).hp == 10, "Wary V: 125% trap mitigation, immune")
	ok(v(1).hp == 9, "an enemy in the blast takes 1 x 1.25 x 0.99 = 1.24 -> 1 (it would be 0 without Wary V)")
	ok(v(4).hp == 9, "an ally in the blast gets no boost: 1 x 0.75 (Wary I), rounded up at net luck 0 -> 1")
	trap.dice = Vector2i(1, 6)
	trap.blast = 0.0


func test_darkstone() -> void:
	icor().learned.append(slot(darkstone, 2)); icor().sync_bar()
	stage(nemes, {icor(): Vector2i(7, 3), v(1): Vector2i(5, 3), v(3): Vector2i(9, 3)})
	ok(not b.cast_at(icor(), darkstone, Vector2i(3, 3)), "rank 2: centre within 1 + 2 = 3")
	ok(b.cast_at(icor(), darkstone, Vector2i(5, 3)), "cast at (5,3)")
	var z: Battle.Zone = b.zones[0]
	ok(z.levels[Vector2i(5, 3)] == 2 and z.levels[Vector2i(4, 3)] == 1 and z.levels[Vector2i(6, 2)] == 1 and not z.levels.has(Vector2i(5, 5)), "rank - distance: 2 at the centre, 1 around, none at 2 away")
	ok(icor().store(load("res://Reserves/mana.tres")) == 9, "3 mana (it's magical)")
	var r := b.read(v(3), v(1))
	ok(r.net == -2 and r.hint == "a shape in the dark?" and r.located() and r.faction == null and not r.seen and r.heard, "a unit in darkness 2: a shape, located, unseen but heard")
	v(3).learned.append(slot(darkvision, 1)); v(3).sync_bar()
	ok(b.read(v(3), v(1)).net == -1, "Darkvision I nullifies one level")
	v(3).learned[-1].rank = 2
	ok(b.read(v(3), v(1)).net == 0 and b.read(v(3), v(1)).faction == lancin, "Darkvision II sees through it")
	ok(b.read(v(4), Vector2i(4, 3)).net == -1 and b.read(v(4), Vector2i(4, 3)).name == "", "dark ground: no details")
	for i in 6:
		b.end_turn()
	ok(b.zones.is_empty(), "gone after 3 Nemes turns")


func test_siren() -> void:
	var s := siren()
	ok(s.faction == nemes and s.charisma == 18 and s.ground.has(&"wet"), "Nemes, cha 18, on a wet rock")
	ok(s.stat(&"strength") == 12 and s.stat(&"dexterity") == 12, "Oceanic: no penalty when wet")
	b.move(s, Vector2i(7, 4))
	ok(s.stat(&"strength") == 8 and s.stat(&"dexterity") == 8 and s.stat(&"constitution") == 8 and s.stat(&"intelligence") == 12, "on grass: physical stats -4")
	b.move(s, Vector2i(8, 6))
	ok(roundi(s.stat(&"persona")) == 4 and Perception.trickery(s, Read.new()) == 2.0, "Persona IV (Alluring), Tonefoolery II")


func test_siren_fools() -> void:
	var r := b.read(v(1), siren())
	ok(r.deceived and r.twist == 1.0, "trickery 2 vs recon 0: fooled, fully")
	ok(r.faction == lancin and r.vibe == "Harmless, Beautiful, Serene, Safe" and r.aura == 2 and r.tags == [&"holy"], "reads as a harmless, holy ally")
	ok(r.healthy == false and r.hp == 1, "unpresented fields are inverted (full health reads as nearly dead)")
	var s := siren()
	ok(r.name == s.alias and r.face == s.alias_face and r.skills == [sk("sing")], "posing as someone else, it goes by a made-up name (%s) and shows only the skill it presents" % r.name)
	var words := s.alias.split(" ")
	ok(words.size() == 2 and words[0] in s.shows_adjectives and s.shows_nouns.get(words[1]) == s.alias_face,
			"an adjective and a noun from its pools, with the noun's stand-in sprite (%s %s)" % [s.alias, s.alias_face])
	var ally := b.read(v(3), siren())
	ok(ally.deceived and ally.faction == nemes and ally.hp == 16 and ally.name == s.alias, "its own side: its trickery fools them too, but nothing's twisted")
	v(1).afflict(effect("recon", 3), 9)
	var sharp := b.read(v(1), siren())
	ok(not sharp.deceived and sharp.faction == nemes and sharp.vibe == "Briny, hungry" and sharp.aura == -2, "recon 3 sees the truth")
	ok(sharp.tags.has(&"monster") and sharp.skills.size() == 8, "...what it is, and (net 3) its skills")
	ok(sharp.name == "Siren" and sharp.face == "", "...and its real name and look")


func test_alias_pools() -> void:
	var s := siren()
	var seen := {}
	for i in 60:
		s._pick_alias()
		seen[s.alias] = s.alias_face
	ok(seen.size() > 4 and seen.keys().all(func(n: String): return n.split(" ")[0] in s.shows_adjectives and n.split(" ")[1] in s.shows_nouns),
			"names mix and match its pools (%s)" % ", ".join(seen.keys()))
	ok(seen.get("Radiant Lady", ";)") == ";)" and seen.get("Serene Songstress", ":3") == ":3" and seen.get("Beautiful Beauty", ":D") == ":D", "each noun keeps its face")
	ok(v(1).alias == "" and v(1).alias_face == "", "no pools: no alias")
	var none: Array[String] = []
	s.shows_adjectives = none
	s._pick_alias()
	ok(s.alias in s.shows_nouns and s.alias_face == s.shows_nouns[s.alias], "an empty pool: the other word alone (%s)" % s.alias)


func test_tonefoolery_doubles() -> void:
	icor().learned.append(slot(darkstone, 2)); icor().sync_bar()
	stage(nemes, {icor(): Vector2i(7, 4), siren(): Vector2i(8, 6), v(1): Vector2i(0, 0)})
	b.cast_at(icor(), darkstone, Vector2i(8, 5))
	v(1).afflict(effect("recon", 3), 9)
	var r := b.read(v(1), siren())
	ok(not r.seen and r.heard and Perception.trickery(siren(), r) == 4.0, "heard but not seen: Tonefoolery doubles to 4")
	ok(r.deceived and is_equal_approx(r.twist, 4.0 / 6.0), "4 vs recon 3: fooled, twist 4 / (2 x 3)")


func test_glamour_doubles() -> void:
	v(3).learned.append(slot(glamour, 1)); v(3).sync_bar()
	ok(Perception.trickery(v(3), b.read(v(1), v(3))) == 1.0, "Glamour I, heard: 1")
	v(3).afflict(effect("concealment", 1, [&"sound"]), 9)
	var r := b.read(v(1), v(3))
	ok(not r.heard and Perception.trickery(v(3), r) == 2.0, "unheard: doubles to 2")


func test_twist() -> void:
	v(3).afflict(effect("trickery", 1), 9)
	v(1).afflict(effect("recon", 1), 9)
	var half := b.read(v(1), v(3))
	ok(half.deceived and half.twist == 0.5, "trickery 1 vs recon 1: fooled, half twisted")
	v(3).afflict(effect("trickery", 2), 9)
	var full := b.read(v(1), v(3))
	ok(full.twist == 1.0 and full.faction == lancin and full.healthy == false and full.aura == 0, "trickery 2 vs recon 1: every field inverted (ally, bloodied)")
	ok(full.strengths[0] in [&"intelligence", &"charisma"], "strengths and weaknesses swap (shows a true weakness)")
	ok(b.read(v(1), v(3)).faction == full.faction, "reads don't flicker")


func test_ai_spares_beloved() -> void:
	stage(lancin, {v(1): Vector2i(7, 6), siren(): Vector2i(8, 6)})
	var log := AI.act(b, v(1))
	ok(siren().hp == 16 and not log.any(func(l): return "on Siren" in l), "fooled: it won't strike the 'harmless ally'")
	v(1).afflict(effect("recon", 3), 9)
	stage(lancin, {v(1): Vector2i(7, 6), siren(): Vector2i(8, 6)})
	AI.act(b, v(1))
	ok(siren().hp < 16, "with recon 3 it sees the threat and strikes")


func test_ai_avoids_known_traps() -> void:
	v(3).learned[0].rank = 6  # trap recon 3: knows (5,4) is a trap
	stage(nemes, {v(3): Vector2i(3, 4), v(1): Vector2i(7, 4)})
	AI.act(b, v(3))
	ok(not b.revealed.has(TRAP) and v(3).cell != TRAP, "walks around a trap it knows about")


func cells(a: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	out.assign(a)
	return out


func test_ai_wont_hit_unknowns() -> void:
	icor().learned.append(slot(darkstone, 2)); icor().sync_bar()
	stage(nemes, {icor(): Vector2i(7, 1), v(3): Vector2i(5, 3), v(1): Vector2i(4, 3)})
	b.cast_at(icor(), darkstone, Vector2i(5, 3))  # v(3) in darkness 2: a shape, side unknown
	v(1).noticed[v(3).cell] = true  # it's had its look (Battle._first_look())
	b.end_turn()
	ok(b.turn == lancin and b.read(v(1), v(3)).faction == null, "Lancin can't tell whose side the shape is on")
	AI.act(b, v(1))
	ok(v(3).hp == 10, "so it doesn't strike it")


func test_trap_under_darkness() -> void:
	icor().learned.append(slot(darkstone, 2)); icor().sync_bar()
	stage(nemes, {icor(): Vector2i(7, 4), v(1): Vector2i(0, 0)})
	b.cast_at(icor(), darkstone, TRAP)
	var r := b.read(v(1), TRAP)
	ok(r.net <= -4 and r.name == "" and b.read(v(1), Vector2i(4, 4)).name == "", "in darkness a trap reads like any dark ground, not 'Grass'")


# Recon rank (Perception.recon_rank): wis mod + the recon stat (by the kind asked, so a tag's parent counts: Tags.PARENT) + insight. Rows: wisdom,
# recon amount, the tags on that recon, insight, the tags asked with, the rank.
func test_recon_rank_table() -> void:
	var none: Array[StringName] = []
	var rows := [
		[10, 0.0, none, 0.0, none, 0.0],
		[14, 0.0, none, 0.0, none, 2.0],  # wisdom alone: its mod
		[8, 0.0, none, 0.0, none, -1.0],
		[10, 2.0, none, 0.0, none, 2.0],  # recon untagged: every kind
		[10, 2.0, [&"trap"] as Array[StringName], 0.0, none, 0.0],  # tagged: only what's asked by that kind
		[10, 2.0, [&"trap"] as Array[StringName], 0.0, [&"trap"] as Array[StringName], 2.0],
		[10, 1.0, [&"recon"] as Array[StringName], 0.0, [&"wary"] as Array[StringName], 1.0],  # recon-tagged reaches inquire, survey, evaluate, wary
		[10, 1.0, [&"recon"] as Array[StringName], 0.0, [&"survey"] as Array[StringName], 1.0],
		[10, 1.0, [&"recon"] as Array[StringName], 0.0, [&"fire"] as Array[StringName], 0.0],
		[10, 0.0, none, 2.0, none, 2.0],  # insight (Read the Room)
		[12, 1.0, none, 1.0, none, 3.0],  # all three add
	]
	for row in rows:
		var u := Unit.new()
		u.wisdom = row[0]
		if row[1] != 0.0:
			u.afflict(effect("recon", row[1], row[2]), 9)
		if row[3] != 0.0:
			u.afflict(effect("insight", row[3]), 9)
		ok(Perception.recon_rank(u, row[4]) == row[5], "wis %d, recon %s %s, insight %s, asked %s: rank %s" % [row[0], row[1], row[2], row[3], row[4], row[5]])
		ok(Perception.net_recon(u, row[4]) == u.stat(&"recon", row[4]), "wis_in_net off: the contest takes the recon stat alone")
		u.free()


# Trickery rank (Perception.trick_rank): cha mod (PerceptionTuning.cha_in_trick) + trickery + the viewer's side's clout + Conspire's rank toward an
# ally in reach, less what defeats it; 0 unless it has something to lie with. Liar v(1) at (4,3); the viewer a foe, v(3), or an ally, v(2) beside it.
# Rows: cha, trickery, persona, ire, clout with the viewer's side, Conspire, viewer foe?, the rank with cha_in_trick off and on.
func test_trick_rank_table() -> void:
	var rows := [
		[14, 0.0, 0.0, 0.0, 0, 0.0, true, 0.0, 0.0],  # nothing to lie with: 0, whatever its charm
		[14, 1.0, 0.0, 0.0, 0, 0.0, true, 1.0, 3.0],  # trickery 1: cha +2 on top
		[14, 0.0, 1.0, 0.0, 0, 0.0, true, 0.0, 2.0],  # a front with no trickery: the cha mod alone
		[8, 1.0, 0.0, 0.0, 0, 0.0, true, 1.0, 0.0],  # a poor talker: -1, never under 0
		[12, 2.0, 0.0, 1.0, 0, 0.0, true, 1.0, 2.0],  # Ire takes a rank off
		[10, 1.0, 0.0, 0.0, 2, 0.0, true, 3.0, 3.0],  # clout with a foe's side (the viewer's)
		[12, 0.0, 1.0, 0.0, 1, 0.0, false, 1.0, 2.0],  # clout with an ally's: lent to a front too
		[10, 0.0, 1.0, 0.0, 0, 2.0, false, 3.0, 3.0],  # Conspire II: 1 for its ally in reach, and its rank toward that ally
		[10, 0.0, 1.0, 0.0, 0, 2.0, true, 1.0, 1.0],  # ...toward a foe, only the 1 it takes from its ally
	]
	var tune := PerceptionTuning.current()
	for on in [false, true]:
		tune.cha_in_trick = on
		for row in rows:
			var liar := v(1)
			liar.timed.clear()
			var viewer := v(3) if row[6] else v(2)
			stage(lancin, {liar: Vector2i(4, 3), v(2): Vector2i(5, 3), v(3): Vector2i(8, 3)})
			liar.charisma = row[0]
			for pair in [["trickery", row[1]], ["persona", row[2]], ["ire", row[3]], ["conspire", row[5]]]:
				if pair[1] != 0.0:
					liar.afflict(effect(pair[0], pair[1]), 9)
			liar.bio = liar.bio.duplicate(true) if liar.bio else Bio.new()  # (the scene's bio is shared)
			liar.bio.clout.clear()
			if row[4] != 0:
				liar.bio.clout[viewer.faction] = row[4]
			var want: float = row[8] if on else row[7]
			var got := Perception.trick_rank(liar, viewer, b)
			ok(got == want, "cha %d, trickery %s, persona %s, ire %s, clout %d, conspire %s, %s viewer, cha_in_trick %s: rank %s (got %s)" % [row[0], row[1], row[2], row[3], row[4], row[5], "foe" if row[6] else "ally", on, want, got])
	tune.cha_in_trick = false
	ok(Perception.trick_rank(v(1), v(1), b) == 0.0 and Perception.trick_rank(v(1), null, b) == Perception.trick_rank(v(1), null, b), "toward itself, nothing")


# Deceived by rank (PerceptionTuning.rank_deceives): trick_rank >= the viewer's recon rank, in place of fronts_to() and conspires_with(); a unit
# with nothing to lie with never is.
func test_deceived_by_rank() -> void:
	var tune := PerceptionTuning.current()
	tune.rank_deceives = true
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(6, 3)})
	var liar := v(1)
	var viewer := v(3)
	liar.charisma = 10
	viewer.wisdom = 10
	ok(not Perception.unit(b, viewer, liar).deceived, "no front, no trickery: nothing to lie with")
	liar.afflict(effect("persona", 1), 9)
	ok(Perception.unit(b, viewer, liar).deceived, "a front, rank 0 against recon rank 0: it holds")
	viewer.wisdom = 14
	ok(not Perception.unit(b, viewer, liar).deceived, "a wis-14 foe (recon rank 2) sees through it")
	liar.afflict(effect("trickery", 2), 9)
	ok(Perception.unit(b, viewer, liar).deceived, "...trickery 2 holds it again")
	viewer.afflict(effect("recon", 1), 9)
	var plain := Perception.unit(b, viewer, liar)
	ok(not plain.deceived and not plain.twist > 0.0, "...recon +1 sees through it")
	tune.rank_deceives = false
	ok(Perception.unit(b, viewer, liar).deceived == (Perception.trickery(liar, Read.new(), viewer, b) >= Perception.net_recon(viewer, Perception.sizing(liar))), "off: today's rule (trickery against the recon stat)")


# defeated(): exposure, ire, suspicion and a lesson learned, one count for both readers once PerceptionTuning.one_defeat is on: the concealment
# _levels() leaves and the trickery() that remains; off, each keeps its old subset (no memories on concealment, no exposure on trickery).
func test_defeated_one_count() -> void:
	var tune := PerceptionTuning.current()
	var liar := v(1)
	var viewer := v(3)
	stage(lancin, {liar: Vector2i(4, 3), viewer: Vector2i(6, 3)})
	liar.afflict(effect("concealment", 9), 9)
	liar.afflict(effect("trickery", 9), 9)
	liar.afflict(effect("ire", 1), 9)
	liar.exposed = 1
	viewer.suspicion[liar] = 1
	viewer.memories.append({sign = "x", who = [String(liar.name)], settled = true})
	var lesson := Memories.tuning().defeated
	var cover := func() -> int:
		return Perception._levels(b, liar.cell, liar, true, viewer).values().reduce(func(sum: int, x: int) -> int: return sum + x, 0)
	tune.one_defeat = false
	ok(cover.call() == 9 - 3 and is_equal_approx(Perception.trickery(liar, Read.new(), viewer, b), 9.0 - (2.0 + lesson)), "off: concealment loses exposure, ire, suspicion (3); trickery ire, suspicion, the lesson")
	tune.one_defeat = true
	var all := Perception.defeated(liar, viewer, b)
	ok(is_equal_approx(all, 3.0 + lesson), "on: one count of all four (%s)" % all)
	ok(cover.call() == 9 - roundi(all) and is_equal_approx(Perception.trickery(liar, Read.new(), viewer, b), 9.0 - all), "...both readers take that count off (cover %s, trickery %s)" % [cover.call(), Perception.trickery(liar, Read.new(), viewer, b)])
	tune.one_defeat = false
