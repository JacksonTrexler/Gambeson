class_name CertainDeath
extends RefCounted

# Certain Death (Jackson, 2026-12-20; F288; docs/plans/w79-risk-death.md): a unit convinced an action, or staying put, will kill it sees a skull
# on the estimate and on its health bar, and must pass a wis check (RiskTuning: the standard rung) to act toward that death; failing, it balks
# (Battle.balked): nothing happens, nothing is paid, and it may do something else. Staying put only shows the skull.
# "Convinced" is the unit's own belief, never the hidden truth (believes()): its estimate, blurred by its own spread, and pushed by what frets
# it (bias(): unease, Wary, the foreboding stat any status, item or skill may lend). So a sound unit is right almost always, and an anxious or
# paranoid one sees false skulls (the user, F288: "units can be wrong, shouldnt be too often / under extenuating circumstances like paranoia").
# believes() is the one entry point every reader goes through (the HUD's skulls, Battle.travel()'s gate, the AI by the same gate).
# Dread (the user, 2026-12-22: "dread as skill and namesake stacking effect, like anxiety"; docs/plans/w79-death-skills.md): stacks of the Dread
# status (Effects/dread.tres: foreboding x stacks, so bias() reads them) build like unease; past dread_at() (its wis mod + dread_over) the unit is
# convinced() it will die: a skull with no harm foreseen, and every walk asks its wis check. A stack fades a turn (Applied.fades).
# Replies and wounds (docs/plans/w86-ai-follow.md): a walk's or a stay's loss counts the wounds ticking on u before its next turn and the foes' blows the planner reads
# (Exposure) on the tile too, not only the ground.
# Grave Sight ?? (the death_sight stat): allies within its holder's reach read their deaths sharper (sight()): bias, error and Dread all cut.

const DREAD := preload("res://Effects/dread.tres")

var battle: Battle
var _dared: Dictionary[Unit, Dictionary] = {}  # u -> {at: its rounds, keys: {key: whether it passed}}: one check per action a turn


func _init(b: Battle) -> void:
	battle = b


# The share more harm u believes it will take than its estimate says: unease, Wary (Paranoia's), and the foreboding stat (Dread's lever).
static func bias(u: Unit) -> float:
	var t := RiskTuning.current()
	return u.unease * t.unease_bias + (t.wary_bias if u.wary() else 0.0) + u.stat(&"foreboding")


# The HP u believes a loss estimated at lo..hi (before mitigation, as every forecast) will take: a self-aware unit (Prediction.aware()) where
# RiskTuning.aware_edge sits in its confirmed range, any other the middle of its blurred one; off by a share of its own spread (a die fixed by
# `key`, so the same estimate reads the same every look), then pushed by bias(). 0 when nothing harms it.
# `sharp` (sight(): 0 none, toward 1 exact) cuts both the error and the bias.
static func believed(u: Unit, lo: float, hi: float, key: Array, over := 0, sharp := 0.0) -> float:
	if hi <= 0.0:
		return 0.0
	var t := RiskTuning.current()
	var r := Prediction.read(u, lo, hi, 1.0, over)
	var est: float = lerpf(r.lo, r.hi, t.aware_edge) if r.aware else (r.plo + r.phi) / 2.0
	var dull := 1.0 - clampf(sharp, 0.0, 1.0)
	est *= 1.0 + r.spread * t.blur_share * dull * (2.0 * Battle.luck(key + ["death"]) - 1.0)
	return est * (1.0 + bias(u) * dull)


# Whether u is convinced a loss estimated at lo..hi kills it: the one "believes death" entry point. Convinced by Dread, it believes so of
# anything, no harm at all included.
func believes(u: Unit, lo: float, hi: float, key: Array, over := 0) -> bool:
	if u.hp <= 0:
		return false
	var sharp := sight(u)
	return convinced(u, sharp) or believed(u, lo, hi, key, over, sharp) >= float(u.hp) - 0.0001


# u's stacks of Dread.
static func dread(u: Unit) -> int:
	return u.timed[DREAD].rank if DREAD in u.timed else 0


# The stacks past which u is convinced it will die: its wis mod + dread_over, at least dread_floor.
static func dread_at(u: Unit) -> float:
	var t := RiskTuning.current()
	return maxf(float(u.mod(&"wisdom")) + t.dread_over, t.dread_floor)


# Whether Dread has convinced u it will die (its stacks, cut by how sharply it reads its death, past dread_at()).
static func convinced(u: Unit, sharp := 0.0) -> bool:
	return float(dread(u)) * (1.0 - clampf(sharp, 0.0, 1.0)) > dread_at(u) + 0.0001


# Puts n more stacks of Dread on u (up to dread_cap), held dread_hold turns, then fading a stack a turn. Returns how many went on.
static func add_dread(u: Unit, n: int) -> int:
	var t := RiskTuning.current()
	var have := dread(u)
	var add := clampi(t.dread_cap - have, 0, n)
	if add > 0 and u.is_alive():
		var a := u.afflict(DREAD, t.dread_hold, have + add)
		a.rank = have + add
		a.fades = true
		return add
	return 0


# How sharply u reads its own death (0 to sight_most): the best Grave Sight ?? (death_sight: its reach in tiles) among its awake side, itself
# included, within reach: sight_per_rank x (reach + 1 - distance).
func sight(u: Unit) -> float:
	var t := RiskTuning.current()
	var best := 0.0
	for o: Unit in battle.units_in(u.cell, func(o: Unit) -> float: return o.stat(&"death_sight"), func(o: Unit) -> bool: return o.faction == u.faction and o.is_alive() and o.stat(&"death_sight") > 0.0 and not o.asleep()):
		best = maxf(best, t.sight_per_rank * (o.stat(&"death_sight") + 1.0 - float(Command.tiles(o.cell, u.cell))))
	return clampf(best, 0.0, t.sight_most)


# The HP u expects to lose walking `path` (its own reads of the ground: Battle.hazard(), the forecast's one estimate), the last tile where it ends,
# and what waits for it there: the wounds ticking on it before its next turn (Battle.ticking()) and its foes' replies (replies()).
func walk_loss(u: Unit, path: Array) -> float:
	var sum := 0.0
	for i in path.size():
		sum += float(battle.hazard(u, path[i], battle.read(u, path[i]), i + 1, i == path.size() - 1).get(&"hp", 0.0))
	return sum + (battle.ticking(u) + replies(u, path[-1]) if not path.is_empty() else 0.0)


# ...and staying where it stands until its turn ends (standing in fire, on a bridge about to give way), the same wounds and replies on top.
func stay_loss(u: Unit) -> float:
	return float(battle.hazard(u, u.cell, battle.read(u, u.cell), 0, true).get(&"hp", 0.0)) + battle.ticking(u) + replies(u, u.cell)


# What u expects its foes' next turn to deal it on c: the planner's own estimate (Exposure.at(): each foe it has located that could walk and
# strike c, its best blow, as u reads it), for foes within RiskTuning.reply_seen tiles of c, and only for a unit that plans replies at all
# (Anticipation.depth(): its int mod). Not capped at what it has left: believes() compares it to its HP.
func replies(u: Unit, c: Vector2i) -> float:
	if Anticipation.depth(u) <= 0:
		return 0.0
	var seen := RiskTuning.current().reply_seen
	var reads: Dictionary[Unit, Read] = {}
	for o: Unit in battle.units.values():
		if o != u and o.is_alive() and Command.tiles(o.cell, c) <= seen:
			reads[o] = battle.read(u, o)
	return float(Exposure.at(Exposure.foes(battle, u, reads), c, 1).damage)


# Whether u believes staying put kills it (the health bar's skull; Dread's conviction with no harm at all).
func stay_fatal(u: Unit) -> bool:
	var loss := stay_loss(u)
	return believes(u, loss, loss, [u.name, u.cell, "stay"])


# Whether u goes ahead with an action it believes fatal: the wis check, rolled once per `key` a turn (asked again, the same answer: no
# re-rolling a balk by clicking twice). A failure emits Battle.balked.
func dares(u: Unit, key: Variant) -> bool:
	var row: Dictionary = _dared.get(u, {})
	if row.get("at", -1) != u.rounds:
		row = {at = u.rounds, keys = {}}
		_dared[u] = row
	if row.keys.has(key):
		return row.keys[key]
	var t := RiskTuning.current()
	var passed := battle.check(u, t.check_stat, null, Difficulty.dc(t.difficulty), {role = &"defensive", bonus = ordered(u)}).won
	row.keys[key] = passed
	if not passed:
		battle.balked.emit(u)
	return passed


# What an order adds to u's check to act toward a death it believes in (the user, 2026-12-28: "you cant tell most units to take a leap of faith to
# death if they don't see the vision / have high trust"): carrying out a leader's order now (Command.carrying), its trust in that leader and their
# bond (Command.trust(), bond()) less HunchTuning.leap; 0 acting on its own.
func ordered(u: Unit) -> int:
	for c: Command in battle.commands:
		if c.carrying == u and u != c.leader:
			return c.trust(u) + c.bond(c.via(u) if c.via(u) else c.leader, u) - HunchTuning.current().leap
	return 0


# The gate before an action whose estimated cost to u is lo..hi HP: true to go ahead (not believed fatal, or it dared).
func gate(u: Unit, lo: float, hi: float, key: Array, over := 0) -> bool:
	return not believes(u, lo, hi, key, over) or dares(u, key)
