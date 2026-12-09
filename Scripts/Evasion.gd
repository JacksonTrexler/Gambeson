class_name Evasion
extends RefCounted

# One unit's try at an Evade (docs/plans/w28-evade-core.md): moving out of an area to escape its blow, by a dex check in place of the
# area's own check. Built by Battle.evasion_for(), shaped by the holder's passives (Behaviour.evading()), planned (Battle.plan_evasion():
# the nearest untargeted tile it can pay for) and rolled (Battle.evade_moving()). Anything that must make a unit move out of the way to
# count (the dex part of armor, card 9) builds one the same way.

var unit: Unit
var danger: Array[Vector2i] = []  # the tiles the blow lands on
var reach := 0  # tiles it may move to get clear: 0, it can't Evade
var ease := 0  # rungs easier than the usual check (Evasive Technique: its rank)
var per_tile := AreaTuning.current().evade_per_tile  # rungs harder for each tile it must travel
var stay := false  # it needn't move, only pay (Limbo): the distance still counts against the check
var slack := 0  # rungs off the distance's penalty when it stays (Limbo: rank - 1)
var efficiency := 0.0  # each tile's price is divided by 1 + this (Blade Dance: 1, half price)
# set by plan_evasion():
var cell := Vector2i.ZERO  # the untargeted tile it would reach
var tiles := 0  # how far that is
var cost := 0.0  # its movement price (Unit.walked() pays it in AP)


# How many rungs easier (negative: harder) than the usual check its Evade is, with the tiles it has to cross.
func rungs() -> int:
	return ease - maxi(tiles * per_tile - (slack if stay else 0), 0)
