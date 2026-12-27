class_name Meadows
extends Node

# Infernal Meadows (Scenes/meadows.tscn), a child of its Battle: a "Paradise" of grass, light brush, a
# few ponds and thin streams, lakes with reeds and Siren's perches, generated in chunks around the party as it goes. Demons spawn beyond the
# whole party's perception in formations (Formation) beside the ground they keep to, up to the party's
# count x the area's difficulty alive at once. Once `kills_needed` are slain, the escape portal forms
# where the last one fell; it opens after more turns the higher the difficulty, spawning ramping up
# meanwhile, and one of the party stepping onto it once it's open wins the battle at once.

signal portal_formed(c: Vector2i, turns: int)
signal portal_opened(c: Vector2i)

const CHUNK := 12  # tiles a side
const NEAR := 1  # chunks kept generated around each of the party
const CLEAR := 4.0  # the landing kept dry: grass this far around the origin
const TILES := {&"grass": [Vector2i(0, 0), 0], &"brush": [Vector2i(0, 0), 3], &"pond": [Vector2i(3, 0), 0],
		&"shallows": [Vector2i(3, 0), 2], &"stream": [Vector2i(3, 0), 3], &"reeds": [Vector2i(0, 0), 0, 1], &"weeds": [Vector2i(0, 0), 0, 2], &"foliage": [Vector2i(0, 0), 0, 3], &"rock": [Vector2i(0, 0), 4]}  # ground -> [atlas coords, alternative, source (0)] in its tile set
const BRUSH: Array[StringName] = [&"reeds", &"weeds", &"foliage"]  # the grounds that screen sight (the brush tag)
static var SIREN: PackedScene:
	get: return load("res://Scenes/siren.tscn")
static var UNDINE: PackedScene:
	get: return load("res://Scenes/undine.tscn")

@export var demons: Faction
@export var formations: Array[Formation] = []
@export var armies: Array[Army] = []  # armies a spawn may draw instead of a formation (ArmyTuning.encounter_weight against each formation's weight), smaller (encounter_scale), as Squads off screen
@export var kills_needed := 30
@export var seed := 0  # 0: a fresh plane each time
@export var offscreen := true  # a formation arrives as a Squad, one entity off screen that explodes into its units as the party nears or one scries it
@export var spawns := true  # demons keep coming (off for tests that place their own)

var battle: Battle
var map: TileMapLayer  # the battle's (its own @onready isn't set until after this one's _ready)
var kills := 0
var squads: Array[Squad] = []  # the demons not yet exploded into units
var _made := 0
var portal: Variant = null  # where the escape portal forms (Vector2i), once enough have fallen
var portal_turns := 0  # its side's turns left before it opens
var opened := false
var mark: PortalMark
var rng := RandomNumberGenerator.new()
var _chunks := {}  # chunk -> true: generated
var _water := FastNoiseLite.new()
var _streams := FastNoiseLite.new()
var _brush := FastNoiseLite.new()
var _shore := FastNoiseLite.new()  # a lake's shore strays from a circle by it
var _reeds := FastNoiseLite.new()  # where reeds grow in and round a lake
var _lake_seed := 0
var _lakes := {}  # chunk -> its lake (lake_of(): a Dictionary) or null
var _lakes_made := 0
var residents: Array[Unit] = []  # what a lake and a perch brought: demons that stay put, not counted against the spawn cap
var _due: Array[Array] = []  # [scene, cell] of residents not yet placed (populate())


func _ready() -> void:
	battle = get_parent()
	map = battle.get_node("Map")
	Dungeon.arrive(battle)  # through Gamut's Tower: its floor's difficulty and the dungeon's rewards
	rng.seed = seed if seed else randi()
	_water.seed = rng.randi()
	_water.frequency = 0.07
	_streams.seed = rng.randi()
	_streams.frequency = 0.025
	_brush.seed = rng.randi()
	_brush.frequency = 0.18
	_shore.seed = rng.randi()
	_shore.frequency = 0.2
	_reeds.seed = rng.randi()
	_reeds.frequency = 0.35
	_lake_seed = rng.randi()
	if demons and demons not in battle.lasting:
		battle.lasting.append(demons)
	for c in battle.spawns.values():
		ensure_around(c)
	for u: Unit in battle.get_node("Units").get_children():
		ensure_around(u.cell)
	ensure_around(Vector2i.ZERO)
	battle.traveled.connect(_on_traveled)
	battle.driven.connect(func(u: Unit, _by: Unit, _tags: Array[StringName], _went: int, _hit: bool): _explore(u))  # pushed, pulled, sent
	battle.turn_changed.connect(_on_turn)
	battle.objectives.append(objective)
	battle.scried.connect(_on_scried)
	_mark_party()


# --- The plane

func _chunk_of(c: Vector2i) -> Vector2i:
	return Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK)))


# Generates the chunks within NEAR of c's that aren't yet.
func ensure_around(c: Vector2i) -> void:
	var k := _chunk_of(c)
	for dx in range(-NEAR, NEAR + 1):
		for dy in range(-NEAR, NEAR + 1):
			_generate(k + Vector2i(dx, dy))


func _generate(k: Vector2i) -> void:
	if k in _chunks:
		return
	_chunks[k] = true
	var laid: Array[Vector2i] = []
	for x in CHUNK:
		for y in CHUNK:
			var c := k * CHUNK + Vector2i(x, y)
			laid.append(c)
			var g := ground_at(c)
			var t: Array = TILES[g]
			map.set_cell(c, t[2] if t.size() > 2 else 0, t[0], t[1])
			battle.screens = battle.screens or g in BRUSH
	if battle.ground:
		battle.ground.queue(laid)  # drawn over the next frames (the ground's own; a chunk's cells and the 4 display cells round each)
	var lake: Variant = lake_of(k)
	if lake != null and not lake.found:
		_found(lake)


# What the plane is at c: mostly grass; a pond where the water noise runs high, shallows round it; a
# thin stream along the stream noise's zero line; light brush in patches; and lakes (lake_of()) over all but the landing.
func ground_at(c: Vector2i) -> StringName:
	if Vector2(c).length() < CLEAR:
		return &"grass"
	var k := _chunk_of(c)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var lake: Variant = lake_of(k + Vector2i(dx, dy))
			if lake != null and lake.area.has_point(c):
				var g := _lake_ground(lake, c)
				if g != &"":
					return g
	var w := _water.get_noise_2d(c.x, c.y)
	if w > 0.6:
		return &"pond"
	if w > 0.5:
		return &"shallows"
	if absf(_streams.get_noise_2d(c.x, c.y)) < 0.02:
		return &"stream"
	var b := _brush.get_noise_2d(c.x, c.y)
	var t := LocaleTuning.tuning()
	if b > t.foliage_above:
		return &"foliage"  # the heart of a tall grass patch: thick, screens sight
	if b > 0.5:
		return &"brush"
	if _reeds.get_noise_2d(c.x, c.y) > t.weeds_above:
		return &"weeds"  # scattered on open grass
	return &"grass"


# --- Locales (F139)
# A Lake: a blob of pond with shallows round it and reed patches among them and on the bank. Each chunk may centre one (lake_of(),
# from the seed and the chunk alone, so the plane stays the same whichever order it's reached in); some have a Siren's perch, rocks
# a little off shore, with Sirens on them. Lakes and perches are Locales (Battle.locales) a unit remembers as places, and
# bring their dwellers (SpawnTuning) when their chunk is made. Numbers: Tuning/locale.tres.

# The lake centred in chunk k, a Dictionary {center, water: radius, area: Rect2i, rocks: perch rocks, undines: how many, sirens, found},
# or null.
func lake_of(k: Vector2i) -> Variant:
	if k in _lakes:
		return _lakes[k]
	_lakes[k] = null
	var t := LocaleTuning.tuning()
	var r := RandomNumberGenerator.new()
	r.seed = hash([_lake_seed, k.x, k.y])
	if r.randf() >= t.lake_chance:
		return null
	var water := r.randf_range(t.lake_radius.x, t.lake_radius.y)
	var center := k * CHUNK + Vector2i(Vector2(r.randf_range(0.3, 0.7), r.randf_range(0.3, 0.7)) * CHUNK)
	var reach := water + t.shallows + t.reed_band + t.wobble
	if Vector2(center).length() < CLEAR + reach:
		return null  # the landing is kept dry
	var n := ceili(reach) + 1
	var lake := {center = center, water = water, area = Rect2i(center - Vector2i(n, n), Vector2i(2 * n + 1, 2 * n + 1)), rocks = [] as Array[Vector2i],
			undines = 0, sirens = 0, found = false}
	_lakes[k] = lake
	var spawn := Formation.tuning()
	if r.randf() < t.undine_chance:
		lake.undines = r.randi_range(spawn.lake_undines.x, spawn.lake_undines.y)
	if r.randf() < t.perch_chance:
		lake.rocks = _perch(lake, r.randi_range(spawn.perch_rocks.x, spawn.perch_rocks.y), r)
		if not lake.rocks.is_empty():
			lake.sirens = r.randi_range(spawn.perch_sirens.x, spawn.perch_sirens.y)
	return lake


# What the lake is at c, or &"" when c is past its bank: pond, shallows (reeds among them), reeds on the bank, a perch's rock.
func _lake_ground(lake: Dictionary, c: Vector2i) -> StringName:
	if c in lake.rocks:
		return &"rock"
	return _lake_shape(lake, c)


func _lake_shape(lake: Dictionary, c: Vector2i) -> StringName:
	var t := LocaleTuning.tuning()
	var d := Vector2(c).distance_to(Vector2(lake.center)) + _shore.get_noise_2d(c.x, c.y) * t.wobble
	var patch := _reeds.get_noise_2d(c.x, c.y)
	if d <= lake.water:
		return &"pond"
	if d <= lake.water + t.shallows:
		return &"reeds" if patch > t.reed_inner else &"shallows"
	if d <= lake.water + t.shallows + t.reed_band and patch > t.reed_patch:
		return &"reeds"
	return &""


# A perch's `count` rocks: a clump of the lake's water joining the first one found beside the bank, so they stand a little off shore.
func _perch(lake: Dictionary, count: int, r: RandomNumberGenerator) -> Array[Vector2i]:
	var shore: Array[Vector2i] = []
	for x in range(lake.area.position.x, lake.area.end.x):
		for y in range(lake.area.position.y, lake.area.end.y):
			var c := Vector2i(x, y)
			if _lake_shape(lake, c) == &"pond" and _banks(lake, c):
				shore.append(c)
	var rocks: Array[Vector2i] = []
	if shore.is_empty():
		return rocks
	rocks.append(shore[r.randi_range(0, shore.size() - 1)])
	while rocks.size() < count:
		var edge: Array[Vector2i] = []
		for rock in rocks:
			for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var c: Vector2i = rock + off
				if c not in rocks and c not in edge and _lake_shape(lake, c) == &"pond":
					edge.append(c)
		if edge.is_empty():
			break
		rocks.append(edge[r.randi_range(0, edge.size() - 1)])
	return rocks


# Whether a tile of the lake's shallows or reeds is beside c.
func _banks(lake: Dictionary, c: Vector2i) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var g := _lake_shape(lake, c + Vector2i(dx, dy))
			if g == &"shallows" or g == &"reeds":
				return true
	return false


# The lake is made with its chunk: its Locales (the perch's first, being within the lake's), and its dwellers due.
func _found(lake: Dictionary) -> void:
	lake.found = true
	_lakes_made += 1
	if not lake.rocks.is_empty():
		var box := Rect2i(lake.rocks[0], Vector2i.ONE)
		for rock: Vector2i in lake.rocks:
			box = box.expand(rock).expand(rock + Vector2i.ONE)
		var perch := Locale.new()
		perch.name = "Siren's perch %d" % _lakes_made
		perch.area = box.grow(1)
		perch.tags = [&"perch", &"siren"] as Array[StringName]
		battle.locales.append(perch)
	var l := Locale.new()
	l.name = "Lake %d" % _lakes_made
	l.area = lake.area
	l.tags = [&"lake", &"water"] as Array[StringName]
	battle.locales.append(l)
	for i in lake.sirens:
		_due.append([SIREN, lake.rocks[i % lake.rocks.size()]])
	for i in lake.undines:
		_due.append([UNDINE, lake.center + Vector2i(i, 0)])


# Puts the dwellers due onto the plane as the demons' turn opens (a chunk is made as the scene loads, before the battle is up; and
# a test that places its own turns spawns off). They arrive unnoticed: no one is told where the living are, and a Siren lures
# what comes near (bio: lure).
func _populate() -> void:
	if demons == null:
		return
	for d in _due:
		var u := battle.summon(d[0], demons, d[1])
		if u:
			u.died.connect(_on_kill)
			residents.append(u)
	_due.clear()


# --- The party and the demons

func party() -> Array[Unit]:
	return battle.members(battle.player.faction) if battle.player else ([] as Array[Unit])


# The party's luck, averaged and rounded: what trims (or, unlucky, swells) a spawning group (Formation.count()).
func party_luck() -> int:
	var ps := party()
	if ps.is_empty():
		return 0
	var sum := 0
	for u in ps:
		sum += u.luck
	return roundi(float(sum) / ps.size())


func alive_demons() -> int:
	var n := battle.members(demons).size() if demons else 0
	n -= residents.filter(func(u: Unit): return is_instance_valid(u) and u.is_alive()).size()
	for s in squads:
		n += s.size()  # a squad off screen counts its units
	return n


# How many demons may be alive at once: the party's count x the area's difficulty, doubled while the
# portal forms.
func cap() -> int:
	return maxi(ceili(party().size() * battle.difficulty), 1) * (2 if portal != null and not opened else 1)


# Out of the whole party's perception: every one of them farther away than it perceives. A first
# guess at where to look; summon() checks the real sight rules where each one lands.
func unseen(c: Vector2i) -> bool:
	for u in party():
		var reach := battle.perception_range(u)
		if Vector2(u.cell).distance_to(Vector2(c)) <= (reach if reach >= 0.0 else 12.0) + 0.0001:
			return false
	return true


# A spot for formation f: dry, free, out of every party member's perception, beside the ground it keeps
# to (water within 2 tiles), a ring or so beyond the party. Null when no try finds one.
func spot_for(f: Variant) -> Variant:  # a Formation or an Army: both say what ground they keep to (near)
	var members := party()
	if members.is_empty():
		return null
	var mid := Vector2.ZERO
	var far := 6.0
	for u in members:
		mid += Vector2(u.cell)
		far = maxf(far, battle.perception_range(u))
	mid /= members.size()
	for i in 60:
		var a := rng.randf() * TAU
		var c := Vector2i((mid + Vector2.from_angle(a) * (far + 2.0 + rng.randf() * 6.0)).round())
		ensure_around(c)
		if not battle.on_map(c) or battle.unit_at(c) or battle.depth(c) > 0 or not unseen(c):
			continue
		if f.near and not _beside(c, f.near):
			continue
		return c
	return null


func _beside(c: Vector2i, tag: StringName) -> bool:
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			if tag in battle.terrain(c + Vector2i(dx, dy)).tags:
				return true
	return false


# Spawns formation f at its spot: its roster, at their offsets (else the nearest free tiles out of
# the party's sight: Battle.summon()).
func spawn(f: Formation) -> Array[Unit]:
	var out: Array[Unit] = []
	var at: Variant = spot_for(f)
	if at == null:
		return out
	var roster := f.roster(battle.difficulty, party_luck())
	for i in roster.size():
		var off: Vector2i = f.offsets[i] if i < f.offsets.size() else Vector2i(i % 3, i / 3)
		var u := battle.summon(roster[i], demons, at + off, battle.player.faction if battle.player else null)  # out of the party's sight
		if u:
			u.died.connect(_on_kill)
			out.append(u)
	for p in party():
		battle.sighted(demons, p, p.cell)  # they arrive knowing where the living are
	return out


# Formation f as a Squad at its spot, off screen (explodes into its units by advance() or scry).
func muster(f: Formation) -> Squad:
	var at: Variant = spot_for(f)
	if at == null:
		return null
	_made += 1
	var s := Squad.of(f, battle.difficulty, demons, at, StringName("%s %d" % [f.name, _made]), party_luck())
	squads.append(s)
	return s


# Army a as Squads off screen at its spot, as many of them as the demons have room for (cap() less those alive; one always comes),
# each smaller than the army's own (ArmyTuning.encounter_scale). Empty when no spot is found.
func muster_army(a: Army) -> Array[Squad]:
	var at: Variant = spot_for(a)
	if at == null:
		return []
	_made += 1
	var made := a.muster(battle.difficulty, demons, at, StringName("%s %d" % [a.name, _made]), rng, ArmyTuning.current().encounter_scale, cap() - alive_demons())
	squads.append_array(made)
	return made


# One draw from formations (their weight) and armies (Army.draw_weight() x ArmyTuning.encounter_weight) together: a Formation or an Army.
func _draw() -> Variant:
	var list: Array = []
	var weights: Array[float] = []
	var total := 0.0
	for f in formations:
		list.append(f)
		weights.append(f.weight)
	for a in armies:
		list.append(a)
		weights.append(a.draw_weight() * ArmyTuning.current().encounter_weight)
	for w in weights:
		total += w
	if total <= 0.0:
		return null
	var roll := rng.randf() * total
	for i in list.size():
		roll -= weights[i]
		if roll <= 0.0:
			return list[i]
	return list[-1]


# Each squad off screen closes on the nearest of the party, and explodes where one of them perceives it.
func advance() -> void:
	_mark_party()
	var eyes := party()
	for s in squads.duplicate():
		var goal: Vector2i = s.cell
		var best := INF
		for u in eyes:
			var d := Vector2(u.cell).distance_to(Vector2(s.cell))
			if d < best:
				best = d
				goal = u.cell
		s.step(goal)
		if s.near(battle, eyes):
			_explode(s, battle.player.faction if battle.player else null)


func _mark_party() -> void:
	for u in party():
		if u.squad == &"":
			u.squad = &"party"  # the party is a squad


func _explode(s: Squad, unseen_by: Faction = null) -> void:
	squads.erase(s)
	_arrived(s.explode(battle, unseen_by))


# An information skill reached out `reach` tiles from `by`: the squads of others in it explode, in plain sight.
func _on_scried(by: Unit, reach: int) -> void:
	for s in squads.duplicate():
		if not Faction.friends(by.faction, s.faction) and Vector2(by.cell).distance_to(Vector2(s.cell)) <= reach:
			_explode(s)


func _arrived(units: Array[Unit]) -> void:
	for u in units:
		u.died.connect(_on_kill)
		battle.portitis(u)  # an astral or void unit in a squad comes through dazed; the plane's own demons are not planar (F268)
	for p in party():
		battle.sighted(demons, p, p.cell)  # they arrive knowing where the living are


# As the demons' turn opens: a formation joins them while they're under the cap - two while the
# portal forms. As the party's turn opens, a forming portal comes a turn closer.
func _on_turn(_was: Faction, now: Faction) -> void:
	if now == demons and spawns:
		_populate()
	if now == demons and spawns and not (formations.is_empty() and armies.is_empty()):
		advance()
		for i in (2 if portal != null and not opened else 1):
			if alive_demons() < cap():
				var drawn: Variant = _draw()
				if drawn is Army:
					muster_army(drawn)
					continue
				if drawn == null:
					continue
				var f: Formation = drawn
				if offscreen:
					muster(f)
				else:
					spawn(f)
	elif battle.player and now == battle.player.faction and portal != null and not opened:
		portal_turns -= 1
		if portal_turns <= 0:
			_open()
		else:
			mark.turns = portal_turns
	battle.objective_changed.emit()


func _on_kill(u: Unit) -> void:
	kills += 1
	if kills >= kills_needed and portal == null:
		form_portal(u.cell)
	battle.objective_changed.emit()


# The escape portal forms at c, opening after 3 x the area's difficulty turns (rounded up).
func form_portal(c: Vector2i) -> void:
	portal = c
	portal_turns = ceili(3.0 * battle.difficulty)
	mark = PortalMark.new()
	mark.turns = portal_turns
	battle.add_child(mark)
	battle.move_child(mark, battle.get_node("Map").get_index() + 1)
	mark.position = map.map_to_local(c)
	portal_formed.emit(c, portal_turns)


# Emergency Exit: the portal forming opens `n` turns sooner.
func hasten(n: int) -> void:
	portal_turns -= n
	if portal_turns <= 0:
		_open()
	else:
		mark.turns = portal_turns
	battle.objective_changed.emit()


func _open() -> void:
	opened = true
	mark.turns = 0
	portal_opened.emit(portal)
	var u := battle.unit_at(portal)
	if u and battle.player and Faction.friends(u.faction, battle.player.faction):
		battle.escape(u)


# The plane grows around the party wherever one of them goes, however it got there.
func _explore(u: Unit) -> void:
	if battle.player and Faction.friends(u.faction, battle.player.faction):
		ensure_around(u.cell)


func _on_traveled(u: Unit, _from: Vector2i, path: Array[Vector2i]) -> void:
	_explore(u)
	if battle.player and Faction.friends(u.faction, battle.player.faction):
		if opened and (portal in path or u.cell == portal):
			battle.escape(u)


# The battle's objective as the HUD's panel lists it: the kills the portal wants, then where the portal is.
func objective(_f: Faction) -> String:
	return "Demons slain: %d / %d%s" % [kills, kills_needed,
			("" if portal == null else ("\nThe portal is open" if opened else "\nThe portal opens in %d" % portal_turns))]
