class_name Situation
extends RefCounted

# What a unit makes of the fight it is in, as a few signals the AI weighs a summoned helper by (Behaviour.worth(); DroneKind.fits): one
# reading, so a later helper needs only a fit to a signal here. Read from what u makes out (its reads, its clues), never the map. Pure.
#   hidden: how much it has to go on that foes are hiding (tiles it finds suspicious, debris a hider left) and the foes it made out once
#           or makes out only as something concealed that it can't place now (1 each);
#   channels: foes it makes out that are holding a channeled spell (1 each) or hold a magical skill (DroneTuning.caster_weight each);
#   unreadable: foes it makes out that it suspects of trickery (doubted, a front) or whose HP is only a guess (1 each), or whose level it can't make
#           out (DroneTuning.unread_weight each: most foes, to one without recon);
#   converging: melee foes it makes out within DroneTuning.converge_tiles of it, past the first: several coming at once.


static func read(b: Battle, u: Unit, reads: Dictionary[Unit, Read]) -> Dictionary[StringName, float]:
	var tune := DroneTuning.current()
	var out: Dictionary[StringName, float] = {&"hidden": 0.0, &"channels": 0.0, &"unreadable": 0.0, &"converging": 0.0}
	var sum := float(b.suspicious(u).size()) * AI.SUSPICIOUS
	for c: Vector2i in b.evidence(u):
		sum += AI.DEBRIS / (1.0 + b.rounds_since(b.debris[c].since))
	var lost: Dictionary[Unit, bool] = {}  # foes it made out once, or makes out only as something concealed, that it can't place now
	for t: Unit in (b.last_seen(u.faction) if u.faction else {}):
		if t.is_alive() and b.unit_at(t.cell) == t and not (t in reads and reads[t].located()):
			lost[t] = true
	for t: Unit in reads:
		if t.is_alive() and not reads[t].located() and reads[t].concealed and reads[t].attitude(u) == &"foe":
			lost[t] = true
	out[&"hidden"] = minf(sum + float(lost.size()), tune.hidden_cap)
	var melee := 0
	for t: Unit in reads:
		var r: Read = reads[t]
		if not t.is_alive() or r.attitude(u) != &"foe":
			continue
		if not r.located():
			continue
		out[&"channels"] += casting(t, r)
		if r.unsure or r.trick or r.doubted:
			out[&"unreadable"] += 1.0
		elif r.level == null:
			out[&"unreadable"] += tune.unread_weight
		if Command.tiles(u.cell, r.cell) <= tune.converge_tiles and _melee(b, t, r, tune):
			melee += 1
	out[&"converging"] = float(maxi(melee - 1, 0))
	return out


# How much t, as read, is a channeler or a caster: 1 holding a channeled spell now, DroneTuning.caster_weight holding a magical or channeled skill, else 0.
static func casting(t: Unit, r: Read) -> float:
	if t.channel != null and t.channel.skill != null and t.channel.skill.channels():
		return 1.0
	return DroneTuning.current().caster_weight if r.skills.any(func(s: Skill) -> bool: return &"magical" in t.skill_tags(s) or s.channels()) else 0.0


# Whether t, as read, strikes from close: none of the skills it is read to have reach past DroneTuning.melee_reach (none read: it is taken for one).
static func _melee(b: Battle, t: Unit, r: Read, tune: DroneTuning) -> bool:
	for s: Skill in r.skills:
		if s.hostile and not s.passive and b.skill_reach(t, s) > tune.melee_reach:
			return false
	return true
