class_name Army
extends Resource

# An army (the user, 2026-12-07: "armies consist of squads, call it 3-5 for now. they have a general consisting of a strong unit,
# commanders serving as lead of each squad, and 3-6 or more units in each squad depending on difficulty, circumstance / logistics, and
# report strength (8 goblins vs 1 dragon or 2 trolls)"): a template that musters into Squads (muster(): the Squad it always was, so
# off screen it is one entity and explodes into its units). Its troops follow its focus (ArmyFocus: kinds, how many of another, the
# team's comp); a squad is built from a strength budget (ArmyTuning.squad_budget x difficulty), not a head count, so a pool of weak
# units brings many and a pool of strong ones few; a commander worth the whole budget stands alone. The general leads from the first
# squad, with its Ranger partner (a stronger beast it keeps, Partners). Random encounters draw it too (Meadows.armies), smaller
# (ArmyTuning.encounter_scale). Nobody is listed: general, commanders, troops, solos and partner are each a query by tags over the
# unit pool (query()), and each pick is weighted by pick_weight(), so a new unit with the right tags is in every army it fits.
@export var name := ""
@export var focus: ArmyFocus
@export var faction: Faction  # the side it fights for, and whose units it draws (an encounter's own side overrides the squads' side: Meadows' demons)
# Whom it draws is a query by tags over every unit scene (Army.scenes()): a unit added later with the right tags joins at once, no list to edit
# (the user, 2026-12-08: "if I add new units later they should spawn as part of existing armies ... if they're both tagged correctly").
@export var general_tags: Array[StringName] = [&"general"]  # what its general carries (Unit.has_tag), besides the side
@export var commander_tags: Array[StringName] = [&"commander"]  # what the commander of each squad carries
@export var lead_kinds: Array[StringName] = []  # the kinds (ArmyTuning.role_kinds) its general and commanders may be; empty: any
@export var troop_tags: Array[StringName] = []  # what its rank and file must carry besides the side (a general, and a partner, never serves in the ranks)
@export var outside_kinds: Array[StringName] = []  # the kinds its rank and file of another kind than the focus may be; empty: any
@export var partner_tags: Array[StringName] = []  # what the general's Ranger partner carries (a stronger beast it keeps, Partners); empty: none
@export var solo_tags: Array[StringName] = []  # what a squad of one carries: a mid-level monster in command of nobody; empty: none
@export var solo_chance := 0.0  # how often a squad is one of those
@export var squads := Vector2i.ZERO  # squads it brings, least and most; zero: ArmyTuning.squads
@export var outside := -1.0  # of its rank and file, the share of another kind (< 0: its focus's)
@export var near := &""  # ground it arrives beside, by tag (as Formation.near)
@export var weight := 1.0  # how often a random encounter draws it, as a multiplier on its draw_weight()

static var _profiles := {}  # scene key -> {strength, kind, comp, tags, faction}
static var _scenes: Array[PackedScene] = []  # every unit scene of Scenes/ and the player's (Content), and any added since
static var _added: Array[PackedScene] = []  # pool_add()'s, kept through a re-read
static var _read := -1  # the Content.stamp it was read at: a forge publishing a unit (Content.refresh()) has it read again


# Every scene that is a Unit (an instance of unit.tscn at its root) in Scenes/ and the player's units (Content), read once.
static func scenes() -> Array[PackedScene]:
	if _read != Content.stamp:
		_read = Content.stamp
		_scenes.clear()
		for p in Content.all(&"unit"):
			var s := Content.load_path(p) as PackedScene
			var st := s.get_state() if s else null
			if st and st.get_node_count() > 0 and st.get_node_instance(0) and st.get_node_instance(0).resource_path == "res://Scenes/unit.tscn":
				_scenes.append(s)
		_scenes.append_array(_added)
	return _scenes


# A unit scene that is not in Scenes/ joins the pool (a generated unit; a test's), and leaves it.
static func pool_add(s: PackedScene) -> void:
	_added.append(s)
	scenes().append(s)


static func pool_remove(s: PackedScene) -> void:
	_added.erase(s)
	scenes().erase(s)


static func _key(s: PackedScene) -> String:
	return s.resource_path if s.resource_path != "" else str(s.get_instance_id())


# A unit's kind (ArmyTuning.role_kinds: martial, hybrid, ranged, specialist, magic, monstrous) and its place in a team (front, back, support).
# What profile() reads off a scene, and what a battle reads off a unit on the map (Generalship: what its army, or a squad, is best at).
static func kind_of(u: Unit) -> StringName:
	var r := StringName(u.role.resource_path.get_file().get_basename()) if u.role else &""
	return &"monstrous" if u.has_tag(&"monster") else ArmyTuning.current().role_kinds.get(r, &"martial")


static func comp_of(u: Unit) -> StringName:
	var t := ArmyTuning.current()
	var r := StringName(u.role.resource_path.get_file().get_basename()) if u.role else &""
	return t.role_comps.get(r, t.kind_comps.get(kind_of(u), &"front"))


# What a unit scene is, read off its stats and class: its strength (worth to ArmyTuning.strength_power), kind and place in a team,
# and the tags it counts as (Unit.has_tag(): its own, its class's and side's, its skills' and gear's).
static func profile(s: PackedScene) -> Dictionary:
	var k := _key(s)
	if _profiles.has(k):
		return _profiles[k]
	var u: Unit = s.instantiate()
	var kind := kind_of(u)
	var tags: Array[StringName] = u.tags.duplicate()
	if u.role:
		tags.append_array(u.role.tags)
	if u.faction:
		tags.append_array(u.faction.tags)
	for it: Item in [u.weapon, u.armor, u.trinket]:
		if it:
			tags.append_array(it.tags)
	for x: Slot in u.learned:
		if x and x.skill and x.rank > 0:
			tags.append_array(x.skill.tags)
	var p := {strength = strength_of(u), kind = kind, comp = comp_of(u), tags = tags, faction = u.faction}
	u.free()
	_profiles[k] = p
	return p


# The scenes of the pool of this army's side that carry all of `tags` and none of `not_tags`, of one of `kinds` (empty: any).
func query(tags: Array[StringName], kinds: Array[StringName] = [], not_tags: Array[StringName] = []) -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for s in scenes():
		var p := profile(s)
		if p.faction == faction and tags.all(func(x): return x in p.tags) and not not_tags.any(func(x): return x in p.tags) \
				and (kinds.is_empty() or p.kind in kinds):
			out.append(s)
	return out


func generals() -> Array[PackedScene]:
	return query(general_tags, lead_kinds)


func commanders() -> Array[PackedScene]:
	return query(commander_tags, lead_kinds)


func solos() -> Array[PackedScene]:
	return query(solo_tags) if not solo_tags.is_empty() else ([] as Array[PackedScene])


func partners() -> Array[PackedScene]:
	return query(partner_tags) if not partner_tags.is_empty() else ([] as Array[PackedScene])


# Its rank and file: of the focus's kinds, or of the outside kinds (the cap on how many is in fill()); never a general or a partner.
func troops() -> Array[PackedScene]:
	var kinds: Array[StringName] = focus.kinds.duplicate() if focus else []
	if outside_kinds.is_empty():
		kinds = []  # (no list of outside kinds: any, to the focus's cap)
	else:
		kinds.append_array(outside_kinds)
	var keep: Array[PackedScene] = []
	for s in query(troop_tags, kinds):
		var p := profile(s)
		if &"general" in p.tags or (not partner_tags.is_empty() and partner_tags.all(func(x): return x in p.tags)):
			continue
		keep.append(s)
	return keep


# What a candidate's chance of being picked is: weaker units are the more common (strength to the power -ArmyTuning.pick_power), then
# x ArmyTuning.tag_weights for each tag it carries (0 shuts a kind out, 0.5 makes it half as likely). No unit lists it: it follows what's there.
static func pick_weight(s: PackedScene) -> float:
	var t := ArmyTuning.current()
	var p := profile(s)
	var w := pow(maxf(p.strength, 1.0), -t.pick_power)
	for tag in t.tag_weights:
		if tag in p.tags:
			w *= t.tag_weights[tag]
	return w


# One of `list`, by pick_weight() (none: null).
static func pick(list: Array, rng: RandomNumberGenerator) -> PackedScene:
	var total := 0.0
	for s in list:
		total += pick_weight(s)
	if total <= 0.0:
		return null
	var roll := rng.randf() * total
	for s in list:
		roll -= pick_weight(s)
		if roll <= 0.0:
			return s
	return list[-1]


# How often a random encounter draws it against the others (Meadows): its weight x the pool of troops it has to draw on to the power
# ArmyTuning.army_pool_power, so an army the pool has more of grows commoner as units are added, with no retuning.
func draw_weight() -> float:
	if generals().is_empty() or commanders().is_empty() and solos().is_empty():
		return 0.0
	return weight * pow(float(maxi(troops().size(), 1)), ArmyTuning.current().army_pool_power)


# Its strength: worth (BST and level) to ArmyTuning.strength_power. What a squad's budget is spent in.
static func strength_of(u: Unit) -> float:
	return pow(float(u.xp_worth()), ArmyTuning.current().strength_power)


# Its squads' number: 3-5 unless the army says.
func squad_range() -> Vector2i:
	return squads if squads != Vector2i.ZERO else ArmyTuning.current().squads


# A squad's units led by `commander`, filling `budget` strength: the commander, then troops by the focus's comp, each comp getting
# its share of what the commander leaves, a unit joining while its share covers `fit` of its strength, at most ArmyTuning.squad_most,
# not more of another kind than the focus lets in. A budget the commander uses up leaves it alone.
func fill(commander: PackedScene, budget: float, rng: RandomNumberGenerator) -> Array[PackedScene]:
	var out: Array[PackedScene] = [commander]
	var t := ArmyTuning.current()
	var left := budget - float(profile(commander).strength)
	var ranks := troops()
	if left <= 0.0 or ranks.is_empty() or focus == null:
		return out
	var cap := outside if outside >= 0.0 else focus.outside
	var pools := {}  # comp -> its troops
	for s in ranks:
		pools.get_or_add(profile(s).comp, []).append(s)
	var total := 0.0
	for c in focus.comp:
		total += focus.comp[c] if pools.has(c) else 0.0
	if total <= 0.0:
		return out
	var odd := 0  # troops of another kind so far
	for c in focus.comp:
		if not pools.has(c) or focus.comp[c] <= 0.0:
			continue
		var part := left * focus.comp[c] / total
		while out.size() - 1 < t.squad_most:
			var room := part
			var took := odd
			var next := out.size()  # the troops there'd be with one more (the commander is not one)
			var fits: Array = pools[c].filter(func(s: PackedScene) -> bool:
				var p := profile(s)
				return room >= p.strength * t.fit and (p.kind in focus.kinds or took + 1 <= cap * next))
			if fits.is_empty():
				break
			var chosen := Army.pick(fits, rng)
			part -= float(profile(chosen).strength)
			odd += 0 if profile(chosen).kind in focus.kinds else 1
			out.append(chosen)
	return out


# The army at difficulty d as Squads under `under`, the first at c and the others `gap` tiles on, keyed from `key`: the general
# (and its partner) in the first, a commander to each. `scale` shrinks every squad's budget (a random encounter's: the general
# comes with chance ArmyTuning.encounter_general), `room` stops
# adding squads once that many units are in them (< 0: no limit; one squad always comes).
func muster(d: float, under: Faction, c: Vector2i, key: StringName, rng: RandomNumberGenerator, scale := 1.0, room := -1) -> Array[Squad]:
	var t := ArmyTuning.current()
	var out: Array[Squad] = []
	var n := rng.randi_range(squad_range().x, squad_range().y)
	var heads := 0
	var lone := solos()
	var leads := commanders()
	var chiefs := generals()
	var beasts := partners()
	for i in n:
		var solo := not lone.is_empty() and rng.randf() < solo_chance
		var pool := lone if solo else leads
		if pool.is_empty():
			break
		var lead := Army.pick(pool, rng)
		var units: Array[PackedScene] = [lead]
		if not solo:
			units = fill(lead, t.squad_budget * d * scale, rng)
		var keepers: Array[int] = []
		keepers.resize(units.size())
		keepers.fill(-1)
		if i == 0 and not chiefs.is_empty() and (scale >= 1.0 or rng.randf() < t.encounter_general):
			units.push_front(Army.pick(chiefs, rng))
			keepers.push_front(-1)
			if not beasts.is_empty():
				units.insert(1, Army.pick(beasts, rng))
				keepers.insert(1, 0)
		if room >= 0 and not out.is_empty() and heads + units.size() > room:
			break
		heads += units.size()
		var s := Squad.new()
		s.name = "%s %d" % [name, i + 1]
		s.faction = under if under else faction
		s.scenes = units
		s.keepers = keepers
		s.cell = c + Vector2i((i % 3) * t.gap, (i / 3) * t.gap)
		s.id = StringName("%s %d" % [key, i + 1])
		s.army = key
		out.append(s)
	return out
