class_name Illusion
extends "res://Behaviours/summon_per_rank.gd"

# An illusion spell (tagged Illusion and Summon): summons ONE unit of `scene` on the caster's side, a trick that lasts the
# skill's turns (Skill.lasts()), then is gone (Battle.end_turn()). It is an ordinary summon (summon_per_rank.gd: AP kept,
# raised_by) with a read per viewer and no substance for those who see through it:
# - Fooled: Effects/illusory (trickery, its rank + the caster's stat mod) and Effects/convincing (persona) are on it, so
#   Perception reads it as an ally of whoever it fools (the scene's stance, Friendly). A fooled foe pays full for the
#   tile it stands on (pass_cost), refuses to harm it (Battle._cast()), and may look harder at it like any trick (Battle.doubt()).
# - Seen through (Battle.hollow(): the caster's side always has): units pass through it at no cost, and neither it nor
#   they can hurt each other (Battle._on_taking_hit()). A tile it can't be stood on, as with any unit.
# Each spell is data on this: `bearing` (statuses on it for its life: Blinthe's lure), `touch` (put on a fooled foe that
# reaches it and fails its last look: Gamut's stun), `stat_base` (Puck's inflated stats).

static var ILLUSORY: Effect:
	get: return load("res://Effects/illusory.tres")
static var CONVINCING: Effect:
	get: return load("res://Effects/convincing.tres")

@export var bearing: Array[Effect] = []  # on it for its life, at the spell's rank (placate: the lure's reach)
@export var touch: Effect  # on a fooled foe that reaches it (ends its walk beside it, or passes by) and fails a final look at it (Battle.doubt()), for touch_turns
@export var touch_turns := 1
@export var stat_base := 0  # above 0: each of its six stats is this + stat_per_rank x rank, at full health (Puck's Perfect Person)
@export var stat_per_rank := 1


# One a cast, whatever its rank: the rank is how well it fools.
func count(_c: Cast) -> int:
	return 1


# It stays in hand till it fades: no soft cap, so none go Disturbed for good.
func overflow(_c: Cast) -> void:
	pass


func bodies(_c: Cast) -> int:
	return 1


# How well it fools: its rank + the caster's stat mod (at least 1), the trickery it carries.
func guile(c: Cast) -> int:
	return maxi(c.impact_rank() + c.stat_mod(c.caster.mod(c.skill.stat(), c.caster.skill_tags(c.skill))), 1)


# The body it raises on the free tile nearest cell, before its statuses (a spell with a look of its own overrides: Projection).
func spawn(c: Cast, cell: Vector2i) -> Unit:
	return super.make(c, cell)


func make(c: Cast, cell: Vector2i) -> Unit:
	var u := spawn(c, cell)
	if u == null:
		return null
	u.illusion = self
	var turns := c.skill.lasts(c.rank, c.caster) + (1 if c.caster.faction == c.battle.turn else 0)  # this turn's end doesn't count
	turns = maxi(turns, 1)
	u.afflict(ILLUSORY, turns, guile(c))
	u.afflict(CONVINCING, turns, 1)
	for e in bearing:
		u.afflict(e, turns, c.impact_rank())
	if stat_base > 0:
		var n := stat_base + stat_per_rank * c.impact_rank()
		for s in Unit.CORE.slice(0, 6):
			u.set(s, n)
		u.hp = u.max_hp
	return u


# What it does that a thing of its kind couldn't, counted: standing where its kind can't (void, nothing to bear it) or under
# water deeper than it. The one dissonance hook any illusion may grow (a projection that mirrors its caster over a gap):
# Perception.trickery() takes IllusionTuning.dissonance_ease off its trickery for each, so a viewer sees through it more easily.
func dissonance(b: Battle, u: Unit) -> int:
	return (0 if b.footing(u, u.cell) else 1) + (1 if b.submerged(u) else 0)


# The name `t` is shown by to `o` (Perception.unit(), `name` its plain one): "Illusory X" to one who sees through an illusion (its caster's side
# always does), and a "?" on the end of what `o` senses is about (a projection and the one it mirrors, once `o` suspects either).
static func named(b: Battle, o: Unit, t: Unit, name: String, deceived: bool) -> String:
	var tuning := IllusionTuning.current()
	if &"illusion" in t.tags and (Faction.friends(o.faction, t.faction) or not deceived):
		name = tuning.adjective + " " + name
	var pair := ProjectionSpell.of(b, t)
	if pair != null and o != t and o != t.raised_by and (o.suspects(t) > 0 or o.suspects(pair) > 0):
		name += tuning.mark
	return name


# A foe `who` of the caster's reached `u` (its walk ends beside it, or passes by) and it fools: a last look at it, and failing,
# `touch` lands on it (Gamut's Gorgeous Girl: stunned). Seeing through it (Battle.doubt() grows the foe suspicious) is the end of the trick for it.
func touched(b: Battle, u: Unit, who: Unit) -> void:
	if touch == null or not u.is_alive() or not who.is_alive() or b.hollow(who, u):
		return
	if b.doubt(who, u):
		return
	who.afflict(touch, touch_turns + (1 if who.faction == b.turn else 0))


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "illusion")
	if t.impact == &"":
		t.impact = &"impactful"


func describe_as(c: Cast) -> String:
	var who: String = scene.get_state().get_node_name(0) if scene else "unit"
	var lasts := "{t:%d turns}" % c.skill.lasts(c.rank, c.caster) if c.skill else "its turns"
	var out := "Projects an {k:illusion} (%s) on the free tile nearest a tile, on the caster's side for %s. Foes it fools (trickery {r:%d} + %s) take it for an ally; those who see through it walk through it and can't hurt it or be hurt by it" % [
			who, lasts, c.impact_rank(), c.mod_text(c.skill.stat() if c.skill else &"intelligence")]
	if stat_base > 0:
		out += ". Each of its stats is %d + {r:%d}, at full health" % [stat_base, stat_per_rank * c.impact_rank()]
	for e in bearing:
		out += ". " + e.describe(c.impact_rank()).capitalize()
	if touch:
		out += ". A foe it fools that reaches it makes a last look at it (an {k:investigate|investigation}); failing, it is %s" % touch.name.to_lower()
	return out


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Conjures"
	p.target = "illusion"
	p.add("fooling foes that believe it")
	if touch:
		p.add("leaving those that reach it %s" % touch.name.to_lower())
