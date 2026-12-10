class_name KnowledgeTuning
extends Resource

# What the player knows of a place, and how it comes (Knowledge; Tuning/knowledge.tres: edit in the Inspector). All guesses until tuned in play
# (the user, 2026-12-10: "parametize it, we'll test and tweak it").
@export var unknown := "???"  # what an entry not yet found reads as
@export var silhouette := Color(0.04, 0.04, 0.06)  # a monster not yet met, as its sprite tinted to this
@export_range(0.0, 1.0, 0.01) var chart_chance := 0.35  # a win in a place that offers charts brings one with this chance (Dungeon.arrive(); which by its rarity weight)
@export var investigate_ranks := 1  # a won investigation of a foe, or inspection of a tile, makes this many more entries known (monsters; secrets)
@export var mechanic_ranks := 1  # a mechanic seen at work (a trap sprung, a mark triggered) makes this many more known

static var _current: KnowledgeTuning


static func current() -> KnowledgeTuning:
	if _current == null:
		_current = load("res://Tuning/knowledge.tres")
	return _current
