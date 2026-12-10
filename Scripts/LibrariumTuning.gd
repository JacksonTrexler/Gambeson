class_name LibrariumTuning
extends Resource

# The numbers the Librarium runs on (Librarium.gd; Tuning/librarium.tres: edit in the Inspector). The user, 2026-12-10 (F189): "new dungeon
# Librarium: mazes of shelves guarded by crazed scholars and rogue creations. Rewards are invariably books, skill books, knowledge books etc."
# Every number is a guess until tuned in play (F224: parametize it).

@export_group("Maze")  # a lattice of aisle-wide blocks, shelves between, a winding path carved through, larger atriums cut out of it
@export var lattice := Vector2i(16, 11)  # the maze's blocks, across and down
@export var aisle := 2  # tiles an aisle is wide (a shelf is one)
@export_range(0.0, 1.0, 0.01) var wind := 0.35  # the chance a carving path holds straight on where it could turn (low: winding)
@export_range(0.0, 1.0, 0.01) var loops := 0.08  # of the shelves left between two aisles of the maze, the share opened (a way round)
@export var atria := Vector2i(4, 6)  # atriums, least and most (fewer if the lattice has no room)
@export var atrium_min := Vector2i(3, 2)  # an atrium's size in blocks, least...
@export var atrium_max := Vector2i(4, 3)  # ...and most
@export var doors := Vector2i(2, 3)  # an atrium's openings into the maze, least and most
@export var tries := 80  # placements tried for an atrium before it is given up on

@export_group("Atriums")  # set pieces (SetPieces) and what guards them
@export var kinds: Array[StringName] = [&"pillared", &"stacked"]  # the set piece tags an atrium may answer: one each, drawn
@export var guards := Vector2i(2, 4)  # units in an atrium (not the one the party lands in), least and most
@export_range(0.0, 1.0, 0.01) var scholars := 0.35  # of the guards, the share that are crazed scholars (the rest golems of the floor's rung)
@export_range(0.0, 1.0, 0.01) var patrons := 0.1  # of the guards, the share that are Patrons of the Librarium
@export_range(0.0, 1.0, 0.01) var statues := 0.25  # of the golems, the share that are only statues of them
@export_range(0.0, 1.0, 0.01) var mouth_pair := 0.5  # the chance a door of an atrium is held by a pair of golems, one a tile of it

@export_group("Golems")
@export var golems: Array[PackedScene] = []  # the rungs, weakest first: the floor's difficulty picks one, an exhibit shows one above
@export var scholar: PackedScene
@export var patron: PackedScene  # a Patron of the Librarium (the Demonologist), now and then in place of a guard
@export var patron_loot: Loot  # what a patron may drop (very rarely a Skill Tome)
@export var statue: PackedScene
@export var tier_step := 0.5  # difficulty a rung of golem is worth: floor 0.5 the first rung, 1.0 the second, 1.5 the third
@export var shelf_loot: Loot  # what golems and scholars may drop
@export var vault_loot: Loot  # what a Golem Exhibit's golems, and the top rung, may drop

@export_group("Battlestacks")  # animated books riding one another on a tile (Battle.ride(), pop(); StackTuning), chaff with surprising skills
@export var battlestack: PackedScene
@export var stack_loot: Loot  # a dramatically reduced pool: a run of 6+ stacks should drop about double now and then
@export var stacks := Vector2i(1, 2)  # stacks in an atrium (not the landing's), least and most
@export var stack_height := Vector2i(1, 3)  # books on a stack, usually
@export_range(0.0, 1.0, 0.01) var tall_chance := 0.15  # the chance a stack is a tall one instead
@export var tall_height := Vector2i(5, 6)  # books on a tall stack (StackTuning.height caps it)
@export var stack_roles: Array[Role] = []  # whose skills a book may know: a random few of their options, never passives
@export var stack_skills := Vector2i(1, 2)  # random class skills a book has besides Strike, least and most
@export var stack_rank := 1  # how well it has them: poorly

@export_group("Golem Exhibit")  # a hallway of statues, a few of them not
@export var exhibit := Vector2i(5, 2)  # the hall's size in blocks
@export var live := Vector2i(1, 3)  # statues that are really golems, least and most
@export_range(0.0, 1.0, 0.01) var rung_up := 0.5  # the chance each of those is a rung above the floor's
@export var statue_gap := 2  # tiles between one statue and the next along a wall of the hall

static var _current: LibrariumTuning


static func current() -> LibrariumTuning:
	if _current == null:
		_current = load("res://Tuning/librarium.tres")
	return _current


# The golem rung the floor's difficulty d calls for, kept one below the top so the exhibit has a rung above.
func rung(d: float) -> int:
	return clampi(roundi((d - 0.5) / tier_step), 0, maxi(golems.size() - 2, 0))
