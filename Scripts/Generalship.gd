class_name Generalship
extends RefCounted

# Who leads an army and what it is ordered (the user, F188: "Army general election goes to most suitable leader. Generals give broad orders
# to their army leaders, and otherwise act within their own alignment / as part of their own strategy"; with "keep generals to their source
# armies": an army only ever holds its own source's units, so the election is among them).
#   election    suitability(): level (rank), command charisma, leadership stats and the leadership tags (StrategyTuning). elect(): the most
#               suitable of an army's units tagged as leaders that can still command, else of any: a fallen general hands the army to the next.
#   orders      plan(): once an army's side turn begins, its general picks a Strategy (choose(): fit to the odds, its army and itself), keeps
#               it unless another is clearly better (StrategyTuning.switch), and orders its squads' leaders; each leader orders its reports.
#               A Tactical order is no order at all: it gives each leader the part it is best at (best_at()) and its reports follow.
#   issue()     the one call that puts a strategy on units: the AI generals use it, and a skill (Order, Marshal, Compel) is the same call
#               with a rank's worth of weight and units picked. The order lives on Unit.directive (Unit.temper(), tempered(), AI._station()).


# How well u would lead: its level, command charisma, strategy and tactics stats, and the leadership tags it carries.
static func suitability(u: Unit) -> float:
	var t := StrategyTuning.current()
	var out := t.level_weight * float(u.level) + t.charisma_weight * float(Command.rank_of(u)) + t.leadership_weight * (u.stat(&"strategy") + u.stat(&"tactics"))
	for tag in t.tag_weights:
		if u.has_tag(tag):
			out += t.tag_weights[tag]
	return out


# Whether u carries a leadership tag (StrategyTuning.tag_weights).
static func leads(u: Unit) -> bool:
	return StrategyTuning.current().tag_weights.keys().any(func(tag: StringName) -> bool: return u.has_tag(tag))


# The most suitable of `units` (alive, and with a battle, able to command: AI._commands()) tagged as leaders, else of any; the first on a tie. null: none.
static func elect(units: Array, b: Battle = null) -> Unit:
	var able := units.filter(func(u: Unit) -> bool: return u != null and u.is_alive() and (b == null or AI._commands(b, u)))
	var led := able.filter(func(u: Unit) -> bool: return leads(u))
	var best: Unit = null
	for u: Unit in (led if not led.is_empty() else able):
		if best == null or suitability(u) > suitability(best):
			best = u
	return best


# The living units of u's side that are of u's army (its own side's units when it has none).
static func army_of(b: Battle, u: Unit) -> Array[Unit]:
	return b.members(u.faction).filter(func(o: Unit) -> bool: return o.is_alive() and o.army == u.army)


# A unit's squad: its living squadmates on its side (itself alone with no squad).
static func squad_of(b: Battle, u: Unit) -> Array[Unit]:
	if u.squad == &"":
		return [u]
	return b.members(u.faction).filter(func(o: Unit) -> bool: return o.is_alive() and o.squad == u.squad)


# What a group is: the share of it of each kind and each place in a team (Army.kind_of(), comp_of()).
static func shares(group: Array) -> Dictionary:
	var out := {}
	for u: Unit in group:
		for k in [Army.kind_of(u), Army.comp_of(u)]:
			out[k] = out.get(k, 0.0) + 1.0 / group.size()
	return out


# The field a strategy is fitted to (Strategy.fit()): `group`'s makeup and `by`'s temper, and the odds of its strength to the foes `by` has located.
static func field(b: Battle, by: Unit, group: Array) -> Dictionary:
	var own := 0.0
	for u: Unit in group:
		own += Army.strength_of(u)
	var foes := 0.0
	for t: Unit in b.units.values():
		if t.is_alive() and not Faction.friends(by.faction, t.faction) and b.read(by, t).located():
			foes += Army.strength_of(t)
	return {ratio = own / foes if foes > 0.0 else 1.0, shares = shares(group), temper = by.temper()}


# The best of `options` for `field` (Strategy.fit()); `standing`, if it is one of them, keeps its place unless another beats it by StrategyTuning.switch.
static func choose(options: Array, field: Dictionary, standing: Strategy = null) -> Strategy:
	var best: Strategy = null
	var best_fit := -INF
	for s: Strategy in options:
		var f := s.fit(field)
		if f > best_fit:
			best = s
			best_fit = f
	if standing != null and standing in options and best != standing and best_fit < standing.fit(field) + StrategyTuning.current().switch:
		return standing
	return best


# What u and its squad are best at: the best of `options` by u's squad and temper (Tactical's parts, or the strategies an Order offers).
static func best_of(b: Battle, u: Unit, options: Array) -> Strategy:
	var group := squad_of(b, u)
	var by := elect(group, b)
	return choose(options, field(b, by if by else u, group))


# What u and its squad are best at of `strategy`'s parts (Tactical's); `target`-less, a mission is not on offer.
static func best_at(b: Battle, u: Unit, strategy: Strategy, has_target: bool) -> Strategy:
	return best_of(b, u, strategy.subs().filter(func(s: Strategy) -> bool: return has_target or not s.mission))


# The cell a directional strategy sends units to: the ray from `by` through `at` (a unit or a cell), StrategyTuning.ray_tiles long, held to the map.
static func ray(b: Battle, by: Unit, at: Variant, tiles := 0) -> Vector2i:
	var to: Vector2i = at.cell if at is Unit else at
	var d := Vector2(to - by.cell)
	if d == Vector2.ZERO:
		d = Vector2.RIGHT
	var far := by.cell + Vector2i((d.normalized() * float(tiles if tiles > 0 else StrategyTuning.current().ray_tiles)).round())
	var used := b.map.get_used_rect()
	return Vector2i(clampi(far.x, used.position.x, used.end.x - 1), clampi(far.y, used.position.y, used.end.y - 1))


# Puts `strategy` on `units` (the one call every orderer makes: an AI general, Order, Compel, Marshal, a ranger's Heel), as `by`'s. A strategy with parts (Tactical)
# gives each unit the one it and its squad are best at; `strategy` may also be several (opts.options: Order's picks), each unit getting the one
# that suits it best. opts: weight (the pull of its numbers: StrategyTuning.report_weight; a rank's worth
# for a skill), target (a Unit or a cell: a Mission's), cell (the post it holds: the unit's own where it stood), ai (an AI general's: its own
# turn's plan replaces it). An AI order leaves an earlier order given by a person alone, and one the same already (so it keeps its post).
# A unit under a locked order (Unleash) takes none but a release one, which sends it off the field (Battle.release()).
# Returns the units ordered.
static func issue(b: Battle, strategy: Strategy, units: Array, by: Unit, opts := {}) -> int:
	var n := 0
	var ai: bool = opts.get("ai", false)
	var target: Variant = opts.get("target")
	var options: Array = opts.get("options", [strategy])
	for u: Unit in units:
		if u == null or not u.is_alive() or (ai and not u.directive.is_empty() and not u.directive.get("ai", false)):
			continue
		var s: Strategy = options[0] if options.size() == 1 else best_of(b, u, options)
		if s != null and not s.subs().is_empty():
			s = best_at(b, u, s, target != null)
		if s == null or (s.targeted() and target == null) or (not u.directive.is_empty() and u.directive.get("locked", false) and not s.release):
			continue
		if s.release:
			b.release(u, by)
			n += 1
			continue
		if ai and u.directive.get("strategy") == s and u.directive.get("by") == by:
			continue
		var goal: Variant = ray(b, by, target, s.ray) if s.directional and target != null else target
		u.directive = {strategy = s, parent = s.parent, by = by, ai = ai, target = goal, cell = opts.get("cell", u.cell), lead = s.lead, lent = s.tempers,
				weight = float(opts.get("weight", StrategyTuning.current().report_weight)), chosen = strategy, locked = s.locked}
		n += 1
	return n


# The foe a Mission would be set on: the most suitable leader `by` has located on another side (take the head off). null: none known.
static func mission_for(b: Battle, by: Unit) -> Unit:
	var best: Unit = null
	for t: Unit in b.units.values():
		if t.is_alive() and not Faction.friends(by.faction, t.faction) and b.read(by, t).located() and (best == null or suitability(t) > suitability(best)):
			best = t
	return best


# Plans u's army's orders for this side turn, once for the army (the first of it to act asks): elect its general, have it pick a strategy
# (standing since last turn unless another is clearly better), order itself at StrategyTuning.general_weight, its squads' leaders, and
# their reports what their leader has. Nothing for a unit of no army.
static func plan(b: Battle, u: Unit) -> void:
	if u.army == &"":
		return
	var cache: Dictionary = b.get_meta(&"plans") if b.has_meta(&"plans") else {}
	if cache.get(&"turn", -1) != b.turns_begun or cache.get(&"side") != u.faction:
		cache = {&"turn": b.turns_begun, &"side": u.faction, &"done": {}, &"standing": cache.get(&"standing", {})}
		b.set_meta(&"plans", cache)
	if cache.done.has(u.army):
		return
	cache.done[u.army] = true
	var members := army_of(b, u)
	var general := elect(members, b)
	if general == null:
		return
	var t := StrategyTuning.current()
	var chosen := choose(Strategy.armies(), field(b, general, members), cache.standing.get(u.army))
	if chosen == null:
		return
	cache.standing[u.army] = chosen
	var opts := {ai = true, target = mission_for(b, general)}
	issue(b, chosen, [general], general, opts.merged({weight = t.general_weight}))
	var groups := {}  # squad -> its members but the general
	for m in members:
		if m != general:
			groups.get_or_add(m.squad if m.squad != &"" else StringName("unit:" + str(m.get_instance_id())), []).append(m)
	for g in groups.values():
		var leader := elect(g, b)
		if leader == null:
			continue
		issue(b, chosen, [leader], general, opts)
		if leader.directive.is_empty():
			continue
		issue(b, leader.directive.strategy, g.filter(func(m: Unit) -> bool: return m != leader), leader, opts)


# The tile u's strategy would have it end its walk on, among those it can reach (u's own where it stands if none is better or it has no order).
static func stand(b: Battle, u: Unit, reads: Dictionary[Unit, Read]) -> Vector2i:
	if u.directive.is_empty():
		return u.cell
	var s: Strategy = u.directive.strategy
	var foes: Array[Vector2i] = []
	for t: Unit in reads:
		if t.is_alive() and AI._foe(u, reads[t]):
			foes.append(reads[t].cell)
	var ctx := {foes = foes, goal = null, anchor = null, known = [], reach = AI._reach(b, u), mates = []}
	match s.anchor:
		"post":
			ctx.anchor = u.directive.cell
		"by":
			var boss: Unit = u.directive.by
			if is_instance_valid(boss) and boss.is_alive():
				ctx.anchor = boss.cell
		"allies":
			var centre := Vector2.ZERO
			var mates := army_of(b, u).filter(func(o: Unit) -> bool: return o != u)
			for o: Unit in mates:
				centre += Vector2(o.cell)
			if not mates.is_empty():
				ctx.anchor = Vector2i((centre / mates.size()).round())
	var target: Variant = u.directive.get("target")
	if s.mission and target != null:
		ctx.goal = target.cell if target is Unit and is_instance_valid(target) else target
	else:
		var from: Vector2i = (ctx.anchor if ctx.anchor != null else u.directive.cell) if s.react > 0 else u.cell
		for f in foes:
			if (s.react <= 0 or Command.tiles(from, f) <= s.react) and (ctx.goal == null or Command.tiles(u.cell, f) < Command.tiles(u.cell, ctx.goal)):
				ctx.goal = f
	if s.spacing > 0:
		for o: Unit in b.members(u.faction):
			if o != u and o.is_alive() and o.directive.get("strategy") == s and o.directive.get("by") == u.directive.by:
				ctx.mates.append(o.cell)
	if s.exposure != 0.0:
		ctx.known = Exposure.foes(b, u, reads)
	return b.planned(func() -> Vector2i:  # pricing a line draws on the rng: planning mustn't use it up
		var best := u.cell
		var best_price := s.price(u, u.directive, u.cell, ctx)
		var seen := {}
		var reach := ceili(u.move_left())
		for dx: int in range(-reach, reach + 1):
			for dy: int in range(-reach, reach + 1):
				var c := u.cell + Vector2i(dx, dy)
				if c == u.cell or not b.on_map(c):
					continue
				var path: Array = b.walk(u, c, true).path
				if path.is_empty() or path[-1] in seen:
					continue
				seen[path[-1]] = true
				var p := s.price(u, u.directive, path[-1], ctx)
				if p < best_price - 0.0001:
					best = path[-1]
					best_price = p
		return best)


# How much more u wants foe t for its order (AI._hunted()).
static func want(u: Unit, t: Unit) -> float:
	return 0.0 if u.directive.is_empty() else u.directive.strategy.want(u.directive, t)
