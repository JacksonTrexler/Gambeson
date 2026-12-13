extends Behaviour

# Pack Hunt (the user: "wolves are coordinated: they attack in sequence using Pack Hunt"): a hostile blow its holder
# lands on a foe (the reaction trigger &"struck", from Battle.cast()) calls its packmates in after it - allies within
# PackTuning.reach tiles of the holder that bear a pack tag (PackTuning.tags: `pack`), or are its pet or keeper - up to
# followers (base + per rank x rank) of them, the nearest the foe first. Each gets a free action (Battle.grant_interrupt(),
# as Opportunist's) that uses its first active on the same foe, one after another, so the pack lands as one beat. A packmate
# first steps up to PackTuning.close_in free tiles toward the foe if that brings it into reach (Battle.close_in()); one that
# still cannot reach the foe or pay for it sits it out; each follows at most once a side's turn (PackTuning.once_per_turn),
# and a follow-up is never itself a call (no chain: it happens inside an interrupt).

const HUNTED := &"hunted"  # on a packmate (meta): the turns_begun it last followed in


func react(r: Reaction, holder: Unit, rank: int) -> bool:
	if r.trigger != &"struck" or r.by != holder or r.battle.interrupter != null:
		return false
	var did := false
	var tune := PackTuning.current()
	for f in followers(r.battle, holder, rank, r.subject):
		f.set_meta(HUNTED, r.battle.turns_begun)
		r.battle.grant_interrupt(f, 1, {}, {}, r.subject, tune.close_in)
		did = true
	return did


# The packmates that would follow holder's blow on foe, in the order they go: the nearest the foe first.
func followers(b: Battle, holder: Unit, rank: int, foe: Unit) -> Array[Unit]:
	var tune := PackTuning.current()
	var out: Array[Unit] = []
	if not foe.is_alive():
		return out
	for o: Unit in b.units.values():
		if o != holder and o != foe and packmate(holder, o, tune) and follows(b, o, foe, holder, tune.reach, tune.close_in):
			if tune.once_per_turn and o.has_meta(HUNTED) and o.get_meta(HUNTED) == b.turns_begun:
				continue
			out.append(o)
	out.sort_custom(func(x: Unit, y: Unit): return Vector2(x.cell).distance_to(Vector2(foe.cell)) < Vector2(y.cell).distance_to(Vector2(foe.cell)))
	return out.slice(0, mini(out.size(), maxi(tune.followers_base + tune.followers_per_rank * holder_rank(holder, rank), 0)))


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
			n, "" if n == 1 else "s", Skill.num(tune.reach), "" if tune.close_in <= 0 else " (after a free step of up to %d tiles to close in)" % tune.close_in]
