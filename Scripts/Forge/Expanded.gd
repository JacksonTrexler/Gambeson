class_name Expanded
extends RefCounted

# The one gate on a forge's expanded options (docs/plans/forges.md 6.2, R36): open in a debug build, or when the player owns that forge's
# key. A builder lists its expanded props (Builder.expanded()); the form greys them behind a lock until this says open; a save whose
# expanded props differ from their defaults is Keyed (Content.mark_keyed). A key is a slot-`key` item tagged with a forge id (w96-keys); held() is the one read of them.

static var debug := OS.is_debug_build()  # a test sets it


# Whether `forge`'s (a forge id: &"skillforge") expanded options are open now.
static func open(forge: StringName) -> bool:
	return debug or owns(forge)


# Whether the player holds `forge`'s key: a Key Item (slot key) tagged with the forge's id (Soulkey: soulforge). A key is held, never used up.
static func owns(forge: StringName) -> bool:
	for it: Item in held():
		if forge in it.tags:
			return true
	return false


# The key items the player holds. The one read of them: the Stash's ItemStore replaces Game.stash here (and the Tonic's use-up in Item.instil()).
static func held() -> Array[Item]:
	var out: Array[Item] = []
	for it: Item in Game.stash:
		if it and it.slot == "key":
			out.append(it)
	return out
