class_name SocialTuning
extends Resource

# How a unit's mind weighs its behaviours (Social; Tuning/social.tres): edit in the Inspector or live in the Remote tree. The user, 2026-12-10:
# "low wis / charisma suppress pro-social behaviors: they are weighted lower; high wis / charisma weigh pro-social behaviors higher and anti-social
# behaviors lower"; "sycophants over-trust their leaders"; high int "modify behavior weights based on predicted success: less/informed heroics when
# the chips are down". Every number is a guess until tuned in play (F185: parametize everything).
@export_group("Behaviour tags")
# temper -> the tags its weights carry: pro_social, anti_social, heroic (any number; a new temper joins by a row, no code).
@export var tags: Dictionary = {
	&"helpful": [&"pro_social", &"reactive"], &"loyal": [&"pro_social"], &"compliant": [&"pro_social"], &"coordinated": [&"pro_social"],
	&"flirty": [&"pro_social"], &"timid": [&"pro_social", &"reactive"], &"bleeding_heart": [&"pro_social", &"reactive"], &"pragmatic": [&"pro_social"],
	&"vindictive": [&"anti_social", &"reactive"], &"power_hungry": [&"anti_social"], &"defiant": [&"anti_social"], &"insolent": [&"anti_social"], &"arrogant": [&"anti_social"],
	&"brave": [&"heroic"], &"aggressive": [&"heroic"], &"spiteful": [&"anti_social", &"reactive"], &"fanatic": [&"heroic"],
}
@export_group("Emotional intelligence (cha and wis)")
@export var members: Array[StringName] = [&"charisma", &"wisdom"]  # the stats whose mean mod is its emotional intelligence
@export var pro_per_mod := 0.1  # a pro-social weight grows this share per point of that mod (shrinks below 0)
@export var anti_per_mod := 0.1  # an anti-social weight shrinks this share per point (grows below 0)
@export var least := 0.25  # a weight never goes below this share of itself...
@export var most := 2.0  # ...nor above this
@export_group("Sycophant")
@export var trust := 1.5  # a Sycophant's want of the foe it guesses its leader would go for is this times as much
@export var waive := 0.75  # the share of its own read of the danger it waves off on a tile beside that foe (Anticipation.replies)
@export_group("Cool (F252)")
@export var cool_reactive := 0.3  # the share of a reactive behaviour's weight a Cool unit sheds at rank 1 (steps.cool_reactive per rank above: Bio.param)
@export var cool_least := 0.2  # ...never keeping less than this share of it
@export_group("Heroics (int, and the odds)")
@export var hopeless_below := 0.5  # predicted success (1 - the danger its planner finds where it stands) under this makes heroics hopeless
@export var damp_per_int := 0.15  # the share of a heroic weight a unit sheds per point of int mod, at no hope at all (scaled by how far below hopeless_below)
@export var damp_most := 0.9  # ...at most this share


static var _current: SocialTuning


static func current() -> SocialTuning:
	if _current == null:
		_current = load("res://Tuning/social.tres")
	return _current
