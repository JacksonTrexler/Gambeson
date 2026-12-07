class_name Prediction
extends RefCounted

# The one place a unit's guesses at what an action would do are counted (the user, F147: "units can only guess results of a given
# action (Move, attack, skill use etc) ceil(Wis mod, associated stat) times per turn"; players and AI alike; docs/plans/w32-prediction.md).
# A guess is a judged forecast: the hit chance as its viewer reads it, dodge and all (Battle.hit_chance() `eyes`), a walk's hazards.
# Each costs one of the viewer's guesses of its kind (the stat the action runs on: a skill's, dex for a move) per turn, once per
# distinct key (action, target, cells): thinking it over again is free. Past the budget the HUD shows the forecast unknown and the
# AI falls back to its cheap estimate (no judging). Battle.prediction holds the ledger; the HUD and the AI both go through it.

const MOVE := &"move"  # the kind of a walk's guess (its stat is dex)
const MOVE_STAT := &"dexterity"

var _ledger: Dictionary[Unit, Dictionary] = {}  # viewer -> {at: its rounds, kinds: {kind: {key: true}}}: reset as its rounds move on


# What an action of s is guessed by (the stat it runs on); a walk's is MOVE.
static func kind_of(s: Skill) -> StringName:
	return s.stat() if s else MOVE


# How many guesses of `kind` u has a turn: its wis mod and the mod of the stat the kind runs on, each at its weight, rounded up; at least `least`.
static func budget(u: Unit, kind: StringName) -> int:
	var t := PredictionTuning.current()
	var raw := u.mod(&"wisdom") * t.wis_weight + u.mod(MOVE_STAT if kind == MOVE else kind) * t.stat_weight
	return maxi(t.least, ceili(raw - 0.0001))


func _keys(u: Unit, kind: StringName) -> Dictionary:
	var row: Dictionary = _ledger.get(u, {})
	if row.get("at", -1) != u.rounds:
		row = {at = u.rounds, kinds = {}}
		_ledger[u] = row
	return row.kinds.get_or_add(kind, {})


# How many guesses of `kind` u has spent this turn.
func spent(u: Unit, kind: StringName) -> int:
	return _keys(u, kind).size()


# ...and has left: its budget, less those (a negative `extra`, as a foresight stat that costs it, can run it below 0).
func left(u: Unit, kind: StringName, extra := 0) -> int:
	return budget(u, kind) + extra - spent(u, kind)


# Whether u has guessed `key` this turn (or can: it has one left, and this spends it). False: past its budget, so no judging.
func guess(u: Unit, kind: StringName, key: Variant, extra := 0) -> bool:
	var keys := _keys(u, kind)
	if keys.has(key):
		return true
	if budget(u, kind) + extra - keys.size() <= 0:
		return false
	keys[key] = true
	return true


# Whether u could guess `key` without spending (its guess made already, or one to spare); what a pure read asks.
func can(u: Unit, kind: StringName, key: Variant, extra := 0) -> bool:
	var keys := _keys(u, kind)
	return keys.has(key) or budget(u, kind) + extra - keys.size() > 0


# The key of an attack's guess: the action, who it is aimed at and where that unit stands (`at`: a walk's hypothetical end, when the target
# is the one walking: AI._struck()). Where the attacker stands is not in it: the same blow from another tile is the same guess.
static func attack_key(a: Unit, s: Skill, t: Unit, at: Variant = null) -> Array:
	return [a, s, t, at if at != null else t.cell]


# `viewer` as the eyes that judge a's s on t (Battle.hit_chance() `eyes`) while it has a guess for it (spending one on a new key);
# null once it has none left: the cheap estimate.
func eyes(viewer: Unit, a: Unit, s: Skill, t: Unit, at: Variant = null) -> Unit:
	return viewer if guess(viewer, kind_of(s), attack_key(a, s, t, at)) else null


# The chance a's s hits t as `viewer` reads it (Battle.hit_chance()): judged, dodge included, while it has a guess for it, else
# the cheap estimate (no dodge). `guess_defense` as hit_chance()'s. A unit reading its own attack is its own viewer (viewer == a);
# one weighing a foe's blow on itself is (viewer == t), and reads its own dodge whole.
func hit(viewer: Unit, a: Unit, s: Skill, t: Unit, b: Battle, guess_defense := -1, at: Variant = null) -> float:
	return Battle.hit_chance(a, s, t, b, guess_defense, eyes(viewer, a, s, t, at))
