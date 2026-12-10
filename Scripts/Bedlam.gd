class_name Bedlam
extends Node

# Bedlam (Scenes/bedlam.tscn), a child of its Battle: a sample of high level combat (the user, 2026-12-10: "create scenario Bedlam:
# Highest leaders lead parties of generals. Solo generals have quality equipment, leader generals may have 1-6 reports of varying
# power"). A free-for-all: each side in `sides` fields its highest leader (the strongest unit of its pool tagged general: Senator Erving
# for Lancin) leading a few generals, and each of those is solo, in quality gear, or a leader general with 1-6 reports of lesser power.
# Parties are drawn by tag over the unit pool, as an Army's are (Army.profile(), pick()), and a side with no unit of its own (Nemes
# past its marshal, Lancin past Erving) fills from classes (BedlamTuning.roles), readied as an NPC's skills are. Everything is laid down in
# this node's _ready, before the Battle's, so the battle starts as any scene's does; the player joins their side behind its leader.
# Nobody is listed: a unit added later with the right faction and tags joins. Numbers: Tuning/bedlam.tres.

const RARITIES: Array = ["common", "uncommon", "rare", "epic", "legendary", "mythic"]  # Item.rarity's order
const GRASS := Vector2i(0, 0)
const ROUGH := Vector2i(1, 0)  # tiles of the scene's set (source 0)

@export var sides: Array[Faction] = []  # who fights: each brings a party, round a ring
@export var seed := 0  # 0: a fresh fight each time

var battle: Battle
var map: TileMapLayer
var tuning: BedlamTuning
var rng := RandomNumberGenerator.new()
var parties: Dictionary[Faction, Array] = {}  # per side as fielded (the stance copy where it has one): its units, the highest leader first
var anchors: Dictionary[Faction, Vector2i] = {}
var taken: Dictionary[Vector2i, bool] = {}  # cells given out
var worn: Array[Item] = []  # quality gear given out so far (BedlamTuning.unique_gear)

static var _items: Array[Item] = []
static var _read := false


func _ready() -> void:
	battle = get_parent()
	map = battle.get_node("Map")
	tuning = BedlamTuning.current()
	rng.seed = seed if seed else randi()
	_anchor()
	_lay()
	for f in sides:
		taken[_joining(f)] = true  # kept for a player who joins this side
	for f in sides:
		parties[f] = _field(f)
	battle.spawns.clear()
	for f in sides:
		battle.spawns[f] = _joining(f)


# --- The field

# Each side's anchor: its leader's cell, on a ring round the middle.
func _anchor() -> void:
	var mid := Vector2(tuning.size) * 0.5
	var r := Vector2(tuning.size) * tuning.spread
	for i in sides.size():
		var a := TAU * i / maxf(sides.size(), 1.0) + PI * 0.25
		anchors[sides[i]] = Vector2i((mid + Vector2(cos(a) * r.x, sin(a) * r.y)).round())


func _lay() -> void:
	for x in tuning.size.x:
		for y in tuning.size.y:
			var c := Vector2i(x, y)
			var near := anchors.values().any(func(a: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(c)) <= tuning.clear)
			var roll := rng.randf()
			if near or roll >= tuning.rough + tuning.bramble:
				map.set_cell(c, 0, GRASS)
			elif roll < tuning.bramble:
				map.set_cell(c, 0, GRASS, 2)  # the scene's bramble variant
			else:
				map.set_cell(c, 0, ROUGH)


# The way side f faces: the middle of the map.
func _forward(f: Faction) -> Vector2i:
	var d := Vector2(Vector2(tuning.size) * 0.5 - Vector2(anchors[f]))
	return Vector2i(d.normalized().round()) if d.length() > 0.0 else Vector2i.RIGHT


# --- The parties

# Where a player on side f joins: behind its leader.
func _joining(f: Faction) -> Vector2i:
	return anchors[f] - _forward(f) * 2


# Side f's party on the field, its highest leader first: the leader, its generals, each general's reports.
func _field(f: Faction) -> Array[Unit]:
	var as_side := f.stance(false, false) if (f.neutral or f.aloof) else f  # the Olent are aloof and neutral elsewhere; here they fight
	var out: Array[Unit] = []
	var pool := _pool(f)
	var chiefs: Array[PackedScene] = pool.filter(func(s: PackedScene) -> bool: return &"general" in Army.profile(s).tags)
	var rest: Array[PackedScene] = pool.filter(func(s: PackedScene) -> bool: return s not in chiefs)
	chiefs.sort_custom(func(a: PackedScene, b: PackedScene) -> bool: return Army.profile(a).strength > Army.profile(b).strength)
	var top: Unit
	if chiefs.is_empty():
		top = _class_unit(as_side, tuning.general_level + tuning.level_spread, "%s Leader" % f.name)
	else:
		top = chiefs.pop_front().instantiate()
		top.faction = as_side
	var n := rng.randi_range(tuning.generals.x, tuning.generals.y)
	var generals: Array[Unit] = []
	for i in n:
		var g: Unit
		if chiefs.is_empty():
			g = _class_unit(as_side, tuning.general_level + rng.randi_range(-tuning.level_spread, tuning.level_spread), "%s General %d" % [f.name, i + 1])
		else:
			g = Army.pick(chiefs, rng).instantiate()
			chiefs = chiefs.filter(func(s: PackedScene) -> bool: return s.resource_path != g.scene_file_path)  # each once
			g.faction = as_side
		generals.append(g)
	var front: Array[Unit] = [top]  # the line: the leader in the middle, a general each side of it, outward
	for i in generals.size():
		if i % 2 == 0:
			front.append(generals[i])
		else:
			front.push_front(generals[i])
	var mid := front.find(top)
	var fwd := _forward(f)
	var side := Vector2i(-fwd.y, fwd.x)
	for i in front.size():
		var g := front[i]
		var chance := tuning.leader_report_chance if g == top else tuning.report_chance
		var k := rng.randi_range(tuning.reports.x, tuning.reports.y) if rng.randf() < chance else 0
		var at := anchors[f] + side * ((i - mid) * tuning.gap)
		var squad := StringName("bedlam_%s_%d" % [f.name.to_lower(), i])
		g.squad = squad
		if g != top:
			g.follows = top
		_place(g, at, out)
		g.set_meta(&"bedlam_reports", k)
		for j in k:  # a row behind the general to a side each, then the next row back
			var r := _report(as_side, rest, Army.strength_of(g), g, "%s Report" % f.name)
			r.squad = squad
			r.follows = g
			_place(r, at - fwd * tuning.back * (j / 2 + 1) + side * ((j % 2) * 2 - 1), out)
	for g in front:  # quality gear: a solo general's the better
		_gear(g, tuning.leader_rarity if (g == top or g.get_meta(&"bedlam_reports") > 0) else tuning.solo_rarity)
	out.erase(top)
	out.push_front(top)  # the highest leader first
	return out


# One report of general g: of the side's own pool, at most report_power of g's strength and the weaker the commoner (Army.pick), else a
# class unit under g's level.
func _report(as_side: Faction, rest: Array[PackedScene], strength: float, g: Unit, nick: String) -> Unit:
	var fits: Array[PackedScene] = rest.filter(func(s: PackedScene) -> bool: return Army.profile(s).strength <= strength * tuning.report_power)
	if not fits.is_empty():
		var u: Unit = Army.pick(fits, rng).instantiate()
		u.faction = as_side
		return u
	var lv := roundi(g.level * tuning.report_level * rng.randf_range(1.0 - tuning.report_spread, 1.0 + tuning.report_spread))
	return _class_unit(as_side, maxi(lv, 1), nick)


# Gives u the cell nearest `want` not yet taken and puts it on the field (Battle._ready moves it onto the map).
func _place(u: Unit, want: Vector2i, out: Array[Unit]) -> void:
	var c := want
	var tries := 0
	while (c in taken or not Rect2i(Vector2i.ZERO, tuning.size).has_point(c)) and tries < 200:
		tries += 1
		c = want + Vector2i(rng.randi_range(-tries / 8 - 1, tries / 8 + 1), rng.randi_range(-tries / 8 - 1, tries / 8 + 1))
	taken[c] = true
	u.cell = c
	battle.get_node("Units").add_child(u, true)
	out.append(u)


# --- The pool

# Unit scenes of side f (Army.profile(): by faction and tags, the Meadows' way).
func _pool(f: Faction) -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for s in Army.scenes():
		if Army.profile(s).faction == f:
			out.append(s)
	return out


# A unit of a random class at `level` on side f, an NPC (a bio makes it one: its points spend themselves as it readies).
func _class_unit(f: Faction, level: int, nick: String) -> Unit:
	return class_unit(tuning, rng, f, level, nick)


# The same, callable by any scenario (Arena): classes, tempers and support roles from `t`.
static func class_unit(t: BedlamTuning, rng: RandomNumberGenerator, f: Faction, level: int, nick: String) -> Unit:
	var stem: StringName = t.roles[rng.randi_range(0, t.roles.size() - 1)]
	var u := Battle.from_role(f, load("res://Roles/%s.tres" % stem), nick)
	u.bio = Bio.new()
	u.bio.behaviour = &"helpful" if stem in t.support_roles else t.tempers[rng.randi_range(0, t.tempers.size() - 1)]
	u.level = clampi(level, 1, Unit.MAX_LEVEL)
	var outfit: Dictionary = u.role.outfit()
	for slot in outfit:
		u.set(slot, outfit[slot])
	return u


# --- Gear

# Every wearable item (Items/), read once.
static func items() -> Array[Item]:
	if not _read:
		_read = true
		for f in DirAccess.get_files_at("res://Items"):
			f = f.trim_suffix(".remap")
			if f.ends_with(".tres"):
				var it := load("res://Items/" + f) as Item
				if it and it.slot in ["armor", "weapon", "trinket"] and not it.binding:
					_items.append(it)
	return _items


# In each of the slots, u wears an item of at least `least` rarity (the best there is where none is that good) unless it wears as good.
func _gear(u: Unit, least: StringName) -> void:
	var floor_rank := RARITIES.find(String(least))
	for slot in tuning.gear_slots:
		var have: Item = u.get(slot)
		var mine := RARITIES.find(have.rarity) if have else -1
		var fits: Array[Item] = items().filter(func(it: Item) -> bool: return it.slot == slot and u.can_wear(it))
		if fits.is_empty():
			continue
		var best := 0
		for it in fits:
			best = maxi(best, RARITIES.find(it.rarity))
		var want := mini(floor_rank, best)
		if mine >= want and have != null:
			continue
		var pick: Item = null
		for rank in range(want, -1, -1):  # the best tier with one nobody in the fight wears yet
			var tier: Array[Item] = fits.filter(func(it: Item) -> bool: return RARITIES.find(it.rarity) == rank and (not tuning.unique_gear or it not in worn))
			if rank == want:  # (the floor and anything above it)
				tier = fits.filter(func(it: Item) -> bool: return RARITIES.find(it.rarity) >= want and (not tuning.unique_gear or it not in worn))
			if not tier.is_empty():
				pick = tier[rng.randi_range(0, tier.size() - 1)]
				break
		if pick == null:  # all worn: one again
			var tier: Array[Item] = fits.filter(func(it: Item) -> bool: return RARITIES.find(it.rarity) >= want)
			pick = tier[rng.randi_range(0, tier.size() - 1)]
		worn.append(pick)
		u.equip(pick)
