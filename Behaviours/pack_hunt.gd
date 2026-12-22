extends "res://Behaviours/assault_call.gd"

# Pack Hunt (the user: "wolves are coordinated: they attack in sequence using Pack Hunt"): a hostile blow its holder
# lands on a foe (the reaction trigger &"struck", from Battle.cast()) calls its packmates in after it - allies within
# PackTuning.reach tiles of the holder that bear a pack tag (PackTuning.tags: `pack`), or are its pet or keeper - up to
# followers (base + per rank x rank) of them, the nearest the foe first. Each gets a free action (Battle.grant_interrupt(),
# as Opportunist's) that uses its first active on the same foe, one after another, so the pack lands as one beat. A packmate
# first steps up to PackTuning.close_in free tiles toward the foe if that brings it into reach (Battle.close_in()); one that
# still cannot reach the foe or pay for it sits it out; each follows at most once a side's turn (PackTuning.once_per_turn),
# and a follow-up is never itself a call (no chain: it happens inside an interrupt). The calling itself is assault_call.gd's (one
# kind of assault among others: Strike Team); this says who a pack is and how many follow.

const HUNTED := &"hunted"  # the once_a_turn() key: a packmate follows once a turn


func key() -> StringName:
	return HUNTED


func reach(_holder: Unit, _rank: int) -> float:
	return PackTuning.current().reach


# Packmates only (packmate()); assault_call.gd's joiners() keeps those within reach with a free_strike() on the foe.
func joins(_b: Battle, holder: Unit, o: Unit, _foe: Unit) -> bool:
	return packmate(holder, o)


func cap(holder: Unit, rank: int) -> int:
	var tune := PackTuning.current()
	return tune.followers_base + tune.followers_per_rank * holder_rank(holder, rank)


func close(_rank: int) -> int:
	return PackTuning.current().close_in


func once() -> bool:
	return PackTuning.current().once_per_turn


# The packmates that would follow holder's blow on foe, in the order they go: the nearest the foe first (assault_call.gd's joiners()).
func followers(b: Battle, holder: Unit, rank: int, foe: Unit) -> Array[Unit]:
	return joiners(b, holder, rank, foe)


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
