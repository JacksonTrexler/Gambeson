class_name TemperamentTuning
extends Resource

# The computed temperaments (Temperament; Tuning/temperament.tres): edit in the Inspector or live in the Remote tree. The user, 2026-12-21: high charisma
# and low wisdom is 'psychopathic' (affects perceived trustworthiness, weighs anti-social behaviours more); high wisdom and low charisma is 'anxious'
# (builds anxiety faster, bonded units may give it slack). Every number is a guess until tuned in play (F185: parametize everything).
@export_group("Thresholds (Difficulty words, read as ability scores: Difficulty.stat_at)")
@export var high := &"high"  # a score at or over this is high (14)
@export var low := &"low"  # ...at or under this, low (8)
@export_group("Psychopathic")
@export var anti_social_x := 1.5  # its anti-social behaviours' weights (Social.weigh) are this times as much
@export var trust_per_wis_mod := 0.5  # what a viewer reads of its lies (Perception.trickery): +this per point its viewer's wisdom mod falls short of 0, - per point over (a dim viewer takes it at its word, a wise one less)
@export var trust_cap := 2.0  # ...by at most this much either way
@export_group("Anxious")
@export var unease_x := 1.5  # the unease it gains (Anxiety.eased) is this times as much
@export var slack_per_rung := 0.25  # a bonded ally within Bonds.NEAR gives it slack: this much off the extra, per rung of the best bond (Bonds.mod), to none of the extra at most


static var _current: TemperamentTuning


static func current() -> TemperamentTuning:
	if _current == null:
		_current = load("res://Tuning/temperament.tres")
	return _current
