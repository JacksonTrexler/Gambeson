class_name Read
extends RefCounted

# What one unit knows about another unit, or a tile. Fields it can't make out stay null/empty.
# net = recon - concealment: 0..3 open recon tiers, -1..-4 are concealment tiers:
#   -4 nothing at all         -3 an aura and an area of suspicion   -2 a vague shape (hint)
#   -1 there, but no details   0 name, faction, HP / tile name, movement cost
#    1 identity, stats, vibe, good or bad ground   2 level, class   3 skills, effects
# A tile seen at 0 also gives what it does to whoever stands on it, steps on it, or ends a turn there.

var net := 0
var seen := true  # no sight concealment left (dark, light, plain)
var heard := true  # no sound concealment left
var deceived := false  # its trickery matches the observer's recon
var twist := 0.0  # 0..1: how far the lies go (1: everything consistently inverted)

var cell: Variant = null  # where it is, once located (-2 up)
var area: Array[Vector2i] = []  # area of suspicion (-3)
var hint := ""  # "disturbed earth?" (-2), "a prickle of unease" (-3)
var aura: Variant = null  # -2 ominous .. +2 benevolent (-3 up)

var name := ""  # unit name, tile name (or what the tile looks like)
var face := ""  # text standing in for the sprite a persona's name claims (";)"); empty: its own
var faction: Faction
var assumed := false  # its side is only what it seemed before it vanished before the observer's eyes (Unit.assumed)
var defense: Variant = null  # its Defense, once its armor shows (net 0 up): what the player's odds read (HUD._defense_shows()), and the AI's hit chance (AI.score())
var hp: Variant = null
var max_hp: Variant = null
var pale := 0  # HP of what it has lost that the observer knows is only Illusion Damage: a recoverable segment past its HP (Perception.illusory_known())
var unsure := false  # its HP is a guess: a "?" on it (Perception.hp_unsure(): numbness, a brave face, a suspected illusion)
var energy: Variant = null
var stores := {}  # reserves (mana...) -> amount
var healthy: Variant = null  # unbloodied: above half HP
var cost: Variant = null  # tile: movement to enter
var exit: Variant = null  # tile: extra movement to leave
var trap: Variant = null  # tile: springs when entered
var obscured := false  # tile: under a layer that hides what's beneath (Leaves), nobody standing on it
var concealed := false  # unit: something stands between it and the observer - concealment the observer hasn't got through (darkness, fog, its own hiding), or sight too far to tell how it looks
var doubted := false  # unit: the observer suspects it or its tile (Unit.suspicion)
var trick := false  # unit, doubted: it would fool the observer but for that suspicion (trickery, a front, Conspire)

var tags: Array[StringName] = []  # identity: race, role, unit tags (Halfling Paladin, holy); tile: what the ground is (water, sticky)
var stats := {}
var judged: Judgement  # what it makes of those stats as its wisdom lets it (Judgement: the whole hexagon, some stats, the triad, a word or two); null: no stats made out
var strengths: Array[StringName] = []
var weaknesses: Array[StringName] = []
var vibe := ""
var traits: Array[String] = []  # words for it in place of details, from a low-wisdom ally ("Strong")
var looks := ""  # what it looks like, where its class can't be made out ("Injured Soldier"; Perception.looks()) - all an ally of wis mod -4 or less makes out
var properties: Array[Property] = []  # what it's made of (Bio.properties: Aquatic), with its identity (1)
var also: Array[StringName] = []  # the further tempers its bio adds (Bio.also), read with temper
var temper := &""  # how it behaves (Unit.temper()), read by an insightful observer at 2
var stance := &""  # the side it presents as to this observer (Unit.stance, lowercase): friendly, enemy, aggressive, passive, traitor
var insight := ""  # how true its presentation is, read by an insightful observer (Perception.insight())
var intention := ""  # what it means to do, and how it picks its targets: read by an insightful observer at 2 (the Astral Princess)
var strategy: Array[StringName] = []
var affected: Variant = null  # under timed effects (buffs and debuffs aren't told apart yet)
var worth: Variant = null  # tile: +1 beneficial, -1 detrimental (Terrain.worth())

var level: Variant = null
var role: Role

var skills: Array[Skill] = []
var kit: Array[Skill] = []  # an ally's skills, by name only: allies tell each other what they can do (net 0); the details take net 3 (skills)
var effects: Array[Effect] = []  # unit: timed effects on it (3); tile: on whoever stands there (0)
var suspects := {}  # unit: the units it's grown suspicious of -> stacks (3)
var afflicts: Array[Effect] = []  # tile: put on whoever steps there (0)
var at_end: Array[Effect] = []  # tile: put on whoever ends its turn there (0)
var dead_eye := false  # the observer is Restless Dead (Unit.restless()): every living thing it makes out is its foe (attitude())
var kin := false  # dead_eye: the dead know their own - it is undead, however little else the observer makes out
var restless := false  # unit: Restless Dead, and this observer has noticed it turn (Scripts/Undead.gd): its foe, whatever its side
var grudge := false  # unit: a neutral side has turned on the other's over blows on it (Battle.grudge(), Bonds.turned()): an aloof side (Faction.aloof) stops leaving them be
var marks: Array = []  # tile: the Battle.Marks laid on it that this observer knows of (Battle.lay_mark(): told, plainly visible, or read well enough)


# How observer o takes it: &"ally", &"foe", &"avoid" (aggressive), &"ignore" (passive, or aloof: Faction.aloof), or &""
# when it can't tell its side.
func attitude(o: Unit) -> StringName:
	if faction == null:
		return &""
	if dead_eye:  # Restless Dead: the living are prey, the dead (its own kind, or what a persona claims it is) left be
		return &"ally" if kin or &"undead" in tags else &"foe"
	if restless:
		return &"foe"
	if o.vigilant(Vigil.tuning().hostile) and not Faction.friends(faction, o.faction):
		return &"foe"  # Hypervigilance: every other side is a threat, even one that would leave it be
	if stance == &"passive":
		return &"ignore"
	if Faction.friends(faction, o.faction):
		return &"ally"
	if (faction.aloof or (o.faction != null and o.faction.aloof)) and not grudge:
		return &"ignore"  # an aloof side (the Olent): it leaves them be and is left be, till it has turned on the other (Bonds.turned())
	return &"avoid" if stance == &"aggressive" else &"foe"


# The Defense argument Battle.hit_chance() takes for what o reads of t: the Defense it makes out (a lie
# too), or `unknown` (-1: the truth, for the player's own; AI._chance() passes GUESS_DEFENSE).
func believed(unknown := -1) -> int:
	return unknown if defense == null else defense


# How far the Defense it makes out lies from t's true one, to carry a roll's own figure (tagged, guarded) over.
func skew(t: Unit) -> int:
	return 0 if defense == null else defense - t.defense()


func located() -> bool:
	return cell != null


# Drawn as a black shape: what might be a monster in the brush - a unit it has placed that hides or
# stands in concealment, whose side it can't tell or suspects is a lie. One in plain view isn't, even
# suspected (it keeps its colours: mark()), nor is a concealed one whose side shows honestly.
func silhouette() -> bool:
	return located() and concealed and (faction == null or (doubted and deceived))


enum Mark { NONE, DOUBT, CAUGHT }

# What suspicion makes of a trick in plain view: DOUBT ("?"), the observer suspects it but it still
# fools it or its side can't be told - drawn as if unaffiliated; CAUGHT ("!"), the suspicion has seen
# through it to its true side - drawn as that side. NONE: not located, concealed (a black shape:
# silhouette()), not suspected, or no trick.
func mark() -> Mark:
	if not located() or concealed or not doubted or not trick:
		return Mark.NONE
	return Mark.CAUGHT if faction != null and not deceived else Mark.DOUBT


const EYES := 4  # the card's pips: one for each tier a read opens (net 0 name and side, 1 identity, 2 class, 3 skills)


# How many of the card's eye pips are lit (w76 perception signal): the tiers of `net` opened, 0 (concealed: net under 0) to EYES.
func eyes() -> int:
	return clampi(net + 1, 0, EYES)


# A "?" after the pips: the observer doubts it (suspicion), or it would fool the observer but for that. Never `deceived` on its own: a lie
# that works shows nothing.
func eyes_doubted() -> bool:
	return doubted or trick


# Ground it knows is bad (or knows is a trap).
func known_bad() -> bool:
	return (worth != null and worth < 0) or trap == true


# (Tests, verify: Battle._verify_read()) The fields two reads of the same thing differ in; a Judgement compared by its own fields.
static func differ(a: Read, b: Read) -> Array[String]:
	var out: Array[String] = []
	for p in a.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var x: Variant = a.get(p.name)
		var y: Variant = b.get(p.name)
		if x is Judgement and y is Judgement:
			if inst_to_dict(x) != inst_to_dict(y):
				out.append(p.name)
		elif typeof(x) != typeof(y) or x != y:
			out.append(p.name)
	return out
