class_name CrucibleTuning
extends Resource

# What opens the Crucible's forges (Crucible.gd; Tuning/crucible.tres: edit in the Inspector). The user, 2026-12-23: "in home new option
# \"Crucible, creates content\" takes player to unlockable (not blocked in dev mode) forges". What unlocks a forge is a decision still to
# be made (docs/plans/forges.md D1), so every forge's default is open; this is the seam it will use. A debug build is always open.
# Precedent: LibraryTuning.locked ("library will be locked later but leave it open for now").

const OPEN := &"open"  # the rule word that is always met

@export var locked := false  # every forge shut at once (a release build; debug builds ignore it)
@export var gates: Dictionary[StringName, StringName] = {}  # forge id -> rule word; none (or OPEN) is open. A word with no rule behind it yet is shut

static var _current: CrucibleTuning


static func current() -> CrucibleTuning:
	if _current == null:
		_current = load("res://Tuning/crucible.tres")
	return _current


# Whether a rule word is met. Only OPEN so far: a rule that reads the save (a level, a key) is one more line here once D1 says which.
static func met(word: StringName) -> bool:
	return word == OPEN


# Whether `forge` can be opened: always in a debug build, else unless the door is `locked` or its gate's rule is not met. `debug` is a test's say.
static func open(forge: StringName, debug := OS.is_debug_build()) -> bool:
	if debug:
		return true
	var t := current()
	return not t.locked and met(t.gates.get(forge, OPEN))
