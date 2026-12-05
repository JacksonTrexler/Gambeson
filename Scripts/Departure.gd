class_name Departure
extends RefCounted

# A unit that Departs: off the field, whole and still its side's (Battle.depart(), stow()), for `turns` of its side's turns, then back
# where it set out from (Battle.bring()) and its `then` run. Generic: Scout is the first to use it; anything that sends a unit away
# for a time (an errand, an exile) can. Battle ticks it as its unit's side ends a turn (Battle.end_turn()).
var unit: Unit
var turns := 1  # of its side's turns still to pass before it is back
var home := Vector2i.ZERO
var then := Callable()  # called with the unit once it's back


static func start(b: Battle, u: Unit, away_turns: int, back: Callable = Callable()) -> Departure:
	var d := Departure.new()
	d.unit = u
	d.turns = maxi(away_turns, 1)
	d.home = u.cell
	d.then = back
	b.stow(u)
	b.away.append(d)
	return d


static func of(b: Battle, u: Unit) -> Departure:
	for d in b.away:
		if d.unit == u:
			return d
	return null


# The turns of side's departed count down (the turn it left on is not one of them: it was cast during it).
static func tick(b: Battle, side: Faction) -> void:
	for d in b.away.duplicate():
		if not is_instance_valid(d.unit):
			b.away.erase(d)
		elif d.unit.faction == side:
			d.turns -= 1
			if d.turns < 0:
				b.away.erase(d)
				if b.bring(d.unit, d.unit.faction, d.home) != null and d.then.is_valid():
					d.then.call(d.unit)
