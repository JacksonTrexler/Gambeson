extends "res://Behaviours/summon_per_rank.gd"

# Request (the Astral Envoy: Probe, Jammer, Scanner, Interdictor): calls one drone of a kind its caster picks (choices(); the HUD's shared
# picker) onto the free tile nearest a tile, on its side - an ordinary unit that keeps a few AP on arriving (summon_per_rank.gd). Only
# `limit()` drones are out at a time, one for each level of the area's difficulty (Game.difficulty, else the scene's Battle.difficulty;
# gentle and standard 1, harsh 2): a Request past it retires the oldest.
# The AI weighs each kind by what its job is worth in the fight it reads (worth(): DroneKind.fits against Situation.read()), net of a kind
# already out, and calls the best (AI._summon()); with no kind picked and no AI to pick, the kind best fitted to the situation comes.
# The skill is dear and wears its caster out as four uses (the exhausting tag): it can't be spammed.

@export var kinds: Array[DroneKind] = []

const SEQ := &"drone_n"  # on a drone: the order its caster raised them in, the oldest retired first


# How many drones may be out at once in b: one for each level of difficulty (rounded up, at least 1).
static func limit(b: Battle) -> int:
	var d: float = Game.difficulty if Game.difficulty > 0.0 else (b.difficulty if b else 1.0)
	return maxi(ceili(d), 1)


# The drones `by` has out, oldest first.
static func out(b: Battle, by: Unit) -> Array[Unit]:
	var held: Array[Unit] = []
	for u in in_hand(b, by):
		if u.has_tag(&"drone"):
			held.append(u)
	held.sort_custom(func(x: Unit, y: Unit) -> bool: return int(x.get_meta(SEQ, 0)) < int(y.get_meta(SEQ, 0)))
	return held


func count(_c: Cast) -> int:
	return 1


func cap(c: Cast) -> int:
	return limit(c.battle)


# One body, always: past the limit the oldest makes way.
func bodies(_c: Cast) -> int:
	return 1


func choices(_c: Cast) -> Array[String]:
	var labels: Array[String] = []
	labels.assign(kinds.map(func(k: DroneKind) -> String: return k.label))
	return labels


# The kind it calls: the one chosen, else the best fitted to the situation its caster reads (the first kind if none fits).
func kind(c: Cast) -> DroneKind:
	for k in kinds:
		if k.label == c.chose:
			return k
	var best: DroneKind = kinds[0]
	var most := -INF
	if c.battle:
		var now := Situation.read(c.battle, c.caster, AI._reads(c.battle, c.caster))
		for k in kinds:
			if k.worth(now) > most:
				best = k
				most = k.worth(now)
	return best


func drawn(c: Cast) -> PackedScene:
	return kind(c).scene


func make(c: Cast, cell: Vector2i) -> Unit:
	var u := super.make(c, cell)
	if u:
		var n: int = int(c.caster.get_meta(SEQ, 0)) + 1
		c.caster.set_meta(SEQ, n)
		u.set_meta(SEQ, n)
	return u


# Past the limit the oldest are let go (Battle.release(): off the map, no fall to pay).
func overflow(c: Cast) -> void:
	var held := out(c.battle, c.caster)
	for i in maxi(held.size() - cap(c), 0):
		c.battle.release(held[i], c.caster)


# For the AI: each kind's worth in the situation `now`, 0 for a kind already out; at the limit, less what the one it would retire is worth
# and DroneTuning.swap_margin. (Pure: nothing is raised.)
func worth(c: Cast, now: Dictionary) -> Dictionary[String, float]:
	var held := out(c.battle, c.caster) if c.battle else ([] as Array[Unit])
	var kinds_out: Array[DroneKind] = []
	for u in held:
		var k := kind_of(u)
		if k:
			kinds_out.append(k)
	var give_up := 0.0
	if held.size() >= cap(c) and not kinds_out.is_empty():
		give_up = kinds_out[0].worth(now) + DroneTuning.current().swap_margin
	var worths: Dictionary[String, float] = {}
	for k in kinds:
		worths[k.label] = 0.0 if k in kinds_out else maxf(k.worth(now) - give_up, 0.0)
	return worths


# The kind a drone is (by its scene), null for a unit that is none.
func kind_of(u: Unit) -> DroneKind:
	for k in kinds:
		if k.scene and k.scene.resource_path == u.scene_file_path:
			return k
	return null


# Calling a drone is a thing of its own (impactful); no rank grows it.
func terms(t: SkillTerms) -> void:
	if t.impact == &"":
		t.impact = &"impactful"


func describe_as(_c: Cast) -> String:
	var jobs: Array[String] = []
	for k in kinds:
		jobs.append("%s (%s)" % [k.label, k.job])
	return "Calls a drone of a kind you pick onto the free tile nearest a tile, on your side: %s. One drone out at a time for each level of the area's difficulty; calling past it retires the oldest. It keeps few AP on arriving. Wears you out as four uses" % ", ".join(jobs)


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.key(&"summon")
	p.target = "drone"
	p.add("of a kind it picks")
