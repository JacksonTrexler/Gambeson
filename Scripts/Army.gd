class_name Army
extends Resource

# An army (the user, 2026-12-07: "armies consist of squads, call it 3-5 for now. they have a general consisting of a strong unit,
# commanders serving as lead of each squad, and 3-6 or more units in each squad depending on difficulty, circumstance / logistics, and
# report strength (8 goblins vs 1 dragon or 2 trolls)"): a template that musters into Squads (muster(): the Squad it always was, so
# off screen it is one entity and explodes into its units). Its troops follow its focus (ArmyFocus: kinds, how many of another, the
# team's comp); a squad is built from a strength budget (ArmyTuning.squad_budget x difficulty), not a head count, so a pool of weak
# units brings many and a pool of strong ones few; a commander worth the whole budget stands alone. The general leads from the first
# squad, with its Ranger partner (partner: a stronger beast it keeps, Partners). Random encounters draw it too (Meadows.armies),
# smaller (ArmyTuning.encounter_scale).
@export var name := ""
@export var focus: ArmyFocus
@export var faction: Faction  # the side it fights for (an encounter's own side overrides it: Meadows' demons)
@export var general: PackedScene
@export var partner: PackedScene  # the general's Ranger partner: kept by it (Unit.keeper), in its squad
@export var commanders: Array[PackedScene] = []  # one leads each squad, picked at random
@export var troops: Array[PackedScene] = []  # its rank and file, drawn by the focus
@export var solos: Array[PackedScene] = []  # a squad of one: a mid-level monster in command of nobody
@export var solo_chance := 0.0  # how often a squad is one of those
@export var squads := Vector2i.ZERO  # squads it brings, least and most; zero: ArmyTuning.squads
@export var outside := -1.0  # of its rank and file, the share of another kind (< 0: its focus's)
@export var near := &""  # ground it arrives beside, by tag (as Formation.near)
@export var weight := 1.0  # how often a random encounter draws it against the others

static var _profiles := {}  # scene path -> {strength, kind, comp}


# What a unit scene is, read off its stats and class: its strength (worth to ArmyTuning.strength_power), kind and place in a team.
static func profile(s: PackedScene) -> Dictionary:
	if _profiles.has(s.resource_path):
		return _profiles[s.resource_path]
	var u: Unit = s.instantiate()
	var t := ArmyTuning.current()
	var r := StringName(u.role.resource_path.get_file().get_basename()) if u.role else &""
	var kind: StringName = &"monstrous" if u.has_tag(&"monster") else t.role_kinds.get(r, &"martial")
	var p := {strength = strength_of(u), kind = kind, comp = t.role_comps.get(r, t.kind_comps.get(kind, &"front"))}
	u.free()
	_profiles[s.resource_path] = p
	return p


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
	if left <= 0.0 or troops.is_empty() or focus == null:
		return out
	var cap := outside if outside >= 0.0 else focus.outside
	var pools := {}  # comp -> its troops
	for s in troops:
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
			var pick: PackedScene = fits[rng.randi() % fits.size()]
			part -= float(profile(pick).strength)
			odd += 0 if profile(pick).kind in focus.kinds else 1
			out.append(pick)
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
	for i in n:
		var solo := not solos.is_empty() and rng.randf() < solo_chance
		var pool := solos if solo else commanders
		if pool.is_empty():
			break
		var lead: PackedScene = pool[rng.randi() % pool.size()]
		var units: Array[PackedScene] = [lead]
		if not solo:
			units = fill(lead, t.squad_budget * d * scale, rng)
		var keepers: Array[int] = []
		keepers.resize(units.size())
		keepers.fill(-1)
		if i == 0 and general and (scale >= 1.0 or rng.randf() < t.encounter_general):
			units.push_front(general)
			keepers.push_front(-1)
			if partner:
				units.insert(1, partner)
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
