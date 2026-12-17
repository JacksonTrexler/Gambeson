extends Behaviour

# Mentalist (passive): "convincing a unit of something makes it more true in their mind". A foe an illusion this unit raised (or the unit's own
# blow, while it fronts to a victim that takes it for what it presents) hurts takes some of the blow as Illusion Damage (Unit.hold_illusory()):
# it hurts as if real and counts against its HP, but it is only in the mind, lasts rank rounds, and an aware victim recovers it resting (Battle.recover_illusory()).
# The shares (IllusionTuning.damage_share, front_share) are tuned in Tuning/illusion.tres.


func illusory(b: Battle, holder: Unit, rank: int, victim: Unit, blow: Dictionary) -> float:
	var by: Unit = blow.by
	if by == null or victim.faction == holder.faction:
		return 0.0
	var t := IllusionTuning.current()
	var share := 0.0
	if &"illusion" in by.tags:
		if not b.hollow(victim, by):  # it takes the trick for real: one who sees through it is not hurt at all
			share = t.damage_share
	elif by == holder and Perception.fools(b, victim, by) and not by.shows_skills.is_empty():
		share = t.front_share  # the lie it fronts: it hits as it seemed, more or less than it truly does
	if share > 0.0:
		blow.rounds = maxi(rank, 1)
	return share


func describe(rank: int) -> String:
	return "A foe that takes an illusion of yours, or a front of yours, for real takes some of the harm it does as {k:illusory|Illusion Damage}: felt as real HP lost, but only in the mind. It fades after {t:%d rounds} (rank), and a foe that knows it is only that recovers it resting (wisdom mod, or 1 every few rests when 0 or less). An ally of yours sees it as a pale recoverable part of the bar" % rank


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("making its illusions more true")
