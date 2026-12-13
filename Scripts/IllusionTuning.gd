class_name IllusionTuning
extends Resource

# The numbers of illusions (Behaviours/illusion.gd, Battle.hollow() and lure_cost()) as one resource to tweak (Tuning/illusion.tres;
# IllusionTuning.current()): edit it in the Inspector, or live in the Remote scene tree. All guesses until tuned in play (w35).
@export var lure_cost := 2.0  # movement more a foe it fools pays for each tile it enters within a lure's reach (Blinthe's Beautiful Boy: "a high movement cost"; plain ground costs 1)
@export var lure_reach_offset := 1  # a lure's reach, in tiles, is its stat (the spell's rank) less this ("within rank - 1 tiles")
@export var adjective := "Illusory"  # prefixed to the shown name of an illusion its viewer sees through ("Illusory Siren"; the user's word)
@export var tip_stacks := 1  # suspicion a caster that presents a kit gives itself with a skill outside it (Perception.tips_off(); Subtle skills don't)
@export var dissonance_ease := 2.0  # trickery an illusion loses to a viewer for each thing it does that its kind couldn't (Illusion.dissonance(): standing on void, under deep water)
@export var vibe_edge := 1  # edge a viewer's look (Battle.doubt()) at a projection, or at the one it mirrors, rolls with: it senses an illusion is about (Projection)
@export var mark := "?"  # added to the end of the shown names of a caster and its projection for a viewer that senses the illusion (suspects either)
@export var danger_cap := 24  # most images a Danger Zone raises at once, however many tiles it covers
@export var danger_density := 0.05  # share of a locale's tiles a Danger Zone raises an image on, a rank (5% at rank 1)
@export var hazard_fallback := "Pitfall"  # the nature of a Hazard image when neither the battle nor a recast names one (the user's word)
@export var damage_share := 1.0  # share of a blow from an illusion its Mentalist raised, on a victim it fools, that is Illusion Damage (Behaviours/mentalist.gd)
@export var front_share := 0.5  # ...of a blow from a Mentalist that fronts to a victim it fools (a persona front hits "as if honest": less of it is in the mind)
@export var damage_rounds := 1  # rounds a bare Illusion Damage lasts (a blow tagged illusory with no rank behind it); Mentalist and Lunaire give rank
@export var blur_difficulty := &"hard"  # the DC word of the wis save a blurry illusory blow (Lunaire) gives its victim, at the skill's rank (Difficulty)
@export var blur_floor := 0.25  # least share of Lunaire's blow a victim that passes its Blur save still takes (the blur's share scales it above this)
@export var rest_every := 3  # rests a unit aware of its Illusion Damage needs to recover 1 of it when its wis mod is 0 or below (above: wis mod each rest)
@export var pale_color := Color("#bfe6ff")  # the bar segment an aware viewer sees for Illusion Damage, recoverable
@export var front_unsure := true  # a Persona front that supplies HP o could not make out itself (a partial success) leaves it unsure of it: a brave face (F209)
@export var unsure_mark := "?"  # shown after an HP it is unsure of (Perception.hp_unsure())
@export var unsure_step := 1  # HP rounding step added for others reading a unit's HP per point of hp_doubt (a brave face)
@export var aware_stacks := 2  # suspicion stacks on the source of its Illusion Damage that make a unit (or a viewer) sure it is only that; fewer leave a "?"

@export var unmask_ease := 2  # ranks an unmasked viewer's Blur save against an illusory tile (Mirage) is easier by
@export var immune_hardness := 4  # trickery more a look at an illusion it has already unmasked rolls against, to be immune to it
@export var struck_bonus := 5  # added to the look an attacker takes at an illusion its blow went through (Mirage.struck())
@export var struck_edge := 1  # ...and its edge (1: at advantage)
@export var fooled_share := 0.75  # share of an illusory tile's damage a viewer it fools weighs when it plans a walk (Mirage.weight()): Illusion Damage recovers with rest, so a point of it is worth less than a point of real HP (1: as much)
@export var known_share := 0.5  # share of an illusory tile's damage a viewer that has unmasked it still weighs when it plans a walk (Mirage.weight(): immune weighs none; F234)
@export var glance_reach := 3  # tiles (+ wis mod) within which a viewer takes a look at an illusory tile as its turn starts (Mirage.glance())

static var _current: IllusionTuning


static func current() -> IllusionTuning:
	if _current == null:
		_current = load("res://Tuning/illusion.tres")
	return _current
