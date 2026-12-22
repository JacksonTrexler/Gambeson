extends Test

# A unit's own build ideas at the Library desk (w83-library-ideas, F286): its wis mod sets how many it offers, its int mod how many builds it tries
# out and so how good the best is (a longer search adds to a shorter one's draws); a study in the stash leans its tree's skills in and scores them; the
# sims' reports, where there are any, add a little for skills the AI casts; the Librarium's papers fall at their own Loot's chance. Ideas show as
# hotbar rows on the desk, one planned in a letter.

const FIGHTER := "res://Roles/fighter.tres"
const LIBRARIUM := "res://Dungeons/librarium.tres"
const MARTIAL := "res://Trees/general_martial.tres"
const SEED := 42


# A level 7 Fighter (six points) in a fresh roster and an empty stash, a plan of it in the tree.
func _plan() -> Unit:
	Game.roster.assign([{faction = lancin.resource_path, role = FIGHTER, name = "Brann", level = 7}])
	Game.library = {}
	Game.stash = []
	var plan := Builds.plan_unit(0)
	tree.root.add_child(plan)
	return plan


func _in(build: Dictionary, tab: SkillTab) -> int:
	return build.purchases.filter(func(p: Array) -> bool: return tab.offers(Skill.by_id(p[0]))).size()


# Wis: how many ideas (one, and one more a point of its mod, up to the cap), by the table and by a plan that has the builds to offer; none without points.
func test_ideas_count() -> void:
	var t := LibraryTuning.current()
	ok(Ideas.count(0) == t.ideas_base and Ideas.count(-3) == t.ideas_base and Ideas.count(2) == t.ideas_base + 2 * t.ideas_per_wis, "wis mod 0 (or less) offers the base, each point of mod one more")
	ok(Ideas.count(99) == t.ideas_max, "never more than the cap")
	var plan := _plan()
	var few := Ideas.offer(plan, 0, 3, SEED)
	var many := Ideas.offer(plan, 3, 3, SEED)
	ok(few.size() == 1 and many.size() == Ideas.count(3) and many.size() > few.size(), "more wis, more ideas (%d, %d)" % [few.size(), many.size()])
	ok(many[0].score == few[0].score and many[0].build.learned == few[0].build.learned, "the best of them is the one idea a dull unit has too, listed first")
	var seen := {}
	for g in many:
		seen[str(g.build.purchases)] = true
	ok(seen.size() == many.size() and many.map(func(g: Dictionary) -> float: return g.score) == many.map(func(g: Dictionary) -> float: return g.score).filter(func(s: float) -> bool: return s <= many[0].score), "each idea a different build, none better than the first")
	plan.level = 1
	plan.free()
	Game.roster[0].level = 1
	plan = Builds.plan_unit(0)
	tree.root.add_child(plan)
	ok(Ideas.offer(plan, 3, 3, SEED).is_empty(), "a unit with no points to spend has no ideas")
	plan.free()


# Int: how many builds it tries; the best of more is no worse (draw k is seeded by k alone) and, on this seed, better.
func test_ideas_quality() -> void:
	var t := LibraryTuning.current()
	ok(Ideas.samples(0) == t.samples_base and Ideas.samples(2) == t.samples_base + 2 * t.samples_per_int, "int mod 0 tries the base, each point of mod more")
	var plan := _plan()
	var dull: float = Ideas.offer(plan, 3, 0, SEED)[0].score
	var keen: float = Ideas.offer(plan, 3, 3, SEED)[0].score
	ok(keen > dull, "more int, a better best idea on a fixed seed (%s against %s)" % [keen, dull])
	var never_worse := true
	for s in [1, 2, 3]:
		never_worse = never_worse and Ideas.offer(plan, 0, 2, s)[0].score >= Ideas.offer(plan, 0, 0, s)[0].score
	ok(never_worse, "and never a worse one, on any seed")
	ok(Ideas.offer(plan, 3, 2, SEED).map(func(g: Dictionary) -> float: return g.score) == Ideas.offer(plan, 3, 2, SEED).map(func(g: Dictionary) -> float: return g.score), "the same unit and seed, the same ideas")
	plan.free()


# A study in the stash (each copy counts) leans its tree in: more of the ideas' skills are from it, and its skills score.
func test_ideas_study() -> void:
	var plan := _plan()
	var tab: SkillTab = load(MARTIAL)
	var study: Item = load("res://Items/study_general_martial.tres")
	ok(Ideas.studies().is_empty() and study.study == &"general_martial", "no study held, none read")
	Game.stash = [study, study, load("res://Items/libranium.tres")]
	var held := Ideas.studies()
	ok(held.size() == 1 and held[tab] == 2, "two copies of one study: its tree twice (Libranium is no study)")
	var without := 0
	var with := 0
	for s in [1, 2, 3]:
		for g in Ideas.offer(plan, 3, 0, s):
			without += _in(g.build, tab)
		for g in Ideas.offer(plan, 3, 0, s, {tab: 1}):
			with += _in(g.build, tab)
	ok(with > without, "every draw leans toward the studied tree's skills, the ideas holding more of them (%d against %d over three seeds of two draws)" % [with, without])
	while plan.unspend() > 0:  # (it holds its last draw)
		pass
	var learnable := Ideas.tab_skills(tab).filter(func(s: Skill) -> bool: return plan.base_rank(s) == 0 and plan.missing(s) == "")
	ok(not learnable.is_empty() and plan.unlock(learnable[0]), "a skill of the tree a unit could learn, learned")
	ok(Ideas.score(plan, {tab: 2}, {}) - Ideas.score(plan, {}, {}) == LibraryTuning.current().study_weight * 2, "a build's score pays study weight x studies for each skill of the tree it holds")
	plan.free()


# The sims' reports (Analytics.rates(): casts per held turn): read if they are there, none without; a skill the AI casts adds to a build's score.
func test_ideas_trend() -> void:
	var dir := "user://ideas_test/analytics"
	ok(Analytics.rates(dir).is_empty(), "no reports: nothing read, nothing broken")
	DirAccess.make_dir_recursive_absolute(dir + "/2026-12-01")
	DirAccess.make_dir_recursive_absolute(dir + "/2026-12-02")
	var rows := ['{"skill":"strike","held":30,"cast":15,"table":"ai_skill_use"}', '{"skill":"rare","held":3,"cast":3,"table":"ai_skill_use"}', "not json"]
	for day in ["2026-12-01", "2026-12-02"]:
		var f := FileAccess.open("%s/%s/ai_skill_use.local.jsonl" % [dir, day], FileAccess.WRITE)
		f.store_string("\n".join(rows) + "\n")
		f.close()
	var rates := Analytics.rates(dir)
	ok(rates.size() == 1 and absf(rates.strike - 0.5) < 0.001, "per skill, casts over held turns across days; too few held turns left out (%s)" % [rates])
	ok(Analytics.rates(dir, 1).size() == 1 and Analytics.rates(dir, 14, 100).is_empty(), "the newest days, the least held")
	var plan := _plan()
	plan.auto_spec()
	var held: Skill = plan.purchases[0][0]
	var base := Ideas.score(plan, {}, {})
	ok(Ideas.score(plan, {}, {Analytics.skill_id(held): 1.0}) - base == LibraryTuning.current().trend_weight, "a skill the AI always casts adds the trend weight to a build holding it")
	ok(Ideas.score(plan, {}, {"nothing_held": 1.0}) == base, "one it doesn't hold adds nothing")
	plan.free()
	for day in ["2026-12-01", "2026-12-02"]:
		DirAccess.remove_absolute("%s/%s/ai_skill_use.local.jsonl" % [dir, day])
		DirAccess.remove_absolute("%s/%s" % [dir, day])


# The Librarium's papers: studies at their own Loot's chance, listed among its drops, carried into a win's rewards.
func test_papers() -> void:
	var d: Dungeon = load(LIBRARIUM)
	ok(d.papers != null and d.papers.entries().size() >= 3 and d.papers.entries().all(func(it: Item) -> bool: return it.study != &"" and ResourceLoader.exists("res://Trees/%s.tres" % it.study)), "the Librarium holds papers: studies, each of a tree")
	ok(d.entries(&"drops").has(d.papers.entries()[0].name), "listed among its drops")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var n := 0
	for _i in 4000:
		if d.paper(rng) != null:
			n += 1
	ok(absf(n / 4000.0 - d.papers.chance) < 0.03, "a study falls at the Loot's chance (%d of 4000 at %s)" % [n, d.papers.chance])
	var lucky: Dungeon = d.duplicate()
	lucky.papers = d.papers.duplicate()
	lucky.papers.chance = 1.0
	Game.dungeon = lucky
	b.rewards = []
	Dungeon.arrive(b)
	ok(b.rewards.any(func(it: Item) -> bool: return it.study != &""), "a battle starts with a study among what winning brings")
	lucky.papers.chance = 0.0
	Game.dungeon = lucky
	b.rewards = []
	Dungeon.arrive(b)
	ok(not b.rewards.any(func(it: Item) -> bool: return it.study != &""), "at no chance, none")
	ok((load("res://Dungeons/infernal_meadows.tres") as Dungeon).paper(rng) == null, "a dungeon with no papers drops none")


# The desk: an Ideas button on a member's row lays its ideas out as hotbars of icons; one planned goes in the first letter not made.
func test_ideas_desk() -> void:
	var plan := _plan()
	plan.free()
	var d := LibraryDesk.new()
	tree.root.add_child(d)
	var think: Button = d.find_child("Think0", true, false)
	var row: Container = d.find_child("Ideas0", true, false)
	ok(think != null and row != null and not row.visible and row.get_child_count() == 0, "a member's row has an Ideas button; its ideas are not laid out until asked")
	think.button_pressed = true
	ok(row.visible and row.get_child_count() >= 1 and row.get_child_count() <= LibraryTuning.current().ideas_max, "pressed: the ideas, as buttons")
	var first: Button = row.get_child(0)
	var icons := first.get_child(0).get_children().filter(func(c: Node) -> bool: return c is TextureRect and c.texture != null)
	ok(icons.size() >= 2 and first.get_children().all(func(c: Node) -> bool: return not c is Label), "each a row of hotbar icons, no words")
	first.pressed.emit()
	ok(d.plan != null and d.letter == 0 and d.plan.purchases.size() >= 1 and d.plan.skill_points < 6, "picked: planned in letter A, the first not made, its points spent")
	d.free()
