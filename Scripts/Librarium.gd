class_name Librarium
extends Node

# The Librarium (Scenes/librarium.tscn), a child of its Battle (the user, 2026-12-10, F189): "mazes of shelves guarded by crazed scholars and
# rogue creations. Rewards are invariably books". It lays itself out in its _ready, before the Battle's:
#  - a lattice of aisle-wide blocks with a shelf (Terrain/shelf.tres) between each pair, a winding path carved through all of them (a randomised
#    depth-first walk; LibrariumTuning.wind: how straight), some shelves opened for ways round (loops); larger atriums cut out of it, each opened
#    to the maze at a few doors, and a hall for the Golem Exhibit with a door at each end. Seeded (`seed`), tuned in Tuning/librarium.tres.
# Once the Battle is up (_begin): each atrium takes a set piece through SetPieces (Tuning/setpieces.tres, the tag drawn from LibrariumTuning.kinds)
# and its guards (crazed scholars and golems of the floor's rung, some of them only statues); some doors are held by a pair of golems; the Golem
# Exhibit's hall is lined with statues of golems, a rung above the floor's among them, and a few of them are not statues. The party lands in the
# first atrium; an exit portal opens in the farthest, and stepping onto it wins (Battle.escape()).

const STONE := Vector2i(4, 0)  # a floor tile in the scene's set (source 0; alternative 1 is an atrium's); the shelf is source 1
const ATRIUM := 1
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

@export var seed := 0  # 0: a fresh Librarium each time
@export var guards := true  # the atriums are manned (off for tests that place their own)

var battle: Battle
var map: TileMapLayer  # the battle's (its own @onready isn't set until after this one's _ready)
var tuning: LibrariumTuning
var rng := RandomNumberGenerator.new()
var size := Vector2i.ZERO  # the map's tiles
var floor_cells: Dictionary[Vector2i, bool] = {}  # walkable floor as laid (a set piece's shelves come later)
var atria: Array[Rect2i] = []  # in tiles; the first is where the party lands, the last has the exit
var exhibit := Rect2i()  # the Golem Exhibit's hall, in tiles (empty: it found no room)
var doors: Array = []  # [{rect: an atrium's or the hall's Rect2i, gate: Array[Vector2i] its tiles, kind: &"atrium" or &"exhibit"}]
var landing := Vector2i.ZERO
var exit := Vector2i.ZERO
var mark: PortalMark
var made: Array[Unit] = []  # what it manned the maze with
var _blocks: Dictionary[Vector2i, bool] = {}  # blocks reserved for an atrium or the hall
var _open: Dictionary = {}  # "a|b" -> true: a gate opened between two blocks


func _ready() -> void:
	battle = get_parent()
	map = battle.get_node("Map")
	tuning = LibrariumTuning.current()
	if Game.difficulty > 0.0:  # through Gamut's Tower: its floor's difficulty and the dungeon's rewards, as the Meadows
		battle.difficulty = Game.difficulty
		Game.difficulty = 0.0
	if Game.dungeon:
		battle.rewards = Game.dungeon.rewards_at(battle.difficulty)
		Game.dungeon = null
	rng.seed = seed if seed else randi()
	lay()
	_paint()
	for f in battle.spawns.keys():
		battle.spawns[f] = landing
	var near: Array[Vector2i] = []
	for c in _cells(atria[0]):
		if c != landing:
			near.append(c)
	near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(landing)) < Vector2(b).distance_to(Vector2(landing)))
	var cells: Array[Vector2i] = []
	cells.assign(near.slice(0, battle.companion_cells.size()))
	battle.companion_cells = cells
	battle.ready.connect(_begin, CONNECT_ONE_SHOT)


# --- The maze

# Lays the floor plan (floor_cells, atria, exhibit, doors, landing, exit) from the seed, touching nothing else.
func lay() -> void:
	var l := tuning.lattice
	size = Vector2i(1 + l.x * pitch(), 1 + l.y * pitch())
	_blocks.clear()
	_open.clear()
	floor_cells.clear()
	atria.clear()
	doors.clear()
	var taken: Array[Rect2i] = []
	var hall := _room(tuning.exhibit, taken)  # the hall first: it needs the most room
	var rooms: Array[Rect2i] = []
	for n in rng.randi_range(tuning.atria.x, tuning.atria.y):
		var r := _room(Vector2i(rng.randi_range(tuning.atrium_min.x, tuning.atrium_max.x), rng.randi_range(tuning.atrium_min.y, tuning.atrium_max.y)), taken)
		if r.size != Vector2i.ZERO:
			rooms.append(r)
	for r in taken:
		for b in _cells(r):
			_blocks[b] = true
	_carve_maze()
	for r in rooms:
		_floor(_tiles(r))
	exhibit = Rect2i()
	if hall.size != Vector2i.ZERO:
		_floor(_tiles(hall))
		exhibit = _tiles(hall)
		_door(hall, &"exhibit", true)
	for r in rooms:
		atria.append(_tiles(r))
		_door(r, &"atrium", false)
	_order()


func pitch() -> int:
	return tuning.aisle + 1


# The tile where block b's floor begins.
func _origin(b: Vector2i) -> Vector2i:
	return Vector2i(1, 1) + b * pitch()


# Blocks `n` wide and tall somewhere clear of `taken` (one block of margin round each, and the lattice's edge), or an empty Rect2i. Remembers the place.
func _room(n: Vector2i, taken: Array[Rect2i]) -> Rect2i:
	var slack := tuning.lattice - n - Vector2i(2, 2)
	if slack.x < 0 or slack.y < 0:
		return Rect2i()
	for i in tuning.tries:
		var r := Rect2i(Vector2i(1, 1) + Vector2i(rng.randi_range(0, slack.x), rng.randi_range(0, slack.y)), n)
		if not taken.any(func(o: Rect2i) -> bool: return o.grow(1).intersects(r)):
			taken.append(r)
			return r
	return Rect2i()


# The tiles a rectangle of blocks spans.
func _tiles(r: Rect2i) -> Rect2i:
	return Rect2i(_origin(r.position), r.size * pitch() - Vector2i.ONE)


func _cells(r: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			out.append(Vector2i(x, y))
	return out


func _floor(t: Rect2i) -> void:
	for c in _cells(t):
		floor_cells[c] = true


func _block_floor(b: Vector2i) -> void:
	_floor(Rect2i(_origin(b), Vector2i(tuning.aisle, tuning.aisle)))


# The shelf tiles between block a and its neighbour a + d.
func _gate(a: Vector2i, d: Vector2i) -> Array[Vector2i]:
	var o := _origin(a)
	var out: Array[Vector2i] = []
	for k in tuning.aisle:
		match d:
			Vector2i.RIGHT:
				out.append(o + Vector2i(tuning.aisle, k))
			Vector2i.LEFT:
				out.append(o + Vector2i(-1, k))
			Vector2i.DOWN:
				out.append(o + Vector2i(k, tuning.aisle))
			_:
				out.append(o + Vector2i(k, -1))
	return out


func _link(a: Vector2i, d: Vector2i) -> Array[Vector2i]:
	var g := _gate(a, d)
	for c in g:
		floor_cells[c] = true
	_open["%s|%s" % [a, a + d]] = true
	_open["%s|%s" % [a + d, a]] = true
	return g


func _linked(a: Vector2i, d: Vector2i) -> bool:
	return _open.has("%s|%s" % [a, a + d])


func _free_block(b: Vector2i) -> bool:
	var l := tuning.lattice
	return b.x >= 0 and b.y >= 0 and b.x < l.x and b.y < l.y and not _blocks.has(b)


# A randomised depth-first walk over the blocks no room holds: a winding spanning tree (LibrariumTuning.wind), then a few more gates for loops.
func _carve_maze() -> void:
	var l := tuning.lattice
	var start := Vector2i(-1, -1)
	for x in l.x:
		for y in l.y:
			if start.x < 0 and _free_block(Vector2i(x, y)):
				start = Vector2i(x, y)
	if start.x < 0:
		return
	var seen := {start: true}
	var stack: Array[Vector2i] = [start]
	var heading := Vector2i.ZERO
	_block_floor(start)
	while not stack.is_empty():
		var at: Vector2i = stack[-1]
		var ways: Array[Vector2i] = []
		for d in DIRS:
			if _free_block(at + d) and not seen.has(at + d):
				ways.append(d)
		if ways.is_empty():
			stack.pop_back()
			if not stack.is_empty():
				heading = at - stack[-1]
			continue
		var d: Vector2i = ways[rng.randi() % ways.size()]
		if heading in ways and rng.randf() < tuning.wind:
			d = heading
		_link(at, d)
		_block_floor(at + d)
		seen[at + d] = true
		stack.append(at + d)
		heading = d
	for x in l.x:
		for y in l.y:
			var b := Vector2i(x, y)
			if not _free_block(b):
				continue
			for d in [Vector2i.RIGHT, Vector2i.DOWN]:
				if _free_block(b + d) and not _linked(b, d) and rng.randf() < tuning.loops:
					_link(b, d)


# Opens room r (blocks) to the maze: a door at each short end of a hall, a few anywhere round an atrium.
func _door(r: Rect2i, kind: StringName, hall: bool) -> void:
	var cands: Array = []  # [block inside, direction out]
	for b in _cells(r):
		for d in DIRS:
			if not r.has_point(b + d) and _free_block(b + d):
				cands.append([b, d])
	var chosen: Array = []
	if hall:
		for side in [Vector2i.LEFT, Vector2i.RIGHT]:
			var sc := cands.filter(func(c: Array) -> bool: return c[1] == side)
			chosen.append_array(_pick(sc, 1))
	else:
		chosen = _pick(cands, rng.randi_range(tuning.doors.x, tuning.doors.y))
	for c in chosen:
		doors.append({rect = _tiles(r), gate = _link(c[0], c[1]), kind = kind})


# n entries of `from`, by the seeded RNG.
func _pick(from: Array, n: int) -> Array:
	var pool := from.duplicate()
	var out := []
	while out.size() < n and not pool.is_empty():
		out.append(pool.pop_at(rng.randi() % pool.size()))
	return out


# The first atrium is where the party lands (the leftmost), the last (the one furthest from it) has the exit.
func _order() -> void:
	if atria.is_empty():
		atria.append(_tiles(Rect2i(Vector2i.ONE, Vector2i(2, 2))))  # no room found at all: a lone room, the way out beside the landing
		_floor(atria[0])
	atria.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.position.x < b.position.x)
	var first := atria[0]
	var far := atria[-1]
	for a in atria:
		if Vector2(a.get_center()).distance_to(Vector2(first.get_center())) > Vector2(far.get_center()).distance_to(Vector2(first.get_center())):
			far = a
	atria.erase(far)
	atria.append(far)
	landing = first.get_center()
	exit = far.get_center()
	if exit == landing:
		exit = first.position


func _paint() -> void:
	for x in size.x:
		for y in size.y:
			var c := Vector2i(x, y)
			if floor_cells.has(c):
				map.set_cell(c, 0, STONE, ATRIUM if atria.any(func(r: Rect2i) -> bool: return r.has_point(c)) else 0)
			else:
				map.set_cell(c, 1, Vector2i.ZERO)


# Whether c is floor now (not a shelf: a set piece may have laid some).
func walkable(c: Vector2i) -> bool:
	return floor_cells.has(c) and not (battle.terrain(c) and &"shelf" in battle.terrain(c).tags)


# --- Once the battle is up

func _begin() -> void:
	var pieces := SetPieces.current()
	for r in atria:
		if tuning.kinds.is_empty():
			break
		var keep: Array = [landing, exit]
		for d in doors:
			if d.rect == r:
				keep.append_array(d.gate)
		pieces.make(battle, [tuning.kinds[rng.randi() % tuning.kinds.size()]], rng, {bounds = r, keep_clear = keep, clear = 1.5})
	mark = PortalMark.new()
	mark.turns = 0
	battle.add_child(mark)
	battle.move_child(mark, map.get_index() + 1)
	mark.position = map.map_to_local(exit)
	battle.traveled.connect(func(u: Unit, _from: Vector2i, path: Array[Vector2i]) -> void: _step(u, path))
	battle.driven.connect(func(u: Unit, _by: Unit, _tags: Array[StringName], _went: int, _hit: bool) -> void: _step(u, [] as Array[Vector2i]))
	battle.objectives.append(objective)
	battle.objective_changed.emit()
	if guards:
		man()


# Mans the maze: the atriums' guards, the pairs at doors, the Golem Exhibit. Returns what it placed.
func man() -> Array[Unit]:
	var rung := tuning.rung(battle.difficulty)
	for r in atria.slice(1):  # nobody at the landing
		for n in rng.randi_range(tuning.guards.x, tuning.guards.y):
			var c := _spot(r)
			if tuning.patron and rng.randf() < tuning.patrons:
				_place(tuning.patron, c, tuning.patron_loot)
			elif rng.randf() < tuning.scholars:
				_place(tuning.scholar, c, tuning.shelf_loot)
			else:
				_golem(rung, c, rng.randf() < tuning.statues, tuning.shelf_loot)
	for r in atria.slice(1):
		if tuning.battlestack:
			for n in rng.randi_range(tuning.stacks.x, tuning.stacks.y):
				_stack(_spot(r))
	for d in doors:
		if d.kind == &"atrium" and d.rect != atria[0] and rng.randf() < tuning.mouth_pair:  # a pair at the mouth: a golem to a tile of the gate
			for c: Vector2i in d.gate:
				_golem(rung, c, false, tuning.shelf_loot)
	if exhibit.size != Vector2i.ZERO:
		_man_exhibit(rung)
	return made


# A bare floor tile in r, off its edge, to put a guard on.
func _spot(r: Rect2i) -> Vector2i:
	var inner := r.grow(-1)
	for i in 30:
		var c := inner.position + Vector2i(rng.randi() % maxi(inner.size.x, 1), rng.randi() % maxi(inner.size.y, 1))
		if walkable(c) and battle.unit_at(c) == null and c != exit:
			return c
	return r.get_center()


func _place(scene: PackedScene, c: Vector2i, loot: Loot) -> Unit:
	var u := battle.summon(scene, load("res://Factions/librarium.tres"), c)
	if u:
		u.loot = loot
		made.append(u)
	return u


# A stack of battlestacks on c (usually a few, now and then a tall one): the first lands on c, the rest ride it (Battle.ride()). Each knows a random
# class skill or two, poorly.
func _stack(c: Vector2i) -> Array[Unit]:
	var out: Array[Unit] = []
	var n := rng.randi_range(tuning.tall_height.x, tuning.tall_height.y) if rng.randf() < tuning.tall_chance else rng.randi_range(tuning.stack_height.x, tuning.stack_height.y)
	for i in n:
		var u := _place(tuning.battlestack, c, tuning.stack_loot)
		if u == null:
			break
		_dress(u)
		if not out.is_empty() and not battle.ride(u, out[0]):
			battle.release(u)  # no room on the stack: not at all (the next bare floor would only scatter them)
			made.erase(u)
			break
		out.append(u)
	return out


# Gives a book a few random class skills (tuning.stack_roles' options), at tuning.stack_rank.
func _dress(u: Unit) -> void:
	var pool: Array[Skill] = []
	for r in tuning.stack_roles:
		for s in r.options:
			if s and not s.passive and s not in pool and s not in u.slots.map(func(x: Slot) -> Skill: return x.skill):
				pool.append(s)
	var learned := u.learned.duplicate()
	for i in rng.randi_range(tuning.stack_skills.x, tuning.stack_skills.y):
		if pool.is_empty():
			break
		var x := Slot.new()
		x.skill = pool.pop_at(rng.randi() % pool.size())
		x.rank = tuning.stack_rank
		learned.append(x)
	u.learned.assign(learned)
	u.sync_bar()


# A golem of rung `rung`, or a statue of one (a Statue wearing its look, and remembering what it depicts in the meta `depicts`: nothing animates it).
func _golem(rung: int, c: Vector2i, as_statue: bool, loot: Loot) -> Unit:
	var scene := tuning.golems[clampi(rung, 0, tuning.golems.size() - 1)]
	if not as_statue:
		return _place(scene, c, loot)
	var model: Unit = scene.instantiate()
	var u := _place(tuning.statue, c, null)
	if u:
		u.look = model.look
		u.set_meta(&"depicts", model.nick)
	model.free()
	return u


# The hall's two walls of statues (one every statue_gap + 1 tiles), golems of any rung up to one above the floor's among them, and a few that are
# real golems, standing as still as the rest.
func _man_exhibit(rung: int) -> void:
	var t := exhibit
	var top := mini(rung + 1, tuning.golems.size() - 1)
	var spots: Array[Vector2i] = []
	for x in range(t.position.x + 1, t.end.x - 1, tuning.statue_gap + 1):
		spots.append(Vector2i(x, t.position.y))
		spots.append(Vector2i(x, t.end.y - 1))
	var alive := _pick(range(spots.size()), rng.randi_range(tuning.live.x, tuning.live.y))
	for i in spots.size():
		if i in alive:
			_golem(top if rng.randf() < tuning.rung_up else rung, spots[i], false, tuning.vault_loot)
		else:
			_golem(rng.randi_range(0, top), spots[i], true, null)


# --- Winning

# A unit of the player's side that stands on the exit portal, or walked over it, escapes.
func _step(u: Unit, path: Array[Vector2i]) -> void:
	if not battle.player or not Faction.friends(u.faction, battle.player.faction):
		return
	if u.cell == exit or exit in path:
		battle.escape(u)


func objective(_f: Faction) -> String:
	return "Find the way out of the Librarium\nReach the portal"


# Whether every atrium and the hall, and the exit, are joined to the landing by floor alone: the maze's one promise.
func connected() -> bool:
	var rooms: Array[Rect2i] = atria.duplicate()
	if exhibit.size != Vector2i.ZERO:
		rooms.append(exhibit)
	var seen := {landing: true}
	var queue: Array[Vector2i] = [landing]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for d in DIRS:
			var n := at + d
			if not seen.has(n) and walkable(n):
				seen[n] = true
				queue.append(n)
	return seen.has(exit) and rooms.all(func(r: Rect2i) -> bool: return _cells(r).any(func(c: Vector2i) -> bool: return seen.has(c)))
