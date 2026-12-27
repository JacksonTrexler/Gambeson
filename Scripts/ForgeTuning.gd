class_name ForgeTuning
extends Resource

# How the forge kit's history and drafts behave (Scripts/Builders/ForgeLog.gd, Drafts.gd; Tuning/forge.tres; ForgeTuning.current()). Guesses until tried in play.
@export var autosave_delay := 0.5  # s after the last edit before the draft is written (Try it and Back write it at once)
@export var merge_ms := 900  # edits to one field this close together (a drag, typing) are one event in the log
@export var shown_max := 4  # most values an event shows (the rest as "+N")
@export var shown_len := 24  # longest a shown value runs, in characters
@export var stage_debounce_ms := 150  # ms the Soulforge stage (UnitStage) waits after its last build before showing an edited unit anew
@export var place_gap := 0.07  # s between forge_place sounds (a tile or pixel painted: a drag is a patter, not a buzz)

static var _current: ForgeTuning


static func current() -> ForgeTuning:
	if _current == null:
		_current = load("res://Tuning/forge.tres")
	return _current
