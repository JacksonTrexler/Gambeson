extends Behaviour

# Pack Hunt (the user: "wolves are coordinated: they attack in sequence using Pack Hunt"): a hostile blow its holder
# lands on a foe (the reaction trigger &"struck", from Battle.cast()) calls its packmates in after it - allies within
# PackTuning.reach tiles of the holder that bear a pack tag (PackTuning.tags: `pack`), or are its pet or keeper - up to
# followers (base + per rank x rank) of them, the nearest the foe first. Each gets a free action (Battle.grant_interrupt(),
# as Opportunist's) that uses its first active on the same foe, one after another, so the pack lands as one beat. A packmate
# first steps up to PackTuning.close_in free tiles toward the foe if that brings it into reach (Battle.close_in()); one that
# still cannot reach the foe or pay for it sits it out; each follows at most once a side's turn (PackTuning.once_per_turn),
# and a follow-up is never itself a call (no chain: it happens inside an interrupt).

const HUNTED := &"hunted"  # the once_a_turn() key: a packmate follows once a turn


func react(r: Reaction, holder: Unit, rank: int) -> bool:
	if r.trigger != &"struck" or r.by != holder or r.battle.interrupter != null:
		return false
	var did := false
	var tune := PackTuning.current()
	for f in followers(r.battle, holder, rank, r.subject):
		r.battle.once_a_turn(f, HUNTED, true)
		r.battle.grant_interrupt(f, 1, {}, {}, r.subject, tune.close_in)
		did = true
	return did


# The packmates that would follow holder's blow on foe, in the order they go: the nearest the foe first.
func followers(b: Battle, holder: Unit, rank: int, foe: Unit) -> Array[Unit]:
	var tune := PackTuning.current()
	var out: Array[Unit] = []
	if not foe.is_alive():
		return out
	out.assign(b.units_in(holder.cell, tune.reach, func(o: Unit) -> bool:
		return o != holder and o != foe and packmate(holder, o, tune) and follows(b, o, foe, holder, tune.reach, tune.close_in) and not (tune.once_per_turn and not b.once_a_turn(o, HUNTED)), true))
	out.sort_custom(func(x: Unit, y: Unit): return Vector2(x.cell).distance_to(Vector2(foe.cell)) < Vector2(y.cell).distance_to(Vector2(foe.cell)))
	return out.slice(0, mini(out.size(), maxi(tune.followers_base + tune.followers_per_rank * holder_rank(holder, rank), 0)))


# For the AI: a hostile blow that lands is worth, besides its own damage, what the packmates it calls in would each expect to deal
# on the foe (their first active's damage x its odds, as the holder reads them): one bonus per follower that would come, so a
# holder with a pack in reach opens the fight over a lone strike (or other work). Not inside an interrupt: a follow-up calls nobody.
func forecasting(b: Battle, holder: Unit, rank: int, f: Forecast) -> void:
	if b.interrupter != null or not f.skill.hostile or not f.skill.attacks() or not f.target.is_alive() or f.target == holder or f.rolled >= 0:
		return
	var more := 0.0
	for o in followers(b, holder, rank, f.target):
		var tune := PackTuning.current()
		var s := b.free_strike(o, f.target, tune.close_in)
		var walk := b.closing(o, s, f.target, tune.close_in, tune.flank)  # it strikes from the tile close_in() will walk it to: a rear attack's edge counts
		more += float(b.standing_at(o, walk.back() if not walk.is_empty() else o.cell, func() -> float:
			return float(Battle.damage_range(o, s, f.target, b).get("avg", 0.0)) * b.prediction.hit(holder, o, s, f.target, b)))
	if more > 0.0:
		f.worth = (f.worth if f.worth >= 0.0 else f.landings()) + (1.0 - f.spread()[0]) * more  # (only if one of its rolls lands)


# For the AI's turn order (AI.in_groups()): its holder goes ahead of the pack it calls in, who follow its blow.
func leads(_holder: Unit, _rank: int) -> bool:
	return true


# Whether o could follow holder's blow on foe: on holder's side and within `reach` tiles of it, with a free_strike() on the foe
# (after up to `close` free steps toward it).
static func follows(b: Battle, o: Unit, foe: Unit, holder: Unit, reach: float, close := 0) -> bool:
	return Faction.friends(o.faction, holder.faction) and Vector2(o.cell).distance_to(Vector2(holder.cell)) <= reach + 0.0001 and b.free_strike(o, foe, close) != null


# Whether o runs with holder's pack: it bears a pack tag, or is holder's pet or keeper (PackTuning.kept).
static func packmate(holder: Unit, o: Unit, tune := PackTuning.current()) -> bool:
	if tune.tags.any(func(t: StringName): return o.has_tag(t)):
		return true
	return tune.kept and (o.keeper == holder or holder.keeper == o)


func describe(rank: int) -> String:
	var tune := PackTuning.current()
	var n := tune.followers_base + tune.followers_per_rank * rank
	return "{k:reaction|Reaction}: after its blow lands on a foe, up to {r:%d} {k:pack} mate%s (allies of its pack, its pet or its keeper) within %s tiles follow, each out of turn and at once, in sequence, using its first active on that foe if it reaches%s. A packmate follows once a turn" % [
			n, Prep.s(n), Skill.num(tune.reach), "" if tune.close_in <= 0 else " (after a free step of up to %d tiles to close in)" % tune.close_in]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("attacking in sequence with its pack")
