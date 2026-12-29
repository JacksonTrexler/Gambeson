@tool
class_name FolkItems
extends RefCounted

# Hand items: any item in either hand (docs/folk/runtime.md; Jackson, 2026-12-27: "is component animation system flexible enough that a
# rogue could use a holy symbol in one hand and a wand in the other?"; "if a halfling rogue wants to use a staff that needs to be possible,
# same with an orc using a holy symbol"). The catalogue (Assets/rigs/folk.d/72-items.json, written by Util/folk_items.py) gives every item
# its tags and grip points; a part it doesn't list takes tags from its sidecar (class, grip, hold).
#
# - Either hand takes any item: a figure's "weapon" is the main (far, right) hand's item, "offhand" the near (left) hand's, whatever slot
#   the part was made for. A hand swapped in the Tavern is the part's meta folk_hand (UvDoll.slot_of; saved as "path#hand=weapon").
# - Drawing (FolkTreePose.cut): the main item at the main hand, swung with the hand's weapon angle unless "upright" (a symbol, an orb, a
#   tome stays upright), slid along its shaft ("slide") so it never sinks under the ground on a small body; the off item at the near
#   hand, at its rest turn ("off_turn" more for one that isn't upright: a dagger pointed forward).
# - Arms (FolkGrip.gripped's hook, held()): the off hand's hold by tags (shield cover, hang, held_up present, upright grip, a weapon
#   guard); a held_up item in the main hand carried before the body while it idles and walks (carry). The main item's weapon set is the
#   old per-weapon set chosen by its tags (presets): arm motion is tags composed onto the style's poses, not a set per weapon.
# - Casting: a figure holding a focus (a staff, a wand, a symbol, an orb, a tome) in either hand casts (FolkCompose.casts), its energy at
#   the focus's tip in that hand (tip_of_hand).

const MAIN := "weapon"
const OFF := "offhand"


static func rules() -> Dictionary:
	return UvFolk.R().get("items", {})


static func _rel(path: Variant) -> String:
	var r := String(path).trim_prefix("res://").get_slice("#", 0) if path != null else ""
	if r.ends_with(".tres") and FileAccess.file_exists("res://" + r.get_basename() + ".png"):
		r = r.get_basename() + ".png"  # a part saved as a resource (UvDoll.part_path) is the catalogue's picture of the same name
	return r


# The catalogue's entry for a part (its id added as "id"), else one made from its sidecar: {tags, tip?, slide?, preset?}.
static var _entries := {}  # part path -> entry, while the rig is the same dictionary
static var _entries_rig: Variant = null


static func entry(path: Variant) -> Dictionary:
	var p := _rel(path)
	if p == "":
		return {}
	if not is_same(_entries_rig, UvFolk.R()):
		_entries.clear()
		_entries_rig = UvFolk.R()
	if not _entries.has(p):
		_entries[p] = FolkCombat.tagged_entry(_entry(p))  # glint, gleam ... (docs/folk/combat.md)
	return _entries[p]


static func _entry(p: String) -> Dictionary:
	var C: Dictionary = rules().get("catalogue", {})
	for id: String in C:
		if String((C[id] as Dictionary).get("part", "")) == p:
			var e: Dictionary = (C[id] as Dictionary).duplicate()
			e["id"] = id
			return e
	var s := FolkGrip.side(p)
	var tags: Array = ((rules().get("classes", {}) as Dictionary).get(String(s.get("class", "blade")), ["one_hand"]) as Array).duplicate()
	match String(s.get("grip", "")):
		"two":
			tags.erase("one_hand")
			tags.append("two_hand")
		"hand_half":
			tags.erase("one_hand")
			tags.append("hand_half")
	match String(s.get("hold", "")):
		"cover":
			tags.append("shield")
		"hang":
			tags.append("hang")
	var e := {"id": p.get_file().get_basename(), "tags": tags}
	if s.get("slide", false):  # a long shaft the hand slides along (a built staff's sidecar says so)
		e["slide"] = true
	if s.get("staff") is Dictionary:  # a staff built from parts (FolkStaff): its spec, its id the path's words
		e["staff"] = s["staff"]
		if p.begins_with(FolkStaff.PREFIX):
			e["id"] = "staff:" + p.trim_prefix(FolkStaff.PREFIX).get_slice("-", 0)
	return e


static func tags(path: Variant) -> Array:
	return entry(path).get("tags", [])


static func has(path: Variant, tag: String) -> bool:
	return tags(path).has(tag)


# The tags an item has, its own and as worded by the request (a set of words all present).
static func all(path: Variant, want: Array) -> bool:
	var t := tags(path)
	for w: Variant in want:
		if not t.has(String(w)):
			return false
	return true


static func main_of(fig: Dictionary) -> String:
	return _rel(fig.get(MAIN, ""))


static func off_of(fig: Dictionary) -> String:
	return _rel(fig.get(OFF, "")) if FolkGrip.offhand_drawn(fig) else ""


# The hand the main item draws in: the near hand for a bow (as its class says), else the main (far) hand.
static func main_hand(fig: Dictionary) -> String:
	return "hand_l" if has(main_of(fig), "bow") else "hand_r"


static func upright(path: Variant) -> bool:
	return has(path, "upright")


# Whether either hand holds a focus (a staff, a wand, a symbol, an orb, a tome): the figure casts (FolkCompose.casts).
static func focus(fig: Dictionary) -> bool:
	return has(main_of(fig), "focus") or has(off_of(fig), "focus")


# The weapon set the main item's tags choose (presets: the old per-weapon sets as tag presets), for an item whose entry asks ("preset":
# "auto", or a set by name); null for one that doesn't (the old rules choose: grip sets, folk_set, class).
static func preset(fig: Dictionary) -> Variant:
	var e := entry(main_of(fig))
	if not e.has("preset"):
		return null
	if String(e["preset"]) != "auto":
		return String(e["preset"])
	return preset_of_tags(e.get("tags", []))


static func preset_of_tags(t: Array) -> String:
	for r: Array in rules().get("presets", []):
		var ok := true
		for w: Variant in r[0]:
			if not t.has(String(w)):
				ok = false
		if ok:
			return String(r[1])
	return ""


# The off hand's hold (a name in grips.offhand.holds): the item's sidecar's own, else the first of items.holds its tags match.
static func hold_name(path: Variant) -> String:
	var s := FolkGrip.side(_rel(path))
	if String(s.get("hold", "")) != "":
		return String(s["hold"])
	var t := tags(path)
	for h: Array in rules().get("holds", []):
		if t.has(String(h[0])):
			return String(h[1])
	return ""


# The turn (in 22.5 degree steps from its rest) an off-hand item draws at: an upright one as drawn, any other off_turn forward.
static func off_turn(fig: Dictionary) -> int:
	var base := int((FolkGrip.rules().get("offhand", {}) as Dictionary).get("turn", 0))
	var p := off_of(fig)
	if p == "" or upright(p) or FolkGrip.side(p).get("hold"):
		return base
	return base + int(rules().get("off_turn", 1))


# A pose with the arms the hand items' tags give (FolkGrip.gripped's hook, after the grips): a held_up item in the main hand carried
# before the body in the loops (carry); nothing for the old items, whose arms their weapon sets give.
static func held(fig: Dictionary, pose: Dictionary, anim := "") -> Dictionary:
	var m := main_of(fig)
	if m == "" or not has(m, "held_up") or main_hand(fig) != "hand_r" or pose.get("own_hand", false) or pose.get("two", false):
		return pose
	var C: Dictionary = rules().get("carry", {})
	if anim == "" or not (C.get("anims", []) as Array).has(anim):
		return pose
	var hold: Array = C.get("hold", [12, 96])
	var st := UvFolk.stand(UvFolk.style_of(fig))
	var sway := (float(pose["ar"][0]) - float(st["ar"][0])) * float(C.get("follow", 0.5))
	var lim: Array = [UvFolk.rnd(float(hold[0]) + sway), UvFolk.rnd(float(hold[1]) + sway)]
	lim.append_array((pose["ar"] as Array).slice(2))
	var p := pose.duplicate()
	p["ar"] = lim
	return p


# Where a focus's energy starts in a hand (FolkCompose.anchor): the item's tip offset from the hand, when the item in that hand gives one.
static func tip_of_hand(fig: Dictionary, hand: String) -> Variant:
	var p := main_of(fig) if hand == main_hand(fig) else (off_of(fig) if hand == "hand_l" else "")
	if p == "":
		return null
	var t: Variant = entry(p).get("tip")
	return Vector2i(int(t[0]), int(t[1])) if t is Array else null


# A figure with its hand items' own part tags (a catalogue entry's "part_tags": a light orb's glow, radius, power, flicker) under its
# own: on "main" or "off" before the figure's tags for that part, so the figure's own win (FolkTreePose.cut's first step: lighting,
# effects and the material tags read them as any part tags). The figure itself when its items carry none; cached in ctx by the figure.
static func tagged(fig: Dictionary, ctx: Dictionary) -> Dictionary:
	var was: Variant = ctx.get("_item_tagged")
	if was is Array and is_same((was as Array)[0], fig):
		return (was as Array)[1]
	var add := {}
	for it: String in ["main", "off"]:
		var p := main_of(fig) if it == "main" else off_of(fig)
		var t: Variant = entry(p).get("part_tags") if p != "" else null
		if t is Array and not (t as Array).is_empty():
			add[it] = (t as Array).duplicate()
	var out := fig
	if not add.is_empty():
		out = fig.duplicate()
		var pt := add.duplicate(true)
		var own: Variant = fig.get("part_tags")
		if own is Dictionary:
			for k: Variant in own:
				var n := String(FolkRuntime.ALIAS.get(String(k), String(k)))
				var l: Array = pt.get(n, [])
				l = l + (own[k] as Array if own[k] is Array else [])
				pt[n] = l
		out["part_tags"] = pt
	ctx["_item_tagged"] = [fig, out]
	return out


# ---- either hand in the Tavern (docs/folk/runtime.md) ----
# The parts a hand can take: every weapon and off-hand part (both hands take any item).
static func options(rig: String) -> Array[SpritePart]:
	var out: Array[SpritePart] = []
	var seen := {}
	for s: String in [MAIN, OFF]:
		for p: SpritePart in UvCatalog.options(rig, s):
			out.append(p)
			seen[UvDoll.part_path(p)] = true
	for path: String in FolkStaff.made_paths():  # the staffs built from parts (the named ones and any made this session)
		var q := UvDoll.part_at(path)
		if q and not seen.has(UvDoll.part_path(q)) and not seen.has(path):
			out.append(q)
			seen[path] = true
	return out


# Part p held in hand `slot` (weapon or offhand): itself if made for it, else a copy marked folk_hand (UvDoll.slot_of reads it).
static func in_hand(p: SpritePart, slot: String) -> SpritePart:
	if p == null or String(p.info().get("slot", p.slot)) == slot:
		return p
	var q := p.duplicate() as SpritePart
	q.set_meta(&"folk_hand", slot)
	return q


# Whether an item may go in a hand beside what the other holds: no two-handed item in the off hand, nothing beside a two-handed main.
static func fits(spec: Dictionary, slot: String, path: String) -> bool:
	if path == "":
		return true
	if slot == OFF and (has(path, "two_hand") or has(path, "bow")):
		return false
	return FolkGrip.fits(spec, slot, path)
