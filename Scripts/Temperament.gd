class_name Temperament
extends RefCounted

# Computed temperaments (the user, 2026-12-21; Tuning/temperament.tres, docs/plans/w75-temperament.md): behaviours a unit has from its scores, never set by hand.
#   psychopathic   high charisma, low wisdom: its anti-social weights climb (Social.weigh), and a dim viewer takes its tale on trust (Perception.trickery)
#   anxious        high wisdom, low charisma: it gains unease faster (Anxiety.eased), less with a bonded ally near
# They are tags: Unit.has_tag(&"psychopathic") asks here, so a skill, effect or rule reads them like any other tag. Worked out from the unit's current stats and kept
# with its effects for a planning stretch (Unit.held), so they follow whatever moves a score.

const NAMES: Array[StringName] = [&"psychopathic", &"anxious"]
static var _busy := false  # a stat that asks has_tag while it is worked out is not asked again


# Whether score `cha`/`wis` make temperament `t` (the table the thresholds draw).
static func fits(t: StringName, cha: float, wis: float) -> bool:
	var tn := TemperamentTuning.current()
	var hi := Difficulty.stat_at(tn.high)
	var lo := Difficulty.stat_at(tn.low)
	match t:
		&"psychopathic":
			return cha >= hi and wis <= lo
		&"anxious":
			return wis >= hi and cha <= lo
	return false


# The temperaments u has now.
static func of(u: Unit) -> Array[StringName]:
	var kept: Variant = u.held(&"temperament")
	if kept == null:
		kept = [] as Array[StringName]
		if not _busy:
			_busy = true
			var cha := u.stat(&"charisma")
			var wis := u.stat(&"wisdom")
			_busy = false
			for t in NAMES:
				if fits(t, cha, wis):
					kept.append(t)
			u.hold(&"temperament", kept)
	return kept


static func has(u: Unit, t: StringName) -> bool:
	return t in of(u)
