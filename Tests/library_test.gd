extends Test

# The Library (w79-library, F286): Libranium falls from winning the Librarium at its Loot's chance; 2 of it, spent at the sealed gate, open the Library
# for good (the save keeps it); a build planned on a unit of a class goes into the save and back onto a roster member of that class.

const FIGHTER := "res://Roles/fighter.tres"
const LIBRARIUM := "res://Dungeons/librarium.tres"
const LIBRANIUM := "res://Items/libranium.tres"


func _fighter(nick: String, level: int) -> Dictionary:
	return {faction = lancin.resource_path, role = FIGHTER, name = nick, level = level}


func _hero() -> void:
	Game.hero = {faction = lancin, role = load(FIGHTER), name = "Brann"}  # (nothing saves before a hero is picked)


func _lib() -> Library:
	var l: Library = load("res://Scenes/library.tscn").instantiate()
	l.travels = false
	tree.root.add_child(l)
	l.pace = 0.0
	return l


# The Librarium's windfall: its Loot's chance is the knob, and a win's rewards carry what fell.
func test_drop() -> void:
	var d: Dungeon = load(LIBRARIUM)
	ok(d.prize != null and d.prize.entries() == [load(LIBRANIUM)] and "Libranium" in d.entries(&"drops"), "the Librarium holds a prize of Libranium, listed among its drops")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := 0
	for _i in 4000:
		if d.windfall(rng) != null:
			n += 1
	ok(absf(n / 4000.0 - d.prize.chance) < 0.03, "it falls at the Loot's chance (%d of 4000 at %s)" % [n, d.prize.chance])
	var lucky: Dungeon = d.duplicate()
	lucky.prize = d.prize.duplicate()
	lucky.prize.chance = 1.0
	Game.dungeon = lucky
	b.rewards = []
	Dungeon.arrive(b)
	ok(b.rewards.has(load(LIBRANIUM)), "a Librarium battle starts with it among what winning brings")
	lucky.prize.chance = 0.0
	lucky.papers = null  # (its papers are their own roll: Tests/ideas_test.gd)
	Game.dungeon = lucky
	b.rewards = []
	Dungeon.arrive(b)
	ok(not b.rewards.has(load(LIBRANIUM)) and b.rewards.size() == lucky.rewards_at(b.difficulty).size(), "at no chance, only its rewards")
	var plain: Dungeon = load("res://Dungeons/infernal_meadows.tres")
	ok(plain.windfall(rng) == null, "a dungeon with no prize drops nothing extra")


# The gate: short of the cost it stays shut; the cost is spent from the stash; open stays open through the save.
func test_unlock() -> void:
	LibraryTuning.current().locked = true  # (the setting is off: it stands open; this is the gate it brings back)
	var lib: Item = load(LIBRANIUM)
	var potion: Item = load("res://Items/health_potion.tres")
	var cost := LibraryTuning.current().cost
	_hero()
	Game.stash = [lib, potion]
	ok(Builds.libranium() == 1 and not Builds.unlock() and not Builds.unlocked() and Game.stash.size() == 2, "one is short: sealed, nothing spent")
	Game.stash.append(lib)
	var l := _lib()
	l.place(Library.LECTERN + Vector2i(0, 1))
	l.step(Vector2i.UP)
	var go: Button = l.menu.find_child("Unlock", true, false)
	ok(go != null and not go.disabled and l.menu.find_child("Count", true, false).text == "%d / %d" % [2, cost], "its gate counts what is held against the cost")
	go.pressed.emit()
	ok(Builds.unlocked() and Builds.libranium() == 2 - cost and Game.stash.has(potion) and l.menu is LibraryDesk, "unlocking spends the cost, only Libranium, and opens the desk")
	ok(not Builds.unlock() and Game.stash.count(lib) == 2 - cost, "open already: nothing more is spent")
	l.free()
	Save.save()
	Game.library = {}
	ok(not Builds.unlocked() and Save.load_game() and Builds.unlocked(), "it stays open through the save")
	var seal := _lib()
	Game.library = {}
	seal.place(Library.LECTERN + Vector2i(0, 1))
	seal.step(Vector2i.UP)
	ok(seal.menu.find_child("Unlock", true, false) != null and seal.menu.find_child("Unlock", true, false).disabled == (Builds.libranium() < cost), "sealed, the lectern is the gate")
	seal.free()
	LibraryTuning.current().locked = false


func _ranks(e: Dictionary) -> Dictionary:
	var out := {}
	for r in e.get("learned", []):
		out[r.skill] = int(r.rank)
	return out


# A build: planned on a bare unit, kept through the save (JSON), put onto a member of its class.
func test_build() -> void:
	_hero()
	Game.roster.assign([_fighter("Brann", 5), _fighter("Dag", 5), _fighter("Wick", 2), {faction = lancin.resource_path, role = "res://Roles/wizard.tres", name = "Ash", level = 5}])
	var u := Builds.plan_unit(0)
	tree.root.add_child(u)
	ok(u.skill_points == 4, "a plan starts with its member's points to spend")
	ok(u.auto_spec() > 0 and not u.purchases.is_empty(), "it spends them")
	var want := _ranks(u.to_dict())
	var bar: Array = u.to_dict().bar
	var made := Builds.record(u.to_dict(), "Dive")
	u.free()
	ok(Builds.spent(made) == 4 and made.role == FIGHTER and made.level == 5, "a build is its class, level and spending")
	Builds.keep(made)
	ok(Builds.keep(Builds.record({role = FIGHTER, level = 5}, "Dive")) == 0 and Builds.all().size() == 1, "saving under a name again replaces it")
	Builds.forget(0)
	Builds.keep(made)
	Save.save()
	Game.library = {}
	Game.roster = []
	ok(Save.load_game() and Builds.all().size() == 1 and Builds.all()[0].name == "Dive", "the save keeps it")
	var got: Dictionary = Builds.all()[0]
	ok(Builds.fits(got, 1) and Builds.fits(got, 0) and not Builds.fits(got, 2) and not Builds.fits(got, 3), "it fits a member of its class who can pay for it, no other")
	ok(not Builds.load_onto(got, 2) and not Game.roster[2].has("learned") and not Builds.load_onto(got, 3), "a member that can't is untouched")
	ok(Builds.load_onto(got, 1) and Builds.load_onto(got, 0), "and onto two that can")
	var back := Builds.plan_unit(1, Builds.record(Game.roster[1], ""))
	tree.root.add_child(back)
	ok(_ranks(back.to_dict()) == want and back.to_dict().bar == bar and back.skill_points == 0, "it comes back onto the unit: the same skills at the same ranks, the same bar, the points spent")
	ok(Game.roster[1].level == 5 and Game.roster[1].name == "Dag", "its level and name are its own")
	ok(Array(Game.equipped.map(func(s: Skill) -> String: return s.resource_path.get_file().get_basename() if s else "")) == bar, "the leader's bar is the build's")
	back.free()


# The desk and its plan screen: the HUD's skills screen, seen through the dust, spending a plan's points and saving it.
func test_desk() -> void:
	Game.roster.assign([_fighter("Brann", 4), _fighter("Dag", 4)])
	Game.library = {open = true}
	var l := _lib()
	var t := LibraryTuning.current()
	ok(l.dust.material.get_shader_parameter(&"dim") == t.dim and l.dust.material.get_shader_parameter(&"fade") == t.fade, "the dust over it is the tuning's")
	l.place(Library.LECTERN + Vector2i(0, 1))
	l.step(Vector2i.UP)
	var d := l.menu as LibraryDesk
	ok(d != null and d.find_child("Plan0", true, false) != null and d.find_child("Plan1", true, false) != null, "the open lectern: the desk, a plan button to a member")
	var at := l.cell
	ok(not l.step(Vector2i.DOWN) and not l.step(Vector2i.LEFT) and l.cell == at, "a desk open holds the walker (step is guarded by the menu)")
	d.open_plan(0)
	var sk: SkillTree = d.skills
	ok(sk.unit == d.plan and sk.can_spend and sk.heading.text.begins_with("Skills"), "the standard skills screen, on the plan")
	var first: Skill = sk._first_pick()
	sk.unlocked.emit(first)
	ok(d.plan.base_rank(first) == 1 and d.plan.skill_points == 2 and Game.roster[0].get("learned", []).is_empty(), "buying spends the plan's points, never the member's")
	var at_bar := d.plan.hotbar.find(first)
	var to := 2 if at_bar != 2 else 3
	ok(at_bar >= 0 and d.hotbar.get_child_count() == d.plan.bar_size(), "the plan screen has the plan's hotbar, the bought skill on it (%d)" % at_bar)
	(d.hotbar.get_child(to) as SkillSlot).dropped.emit(to, first, at_bar)  # ?819: dragged to another slot by hand
	ok(d.plan.hotbar[to] == first and (d.hotbar.get_child(to) as SkillSlot).skill == first, "dragging a slot to another moves it (%d -> %d)" % [at_bar, to])
	d.title_edit.text = "First"
	d.find_child("Save", true, false).pressed.emit()
	ok(Builds.all().size() == 1 and Builds.all()[0].name == "First" and Builds.spent(Builds.all()[0]) == 1 and d.find_child("Build0", true, false) != null, "Save: a build in the list")
	ok(Builds.all()[0].bar[to] == first.resource_path.get_file().get_basename(), "the hand-arranged hotbar is saved with the build (%s)" % [Builds.all()[0].bar])
	d.find_child("Load1", true, false).pressed.emit()
	ok(_ranks(Game.roster[1]).has(first.resource_path.get_file().get_basename()), "Load: onto a member")
	l.free()


# The upgrade ladder: the next level costs LibraryTuning.upgrades[level - 1] Libranium, spent from the stash, kept in the save; the sim desk opens at sim_level.
func test_upgrade() -> void:
	var lib: Item = load(LIBRANIUM)
	var cost := LibraryTuning.current().upgrades[0]
	_hero()
	Game.roster.assign([_fighter("Brann", 3)])
	Game.library = {open = true}  # (a save from before levels: open is level 1)
	Game.stash = [lib]
	ok(Builds.level() == 1 and not Builds.sims() and Builds.upgrade_cost() == cost, "an open Library is level 1: the sim desk shut, the next level priced")
	ok(not Builds.upgrade() and Builds.level() == 1 and Builds.libranium() == 1, "short of the cost: nothing spent, no level")
	var l := _lib()
	var d := l.open_desk()
	ok(d.find_child("Upgrade", true, false).disabled and d.find_child("Sims", true, false).disabled, "the desk: the upgrade is lit only with the Libranium, and Sims waits on it")
	for _i in cost:
		Game.stash.append(lib)
	d.upgrade()
	await tree.process_frame  # (the old list is freed)
	ok(Builds.level() == 2 and Builds.sims() and Builds.libranium() == 1 and Game.stash.size() == 1, "buying it spends the cost, not a piece more")
	ok(d.find_child("Upgrade", true, false) == null and not d.find_child("Sims", true, false).disabled, "the next desk: Sims open, the top of the ladder: no upgrade")
	ok(Builds.upgrade_cost() == -1 and not Builds.upgrade(), "no level past the last")
	l.free()
	Save.save()
	Game.library = {}
	ok(Save.load_game() and Builds.level() == 2 and Builds.sims(), "the level is in the save")


# The bestiary: a foe met and one beaten are counted by its unit scene (Knowledge.watch() feeds it), kept in the save.
func test_bestiary() -> void:
	var brute := "res://Scenes/olent_brute.tscn"
	_hero()
	b.player = v(1)
	Knowledge.watch(b, "test")
	Game.library = {}  # (the museum drew up with sides in sight of each other: that was learned and counted too)
	Game.knowledge = {}
	v(3).scene_file_path = brute
	ok(Bestiary.entries().is_empty(), "nothing met, nothing listed")
	b.met.emit(lancin, v(3))
	b.met.emit(lancin, v(3))
	ok(Bestiary.entries().size() == 1 and Bestiary.entries()[0].seen == 2 and Bestiary.entries()[0].beaten == 0, "met: seen counts, nothing beaten")
	b.neutralized.emit(v(3), v(1), &"downed")
	ok(Bestiary.entries()[0].beaten == 0, "only a kill is a beaten foe")
	b.neutralized.emit(v(3), v(1), &"killed")
	b.neutralized.emit(v(2), v(3), &"killed")  # (a friend: no entry)
	var e: Dictionary = Bestiary.entries()[0]
	ok(Bestiary.entries().size() == 1 and e.id == "olent_brute" and e.scene == brute and e.beaten == 1 and e.seen == 2, "killed: beaten counts, on the same entry")
	ok(Bestiary.look(e).name != "" and Bestiary.look(e).icon != null, "an entry has a name and a picture")
	v(3).level = 4
	b.met.emit(lancin, v(3))
	var m: Dictionary = Bestiary.entries()[0]
	ok(m.hi >= 4 and m.lo <= m.hi and Bestiary.look(m).hp > 0, "the levels met at are kept (lo to hi), and the page has its hit points")
	var cat := Bestiary.catalog()
	var unmet := cat.filter(func(x: Dictionary) -> bool: return not x.met)
	ok(cat[0].met and not unmet.is_empty() and unmet.all(func(x: Dictionary) -> bool: return x.id != "olent_brute"), "the catalog lists the unmet foes the dungeons field after the met")
	var page := LibraryBestiary.new()
	tree.root.add_child(page)
	var dark := KnowledgeTuning.current().silhouette
	ok(page.find_child("Pic0", true, false).modulate == Color.WHITE and page.find_child("Pic1", true, false).modulate == dark and page.find_child("Name1", true, false).text == KnowledgeTuning.current().unknown, "a met foe shows as it is, an unmet one as a dark silhouette")
	ok(page.find_child("Hp0", true, false).text != "" and page.find_child("Hp1", true, false).text == "", "numbers for the met only")
	page.free()
	Game.knowledge = {x = {monsters = {rank = 0, seen = ["olent_scout"]}}}  # (known before counts were kept)
	ok(Bestiary.entries().map(func(x: Dictionary) -> String: return x.id) == ["olent_brute", "olent_scout"], "what Knowledge held before the counts is listed too, with none")
	Save.save()
	Game.library = {}
	ok(Save.load_game() and Bestiary.entries()[0].beaten == 1, "the save keeps the counts")


# The sim: a saved build against a bestiary entry, seeded: the same seeds give the same tally; the tally adds up; the desk page shows it.
func test_sim() -> void:
	_hero()
	Game.roster.assign([_fighter("Brann", 5)])
	var u := Builds.plan_unit(0)
	tree.root.add_child(u)
	u.auto_spec()
	Builds.keep(Builds.record(u.to_dict(), "Dive"))
	u.free()
	Game.library.level = 2
	Game.library.bestiary = {olent_scout = {scene = "res://Scenes/olent_scout.tscn", seen = 3, beaten = 2}}
	var calm := Exhaustion.on
	var runs: Array[Dictionary] = []
	for _i in 2:
		var sim := BuildSim.new()
		sim.build = Builds.all()[0]
		sim.mates = 2
		sim.foes = [{scene = "res://Scenes/olent_scout.tscn", count = 2}]
		sim.seeds = 2
		tree.root.add_child(sim)
		runs.append(await sim.run())
		sim.free()
	var r := runs[0]
	ok(r.fights == 2 and r.wins >= 0 and r.wins <= 2 and r.rate == r.wins / 2.0 and r.hp >= 0.0 and r.hp <= 1.0 and not r.capped, "two seeds, two fights, a tally that adds up (%s)" % str(r))
	ok(runs[1] == r, "the same seeds, the same tally")
	ok(r.wins == 2 and r.hp > 0.0, "a level 5 fighter pair beats two scouts, and is left with hit points")
	var asked: Array[Dictionary] = []
	for opt in [[&"open", 1], [&"choke", 6]]:
		var sim2 := BuildSim.new()
		sim2.build = Builds.all()[0]
		sim2.foes = [{scene = "res://Scenes/olent_scout.tscn", count = 1}]
		sim2.seeds = 1
		sim2.arena = opt[0]
		sim2.foe_level = opt[1]
		tree.root.add_child(sim2)
		await sim2.run()
		asked.append(sim2.fights[0])
		sim2.free()
	ok(asked[1].foe_level == 6 and asked[0].foe_level == 1, "the foe level asked is the foes' level in the fight")
	ok(asked[1].ground < asked[0].ground, "the arena asked is the ground fought on (a choke has its wall)")
	ok(Exhaustion.on == calm and Stats.enabled, "the statics a sim switched are back")
	var l := _lib()
	var d := l.open_desk()
	d.show_sims()
	var page := d.get_node("LibrarySims") if d.has_node("LibrarySims") else null
	ok(page != null and page.counts.size() == 1 and not page.run_button.disabled, "the sim page lists the bestiary and a build")
	page.seeds.value = 1
	page.counts[0].value = 1
	ok(page.foe_level.value == 5 and page.arena.item_count == BuildSim.ARENAS.size(), "the foe level starts at the build's, the arenas are listed")
	page.arena.select(1)
	page.foe_level.value = 3
	var got: Dictionary = await page.run()
	ok(got.fights == 1 and page.result != null and page.result.find_child("Rate", true, false).text.begins_with("Rate "), "Run: the numbers are shown")
	l.free()
