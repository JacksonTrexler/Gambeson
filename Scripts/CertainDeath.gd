class_name CertainDeath
extends RefCounted

# Certain Death (Jackson, 2026-12-20; F288; docs/plans/w79-risk-death.md): a unit convinced an action, or staying put, will kill it sees a skull
# on the estimate and on its health bar, and must pass a wis check (RiskTuning: the standard rung) to act toward that death; failing, it balks
# (Battle.balked): nothing happens, nothing is paid, and it may do something else. Staying put only shows the skull.
# "Convinced" is the unit's own belief, never the hidden truth (believes()): its estimate, blurred by its own spread, and pushed by what frets
# it (bias(): unease, Wary, the foreboding stat any status, item or skill may lend). So a sound unit is right almost always, and an anxious or
# paranoid one sees false skulls (the user, F288: "units can be wrong, shouldnt be too often / under extenuating circumstances like paranoia").
# believes() is the one entry point every reader goes through (the HUD's skulls, Battle.travel()'s gate, the AI by the same gate).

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
static func believed(u: Unit, lo: float, hi: float, key: Array, over := 0) -> float:
	if hi <= 0.0:
		return 0.0
	var t := RiskTuning.current()
	var r := Prediction.read(u, lo, hi, 1.0, over)
	var est: float = lerpf(r.lo, r.hi, t.aware_edge) if r.aware else (r.plo + r.phi) / 2.0
	est *= 1.0 + r.spread * t.blur_share * (2.0 * Battle.luck(key + ["death"]) - 1.0)
	return est * (1.0 + bias(u))


# Whether u is convinced a loss estimated at lo..hi kills it: the one "believes death" entry point.
static func believes(u: Unit, lo: float, hi: float, key: Array, over := 0) -> bool:
	return u.hp > 0 and believed(u, lo, hi, key, over) >= float(u.hp) - 0.0001


# The HP u expects to lose walking `path` (its own reads of the ground: Battle.hazard(), the forecast's one estimate), the last tile where it ends.
func walk_loss(u: Unit, path: Array) -> float:
	var sum := 0.0
	for i in path.size():
		sum += float(battle.hazard(u, path[i], battle.read(u, path[i]), i + 1, i == path.size() - 1).get(&"hp", 0.0))
	return sum


# ...and staying where it stands until its turn ends (standing in fire, on a bridge about to give way).
func stay_loss(u: Unit) -> float:
	return float(battle.hazard(u, u.cell, battle.read(u, u.cell), 0, true).get(&"hp", 0.0))


# Whether u believes staying put kills it (the health bar's skull).
func stay_fatal(u: Unit) -> bool:
	var loss := stay_loss(u)
	return loss > 0.0 and believes(u, loss, loss, [u.name, u.cell, "stay"])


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
	var passed := battle.check(u, t.check_stat, null, Difficulty.dc(t.difficulty), {role = &"defensive"}).won
	row.keys[key] = passed
	if not passed:
		battle.balked.emit(u)
	return passed


# The gate before an action whose estimated cost to u is lo..hi HP: true to go ahead (not believed fatal, or it dared).
func gate(u: Unit, lo: float, hi: float, key: Array, over := 0) -> bool:
	return not believes(u, lo, hi, key, over) or dares(u, key)
