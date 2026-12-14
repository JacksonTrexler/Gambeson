extends Behaviour

# A blow that calls an assault (the user, 2026-12-14: "wolf pack behaviour was one example of an assault implementation;
# leader units can take skills to coordinate simultaneous attacks as parties"): a hostile blow that lands on a foe (the
# reaction trigger &"struck", from Battle.cast()) calls a party of allies in on the same foe, each a free action out of turn
# (Battle.grant_interrupt() aimed at it, as Opportunist's), one after another, so the party lands as one beat; the
# interrupted turn resumes once the last is done. A joiner first steps up to close() free tiles toward the foe if that
# brings it into reach (Battle.close_in()); one that still cannot reach or pay sits it out. Each joins at most once a side's
# turn per kind of call (Battle.once_a_turn()), and a joining blow never calls another (it lands inside an interrupt).
# (The Assault skill, Behaviours/assault.gd and AI.assault(), is the other seam: a party picked by hand, each paying its own way.)
#
# A kind of call says only what differs, by overriding: opens() (whose blow calls), centre() and reach() (where the party
# stands), joins() (who is of it), cap() (how many come), strike_of() (what each joins with), close(), flank(), once() and
# opens_with() (the AI's forecast). Pack Hunt (its holder's blow, its packmates) and Strike Team (any strike of the party's,
# the party's strikes) are two.


# The once_a_turn() key: one per kind of call (a unit may follow a Pack Hunt and join a Strike Team in one turn).
func key() -> StringName:
	return StringName("called_" + (get_script() as Script).resource_path.get_file().get_basename())


# Whether moment r (&"struck": r.by's blow landed on r.subject) calls holder's party. Default: holder's own blow.
func opens(r: Reaction, holder: Unit, _rank: int) -> bool:
	return r.by == holder


# The unit the party must stand within reach() of. Default: holder.
func centre(holder: Unit, _opener: Unit) -> Unit:
	return holder


func reach(_holder: Unit, _rank: int) -> float:
	return 0.0


# Whether o (an ally of holder's within reach, not the opener or the foe) is of the party. Default: any ally.
func joins(_b: Battle, _holder: Unit, _o: Unit, _foe: Unit) -> bool:
	return true


# How many come (the nearest the foe first). Default: all of them.
func cap(_holder: Unit, _rank: int) -> int:
	return 1 << 30


func close(_rank: int) -> int:
	return 0


# What a tile behind the foe is worth to a joiner closing in (Battle.closing()'s pull).
func flank() -> float:
	return PackTuning.current().flank


func once() -> bool:
	return true


# The skill o would join with on foe (after up to n free steps toward it), or null: it can't. Default: its first active, as
# any aimed interrupt uses (Battle.free_strike()).
func strike_of(b: Battle, o: Unit, foe: Unit, n: int) -> Skill:
	return b.free_strike(o, foe, n)


# Whether holder's own use of s would call the party (the AI's forecast of it). Default: any hostile blow.
func opens_with(_holder: Unit, _rank: int, _s: Skill) -> bool:
	return true


# The blow's skill at moment r (&"struck"): the cast still resolving (Battle.resolving()), or null.
static func blow(r: Reaction) -> Skill:
	var c := r.battle.resolving()
	return c.skill if c != null and c.caster == r.by and c.target == r.subject else null


func react(r: Reaction, holder: Unit, rank: int) -> bool:
	if r.trigger != &"struck" or r.battle.interrupter != null or r.by == null or not opens(r, holder, rank):
		return false
	var did := false
	var n := close(rank)
	for f in joiners(r.battle, holder, rank, r.subject, r.by):
		r.battle.once_a_turn(f, key(), true)
		var s := strike_of(r.battle, f, r.subject, n)
		r.battle.grant_interrupt(f, 1, {} if s == f.actives[0] else {s: f.rank(s)}, {}, r.subject, n)  # (only s: the aimed interrupt uses it)
		did = true
	return did


# The allies that would join opener's blow on foe, in the order they go: the nearest the foe first, at most cap().
func joiners(b: Battle, holder: Unit, rank: int, foe: Unit, opener: Unit = null) -> Array[Unit]:
	var out: Array[Unit] = []
	opener = opener if opener else holder
	var at := centre(holder, opener)
	if not foe.is_alive() or at == null:
		return out
	var n := close(rank)
	out.assign(b.units_in(at.cell, reach(holder, rank), func(o: Unit) -> bool:
		return o != opener and o != foe and Faction.friends(o.faction, holder.faction) and joins(b, holder, o, foe) \
				and not (once() and not b.once_a_turn(o, key())) and strike_of(b, o, foe, n) != null, true))
	out.sort_custom(func(x: Unit, y: Unit): return Vector2(x.cell).distance_to(Vector2(foe.cell)) < Vector2(y.cell).distance_to(Vector2(foe.cell)))
	return out.slice(0, mini(out.size(), maxi(cap(holder, rank), 0)))


# For the AI: a hostile blow its holder lands is worth, besides its own damage, what the joiners it calls in would each expect
# to deal on the foe (their joining skill's damage x its odds, as the holder reads them, from the tile close_in() walks them
# to), so a holder with a party in reach opens the fight over a lone blow. Not inside an interrupt: a joining blow calls none.
func forecasting(b: Battle, holder: Unit, rank: int, f: Forecast) -> void:
	if b.interrupter != null or not f.skill.hostile or not f.skill.attacks() or not f.target.is_alive() or f.target == holder or f.rolled >= 0:
		return
	if not opens_with(holder, rank, f.skill):
		return
	var more := 0.0
	var n := close(rank)
	for o in joiners(b, holder, rank, f.target):
		var s := strike_of(b, o, f.target, n)
		var walk := b.closing(o, s, f.target, n, flank())  # it strikes from the tile close_in() walks it to: a rear attack's edge counts
		more += float(b.standing_at(o, walk.back() if not walk.is_empty() else o.cell, func() -> float:
			return float(Battle.damage_range(o, s, f.target, b).get("avg", 0.0)) * b.prediction.hit(holder, o, s, f.target, b)))
	if more > 0.0:
		f.worth = (f.worth if f.worth >= 0.0 else f.landings()) + (1.0 - f.spread()[0]) * more  # (only if one of its rolls lands)


# For the AI's turn order (AI.in_groups()): its holder goes ahead of the party it calls in, who follow its blow.
func leads(_holder: Unit, _rank: int) -> bool:
	return true


# What a kind of call says of itself: a Glossary line. Each kind writes its own (who calls, who comes).
func describe(_rank: int) -> String:
	return "{k:reaction|Reaction}: a blow that lands calls allies in on the same foe, each out of turn and at once, in sequence"
