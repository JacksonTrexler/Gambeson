class_name Starter
extends RefCounted

# A new game's starter (docs/plans/ws3-starter.md, soulforge-2 R79): what Begin does with the unit made in Soulforge's Starter tab (StarterBuilder), and what
# Entry's quick Play does with the one its form picked: the same code. The starter leads a roster that holds one of each other class, as new as it, and
# the stash holds the ring every player starts with; the level is a skill point a level past the first (Battle.starter()). The starter's figure and lead
# temper ride in its roster entry (Unit.to_dict()'s `figure` and `bio`), so the battle fields it as it was made.

const RING := preload("res://Items/red_spinel_ring.tres")  # every player starts with one in the stash
const ENTRY := "res://Scenes/entry.tscn"  # where the lineup (its sides and classes) is kept, and where the forge's Back returns
const SOULFORGE := "res://Scenes/Forges/soulforge.tscn"

static var scenario := ""  # the scenario Begin enters: what the entry screen had picked ("" is the demo's)
static var _lineup := {}


# The lineup Entry offers: {sides, roles, side, role, name} (its scene's exports; nothing is run).
static func lineup() -> Dictionary:
	if _lineup.is_empty():
		var e: Control = load(ENTRY).instantiate()
		_lineup = {sides = e.sides.duplicate(), roles = e.roles.duplicate(), side = e.default_side, role = e.default_role, name = e.default_name}
		e.free()
	return _lineup


# Starts a new game with `unit` (its side, class, name, figure and persona) at `level`: Game as a new starter leaves it, saved. `roles`: the classes that
# join it, one each (the lineup's when none are given).
static func begin(unit: Unit, level: int, roles: Array = []) -> void:
	var f := unit.faction
	var r := unit.role
	var nick := unit.nick
	Game.starter = {faction = f, role = r, name = nick, prep = true}  # it opens with a look round (Battle.prep)
	Game.hero = {faction = f, role = r, name = nick}
	Game.outfit = r.outfit()  # a new starter, in its class's starting items
	Game.hearts = 0
	Game.level = clampi(level, 1, Unit.MAX_LEVEL)  # a new starter starts over, at the level picked
	Game.xp = 0
	Game.equipped = []  # its class's default bar
	var lead := recruit(f, r, nick, Game.outfit)
	if unit.doll is UvDoll and UvDoll.own_look(unit.doll as UvDoll):
		lead.figure = (unit.doll as UvDoll).to_dict()
	if unit.bio and not unit.bio.kept().is_empty():
		lead.bio = unit.bio.kept()
	Game.roster.assign([lead])  # it leads; one of each other class may go with it, as new as it
	for x: Role in (roles if not roles.is_empty() else lineup().roles):
		if x != r:
			Game.roster.append(recruit(f, x, x.name, x.outfit()))
	Game.party.assign(range(Game.roster.size()))
	Game.party = Game.party_now()  # the first that fit
	if not Game.stash.any(func(it: Item): return it == RING):
		Game.stash.append(RING)  # the player's own trinket: a life once a battle
	Save.save()


# A new roster entry (Unit.to_dict()'s shape): a unit of class r at Game.level, in what it's given.
static func recruit(f: Faction, r: Role, nick: String, worn: Dictionary) -> Dictionary:
	var out := {}
	for slot in worn:
		out[slot] = Save.item_out(worn[slot])
	return {faction = f.resource_path, role = r.resource_path, name = nick, level = Game.level, outfit = out}


# Into the scenario, as Continue and Play go (a scenario that sets something up does it first).
static func enter(tree: SceneTree, go: String) -> void:
	var s := Scenario.by_path(go)
	if s:
		s.prepare()
	Play.go(tree, go)


# Soulforge on its Starter tab, Back to the entry screen (the screen being left is freed).
static func open(tree: SceneTree) -> ForgeShell:
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ENTRY
	s.play_scene = ""
	var old := tree.current_scene
	tree.root.add_child(s)  # (its first tab, Unit, is made: Persona and Look find it later)
	tree.current_scene = s
	if old:
		old.queue_free()
	s.select(s.builders.find(StarterBuilder))
	return s
