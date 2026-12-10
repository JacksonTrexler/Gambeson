class_name VoidTuning
extends Resource

# The numbers the void and the Olentian Incursion run on (Gravity, Incursion; Tuning/void.tres: edit in the Inspector). The user,
# 2026-12-07: "The void has no stars, it creates gravity throughout the astral: astral platforms orbit around clouds of void. No light
# escapes the void: sky / pit tiles are nebulous and shapeless". Every number is a guess until tuned in play (w33: parametize everything).
@export_group("Gravity")  # the host's reading: a cloud pulls what has no footing, a tile a turn, from within its reach
@export var pull := 1  # tiles a turn toward the nearest gravity tile (Terrain tag gravity)
@export var cloud_rank := 9  # the reach of the Incursion's cloud cores, a set piece: a void pit's own rank is 1 (a filler tile), the scenario lifts these (Battle.tile_ranks)
@export var resist := &"standard"  # the difficulty of the str-dex check (Hybrid) a pulled unit makes to hold fast; a hybrid eases it a rung
@export_range(0.0, 1.0, 0.01) var resist_rank := 0.34  # the share of the source's rank that sets the check's rank (a pit of rank 9: 3); the pull's reach is the whole rank in tiles
@export var resist_stat := &"str_dex"  # the hybrid stat word the check is made in (the user, F163: "unit gets a dex-strength check")
@export var loose: Array[StringName] = [&"floating"]  # tags that make a unit loose wherever it is, over footing too (the Olent Floater drifts to the cloud); a unit on void is loose whatever it carries

@export_group("Darkness")  # no light escapes the void: a permanent dark zone over its tiles (Battle.zones, Overlay.weather_shade) and a gloomier map (Battle.gloom)
@export var sky_dark := 1  # the darkness level over a Void Sky tile
@export var pit_dark := 3  # ...and over a Void Pit tile (a cloud's core)
@export var gloom := 1.4  # the map's gloom (Battle.gloom: 1 as designed)

@export_group("Layout")  # platforms lie in rings round clouds of void, joined by causeways
@export var size := Vector2i(50, 32)  # the map, tiles
@export var clouds: Array[Vector2i] = [Vector2i(10, 16), Vector2i(26, 9), Vector2i(41, 21)]  # cloud centres: the first is where the party lands, the last where the army arrives and the portals lie
@export var core := 2.0  # a cloud's radius, tiles (Void Pit within it)
@export var moat := 1.0  # Void Sky between a cloud and its ring
@export var ring := 2.0  # a ring's width, tiles
@export var causeway := 1  # a causeway's width, tiles, between one ring and the next

@export_group("Incursion")  # the Olentian Incursion's two phases
@export var army: Army  # the attackers (Armies/olent_vanguard.tres)
@export var army_scale := 0.8  # their squads' budget against an army's own (Army.muster() scale)
@export var portals := 2  # material portals that open once the army is beaten
@export var standoff := 6  # tiles at least between an army unit arriving and any of the party: a defence opens with distance
@export var spread := 5  # tiles at least between two portals

static var _current: VoidTuning


static func current() -> VoidTuning:
	if _current == null:
		_current = load("res://Tuning/void.tres")
	return _current
