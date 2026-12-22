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
	Game.dungeon = lucky
	b.rewards = []
	Dungeon.arrive(b)
	ok(not b.rewards.has(load(LIBRANIUM)) and b.rewards.size() == lucky.rewards_at(b.difficulty).size(), "at no chance, only its rewards")
	var plain: Dungeon = load("res://Dungeons/infernal_meadows.tres")
	ok(plain.windfall(rng) == null, "a dungeon with no prize drops nothing extra")


# The gate: short of the cost it stays shut; the cost is spent from the stash; open stays open through the save.
func test_unlock() -> void:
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
	d.open_plan(0)
	var sk: SkillTree = d.skills
	ok(sk.unit == d.plan and sk.can_spend and sk.heading.text.begins_with("Skills"), "the standard skills screen, on the plan")
	var first: Skill = sk._first_pick()
	sk.unlocked.emit(first)
	ok(d.plan.base_rank(first) == 1 and d.plan.skill_points == 2 and Game.roster[0].get("learned", []).is_empty(), "buying spends the plan's points, never the member's")
	d.title_edit.text = "First"
	d.find_child("Save", true, false).pressed.emit()
	ok(Builds.all().size() == 1 and Builds.all()[0].name == "First" and Builds.spent(Builds.all()[0]) == 1 and d.find_child("Build0", true, false) != null, "Save: a build in the list")
	d.find_child("Load1", true, false).pressed.emit()
	ok(_ranks(Game.roster[1]).has(first.resource_path.get_file().get_basename()), "Load: onto a member")
	l.free()
