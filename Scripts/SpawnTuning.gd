class_name SpawnTuning
extends Resource

# How luck and a challenge-seeking nature bend a formation's head count (Formation.count(); Tuning/spawn.tres: edit it in the
# Inspector, or live in the Remote scene tree). All guesses until tuned in play (the user, F137: luck trims spawns slightly,
# at most 1 per group; challenge-seeking bio or persona traits, a predator, raise them instead).
@export var luck_step := 0.25  # head count shifted per point of the party's luck (luck 2: half a head, rounded)
@export var luck_max := 1  # the most luck takes off (or, unlucky, adds to) one group
@export var unlucky_adds := true  # bad luck brings more, to the same limit; off: luck below 0 does nothing
@export var seek_raise := 1  # what a challenge-seeking group gains instead of the luck cut
@export var seek_behaviours: Array[StringName] = [&"aggressive", &"brave", &"power_hungry"]  # Bio.behaviour or Bio.also that seek a fight
@export var seek_tags: Array[StringName] = [&"predator"]  # Unit tags that do (has_tag)
@export var seek_adjectives: Array[String] = ["Predatory"]  # Bio.adjectives that do (a persona's look)
@export var seek_share := 0.5  # share of a group's units that must seek for the group to count (0: any one)
@export var lake_undines := Vector2i(1, 2)  # Undines a Meadows lake brings (least, most; the user, F139: 1-2)
@export var perch_rocks := Vector2i(2, 5)  # rocks of a Siren's perch, in all (2-5)
@export var perch_sirens := Vector2i(1, 3)  # Sirens on a perch (1-3)
