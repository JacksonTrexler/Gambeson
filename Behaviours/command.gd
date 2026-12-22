extends Behaviour

# Command: the one verb of Order, Compel, Release, Marshal, Muster and a ranger's Heel, Sic and Stay (the user, F188 and 2026-12-10): its caster
# puts a strategy on units (Generalship.issue(), the call an AI general's orders use), as `by` it. A skill is data and the numbers it sets:
#   who         the units it may command: its army (Generalship.army_of()), what it summoned (Unit.raised_by), its companions (Unit.keeper),
#               or any ally. `reach`: how far from the caster, in tiles (0: anywhere).
#   offers      the strategies it gives: ids or groups (Strategy.groups; `simple`: none with parts, no Tactical). One on offer is simply given;
#               more are for its caster to choose (Cast.chose, the HUD's picker), up to rank different ones, each unit getting the one that
#               suits it and its squad best (Generalship.best_of()).
#   count       rank + the mods of `count_stats` in units (rank only for a ranger's beasts); picked leaders bring their squad's reports
#               (Generalship.squad_of()), which count against it unless `reports_free` (Marshal). Picks are units of `who`, then a foe if a
#               strategy needs a target (a Mission, Haunt, the direction of Unleash), else the nearest it makes out.
#   weight      the pull of its order: base + per_rank x rank + per_mod x its `weight_stats` mods, x species_factor for another race.
#   leader_cost how much a picked leader (tag leader) counts against the count: Marshal's relaxed cap on party leaders (F225).
#   shakes      each unit ordered makes a composure check, as wasting a skill does (Anxiety.note(): Marshal, F225).
# Every command also unsettles and wearies the units it orders a little: StrategyTuning.order_unease and order_strain (Anxiety.unsettle(), Exhaustion.strain()).
# Every number is an export (F185): tune it on the skill's resource in the Inspector.

const WARCRY := preload("res://Behaviours/warcry.gd")

@export var who: String = "army"  # "army", "summons", "companions" or "allies"
@export var reach := 0  # tiles from its caster a unit may be to be ordered; 0: anywhere
@export var offers: Array[StringName] = [&"army"]  # Strategy ids or groups it gives
@export var simple := false  # leave out a strategy with parts (Tactical)
@export var count_stats: Array[StringName] = [&"charisma"]  # the stats whose mods add to rank for how many units
@export var reports_free := false  # a picked leader's reports do not count against it
@export var weight_base := 1.0
@export var weight_per_rank := 0.1
@export var weight_stats: Array[StringName] = []
@export var weight_per_mod := 0.0
@export var species_factor := 1.0  # x weight for a unit of another race than its caster's (a beast takes a ranger's word)
@export var leader_cost := 1.0  # what a picked leader counts as against the count (below 1: a relaxed cap on leaders)
@export var shakes := false
@export var by_command := false  # count and reach go by its caster's Command rank and range (Command.rank_of(), reach_of()): Command, Marching Orders
@export var count_rank := true  # with by_command: its own rank adds to the count (Marching Orders); off, Command rank alone (Command)  # each unit ordered makes a composure check (Anxiety.note()), failing it adds unease


func implies() -> Array[StringName]:
	return [&"commands"]


# The units of `who` the caster could command.
static func pool_of(b: Battle, caster: Unit, who_: String, reach_ := 0) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in b.units_in(caster.cell, reach_ if reach_ > 0 else INF, func(u: Unit): return u != caster and u.is_alive() and u.faction == caster.faction):
		var ok := false
		match who_:
			"army":
				ok = u.army == caster.army
			"summons":
				ok = u.raised_by == caster
			"companions":
				ok = u.keeper == caster or u.raised_by == caster
			_:
				ok = true
		if ok:
			out.append(u)
	return out


# The strategies on offer to its caster (data: Strategy.offered()).
func options() -> Array[Strategy]:
	return Strategy.all().filter(func(s: Strategy) -> bool: return s.offered(offers) and not (simple and not s.subs().is_empty()))


func strategies(_c: Cast) -> Array[Strategy]:
	var o := options()
	return o if o.size() > 1 else ([] as Array[Strategy])


# Up to its rank of them at once, never more than there are.
func chooses(c: Cast) -> int:
	return mini(c.impact_rank(), options().size())


# The strategies its caster chose (ids in Cast.chose), or all on offer.
func chosen(c: Cast) -> Array[Strategy]:
	var out: Array[Strategy] = []
	var all := options()
	for id in c.chose.split(",", false):
		var s := Strategy.find(StringName(id))
		if s != null and s in all and s not in out and out.size() < chooses(c):
			out.append(s)
	return out if not out.is_empty() else all


# How many units it commands: rank + its stats' mods; by_command, its caster's Command rank (+ rank if count_rank).
func count(c: Cast) -> int:
	if by_command:
		return maxi(Command.rank_of(c.caster) + (c.range_rank() if count_rank else 0), 1)
	var n := c.range_rank()
	for s in count_stats:
		n += c.stat_mod(c.caster.mod(s), &"stat_range")
	return maxi(n, 1)


# Whether a foe is wanted for its order (a strategy of those it gives needs a target).
func wants_foe(c: Cast) -> bool:
	return chosen(c).any(needs_foe)


func picks(c: Cast) -> int:
	return count(c) + (1 if offered_foe() else 0)


func allies(c: Cast) -> int:
	return count(c)


# Whether any strategy on offer is aimed at a unit or a direction.
func offered_foe() -> bool:
	return options().any(needs_foe)


# Whether a strategy (or one of its parts: Tactical's Mission) is aimed at a unit or a direction.
static func needs_foe(s: Strategy) -> bool:
	return s.targeted() or s.subs().any(func(p: Strategy) -> bool: return p.targeted())


# A unit's squadmates it leads (it is its squad's elected leader), else none.
static func reports_of(b: Battle, u: Unit, pool: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	if u.squad == &"":
		return out
	var squad := Generalship.squad_of(b, u)
	if Generalship.elect(squad, b) != u:
		return out
	for o in squad:
		if o != u and o in pool:
			out.append(o)
	return out


# The units it commands: those its caster picked (units of `who`, in the order picked), else the likeliest first - its army's most suitable leaders,
# or the nearest of the rest - each leader with its reports, up to count().
func targets(c: Cast) -> Array[Unit]:
	var b := c.battle
	var pool := pool_of(b, c.caster, who, reach_of(c.caster))
	var cap := count(c)
	var seeds: Array[Unit] = []
	for u in c.picked:
		if u in pool and u not in seeds:
			seeds.append(u)
	if seeds.is_empty():
		seeds = pool.duplicate()
		var from := Vector2(c.caster.cell)
		if who == "army":
			seeds.sort_custom(func(x: Unit, y: Unit) -> bool: return Generalship.suitability(x) > Generalship.suitability(y))
		else:
			seeds.sort_custom(func(x: Unit, y: Unit) -> bool: return from.distance_squared_to(Vector2(x.cell)) < from.distance_squared_to(Vector2(y.cell)))
	var out: Array[Unit] = []
	var spent := 0.0
	for u in seeds:
		if u in out:
			continue
		if spent >= cap:
			break
		out.append(u)
		spent += leader_cost if u.has_tag(&"leader") else 1.0
		for r in reports_of(b, u, pool):
			if r not in out and (reports_free or spent < cap):
				out.append(r)
				if not reports_free:
					spent += 1.0
	return out


# What the AI weighs (Behaviour.orders()): each strategy it could choose with the units it would order by default. Not Release (it ends a unit's
# place on the field) nor a locked one (Unleash), nor one with parts: a person's choice.
func orders(c: Cast) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var units := defaults(c)
	for s in options():
		if s.release or s.locked or not s.subs().is_empty() or (s.targeted() and foe_of(c) == null):
			continue
		var mine: Array[Unit] = []
		for u in units:
			if not (u.directive.get("strategy") == s and u.directive.get("by") == c.caster) and (u.directive.is_empty() or not u.directive.get("locked", false)):
				mine.append(u)
		out.append({strategy = s, units = mine, weight = weight_for(c, c.caster)})
	return out


func defaults(c: Cast) -> Array[Unit]:
	var plain := c.picked
	c.picked = []
	var out := targets(c)
	c.picked = plain
	return out


# The foe its order is aimed at: the one its caster picked, else the nearest it makes out (when a strategy it gives needs one).
func foe_of(c: Cast) -> Unit:
	for o in c.picked:
		if o.is_alive() and not Faction.friends(o.faction, c.caster.faction) and c.battle.read(c.caster, o).located():
			return o
	var near := WARCRY.nearest(c.battle, c.caster, 1)
	return near[0] if not near.is_empty() else null


# The pull of the order it gives to `u`.
func weight_for(c: Cast, u: Unit) -> float:
	var w := weight_base + weight_per_rank * float(c.impact_rank())
	for s in weight_stats:
		w += weight_per_mod * float(c.caster.mod(s))
	if u.race != c.caster.race:
		w *= species_factor
	return maxf(w, 0.0)


func fits(b: Battle, caster: Unit, target: Unit) -> bool:
	return target == caster and not pool_of(b, caster, who, reach_of(caster)).is_empty()


# How far from its caster a unit may be: `reach`, or by_command its Command range (Command.reach_of()).
func reach_of(caster: Unit) -> int:
	return Command.reach_of(caster) if by_command else reach


func unfit() -> String:
	return "No one to command"


func whole(_c: Cast) -> bool:
	return true


func apply(c: Cast) -> void:
	var picks_ := chosen(c)
	var units := targets(c)
	if units.is_empty() or picks_.is_empty():
		return
	var foe: Unit = foe_of(c) if wants_foe(c) else null
	var ordered: Array[Unit] = []
	for u in units:
		var opts := {options = picks_, target = foe, weight = weight_for(c, u)}
		if Generalship.issue(c.battle, picks_[0], [u], c.caster, opts) > 0 and is_instance_valid(u) and u.directive.get("by") == c.caster:
			ordered.append(u)
	var t := StrategyTuning.current()
	var ease := Exhaustion.routine(c.skill, c.impact_rank())  # Routine: rank eases the wear of its orders too
	for u in ordered:
		c.battle.anxiety.unsettle(u, t.order_unease)
		u.exhaustion.strain(c.skill, t.order_strain / ease)
		if shakes:
			c.battle.anxiety.note(u)


# Its terms: how many units it commands (range) and how hard it presses them (impact) grow with rank.
func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "units commanded")
	t.add(&"rank_impact", "the weight of its order")
	if not count_stats.is_empty():
		t.add(&"stat_range", "units commanded")
	if not weight_stats.is_empty():
		t.add(&"stat_impact", "the weight of its order")


func describe(rank: int) -> String:
	return _say(Cast.at(rank))


func describe_as(c: Cast) -> String:
	return _say(c)


func _say(c: Cast) -> String:
	var names := options().map(func(s: Strategy) -> String: return s.name)
	var group := {"army": "its army", "summons": "what it summoned", "companions": "its companions", "allies": "its allies"}.get(who, "its allies") as String
	var stats := count_stats.map(func(s: StringName) -> String: return c.mod_text(s, &"stat_range"))
	var n := "{r:%d}%s" % [c.range_rank(), "".join(stats.map(func(s: String) -> String: return " + " + s))]
	if by_command:
		n = ("{r:%d} + its Command rank" % c.range_rank()) if count_rank else "its Command rank"
	var line := "Orders up to %s of %s%s" % [n, group, " within its Command range" if by_command else "" if reach <= 0 else " within %d tiles" % reach]
	if reports_free:
		line += " (a leader's reports come free)"
	elif by_command:
		pass
	elif who == "army":
		line += " (a leader brings its squad's reports)"
	if names.size() == 1:
		line += ", each to %s" % names[0]
	else:
		line += ", each to one of up to {r:%d} strategies you choose from %s" % [c.impact_rank(), ", ".join(names)]
	if offered_foe():
		line += "; a Mission, Haunt or the like needs a foe, picked or the nearest"
	if by_command:
		line += ", outside the turn's command limits"
	line += ". They grow a little uneasy and wearier" if not shakes else ". They grow uneasy as a wasted skill makes one"
	line += ". Its weight grows with rank"
	if not weight_stats.is_empty():
		line += " and with %s" % " and ".join(weight_stats.map(func(s: StringName) -> String: return c.mod_text(s)))
	return line + "."


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Orders"
	p.target = {"army": "its army", "summons": "its summons", "companions": "its companions", "allies": "its allies"}.get(who, "its allies") as String
	p.add("setting their strategy")
	if shakes:
		p.add("shaking their nerve")
