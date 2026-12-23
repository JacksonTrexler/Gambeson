class_name Expanded
extends RefCounted

# The one gate on a forge's expanded options (docs/plans/forges.md 6.2, R36): open in a debug build, or when the player owns that forge's
# key. A builder lists its expanded props (Builder.expanded()); the form greys them behind a lock until this says open; a save whose
# expanded props differ from their defaults is Keyed (Content.mark_keyed). Key ownership is w96-keys': owns() is its seam.

static var debug := OS.is_debug_build()  # a test sets it


# Whether `forge`'s (a forge id: &"skillforge") expanded options are open now.
static func open(forge: StringName) -> bool:
	return debug or owns(forge)


# Whether the player holds `forge`'s key (a Key Items entry tagged key and the forge's id). Stub until w96-keys.
static func owns(_forge: StringName) -> bool:
	return false
