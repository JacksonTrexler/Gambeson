extends Test

# Armies (Scripts/Army.gd, ArmyFocus, Armies/*.tres, Tuning/army.tres): a squad is filled by strength, not head count ("8 goblins vs 1
# dragon or 2 trolls"); the focus keeps the troops to its kinds; the general (and its Ranger partner) stands in the first squad.
# Ranger partners (Scripts/Partners.gd): a kept unit stronger than its keeper goes its own way more as the bond sours.
# Meadows draws an army in place of a formation, smaller.

var jelly: PackedScene = load("res://Scenes/olent_jelly.tscn")
var dragon: PackedScene = load("res://Scenes/young_dragon.tscn")
var tamer: PackedScene = load("res://Scenes/void_tamer.tscn")


func rng(seed := 5) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


# A copy of unit scene s carrying `tag` too, in the unit pool until the test ends (made like a unit the user adds later).
func tagged(s: PackedScene, tag: StringName) -> PackedScene:
	var u: Unit = s.instantiate()
	u.tags.append(tag)
	var c := PackedScene.new()
	c.pack(u)
	u.free()
	Army.pool_add(c)
	added.append(c)
	return c


var added: Array[PackedScene] = []


func release() -> void:
	for c in added:
		Army.pool_remove(c)
	added.clear()


# A plain army of one focus (monstrous), commanded by a Void Tamer, of these troops (each tagged into a pool of its own).
func pool(troops: Array[PackedScene]) -> Army:
	var a := Army.new()
	a.focus = load("res://Armies/focus_monstrous.tres")
	a.faction = load("res://Factions/olent.tres")
	var tag := StringName("test_pool_%d" % added.size())
	a.troop_tags = [tag]
	for s in troops:
		tagged(s, tag)
	return a


func kinds(squad: Squad, skip := 1) -> Array:
	return squad.scenes.slice(skip).map(func(s: PackedScene): return Army.profile(s).kind)


func test_squad_size() -> void:
	var budget := ArmyTuning.current().squad_budget
	var weak := pool([jelly]).fill(tamer, budget, rng())
	var strong := pool([dragon]).fill(tamer, budget, rng())
	var w := float(Army.profile(jelly).strength)
	var s := float(Army.profile(dragon).strength)
	var c := float(Army.profile(tamer).strength)
	ok(weak.size() - 1 > strong.size() - 1 and strong.size() - 1 >= 1, "weak units fill a squad, strong ones few: %d jellies (%d each) vs %d dragons (%d)" % [weak.size() - 1, w, strong.size() - 1, s])
	ok(absf((weak.size() - 1) * w - (budget - c)) <= w and absf((strong.size() - 1) * s - (budget - c)) <= s, "each squad spends what the commander leaves, to within a unit")
	ok(pool([dragon]).fill(tamer, budget * 1.5, rng()).size() > strong.size() and weak.size() - 1 <= ArmyTuning.current().squad_most, "a harder area brings more, to a limit")
	ok(pool([dragon]).fill(dragon, s, rng()).size() == 1, "a commander worth the whole budget stands alone")
	release()
	# The shipped templates, mustered at difficulty 1.
	for id in ["witch_corp", "reach_defenders", "voidriders", "hexbinder", "olent_vanguard"]:
		var a: Army = load("res://Armies/%s.tres" % id)
		var made := a.muster(1.0, null, Vector2i.ZERO, StringName(id), rng())
		ok(made.size() in range(3, 6) and made.all(func(q: Squad): return q.faction == a.faction and q.army == StringName(id)), "%s: 3-5 squads of its side" % a.name)
		ok(made[0].scenes[0] in a.generals() and made.slice(1).all(func(q: Squad): return q.scenes[0] not in a.generals()), "%s: its general leads from the first squad only" % a.name)
		var cap := a.focus.outside if a.outside < 0.0 else a.outside
		for q in made:
			var units := q.scenes.slice(2 if q == made[0] and not a.partners().is_empty() else 1 if q == made[0] else 0)  # the commander and troops
			var troops := units.slice(1)
			var odd := troops.filter(func(t: PackedScene): return Army.profile(t).kind not in a.focus.kinds).size()
			ok(odd <= cap * troops.size() + 0.001 and troops.size() <= ArmyTuning.current().squad_most, "%s: %d troops, %d of another kind (at most %s)" % [q.name, troops.size(), odd, cap])
	var voidriders: Army = load("res://Armies/voidriders.tres")
	var first := voidriders.muster(1.0, null, Vector2i.ZERO, &"v", rng())[0]
	ok(first.scenes[1] in voidriders.partners() and first.keepers[1] == 0, "the Ranger general's partner stands beside it, kept by it")
	var small := voidriders.muster(1.0, null, Vector2i.ZERO, &"v", rng(), 0.5)
	ok(small.map(func(q: Squad): return q.size()).reduce(func(n, m): return n + m, 0) < voidriders.muster(1.0, null, Vector2i.ZERO, &"v", rng()).map(func(q: Squad): return q.size()).reduce(func(n, m): return n + m, 0), "scaled down, an army is fewer")


# Loyal is earned over time (F187): turns of both a bond and the keeper's partner skills; either lacking, none; lost faster than won.
func test_loyalty_earned() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(5, 3)})
	var p: Unit = b.summon(dragon, lancin, Vector2i(4, 3))
	p.keeper = v(1)
	v(1).pet = p
	var t := PartnerTuning.current()
	var turns := ceili(t.devote_at / t.devote_gain)
	var skilled := t.trust_rank  # (the run's rank is the one asked of the keeper: above its stat, it lacks the skills)
	var run := func(bond_rungs: int, rank: float, n: int) -> void:
		b.bonds.set_bond(v(1), p, bond_rungs * Bonds.STEP)
		t.trust_rank = rank
		for _i in n:
			b.partners._devote(p)
	run.call(t.trust_rung, v(1).stat(t.trust_stat) + 1.0, turns + 3)
	ok(not p.devoted and not p.tempered(&"loyal"), "a good bond alone earns no Loyal")
	run.call(t.trust_rung - 1, v(1).stat(t.trust_stat), turns + 3)
	ok(not p.devoted, "nor skills alone")
	run.call(t.trust_rung, v(1).stat(t.trust_stat), turns - 1)
	ok(not p.devoted, "nor in too few turns")
	run.call(t.trust_rung, v(1).stat(t.trust_stat), 1)
	ok(p.devoted and p.tempered(&"loyal"), "both, long enough: Loyal")
	var span := ceili((t.devote_at - t.devote_keep) / t.devote_loss)
	run.call(t.trust_rung - 1, v(1).stat(t.trust_stat), span)
	ok(not p.devoted and span < turns, "lost again in fewer turns than it took (%d < %d)" % [span, turns])
	t.trust_rank = skilled


func test_bond_caps_loyalty() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(5, 3)})
	var p: Unit = b.summon(dragon, lancin, Vector2i(4, 3))
	p.keeper = v(1)
	v(1).pet = p
	var t := PartnerTuning.current()
	var was := t.trust_rank
	t.trust_rank = 0.0
	b.bonds.set_bond(v(1), p, t.trust_rung * Bonds.STEP)
	var turns := ceili(t.devote_at / t.devote_gain)
	for _i in turns * 3:
		b.partners._devote(p)
	ok(p.loyalty == t.bond_free and p.devoted, "no Bond: loyalty tops out at the free rank (%d)" % p.loyalty)
	var disc: Item = load("res://Items/friendship_disc.tres")
	var kit: Item = load("res://Items/heavy_duty_grooming_kit.tres")
	v(1).trinket = disc
	ok(Partners.cap(v(1), p) == t.bond_free + 1 and Partners.weight(p) == 1.0, "a Bond gear adds a rank to what it can reach")
	for _i in turns * 3:
		b.partners._devote(p)
	ok(p.loyalty == t.bond_free + 1 and Partners.weight(p) > 1.0, "...and it climbs, loyalty counting for more (%d)" % p.loyalty)
	v(1).trinket = null
	b.partners._devote(p)
	ok(p.loyalty == t.bond_free, "take the Bond off: the rank is capped again")
	t.trust_rank = was
	v(1).trinket = disc
	ok(Partners.bonded(p) == roundi(disc.ranked() * t.bond_check) and p.check_bonus(&"wisdom", &"defensive") >= Partners.bonded(p), "the pair add Bond to defensive wisdom checks")
	p.turns_taken = 3
	p.landed_turn = -1
	ok(p._pet_ap() == 0.0, "a Friendship Disc gives no dex AP on a turn after none landed")
	p.landed_turn = 2
	ok(p._pet_ap() == disc.ranked(), "...rank dex AP after it landed on a foe last turn")
	p.turns_taken = 1
	ok(p._pet_ap() == disc.ranked(), "...and on turn 1")
	v(1).trinket = kit
	ok(is_equal_approx(p.groomed(), 1.0 / kit.ranked()), "a Grooming Kit divides its pet's exhaustion by rank")


# Mutual Respect: a keeper and pet that both take their planner's pick (Suggestion) in a turn earn a Bond, up to the skill's rank.
func test_mutual_respect_bond() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(1, 1), v(3): Vector2i(3, 4)})
	var p: Unit = b.summon(dragon, lancin, Vector2i(4, 4))
	p.keeper = v(1)
	v(1).pet = p
	sharp(v(1))
	sharp(p)
	v(1).learned.append(slot(load("res://Skills/mutual_respect.tres"), 2)); v(1).sync_bar()
	b.partners._on_turn(nemes, lancin)
	var s: Suggestion = b.partners._pick.get(v(1))
	var sp: Suggestion = b.partners._pick.get(p)
	ok(s != null and s.foe == v(3) and s.foe_skill != null and sp != null and sp.foe_skill != null, "each of the pair has a pick")
	b.used.emit(v(1), s.foe_skill, v(3), 3)
	ok(v(1).bond_points() == 0.0, "one of them taking its pick earns nothing yet")
	sp = b.partners._pick.get(p)
	b.used.emit(p, sp.foe_skill, v(3), 3)
	ok(v(1).bond_points() == 1.0, "both in a turn earn a Bond (%s)" % v(1).bond_points())
	for _i in 3:
		b.used.emit(v(1), b.partners._pick[v(1)].foe_skill, v(3), 3)
		b.used.emit(p, b.partners._pick[p].foe_skill, v(3), 3)
	ok(v(1).bond_points() == 2.0, "up to the skill's rank (%s)" % v(1).bond_points())
	v(1).learned.clear()
	v(1).sync_bar()
	ok(v(1).bond_points() == 0.0, "and it is held only while the skill is known")


func test_partner_control() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(5, 3), v(3): Vector2i(1, 5)})
	var p: Unit = b.summon(dragon, lancin, Vector2i(4, 3))
	p.keeper = v(1)
	v(1).pet = p
	v(3).keeper = p  # a villager kept by the dragon: weaker than its keeper
	p.pet = v(3)
	ok(Partners.is_partner(p) and not Partners.is_partner(v(3)), "a kept unit stronger than its keeper is a partner; a weaker one is a plain pet")
	var par := b.partners
	v(1).wisdom = 10
	b.bonds.set_bond(v(1), p, 0.0)
	var unearned := par.control(p)  # the dragon is Loyal: a temper's modifier (Bio.modifier(), F161) on top of the bond and wisdom, once earned (F187)
	var tune := PartnerTuning.current()
	var was := tune.trust_rank
	tune.trust_rank = 0.0  # a keeper with the partner skills; the bond still has to reach trust_rung
	b.bonds.set_bond(v(1), p, (tune.trust_rung - 1) * Bonds.STEP)
	ok(par.control(p) == unearned and not par.trusts(v(1), p), "a Loyal partner's bonus is not given: a thin bond earns none, however skilled its keeper")
	b.bonds.set_bond(v(1), p, tune.trust_rung * Bonds.STEP)
	var loyal := par.control(p)
	tune.trust_rank = was
	ok(not par.trusts(v(1), p) and par.control(p) < loyal, "nor to a keeper without the partner skills, however good the bond")
	tune.trust_rank = 0.0
	var earned := par.control(p)
	p.bio = Bio.new()  # a neutral temper for the rest, so the bond's own sway is what's measured
	tune.trust_rank = was
	b.bonds.set_bond(v(1), p, 0.0)
	var mid := par.control(p)
	ok(earned > par.control(p) and unearned == mid, "earned (bond and skills), a Loyal partner does as it's bid more (%s over %s)" % [earned, mid])
	b.bonds.set_bond(v(1), p, 3 * Bonds.STEP)
	var good := par.control(p)
	b.bonds.set_bond(v(1), p, -3 * Bonds.STEP)
	var bad := par.control(p)
	ok(bad < mid and mid < good and bad >= PartnerTuning.current().least and good <= PartnerTuning.current().most, "a better bond, more control: %s < %s < %s" % [bad, mid, good])
	b.bonds.set_bond(v(1), p, 0.0)
	v(1).wisdom = 16
	ok(par.control(p) > mid, "so does a keeper of higher wisdom")
	# Over many turns, a souring bond sees it go its own way (Disturbed, on its own by its behaviour) far more often.
	var rate := func(rungs: int) -> int:
		b.bonds.set_bond(v(1), p, rungs * Bonds.STEP)
		var n := 0
		var gone := [0]
		var on := func(u: Unit, _l: Unit) -> void: gone[0] += 1
		b.refused.connect(on)
		for i in 100:
			p.timed.clear()
			b.turn = nemes
			b.turn = lancin
			if p.disturbed():
				n += 1
				ok(AI._leader(p) == null, "Disturbed, it follows no one")
		b.refused.disconnect(on)
		ok(gone[0] == n, "each time it is said (refused)")
		return n
	var sour: int = rate.call(-3)
	var fond: int = rate.call(3)
	ok(sour > 60 and fond < 40 and sour > fond * 2, "bond -3 rungs: %d of 100 turns on its own; +3: %d" % [sour, fond])
	ok(AI._leader(p) == v(1) or p.disturbed(), "otherwise it follows its keeper")
	var t := PartnerTuning.current()
	t.base = 5.0
	t.most = 1.0
	ok(rate.call(-3) == 0, "obedience capped at 1: never")
	t.base = 0.7
	t.most = 0.97


func meadows() -> Node:
	Game.starter = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Brick"}
	Game.difficulty = 0.0
	var m: Node = load("res://Scenes/meadows.tscn").instantiate()
	m.get_node("Battle/Meadows").seed = 7
	tree.root.add_child(m)
	await tree.process_frame
	return m


# The Meadows' scene lists the armies; with no formations, a demons' turn draws one: squads off screen, fewer than its own
# (room under the cap), exploding into their units with the general's partner kept by it.
func test_encounter() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	ok(md.armies.size() == 4 and md.armies.all(func(a: Army): return not a.generals().is_empty()), "the Meadows' scene lists its armies")
	md.formations = []
	var riders: Army = load("res://Armies/voidriders.tres")
	md.armies = [riders]
	var heads := func() -> int: return md.alive_demons()
	md._on_turn(null, md.demons)
	ok(not md.squads.is_empty() and md.squads.all(func(s: Squad): return s.faction == md.demons and s.army != &""), "a demons' turn musters an army as squads off screen")
	ok(md.squads.size() == 1 or heads.call() <= md.cap() + md.squads[0].size(), "as many squads as the cap has room for (one always comes): %d squads, %d heads, cap %d" % [md.squads.size(), heads.call(), md.cap()])
	var general: Unit = null
	for _i in 12:  # until the general's encounter comes (it joins a small one by chance)
		for s in md.squads.duplicate():
			md._explode(s)
		general = mb.members(md.demons).filter(func(u: Unit): return u.pet != null).front() if mb.members(md.demons).any(func(u: Unit): return u.pet != null) else null
		if general:
			break
		md._made += 1
		md.squads.append_array(riders.muster(1.0, md.demons, mb.player.cell + Vector2i(20, 0), &"x", md.rng, 0.5))
	ok(general != null and general.pet.keeper == general and general.pet.squad == general.squad and general.faction == md.demons, "the exploded general keeps its partner, both on the demons' side in one squad")
	ok(general != null and mb.bonds.mod(general, general.pet) == 2, "bonded two rungs to begin with")
	var host_army := mb.members(md.demons).filter(func(u: Unit): return u.army != &"")
	ok(general != null and general.army != &"" and host_army.size() >= 2, "an exploded squad's units carry their army's key")
	if general:
		for u: Unit in host_army:
			AI.act(mb, u)  # the general's orders reach the army, and its units play a turn under them (Generalship.plan() from AI.act())
		ok(host_army.all(func(u: Unit): return not u.directive.is_empty()), "an army's general orders every unit of it (%d)" % host_army.size())
	m.free()


# Armies draw by tags over the whole unit pool: a unit added later, tagged right, joins the army that wants it with no edit; and the draw
# is weighted by strength (weaker commoner), so it needs no hand-tuned share.
func test_pool_draw() -> void:
	var host: Army = load("res://Armies/hexbinder.tres")
	var mage: PackedScene = load("res://Scenes/witch.tscn")
	ok(host.generals().size() >= 1 and host.commanders().size() >= 1 and not host.troops().is_empty(), "its general, commanders and troops are queries that find units")
	var newcomer := tagged(mage, &"newcomer")
	ok(newcomer in host.troops() and newcomer not in host.commanders(), "a unit added later with a magic class and the side joins its troops, unlisted")
	var seen := false
	for sd in 30:
		for q in host.muster(1.0, null, Vector2i.ZERO, &"h", rng(sd)):
			seen = seen or newcomer in q.scenes
	ok(seen, "and is drawn into its squads")
	var chief := tagged(mage, &"general")
	ok(chief not in host.generals(), "a general of no source army is nobody's: generals stay with their source armies")
	chief = tagged(chief, &"source_hexbinder")
	ok(chief in host.generals() and chief not in host.troops(), "tagged general of a source army: its candidate only, never in the ranks")
	var warden: PackedScene = load("res://Scenes/olent_warden.tscn")
	ok(warden in (load("res://Armies/olent_vanguard.tres") as Army).generals() and warden not in (load("res://Armies/reach_defenders.tres") as Army).generals(), "the Olent Warden leads the Vanguard, not the Reach Defenders (same side)")
	ok(Army.pick_weight(jelly) > Army.pick_weight(dragon), "weaker units are the commoner picks")
	var shy := tagged(mage, &"summon")
	ok(Army.pick_weight(shy) == 0.0, "a tag weighted 0 (summon) is never drawn")
	var armies: Array[Army] = [host]
	ok(host.draw_weight() > 0.0 and armies[0].draw_weight() == host.weight * pow(float(host.troops().size()), ArmyTuning.current().army_pool_power), "an army's draw weight follows its pool")
	release()
