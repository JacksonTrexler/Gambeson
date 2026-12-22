class_name LibraryTuning
extends Resource

# The numbers the Library runs on (Library.gd, Builds.gd; Tuning/library.tres: edit in the Inspector). The user, 2026-12-22 (F286): "2 to unlock library
# in home area". How often Libranium drops is the Librarium's own Loot (Loot/libranium.tres `chance`, Dungeons/librarium.tres `prize`).
# Every number is a guess until tuned in play.
@export var cost := 2  # Libranium spent to unlock the Library, once
@export_group("Dust")  # "the standard skill UI, colour-shifted and dimmed to look older and dustier" (Scenes/UI/dust.gdshader, over the whole place)
@export var tint := Color(0.86, 0.74, 0.52)  # what it fades toward: old paper
@export_range(0.0, 1.0, 0.01) var fade := 0.55  # how far its colours go toward the tint (1: all of it, a grey-brown wash)
@export_range(0.0, 1.0, 0.01) var dim := 0.74  # its brightness left
@export_range(0.0, 0.3, 0.005) var grain := 0.05  # the dust: speckle strength

static var _current: LibraryTuning


static func current() -> LibraryTuning:
	if _current == null:
		_current = load("res://Tuning/library.tres")
	return _current
