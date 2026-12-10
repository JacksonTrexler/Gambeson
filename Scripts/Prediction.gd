class_name Prediction
extends RefCounted

# The one place a unit's guesses at what an action would do are counted (the user, F147: "units can only guess results of a given
# action (Move, attack, skill use etc) ceil(Wis mod, associated stat) times per turn"; players and AI alike; docs/plans/w32-prediction.md).
# A guess is a judged forecast: the hit chance as its viewer reads it, dodge and all (Battle.hit_chance() `eyes`), a walk's hazards.
# Each costs one of the viewer's guesses per turn (the user, F148: a shared pool of its wis mod, and each kind, by the stat the action
# runs on (a skill's, dex for a move), has its stat mod's overage of wis as guesses only it spends, first; w38: counted by Insight.bonus(), the one
# reading Judgement judges a stat by, so Trained Eye lifts guesses and evaluation alike: F184), once per
# distinct key (action, target, cells): thinking it over again is free. Past the budget the HUD shows the forecast unknown and the
# AI falls back to its cheap estimate (no judging). Battle.prediction holds the ledger; the HUD and the AI both go through it.
# w35 (the user, 2026-12-08: "remove hard prediction cap for players for estimates, but increase blur for estimate accuracy"): the AI keeps
# the cap, the player's HUD guesses `soft`: past the budget a guess is still made, but each one past it is blurrier (spread()), never hidden.
# Two variances ride on an estimate (read()): how likely the action is to succeed (the chance, which a self-aware unit folds into the
# floor of its range) and how accurate the unit's own estimate is (its spread). A self-aware unit (aware(): wis mod) knows both, so shows a
# confirmed range inside a possible one and flashes the loss by how sure it is (flash()); one that is not shows only one blurred range.

const MOVE := &"move"  # the kind of a walk's guess (its stat is dex)
const MOVE_STAT := &"dexterity"

var _ledger: Dictionary[Unit, Dictionary] = {}  # viewer -> {at: its rounds, kinds: {kind: {key: how many guesses past its budget it was made}}}: reset as its rounds move on


# What an action of s is guessed by (the stat it runs on); a walk's is MOVE.
static func kind_of(s: Skill) -> StringName:
	return s.stat() if s else MOVE


# The turn's shared pool: wis mod x wis_weight, rounded up, never below `least` (any kind may spend it).
static func pool(u: Unit) -> int:
	var t := PredictionTuning.current()
	return maxi(t.least, ceili(maxi(0, u.mod(&"wisdom")) * t.wis_weight - 0.0001))


# The guesses only `kind` may spend: its stat's mod over the wis mod, x stat_weight, rounded up (the user, F148: "the specific stat mod
# overage grants bonus estimates to scoped activities"). Spent before the shared pool.
static func scoped(u: Unit, kind: StringName) -> int:
	var t := PredictionTuning.current()
	return ceili(Insight.bonus(u, MOVE_STAT if kind == MOVE else kind) * t.stat_weight - 0.0001)


# How many guesses of `kind` u has a turn if it spends them all there: its scoped bonus and the shared pool.
static func budget(u: Unit, kind: StringName) -> int:
	return scoped(u, kind) + pool(u)


# The ledger as it stands, and back to it: a free look (Suggestion.make() plans as a unit would, spending nothing of its turn's guesses).
func snapshot() -> Dictionary:
	var out := {}
	for u in _ledger:
		out[u] = _ledger[u].duplicate(true)
	return out


func restore(was: Dictionary) -> void:
	_ledger.clear()
	for u in was:
		_ledger[u] = was[u]


func _row(u: Unit) -> Dictionary:
	var row: Dictionary = _ledger.get(u, {})
	if row.get("at", -1) != u.rounds:
		row = {at = u.rounds, kinds = {}, extra = {}}
		_ledger[u] = row
	return row


func _keys(u: Unit, kind: StringName, extra := 0) -> Dictionary:
	var row := _row(u)
	row.extra[kind] = extra  # what the kind's guesses are padded by (a foresight stat): its overflow into the pool counts without it
	return row.kinds.get_or_add(kind, {})


# How many guesses of `kind` u has spent this turn.
func spent(u: Unit, kind: StringName) -> int:
	return _keys(u, kind).size()


# ...and has left: the kind's scoped guesses unspent, plus the shared pool less what every kind has spilled into it (a negative `extra`,
# as a foresight stat that costs it, can run it below 0).
func left(u: Unit, kind: StringName, extra := 0) -> int:
	var row := _row(u)
	_keys(u, kind, extra)
	var used := 0
	for k in row.kinds:
		used += maxi(0, row.kinds[k].size() - scoped(u, k) - int(row.extra.get(k, 0)))
	return maxi(0, scoped(u, kind) + extra - row.kinds[kind].size()) + pool(u) - used


# Whether u has guessed `key` this turn (or can: it has one left, and this spends it). False: past its budget, so no judging.
# `soft` (the player's side): never refused; a guess past the budget is made all the same and remembers how far past (over_for()).
func guess(u: Unit, kind: StringName, key: Variant, extra := 0, soft := false) -> bool:
	var keys := _keys(u, kind, extra)
	if keys.has(key):
		return true
	var over := maxi(0, 1 - left(u, kind, extra))
	if over > 0 and not soft:
		return false
	keys[key] = over
	return true


# Whether u has guessed `key` this turn already: thinking it over again is free (the user, F148), so a hover that only re-checks needs no confirm.
func known(u: Unit, kind: StringName, key: Variant) -> bool:
	return _row(u).kinds.get(kind, {}).has(key)


# Seconds a hover must hold before u's next new guess of `kind` is spent (the user, F148: short, and longer the more are made, mostly past the
# soft cap that is its budget; like skill-use exhaustion, but spammable). `extra` as left()'s. Players only: the AI has the hard cap and no clock.
func confirm(u: Unit, kind: StringName, extra := 0) -> float:
	var t := PredictionTuning.current()
	var over := maxi(0, 1 - left(u, kind, extra))
	return minf(t.confirm_max, t.confirm_base + t.confirm_ramp * _row(u).kinds.get(kind, {}).size() + t.confirm_over * pow(over, t.confirm_curve))


# How many guesses past its budget u made (or, for a new key, would make) `key`: what blurs its estimate (spread()).
func over_for(u: Unit, kind: StringName, key: Variant, extra := 0) -> int:
	var keys := _keys(u, kind, extra)
	return int(keys[key]) if keys.has(key) else maxi(0, 1 - left(u, kind, extra))


# Whether u could guess `key` without spending (its guess made already, or one to spare); what a pure read asks.
func can(u: Unit, kind: StringName, key: Variant, extra := 0) -> bool:
	return _keys(u, kind, extra).has(key) or left(u, kind, extra) > 0


# The key of an attack's guess: the action, who it is aimed at and where that unit stands (`at`: a walk's hypothetical end, when the target
# is the one walking: AI._struck()). Where the attacker stands is not in it: the same blow from another tile is the same guess.
static func attack_key(a: Unit, s: Skill, t: Unit, at: Variant = null) -> Array:
	return [a, s, t, at if at != null else t.cell]


# `viewer` as the eyes that judge a's s on t (Battle.hit_chance() `eyes`) while it has a guess for it (spending one on a new key);
# null once it has none left: the cheap estimate.
func eyes(viewer: Unit, a: Unit, s: Skill, t: Unit, at: Variant = null, soft := false) -> Unit:
	return viewer if guess(viewer, kind_of(s), attack_key(a, s, t, at), 0, soft) else null


# The chance a's s hits t as `viewer` reads it (Battle.hit_chance()): judged, dodge included, while it has a guess for it, else
# the cheap estimate (no dodge). `guess_defense` as hit_chance()'s. A unit reading its own attack is its own viewer (viewer == a);
# one weighing a foe's blow on itself is (viewer == t), and reads its own dodge whole.
func hit(viewer: Unit, a: Unit, s: Skill, t: Unit, b: Battle, guess_defense := -1, at: Variant = null) -> float:
	return Battle.hit_chance(a, s, t, b, guess_defense, eyes(viewer, a, s, t, at))


# --- how blurry an estimate is (w35) ---

# The share an estimate of u's may be off by, either way: its base, less its wis mod's sharpening (never below the floor), plus a step for
# each guess made past its budget (`over`); at most `spread_max`.
static func spread(u: Unit, over := 0) -> float:
	var t := PredictionTuning.current()
	var s := t.base_spread - maxi(0, u.mod(&"wisdom")) * t.wis_sharpen
	return clampf(maxf(s, t.spread_floor) + over * t.over_spread, 0.0, t.spread_max)


# A chance p as u reads it: off by up to its spread either way (a share of p), by a die fixed by `key` (Battle.luck(): the same estimate
# reads the same on every look, none of it re-rolled), so a low-wis unit may read a likely blow as even and a sharp one barely errs. What the
# hit brackets show (HUD.odds()); the same spread the HP range is blurred by (read()).
static func blur(u: Unit, p: float, key: Array, over := 0) -> float:
	return clampf(p * (1.0 + spread(u, over) * (2.0 * Battle.luck(key) - 1.0)), 0.0, 1.0)


# How sure u is of an estimate, 1 (exact) down to 0 (at the widest spread).
static func sureness(u: Unit, over := 0) -> float:
	return clampf(1.0 - spread(u, over) / maxf(PredictionTuning.current().spread_max, 0.0001), 0.0, 1.0)


# Whether u can judge its own analytical ability (self-awareness: a wis mod of `aware_wis` or more): it knows its estimate's spread and
# the chance its action succeeds, so it shows a confirmed range and a possible one, and flashes as sure as it is.
static func aware(u: Unit) -> bool:
	return u.mod(&"wisdom") >= PredictionTuning.current().aware_wis


# One estimate, as u reads it: a confirmed range {lo, hi} (what the numbers say), widened to the possible range {plo, phi} by how off its
# own estimate may be (the spread: less sure, wider), and, when u is aware, the floor lowered by how likely the action is to fail
# (`chance`, the first variance; a unit that is not aware reads it as sure). Also {spread, sure, aware}.
# `what`: a habit of misjudging that skews the numbers themselves (Perception.skew(), w37: the one skew hook, `power` of its own blow: Arrogant
# reads it stronger) about `of` (default u), before the blur; the AI's estimates and the forecast both go through it.
static func read(u: Unit, lo: float, hi: float, chance := 1.0, over := 0, what := &"", of: Unit = null) -> Dictionary:
	if what != &"":
		var k := Perception.skewed(u, of if of else u, what)
		lo *= k
		hi *= k
	var s := spread(u, over)
	var aw := aware(u)
	return {lo = lo, hi = hi, plo = lo * (1.0 - s) * (clampf(chance, 0.0, 1.0) if aw else 1.0), phi = hi * (1.0 + s),
			spread = s, sure = sureness(u, over), aware = aw}


# How a loss flashes on a bar: {rate, alpha, colour}, by how sure the estimate is (1: the fast, full flash; 0: slow, muted, greyed).
static func flash(sure: float) -> Dictionary:
	var t := PredictionTuning.current()
	var k := clampf(sure, 0.0, 1.0)
	return {rate = lerpf(t.flash_rate_unsure, t.flash_rate_sure, k), alpha = lerpf(t.flash_mute, 1.0, k), colour = t.flash_unsure_colour.lerp(t.flash_colour, k)}
