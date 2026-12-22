extends "res://Behaviours/assault_call.gd"

# Strike Team (the user, 2026-12-14: "passive, units in rank range using strike do so simultaneously with one another. 1% of
# physical mitigation is defeated per successful strike attack roll, units may resume taking their turns once strike assault
# is completed"): a leader's call, one kind of assault (assault_call.gd). When the holder, or an ally within rank tiles of it
# (tiles_per_rank x rank), lands a blow with a skill bearing `tag` (strike: Strike, Waterstrike, Silent Strike) on a foe,
# every other ally within that range with a strike that reaches the foe joins, each a free action out of turn, one after
# another, so the team lands as one beat and turns resume after. Each strike attack roll of the assault that hits puts a rank of
# Mitigation Defeated (Effects/mitigation_defeated.tres: physical mitigation down 1% a rank) on the foe, before its damage,
# so every blow after it bites deeper; it lasts defeat_turns of the foe's own turns.

const DEFEATED := preload("res://Effects/mitigation_defeated.tres")
const SHRED := &"strike_team_shred"  # on a cast's bag: its hit has put its rank on already (one a roll, however many Strike Teams see it)

@export var tag := &"strike"  # the skills it acts on: one bearing it opens the assault and is what each ally joins with
@export var tiles_per_rank := 1.0  # its range: tiles from the holder, x its rank, that the team stands within
@export var close_in := 0  # free tiles a joiner may step toward the foe to bring it into reach first (Battle.close_in(); 0: in reach already or it sits out)
@export var defeat_turns := 1  # the foe's turns Mitigation Defeated lasts


func reach(holder: Unit, rank: int) -> float:
	return tiles_per_rank * holder_rank(holder, rank)


func close(_rank: int) -> int:
	return close_in


# The holder's, or an ally's in range of it, landed blow with a strike skill.
func opens(r: Reaction, holder: Unit, rank: int) -> bool:
	var s := blow(r)
	return s != null and tag in r.by.skill_tags(s) and of_team(holder, r.by, rank)


func opens_with(holder: Unit, _rank: int, s: Skill) -> bool:
	return tag in holder.skill_tags(s)


# Whether o stands in holder's team: holder itself, or an ally within its range.
func of_team(holder: Unit, o: Unit, rank: int) -> bool:
	return o == holder or (Faction.friends(o.faction, holder.faction) and Vector2(o.cell).distance_to(Vector2(holder.cell)) <= reach(holder, rank) + 0.0001)


# o's first strike skill that is hostile, that it can pay for on foe and that reaches foe (or would after n free steps). Else null.
func strike_of(b: Battle, o: Unit, foe: Unit, n: int) -> Skill:
	if not o.is_alive() or o.stopped():
		return null
	for s: Skill in o.actives:
		if tag in o.skill_tags(s) and s.hostile and b.can_afford(o, s, foe) and (b.in_reach(o, s, foe) or (n > 0 and not b.closing(o, s, foe, n).is_empty())):
			return s
	return null


func react(r: Reaction, holder: Unit, rank: int) -> bool:
	if r.trigger == &"hit":
		return _defeat(r, holder, rank)
	return super(r, holder, rank)


# A strike roll of the assault hit (&"hit", before its damage): a rank more of Mitigation Defeated on the foe. Of the assault: a
# joiner's blow it granted (the open interrupt's cause), or the opening blow itself when it will call a team in.
func _defeat(r: Reaction, holder: Unit, rank: int) -> bool:
	if r.cast == null or r.by == null or r.cast.bag.has(SHRED) or not (tag in r.by.skill_tags(r.cast.skill)):
		return false
	var b := r.battle
	var joined: bool = b.interrupter == r.by and b.interrupt_cause.get("skill") == r.skill
	var opening := b.interrupter == null and of_team(holder, r.by, rank) and not joiners(b, holder, rank, r.subject, r.by).is_empty()
	if not (joined or opening):
		return false
	r.cast.bag[SHRED] = true
	var had: Unit.Applied = r.subject.timed.get(DEFEATED)
	r.subject.afflict(DEFEATED, defeat_turns, had.rank + 1 if had else 1)
	return true


# Its part of its skill's gist (Gist.parts()): a passive's "when ..., it ..." (F285).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.when = "it or an ally in range lands a strike"
	p.add("bringing in the team's strikes on that foe")


func describe(rank: int) -> String:
	var tiles := tiles_per_rank * rank
	return "{k:reaction|Reaction}: when it or an ally within {r:%s} tile%s lands a {k:strike} on a foe, every other ally within that range whose {k:strike} reaches the foe%s joins, each out of turn and at once, in sequence. Each {k:strike} of the assault that hits defeats 1%% of the foe's {k:physical} mitigation (Mitigation Defeated, stacking, for %d of its turns)" % [
			Skill.num(tiles), Prep.s(tiles), "" if close_in <= 0 else " (after a free step of up to %d tiles)" % close_in, defeat_turns]
