class_name NeutralTuning
extends Resource

# How a neutral (aloof) side takes being attacked (Bonds._provoke(), Bonds.turned(); Tuning/neutral.tres): edit it in the Inspector, or
# live in the Remote scene tree, no recompile. All guesses until tuned in play (w30: parametize everything).
# The user, 2026-12-08 (F149): "attacking neutrals should result in negative bond. push a side hard enough depending on their temperament
# and yes they should turn hostile. whether or not the entire side turns against a faction should depend on the unit temperaments
# themselves: individualist / more selfish behaviors".
@export var wrong := 15.0  # the bond a damaging blow on a neutral costs the striker with the one it struck (Bonds.STEP is 25: two blows a rung)
@export var witness := 0.5  # and with each of its side that stands within `witness_range` tiles, this share of it
@export var witness_range := 4  # tiles
@export var default_limit := 2  # rungs of bond lost with a faction's unit before a neutral turns on that faction (-2: "Doesn't get on with")
@export var limits: Dictionary[StringName, int] = {&"aggressive": 1, &"vindictive": 1, &"brave": 1, &"loyal": 2, &"timid": 3, &"stoic": 3, &"compliant": 3, &"helpful": 3}  # by temper (Unit.tempered()): the quickest of a unit's tempers wins
@export var individualists: Array[StringName] = [&"opportunistic", &"power_hungry", &"flippant", &"defiant", &"hungry", &"flirty"]  # tempers that go their own way: they turn only on their own bond, and the side's turning never takes them along
@export var side_share := 0.5  # the share of a side's living units that have turned for the rest of it (bar its individualists) to follow

static var _current: NeutralTuning


static func current() -> NeutralTuning:
	if _current == null:
		_current = load("res://Tuning/neutral.tres")
	return _current


# Rungs of lost bond with a faction's unit at which u turns on that faction.
func limit(u: Unit) -> int:
	var n := default_limit
	var any := false
	for t: StringName in limits:
		if u.tempered(t):
			n = mini(n, limits[t]) if any else limits[t]
			any = true
	return n


# Whether u goes its own way (Unit.tempered() any of `individualists`).
func solitary(u: Unit) -> bool:
	return individualists.any(func(t: StringName): return u.tempered(t))
