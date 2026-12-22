class_name Strategy
extends Resource

# A strategy: a standing order an army's general gives its leaders and they their reports (Generalship), or a player's Order skill gives
# its picks (the user, F188: Blitz, Turtle, Tactical > Quash, Logistics, Harass, Mission, Survive, Subjugate). "These strategies apply a
# behavior to commanded units": it is data, not code, so a new one is a new file in Strategies/ and nothing else.
#   behaviour   `lead` is a temper (Bio.BEHAVIOURS) it gives a unit with none of its own (Unit.temper()), `tempers` more it adds
#               (Unit.tempered()): the existing path, so every rule that reads a temper reads it.
#   standing    where it wants a unit's tiles, priced in tiles of walking (price()): closing on its goal foe or backing from it, a leash
#               to its anchor (the tile it was ordered on, or its army's centre), a standoff from the nearest foe, the exposure of the
#               tile (Exposure) and the chance to poke from it. A strategy that stations() walks its unit to the best of them (AI._station());
#               one that only closes (Blitz) leaves the walk to the AI's own approach, with the want() it adds for its goal.
#   choosing    an AI general picks by fit(): the odds (its strength to the foes it knows), and what suits its army and itself.
# Every number is a guess (Inspector, F185); each is scaled by the order's weight (Generalship.issue(): a rank's worth).

@export var name := ""
@export var parent: Strategy  # the strategy it is a part of: Tactical's Quash, Logistics, Harass and Mission; an order of Tactical gives each leader one of them
@export_multiline var text := ""  # what it asks of a unit (the picker's line)
@export var groups: Array[StringName] = []  # the sets that offer it: &"army" (an AI general's picks, Order), &"aggressive" (Marshal), &"summon" (Compel), ...; a command skill offers the ids and groups it names (Command.offers)
@export_group("Behaviour")
@export var lead: StringName = &""  # the temper it gives a unit with none (Unit.temper())
@export var tempers: Array[StringName] = []  # tempers it adds (Unit.tempered())
@export_group("Standing")
@export var engage := 0.0  # per tile from its goal foe: > 0 closes on it, < 0 backs away (a unit below `fallback` HP backs away whatever this says)
@export_range(0.0, 1.0, 0.05) var fallback := 0.0  # below this share of its max HP the goal pulls the other way
@export var exposure := 0.0  # x the exposure cost of a tile (StrategyTuning.count_tiles, damage_tiles): shuns danger above 0, none at 0
@export_enum("none", "post", "allies", "by") var anchor := "none"  # what it keeps near: where it was ordered, its army's centre, or whoever ordered it (wherever they walk)
@export var leash := 2  # tiles from the anchor it keeps for nothing
@export var anchor_pull := 0.0  # per tile beyond the leash
@export var standoff := 0  # tiles it keeps from the nearest foe: > 0 that many, < 0 as far as its own best reach
@export var standoff_pull := 0.0  # per tile it is off its standoff
@export var poke := 0.0  # what a tile that puts a foe in its reach is worth
@export var spacing := 0  # tiles it keeps from the nearest of the others under the same order (Roam spreads out)
@export var spread_pull := 0.0  # per tile it is nearer than that
@export var roam := 0.0  # per tile it ends from its post, up to StrategyTuning.roam_tiles (Roam explores: it goes further out)
@export var react := 0  # > 0: its goal is only a foe within this many tiles of the anchor (it holds for the rest), and want() favours them
@export var mission := false  # its goal is the order's target (a unit, or a cell), at all costs: want() pulls to it
@export var directional := false  # its target is only a direction: the ray from the orderer through it, StrategyTuning.ray_tiles long, ends in the cell it goes for (Unleash)
@export var ray := 0  # a directional strategy's own reach in tiles (0: StrategyTuning.ray_tiles)
@export var locked := false  # a unit under it takes no further order but a `release` one (Unleash: "they accept no further commands, except to disincorporate")
@export var release := false  # it ends the unit's place on the field instead (Release: summons disappear); it ignores a lock
@export_group("Choosing")
@export var odds_best := 1.0  # the ratio of its army's strength to the foes' it suits best
@export var odds_spread := 1.0  # how wide that ratio can range (log units) before it stops suiting
@export var suits: Dictionary[StringName, float] = {}  # what suits it, by kind (martial, ranged, ...), comp (front, back, support) or temper: x that share of the army, or 1 for the general's own


static var _all: Array[Strategy] = []
static var _read := false


# Every strategy of Strategies/, read once.
static func all() -> Array[Strategy]:
	if not _read:
		_read = true
		for f in DirAccess.get_files_at("res://Strategies"):
			f = f.trim_suffix(".remap")
			if f.ends_with(".tres"):
				_all.append(load("res://Strategies/" + f))
		_all.sort_custom(func(a: Strategy, b: Strategy) -> bool: return a.id() < b.id())
	return _all


static func find(id: StringName) -> Strategy:
	for s in all():
		if s.id() == id:
			return s
	return null


func id() -> StringName:
	return StringName(resource_path.get_file().get_basename())


# The strategies that are parts of this one (Tactical's), and those that stand alone.
func subs() -> Array[Strategy]:
	return Strategy.all().filter(func(s: Strategy) -> bool: return s.parent == self)


static func tops() -> Array[Strategy]:
	return Strategy.all().filter(func(s: Strategy) -> bool: return s.parent == null)


# What an army's general picks among: the stand-alone strategies of the army group (Order offers the same).
static func armies() -> Array[Strategy]:
	return Strategy.all().filter(func(s: Strategy) -> bool: return s.parent == null and &"army" in s.groups)


# Whether `offers` (ids and groups, Command.offers) name it.
func offered(offers: Array) -> bool:
	return id() in offers or groups.any(func(g: StringName) -> bool: return g in offers)


# Whether it needs an order's target (a mission's unit, a direction), or is better with one.
func targeted() -> bool:
	return mission or directional


# Whether it holds a unit to a tile it picks (AI._station()), rather than leaving it to close on its target as it would.
func stations() -> bool:
	return anchor != "none" or engage <= 0.0 or standoff != 0 or react > 0 or mission


# What it leans to: &"aggressive" if it closes on a foe (engage, a mission), else &"defensive" (holds, backs off, keeps near): the AI's read of
# whether a command suits what it means to do (AI._command(), F222).
func stance() -> StringName:
	return &"aggressive" if engage > 0.0 or mission else &"defensive"


# How well it suits a field: `field` is {ratio: its side's strength to the foes it knows, shares: {kind, comp or temper: its share of the
# unit group this is for (a general's army, a leader's squad)}, temper: the chooser's own}. The odds' curve (Gaussian in log ratio) and
# what suits it, each x its weight (StrategyTuning).
func fit(field: Dictionary) -> float:
	var t := StrategyTuning.current()
	var z := log(maxf(field.ratio, 0.01) / maxf(odds_best, 0.01)) / maxf(odds_spread, 0.01)
	var out := t.odds_weight * exp(-0.5 * z * z)
	var liked := 0.0
	for k in suits:
		liked += suits[k] * (field.shares.get(k, 0.0) + (1.0 if k == field.temper else 0.0))
	return out + t.suits_weight * liked


# What it costs u (under `order`, Generalship.issue()) to end its walk on `c`, in tiles of walking: lower is better. `ctx`: {foes: the foe
# cells it reads, goal: the cell it closes on or backs from (null: none), anchor: the cell it keeps near (null: none), known: Exposure.foes(),
# reach: its longest reach, mates: the cells of the others under its order}.
func price(u: Unit, order: Dictionary, c: Vector2i, ctx: Dictionary) -> float:
	var t := StrategyTuning.current()
	var w: float = order.get("weight", 1.0)
	var p := t.step * float(Command.tiles(u.cell, c))
	var goal: Variant = ctx.goal
	var hurt := fallback > 0.0 and float(u.hp) < fallback * float(u.max_hp)
	var pull := -maxf(absf(engage), t.retreat_pull) if hurt else engage  # hurt: away from it
	if goal != null and pull != 0.0:
		p += w * pull * Vector2(c).distance_to(Vector2(goal))
	if anchor_pull > 0.0 and ctx.anchor != null:
		p += w * anchor_pull * maxf(Vector2(c).distance_to(Vector2(ctx.anchor)) - float(leash), 0.0)
	if standoff != 0 and not ctx.foes.is_empty():
		var gap := INF
		for f: Vector2i in ctx.foes:
			gap = minf(gap, Vector2(c).distance_to(Vector2(f)))
		p += w * standoff_pull * absf(gap - (float(standoff) if standoff > 0 else ctx.reach))
	if spacing > 0 and spread_pull > 0.0 and not ctx.mates.is_empty():
		var near := INF
		for m: Vector2i in ctx.mates:
			near = minf(near, Vector2(c).distance_to(Vector2(m)))
		p += w * spread_pull * maxf(float(spacing) - near, 0.0)
	if roam != 0.0 and order.has("cell"):
		p -= w * roam * minf(Vector2(c).distance_to(Vector2(order.cell)), t.roam_tiles)
	if exposure != 0.0:
		var x := Exposure.at(ctx.known, c)
		p += w * exposure * (float(x.count) * t.count_tiles + minf(x.damage, float(u.hp)) / maxf(float(u.hp), 1.0) * t.damage_tiles)
	if poke != 0.0 and ctx.foes.any(func(f: Vector2i) -> bool: return Vector2(c).distance_to(Vector2(f)) <= ctx.reach + 0.0001):
		p -= w * poke * ((t.hurt_poke if hurt else t.fresh_poke) if fallback > 0.0 else 1.0)
	return p


# How much more a unit under `order` wants foe t (AI._hunted()): its mission's target, or a foe inside the radius it answers.
func want(order: Dictionary, t: Unit) -> float:
	var s := StrategyTuning.current()
	var w: float = order.get("weight", 1.0)
	if mission and order.get("target") is Unit and order.target == t:  # (a mission's target may be a cell: the basic Attack's)
		return w * s.mission_want
	var from: Variant = order.get("by").cell if anchor == "by" and is_instance_valid(order.get("by")) else order.get("cell")
	if react > 0 and from != null and Command.tiles(from, t.cell) <= react:
		return w * s.react_want
	return 0.0
