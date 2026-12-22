class_name Dungeon
extends Resource

# A dungeon instance behind one of Gamut's Tower's portals: where it leads, and what its menu tells you
# before you step through (GamutsTower.open_menu()) - how it's won, its enemies, and what winning it
# can bring at the floor's difficulty.
@export var name := ""
@export_file("*.tscn") var scene := ""
@export_multiline var blurb := ""
@export_multiline var goal := ""  # how it's won; {turns}: its escape portal's turns at the floor's difficulty (3 x it, rounded up)
@export var enemies: Array[PackedScene] = []  # what you'll meet there, each by its unit scene
@export var rewards: Array[Item] = []  # what winning brings, by floor (reward_floors)
@export var reward_floors: Array[float] = []  # the least difficulty each reward needs, in order; missing: any floor
@export var prize: Loot  # a rare windfall for winning it, on top of its rewards (arrive(): rolled once, its `chance` the knob; the Librarium's Libranium)
@export var papers: Loot  # a second windfall, of studies (Item.study): its own `chance` and weights (arrive(): rolled once; the Librarium's study papers)
@export var color := Color("#b58cff")  # its portal's
@export var mechanics: Array[String] = []  # the rules that set it apart, one line each: known when found or charted (Knowledge: category mechanics); how it's won is always shown (goal)
@export var secrets: Array[String] = []  # what it hides, one line each (category secrets)
@export var charts: Array[Item] = []  # the Brochure, Guide and Atlas files it may bring as a copy of its own (arrive(): by rarity weight, Tuning/knowledge.tres chart_chance)


# What winning it brings at difficulty d.
func rewards_at(d: float) -> Array[Item]:
	var out: Array[Item] = []
	for i in rewards.size():
		if rewards[i] and (i >= reward_floors.size() or d >= reward_floors[i] - 0.001):
			out.append(rewards[i])
	return out


# How it's won at difficulty d.
func goal_at(d: float) -> String:
	return goal.format({turns = ceili(3.0 * d)})




# Its key: its file's name (Dungeons/<key>.tres), what Knowledge files it under.
func key() -> String:
	return resource_path.get_file().get_basename() if resource_path else name.to_snake_case()


static func by_key(k: String) -> Dungeon:
	return Knowledge.dungeon(k) as Dungeon


# What it lists of a Knowledge category, in order: each monster by its scene's file name, each drop by its item's name (what it brings at any
# floor, then the charts it may bring), then the mechanics and the secrets as written.
func entries(cat: StringName) -> Array[String]:
	var out: Array[String] = []
	match cat:
		&"monsters":
			for e in enemies:
				if e:
					out.append(e.resource_path.get_file().get_basename())
		&"drops":
			for it in rewards:
				if it:
					out.append(it.name)
			for it in charts:
				if it:
					out.append(it.name)
			for l in [prize, papers]:
				if l:
					for it in l.entries():
						out.append(it.name)
		&"mechanics":
			out.append_array(mechanics)
		&"secrets":
			out.append_array(secrets)
	return out


# The scene behind a monster entry.
func enemy_scene(id: String) -> PackedScene:
	for e in enemies:
		if e and e.resource_path.get_file().get_basename() == id:
			return e
	return null


# An enemy as the menu lists it once known: name, vibe, max HP, and the skills they bring.
func enemy_line(e: PackedScene) -> String:
	var u: Unit = e.instantiate()
	var skills: Array = u.learned.filter(func(x: Slot): return x and x.skill).map(func(x: Slot): return x.skill.title())
	var out := "%s · %s · %d HP: %s" % [u.name, u.vibe, u.max_hp, ", ".join(skills)]
	u.free()
	return out


# Where a battle starts through Gamut's Tower (Game.difficulty, Game.dungeon): its floor's difficulty, what winning brings there, perhaps a chart of
# its own, and the place Knowledge files what the battle finds under. Nothing when it isn't through the tower.
static func arrive(battle: Battle) -> void:
	if Game.difficulty > 0.0:
		battle.difficulty = Game.difficulty
		Game.difficulty = 0.0
	var d := Game.dungeon
	if d:
		Game.dungeon = null
		Game.place = d.key()
		battle.rewards = d.rewards_at(battle.difficulty)
		var c := d.chart_drop(randf())
		if c:
			battle.rewards.append(c)
		var rng := RandomNumberGenerator.new()
		for w in [d.windfall(rng), d.paper(rng)]:
			if w:
				battle.rewards.append(w)


# Its prize this time, or null: one roll of its Loot (`chance`, then the weights) from rng.
func windfall(rng: RandomNumberGenerator) -> Item:
	return prize.roll(rng) if prize else null


# Its papers this time (a study), or null: one roll of its `papers` Loot.
func paper(rng: RandomNumberGenerator) -> Item:
	return papers.roll(rng) if papers else null


# One of its charts as a copy of its own, or null: roll in [0, 1) against chart_chance, then by the charts' rarity weights.
func chart_drop(roll: float) -> Item:
	var chance := KnowledgeTuning.current().chart_chance
	var pool := charts.filter(func(it: Item) -> bool: return it != null)
	if pool.is_empty() or roll >= chance:
		return null
	var total := 0.0
	for it in pool:
		total += Item.RARITY_WEIGHT[it.rarity]
	var at := roll / chance * total
	for it in pool:
		at -= Item.RARITY_WEIGHT[it.rarity]
		if at < 0.0:
			return Knowledge.chart(it, key())
	return Knowledge.chart(pool[-1], key())
