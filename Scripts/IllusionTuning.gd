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
@export var danger_reach := 3  # half the side, in tiles, of the Point of Interest a Danger Zone makes outside any locale (a 7 x 7 square about the caster's aim)
@export var poi_name := "Point of Interest"  # what the locale it makes is called (PoI; the user's word)
@export var hazard_fallback := "Pitfall"  # the nature of a Hazard image when neither the battle nor a recast names one (the user's word)

static var _current: IllusionTuning


static func current() -> IllusionTuning:
	if _current == null:
		_current = load("res://Tuning/illusion.tres")
	return _current
